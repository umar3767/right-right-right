extends SceneTree

class TestMain extends "res://main.gd":
	# Two windows share the desktop. Actual focus behavior is checked separately
	# by client.gd, while this harness supplies keys within each process.
	func _notification(what):
		if what not in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN]:
			super._notification(what)

class TraceLink extends "res://link.gd":
	signal motion_sent
	signal motion_received
	var started := false
	var received := false

	func send(op,data={}):
		var previous=seq
		super.send(op,data)
		if not started and seq>previous and op=="drive" and data.get("p",0)>0:
			started=true
			motion_sent.emit()

	func poll(dt):
		var result=super.poll(dt)
		if not received and result.get("mode")=="run" and result.state.throttle>0 and result.state.v>0:
			received=true
			motion_received.emit()
		return result

var app
var host := OS.get_environment("RRR_NET_ROLE")=="host"
var rendered := DisplayServer.get_name()!="headless"
var run_number := 1
var world_start := 0.0
var received := false
var displayed := false

func _initialize():
	run.call_deferred()

func trace(event):
	var now=Time.get_ticks_usec()
	print("NET trace ",run_number," ",event," ",roundi(Time.get_unix_time_from_system()*1000000)," ",now)

func frame_drawn():
	if received and not displayed and app.page=="run" and absf(app.world.position.z-world_start)>0.0001:
		displayed=true
		trace("frame")

func motion_received():
	received=true
	trace("receive")

func wait_for(test,label,seconds=10.0):
	var deadline=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<deadline:
		if test.call():
			return true
		if app.page=="error" and label!="leave":
			break
		await process_frame
	printerr("FAIL ",label," page=",app.page," error=",app.error)
	quit(1)
	return false

func run():
	app=TestMain.new()
	root.add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.pref.automatic=false
	app.pref.quality=0
	app.pref.scale=0
	app.pref.fps=60
	app.pref.mode=0
	app.pref.music=0
	app.graphics()
	if rendered:
		RenderingServer.frame_post_draw.connect(frame_drawn)
		await app.warmup()
		app.home()
	print("NET client ready")
	if not await connect_room():
		return
	if not await race(host):
		return
	if not await recover():
		return
	if not await wait_for(func():return app.page=="end" and app.snap.eligible,"results"):
		return
	print("NET finish ",app.a.seed," ",app.a.tick," ",app.a.reason)
	if host:
		app.ui.action("swap")
	if not await wait_for(func():return app.snap.driver==1,"role swap"):
		return
	run_number=2
	app.link.started=false
	app.link.received=false
	received=false
	displayed=false
	if not await race(not host):
		return
	await create_timer(0.7).timeout
	if host:
		app.home()
	elif not await wait_for(func():return app.page=="error" and app.error=="closed","leave"):
		return
	else:
		app.home()
	app.radio.stop()
	await create_timer(0.4).timeout
	app.queue_free()
	await process_frame
	await process_frame
	print("NET pass ",OS.get_environment("RRR_NET_ROLE")," rendered=",rendered)
	quit()

func connect_room():
	app.page="connect"
	app.link=TraceLink.new()
	app.link.endpoint=OS.get_environment("RRR_NET_URL")
	app.link.motion_sent.connect(trace.bind("send"))
	app.link.motion_received.connect(motion_received)
	app.link.start("create" if host else "join",OS.get_environment("RRR_NET_ROOM"))
	if not await wait_for(func():return app.page=="lobby","lobby"):
		return false
	if host:
		print("NET room ",app.snap.code)
	return await wait_for(func():return app.snap.ready.size()==2,"two seats",90.0)

func race(drives):
	app.ui.action("ready")
	if host:
		if not await wait_for(func():return app.snap.ready.count(true)==2,"ready"):
			return false
		app.ui.action("start")
	if not await wait_for(func():return app.page=="run" and app.driver==drives,"start"):
		return false
	world_start=app.world.position.z
	if drives:
		# The navigator can finish scene setup even with asymmetric downlink.
		await create_timer(0.65).timeout
		trace("input")
		Input.action_press("ui_up")
	if not await wait_for(func():return displayed if rendered else received,"motion"):
		Input.action_release("ui_up")
		return false
	if drives:
		await create_timer(0.22).timeout
		Input.action_release("ui_up")
	return true

func recover():
	var seed=int(app.a.seed)
	print("NET recovery begin ",app.a.tick," waiting=",app.waiting)
	print("NET drop ready")
	if not await wait_for(func():return app.waiting,"disconnect freeze"):
		return false
	var held_tick=int(app.a.tick)
	print("NET freeze ",held_tick)
	await create_timer(0.24).timeout
	if not app.waiting or int(app.a.tick)!=held_tick:
		printerr("FAIL disconnect advanced a frozen run")
		quit(1)
		return false
	if not await wait_for(func():return app.page=="run" and not app.waiting and int(app.a.tick)>held_tick,"recover",15.0):
		return false
	if int(app.a.seed)!=seed or app.driver!=host:
		printerr("FAIL reconnect changed seed or role")
		quit(1)
		return false
	print("NET recovery ",held_tick," ",int(app.a.tick))
	return true
