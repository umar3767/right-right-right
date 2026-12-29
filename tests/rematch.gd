extends SceneTree
# Two real v4 peers. Run manually over WSS, or set ROAD_URL for a local server.
const Link=preload("res://link.gd")
var host=Link.new()
var guest=Link.new()
var start=Time.get_ticks_msec()
var first={}
var second={}
var phase="create"
var turn=0.0
var hits=0
var last_input=0
var road

func _initialize():
	Engine.max_fps=60
	if OS.has_environment("ROAD_URL"):
		host.endpoint=OS.get_environment("ROAD_URL")
		guest.endpoint=host.endpoint
	host.start("create","")

func _process(dt):
	var now=Time.get_ticks_msec()
	if now-start>120000:
		printerr("FAIL rematch timeout ",phase)
		quit(1)
		return true
	var a=host.poll(dt)
	var b=guest.poll(dt) if guest.ws else {}
	if a.has("error") or b.has("error"):
		if phase=="leave" and b.get("error")=="closed":
			print("PASS shared finish, role swap, restart, second driver, cleanup")
			quit()
			return true
		if phase!="leave" or a.get("error")!="closed":
			printerr("FAIL rematch ",phase," ",a.get("error","")," ",b.get("error",""))
			quit(1)
			return true
	if a.has("mode"):
		first=a
	if b.has("mode"):
		second=b
	match phase:
		"create":
			if first:
				guest.start("join",host.code)
				phase="join"
		"join":
			if second:
				host.send("setup",{b=0,d=0})
				phase="setup"
		"setup":
			if first.d==0 and second.d==0:
				confirm()
		"ready":
			if first.ready.count(true)==2:
				host.send("start")
				phase="drive" if first.driver==0 else "again"
		"drive":
			if first.mode=="run" and now-last_input>=60:
				var car=first.state
				if not road:
					road=preload("res://road.gd").new(int(car.seed),int(first.b),int(first.d))
				if car.impact!=hits:
					hits=car.impact
					turn=0
				if car.v>25 and turn==0:
					turn=1 if road.slope(car.s+15)<road.slope(car.s) else -1
				var goal=atan((road.x(car.s+11)-car.x)/11)
				var steer=clampf((goal-car.yaw)*2,-1,1) if turn==0 else turn
				host.send("drive",{w=steer,p=1})
				last_input=now
			if first.mode=="end" and second.mode=="end":
				if first.state!=second.state or not first.eligible or not second.eligible or first.state.dist<=0:
					printerr("FAIL shared result")
					quit(1)
					return true
				print("Shared finish ",first.state.reason," damage=",first.state.damage," m=",int(first.state.dist))
				host.send("swap")
				phase="swap"
		"swap":
			if first.driver==1 and second.driver==1:
				confirm()
		"again":
			if first.mode=="run" and second.mode=="run":
				if now-last_input>=60:
					guest.send("drive",{w=0,p=1})
					last_input=now
				if first.state.dist>1 and first.state.seed==second.state.seed and first.state.damage==0:
					host.send("leave")
					phase="leave"
	return false

func confirm():
	host.send("ready")
	guest.send("ready")
	phase="ready"
