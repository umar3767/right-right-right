extends RefCounted
const Drive = preload("res://drive.gd")
const VERSION = preload("res://road.gd").VERSION
var rooms = {}
var users = {}
var crypto = Crypto.new()
var now = 0.0
var limits = {}
var behind_proxy=false

func token():
	return crypto.generate_random_bytes(24).hex_encode()

func number():
	return crypto.generate_random_bytes(4).decode_u32(0)

func code():
	while true:
		var n = number()
		if n < 4294000000:
			var c = "%06d" % (n % 1000000)
			if not rooms.has(c):
				return c

func valid(n,low,high):
	return typeof(n) in [TYPE_INT, TYPE_FLOAT] and is_finite(n) and n>=low and n<=high

func enter(id,ip,m):
	if users.has(id) or not valid(m.get("ver"),VERSION,VERSION) or not m.get("op") is String:
		return "version"
	var quota = limits.get(ip,[now+60,0])
	if now>=quota[0]:
		quota = [now+60,0]
	quota[1] += 1
	limits[ip] = quota
	# Nginx enforces per-address limits before forwarding to loopback.
	if quota[1]>(512 if behind_proxy else 24):
		return "limit"
	var c = m.get("code","")
	if not c is String:
		return "code"
	if m.op=="create":
		if rooms.size()>=256:
			return "limit"
		c = code()
		rooms[c] = {code=c,players=[],mode="lobby",b=0,d=1,driver=0,updated=now,game=null,warn="",warn_until=0.0}
	if not rooms.has(c):
		return "code"
	var r = rooms[c]
	var p
	if m.op=="resume":
		if not m.get("token") is String:
			return "expired"
		var proof=m.get("session")
		for u in r.players:
			if u.id!=0 or now>=u.until:
				continue
			if u.resume==m.token:
				# Receipt of the newest token identifies the credentials to retain
				# if the next auth response is lost.
				u.previous_resume=u.resume
				u.previous_session=u.session
				p=u
				break
			if proof is String and not u.previous_resume.is_empty() and u.previous_resume==m.token and u.previous_session==proof:
				p=u
				break
		if p==null:
			return "expired"
	elif m.op in ["create","join"]:
		if r.players.size()>=2 or r.mode!="lobby":
			return "full"
		p = {slot=r.players.size(),ready=false,code=c,paused=false,previous_resume="",previous_session="",until=0.0}
		r.players.append(p)
	else:
		return "bad"
	p.id=id
	p.session=token()
	p.resume=token()
	p.seq=-1
	p.last=now
	users[id]=p
	r.updated=now
	return ""

func frozen(r):
	return r.players.any(func(u):return u.id==0)

func command(id,m):
	if not users.has(id):
		return false
	var p=users[id]
	var r=rooms[p.code]
	if not m.get("op") is String or not m.get("session") is String or m.session!=p.session or not valid(m.get("seq"),0,2147483647) or m.seq!=floor(m.seq) or m.seq<=p.seq:
		return false
	p.seq=m.seq
	if m.op=="leave":
		remove(r)
		return true
	if frozen(r) and m.op!="pause":
		return false
	match m.get("op"):
		"drive":
			if r.mode!="run" or paused(r) or r.driver!=p.slot or not valid(m.get("w"),-1,1) or not valid(m.get("p"),-1,1):
				return false
			r.game.control(m.w,m.p)
			p.last=now
		"setup":
			if r.mode!="lobby" or p.slot!=0 or not valid(m.get("b"),0,5) or not valid(m.get("d"),0,2) or int(m.b)!=m.b or int(m.d)!=m.d:
				return false
			r.b=int(m.b)
			r.d=int(m.d)
			reset_ready(r)
		"swap":
			if r.mode=="run" or p.slot!=0:
				return false
			r.driver=1-r.driver
			reset_ready(r)
		"ready":
			if r.mode=="run":
				return false
			p.ready=not p.ready
		"start":
			if p.slot!=0 or r.mode=="run" or r.players.size()!=2 or not r.players.all(func(u):return u.ready):
				return false
			r.game=Drive.new(number() & 0x7fffffff,r.b,r.d)
			r.mode="run"
			r.warn_until=0
			for u in r.players:
				u.paused=false
			reset_ready(r)
		"pause":
			if r.mode!="run" or not m.get("value") is bool:
				return false
			p.paused=m.value
			r.game.control(0,0)
		"warn":
			if r.mode!="run" or paused(r) or r.driver==p.slot or now<r.warn_until-1.4:
				return false
			if not m.get("kind") is String or m.kind not in ["left","right","slow","stop"]:
				return false
			r.warn=m.kind
			r.warn_until=now+2.0
		"ping":
			pass
		_:
			return false
	# A valid command proves the client received the replacement session.
	if p.until>0.0:
		p.previous_resume=""
		p.previous_session=""
		p.until=0.0
	if m.op!="ping":
		r.updated=now
	return true

func paused(r):
	return r.players.any(func(u):return u.paused)

func reset_ready(r):
	for u in r.players:
		u.ready=false

func drop(id):
	if users.has(id):
		var p=users[id]
		p.id=0
		if p.until==0.0:
			p.until=now+30
		users.erase(id)
		var r=rooms[p.code]
		if r.game:
			r.game.control(0,0)

func remove(r):
	for u in r.players:
		users.erase(u.id)
	rooms.erase(r.code)

func advance(dt):
	now+=dt
	for ip in limits.keys():
		if limits[ip][0]<=now:
			limits.erase(ip)
	for r in rooms.values():
		if r.players.any(func(u):return u.id==0 and u.until<=now) or ((r.mode!="run" or paused(r)) and now-r.updated>=600):
			remove(r)
		elif r.mode=="run" and not frozen(r) and not paused(r):
			if now-r.players[r.driver].last>0.35:
				r.game.control(0,0)
			r.game.step(dt)
			if r.game.state.over:
				r.mode="end"
				r.updated=now

func snapshot(id):
	var p=users[id]
	var r=rooms[p.code]
	return {mode=r.mode,code=r.code,slot=p.slot,driver=r.driver,b=r.b,d=r.d,
		wait=frozen(r),paused=r.players.map(func(u):return u.paused),
		warn=r.warn if now<r.warn_until else "",eligible=r.mode=="end" and r.game.state.over,
		ready=r.players.map(func(u):return u.ready),
		state=r.game.state if r.game else {}}
