extends RefCounted
const URL="wss://road-rc2-production.up.railway.app/"
var ws
var session=""
var token=""
var code=""
var seq=0
var auth={}
var last=0.0
var retry=0.0
var lost=0.0
var ping=0.0
var sent=false
var endpoint=URL

func start(op,c):
	code=c
	auth={ver=preload("res://road.gd").VERSION,op=op,code=c}
	connect_now()

func connect_now():
	session=""
	sent=false
	last=0
	ws=WebSocketPeer.new()
	ws.heartbeat_interval=3
	ws.connect_to_url(endpoint)

func send(op,data={}):
	if session.is_empty() or ws.get_ready_state()!=WebSocketPeer.STATE_OPEN:
		return
	seq+=1
	var m={session=session,seq=seq,op=op}
	m.merge(data)
	ws.send_text(JSON.stringify(m))

func poll(dt):
	ws.poll()
	last+=dt
	ping+=dt
	if ping>=2:
		send("ping")
		ping=0
	var result={}
	while ws.get_available_packet_count():
		var m=JSON.parse_string(ws.get_packet().get_string_from_utf8())
		if not m is Dictionary:
			return {error="bad"}
		last=0
		if m.has("session"):
			session=m.session
			token=m.token
			code=m.code
			lost=0
		else:
			result=m
	if result.has("error"):
		return result
	if ws.get_ready_state()==WebSocketPeer.STATE_OPEN and not sent:
		ws.send_text(JSON.stringify(auth))
		sent=true
	if ws.get_ready_state()==WebSocketPeer.STATE_CLOSED or last>5 or lost>0:
		if ws.get_ready_state()==WebSocketPeer.STATE_CLOSED and ws.get_close_code() in [1000,1008,4001]:
			return {error="closed"}
		if token.is_empty() or lost>30:
			return {error="network"}
		lost+=dt
		retry-=dt
		if retry<=0 and (ws.get_ready_state()==WebSocketPeer.STATE_CLOSED or last>5):
			auth={op="resume",code=code,token=token,ver=preload("res://road.gd").VERSION}
			connect_now()
			retry=1.25
	return result
