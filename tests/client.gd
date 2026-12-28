extends SceneTree
var failed=0
var app
var other

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failed+=1

func _initialize():
	run.call_deferred()

func touch(index,point,pressed):
	var event=InputEventScreenTouch.new()
	event.index=index
	event.position=point
	event.pressed=pressed
	app.ui._input(event)

func wait_for(test,label):
	for i in 420:
		if test.call():
			return true
		await process_frame
	check(false,label)
	quit(1)
	return false

func run():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.driver=true
	app.ride(101)
	app.ui.center=Vector2(128,412)
	app.ui.accel=Rect2(940,340,120,160)
	app.ui.brake=Rect2(780,340,120,160)
	touch(0,app.ui.center,true)
	touch(1,app.ui.accel.get_center(),true)
	var drag=InputEventScreenDrag.new()
	drag.index=0
	drag.relative=Vector2(65,0)
	app.ui._input(drag)
	check(app.ui.gas()==1 and app.ui.wheel>0.5,"multi-touch")
	touch(1,Vector2.ZERO,false)
	check(app.ui.gas()==0 and app.ui.wheel>0.5,"independent release")
	app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(app.ui.wheel==0 and app.ui.fingers.is_empty() and app.paused,"focus reset")
	app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	app.home()
	if "--online" in OS.get_cmdline_user_args():
		other=load("res://main.tscn").instantiate()
		root.add_child(other)
		app.join("create")
		if not await wait_for(func():return app.page=="lobby","create"): return
		other.code=app.snap.code
		other.join("join")
		if not await wait_for(func():return other.page=="lobby","join"): return
		app.ui.action("ready")
		other.ui.action("ready")
		if not await wait_for(func():return app.snap.ready.count(true)==2,"ready"): return
		app.ui.action("start")
		if not await wait_for(func():return app.page=="run" and other.page=="run","race"): return
		check(app.driver and not other.driver and app.a.seed==other.a.seed,"roles and seed")
		app.ui.fingers[1]="gas"
		if not await wait_for(func():return other.a.dist>1,"remote motion"): return
		other.link.ws.close(4002,"test disconnect")
		if not await wait_for(func():return app.waiting,"freeze"): return
		if not await wait_for(func():return not app.waiting and not other.waiting and other.link.lost==0,"reconnect"): return
		check(not other.driver and other.a.dist>0,"resume state")
		app.home()
		if not await wait_for(func():return other.page=="error","leave"): return
	app.queue_free()
	if other:
		other.queue_free()
	for i in 10:
		await process_frame
	print("client failures=",failed," online=","--online" in OS.get_cmdline_user_args())
	quit(int(failed>0))
