extends SceneTree
const Rooms=preload("../server/rooms.gd")
const Link=preload("res://link.gd")
const Road=preload("res://road.gd")
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	var hub=Rooms.new()
	hub.enter(1,"local",{op="create",ver=Road.VERSION})
	var p=hub.users[1]
	hub.enter(2,"local",{op="join",ver=Road.VERSION,code=p.code})
	for id in [1,2]:
		hub.command(id,{op="ready",seq=1,session=hub.users[id].session})
	check(hub.command(1,{op="start",session=p.session,seq=2}),"start")
	var link=Link.new()
	link.code=p.code
	var packet=JSON.parse_string(JSON.stringify(hub.snapshot(1)))
	check(link.valid_snapshot(packet),"valid drive")
	for k in ["dist","time","top","throttle","slip"]:
		var bad=packet.duplicate(true)
		bad.state[k]=1e30
		check(not link.valid_snapshot(bad),"unbounded "+k)
	for k in ["seed","b","d"]:
		var bad=packet.duplicate(true)
		bad.state.erase(k)
		check(not link.valid_snapshot(bad),"missing "+k)
	hub.command(1,{op="pause",session=p.session,seq=3,value=true})
	hub.advance(599)
	check(hub.rooms.size()==1,"pause grace")
	hub.command(1,{op="ping",session=p.session,seq=4})
	hub.advance(2)
	check(hub.rooms.is_empty() and hub.users.is_empty(),"idle paused expiry")
	var quota=Rooms.new()
	for i in 24:
		check(quota.enter(i+1,"test",{op="join",code="999999",ver=Road.VERSION})=="code","join quota")
	check(quota.enter(28,"test",{op="create",ver=Road.VERSION})=="limit","rate limited")
	quota.advance(61)
	check(quota.limits.is_empty(),"release quota")
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	var ui=app.ui
	app.page="settings"
	var old=app.pref.volume
	ui.sliders.volume=Rect2(0,0,100,50)
	ui.before_drag.volume=old
	ui.adjust("volume",Vector2(0 if old else 100,20))
	app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(app.pref.volume==old and ui.before_drag.is_empty(),"cancel drag on focus loss")
	app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	app.ride(503)
	ui.fingers[2]="gas"
	ui.wheel=1
	ui.resized.emit()
	check(ui.fingers.is_empty() and ui.wheel==0,"resize cancels stale touches")
	app._notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
	check(app.world.reach==4 and app.world.detail==0 and Engine.max_fps==30,"memory pressure")
	app.home()
	check(app.world==null and app.audio==null and app.lights==null,"discard retired nodes")
	app.queue_free()
	await create_timer(0.25).timeout
	print("final checks=",checks," failures=",failures)
	quit(int(failures>0))
