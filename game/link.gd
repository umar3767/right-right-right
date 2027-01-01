extends RefCounted
const URL="wss://road-rc4-candidate.up.railway.app/"
var ws
var session=""
var token=""
var resume_session=""
var code=""
var seq=0
var auth={}
var last=0.0
var retry=0.0
var lost=0.0
var ping=0.0
var sent=false
var endpoint="ws://127.0.0.1:9080/" if OS.has_feature("editor") and not "--public" in OS.get_cmdline_user_args() else URL
var retry_pending=false

func start(op,c):
	code=c
	auth={ver=preload("res://road.gd").VERSION,op=op,code=c}
	connect_now()

func connect_now():
	retry_pending=false
	session=""
	sent=false
	last=0
	ws=WebSocketPeer.new()
	ws.inbound_buffer_size=32768
	ws.max_queued_packets=32
	ws.heartbeat_interval=3
	ws.connect_to_url(endpoint)

func send(op,data={}):
	if session.is_empty() or ws.get_ready_state()!=WebSocketPeer.STATE_OPEN:
		return
	if op=="drive" and ws.get_current_outbound_buffered_amount()>1024:
		return
	seq+=1
	var m={session=session,seq=seq,op=op}
	m.merge(data)
	ws.send_text(JSON.stringify(m))

func poll(dt):
	if retry_pending:
		lost+=dt
		retry-=dt
		if lost>30:
			return {error="network"}
		if retry<=0:
			connect_now()
		return {}
	ws.poll()
	last+=dt
	ping+=dt
	if ping>=2:
		send("ping")
		ping=0
	var result={}
	while ws.get_available_packet_count():
		var data=ws.get_packet()
		if data.size()>4096 or not ws.was_string_packet():
			return {error="bad"}
		var m=JSON.parse_string(data.get_string_from_utf8())
		if not m is Dictionary:
			return {error="bad"}
		last=0
		if m.has("session"):
			if not session.is_empty() or not valid_key(m.session) or not valid_key(m.get("token")) or not valid_code(m.get("code")):
				return {error="bad"}
			if auth.op!="create" and m.code!=code: return {error="bad"}
			session=m.session
			token=m.token
			resume_session=m.session
			code=m.code
			lost=0
			retry=0
		elif m.get("error") is String:
			result={error=m.error}
			break
		elif not session.is_empty() and valid_snapshot(m):
			result=m
		else:
			return {error="bad"}
	# A half-open socket can occupy the seat until the server's 10 s timeout.
	# A simultaneous close can discard the final error packet in Godot.
	var closed=ws.get_ready_state()==WebSocketPeer.STATE_CLOSED
	var denied=closed and result.is_empty() and ws.get_close_code()==1008
	if auth.op=="resume" and session.is_empty() and lost>0 and lost<12 and (result.get("error")=="expired" or denied):
		retry_pending=true
		retry=1.5
		return {}
	if result.has("error"):
		return result
	if ws.get_ready_state()==WebSocketPeer.STATE_OPEN and not sent:
		ws.send_text(JSON.stringify(auth))
		sent=true
	var timeout=12 if token.is_empty() and endpoint.begins_with("wss://") else 5
	if closed or last>timeout or lost>0:
		if ws.get_ready_state()==WebSocketPeer.STATE_CLOSED and ws.get_close_code() in [1000,1008,4001]:
			return {error="closed"}
		if token.is_empty() or lost>30:
			return {error="network"}
		lost+=dt
		retry-=dt
		if retry<=0 and (closed or last>timeout):
			auth={op="resume",code=code,token=token,session=resume_session,ver=preload("res://road.gd").VERSION}
			connect_now()
			retry=1.25
	return result

func valid_key(value):
	return value is String and value.length()==48 and value.is_valid_hex_number(false) and value[0] not in ["+","-"]

func valid_code(value):
	return value is String and value.length()==6 and value.is_valid_int() and value[0] not in ["+","-"]

func valid_index(value,maximum):
	# Godot JSON decodes all numeric tokens to float. Array.has is type-sensitive.
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(value) and value==floor(value) and value>=0 and value<=maximum

func valid_snapshot(m):
	if m.get("mode") not in ["lobby","run","end"] or not valid_code(m.get("code")) or m.code!=code:
		return false
	if not valid_index(m.get("driver"),1) or not valid_index(m.get("slot"),1) or not valid_index(m.get("b"),5) or not valid_index(m.get("d"),2):
		return false
	if not m.get("wait") is bool or not m.get("eligible") is bool or m.get("warn") not in ["","left","right","slow","stop"]:
		return false
	if not m.get("ready") is Array or not m.get("paused") is Array or m.ready.size()!=m.paused.size():
		return false
	if m.ready.size()>2 or m.slot>=m.ready.size() or (m.mode!="lobby" and m.ready.size()!=2):
		return false
	for value in m.ready+m.paused:
		if not value is bool:
			return false
	if m.mode=="lobby":
		return true
	if not m.get("state") is Dictionary or not m.state.get("over") is bool or not m.state.get("reason") is String:
		return false
	for k in ["s","x","v","yaw","wheel","roll","pitch","travel","time","dist","top","tick","impact","damage","rpm","gear","throttle","slip","seed"]:
		if typeof(m.state.get(k)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(m.state[k]):
			return false
	var a=m.state
	if not valid_index(a.get("b"),5) or not valid_index(a.get("d"),2) or a.b!=m.b or a.d!=m.d:
		return false
	# Tests can advance several seconds per step. Production ticks at 60 Hz.
	if a.dist>a.tick+1 or a.time>3*a.tick+1 or a.top>123 or absf(a.slip)>PI or a.throttle<0 or a.throttle>1:
		return false
	if not valid_index(a.seed,2147483647) or not valid_index(a.tick,9007199254740991) or not valid_index(a.impact,2147483647):
		return false
	if a.over!=(m.mode=="end") or m.eligible!=a.over or a.reason not in ["","damage","crash","roll"]:
		return false
	if a.gear!=-1 and (not valid_index(a.gear,5) or a.gear==0):
		return false
	return (a.dist>=0 and a.damage>=0 and a.damage<=1 and absf(a.v)<=34
		and absf(a.x)<100 and absf(a.s)<=a.tick+1 and absf(a.wheel)<=1
		and absf(a.yaw)<=1.33 and absf(a.roll)<2 and absf(a.pitch)<1
		and absf(a.travel)<1 and a.rpm>=0 and a.rpm<=7200 and a.time>=0 and a.top>=0)
