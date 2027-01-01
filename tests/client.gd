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
	var lang=app.pref.lang
	app.ui.hits=[[Rect2(48,306,338,55),"settings"]]
	app.ui.last_page="home"
	touch(0,Vector2(204,338),true)
	touch(0,Vector2(204,338),false)
	check(app.page=="settings" and app.pref.lang==lang,"open settings without toggling language")
	app.ui.action("set0")
	check(app.pref.lang!=lang and app.page=="settings","language setting")
	app.ui.action("set0")
	app.back()
	check(app.page=="home" and app.pref.lang==lang,"settings back")
	app.ui.last_page=""
	app.pref.mode=0
	app.pref.gain=2
	app.driver=true
	app.ride(101)
	Input.action_press("ui_up")
	Input.action_press("ui_right")
	check(app.ui.steering(0.15)>0.4 and app.ui.gas()==1,"keyboard right/throttle")
	Input.action_release("ui_up")
	Input.action_release("ui_right")
	Input.action_press("ui_down")
	check(app.ui.gas()==-1,"keyboard brake")
	Input.action_release("ui_down")
	app.ui.reset()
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
	app.back()
	app.pref.mode=2
	app.ui.left=Rect2(20,400,90,90)
	app.ui.right=Rect2(120,400,90,90)
	touch(2,Vector2(150,441),true)
	touch(3,app.ui.brake.get_center(),true)
	check(app.ui.steering(0.2)>0.5 and app.ui.gas()==-1,"buttons plus brake")
	var cancel=InputEventScreenTouch.new()
	cancel.index=2
	cancel.canceled=true
	app.ui._input(cancel)
	check(app.ui.wheel==0 and app.ui.gas()==-1,"cancel steering")
	touch(3,Vector2(-100,-100),false)
	check(app.ui.gas()==0,"release outside")
	app.pref.mode=1
	check(not app.ui.tilt(),"no desktop sensor")
	app.ui.action("map")
	check(not app.ui.big,"driver GPS denied")
	app.pref.mode=0
	app.ui.action("set13")
	var loaded=ConfigFile.new()
	check(loaded.load("user://road.cfg")==OK and loaded.get_value("options","reduced")==app.pref.reduced,"persist")
	app.ui.action("set13")
	app.pref.haptic=false
	for j in 3:
		app.radio.tune(j,2)
		check(app.radio.playing and app.radio.stream.loop and app.radio.stream.get_length()>14,"local track")
	app.radio.tune(0,0)
	check(app.radio.stream_paused,"radio off")
	app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(AudioServer.is_bus_mute(0),"audio focus")
	app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not AudioServer.is_bus_mute(0),"restore focus")
	app.home()
	app.ui.action("play")
	app.ui.action("practice")
	app.ui.action("swap")
	app.ui.action("start")
	app.ui.action("map")
	app.ui.pan=Vector2(9,22)
	app.ui.action("in")
	check(not app.driver and app.ui.zoom>1 and app.ui.big,"navigator zoom")
	app.ui.action("center")
	check(app.ui.pan==Vector2.ZERO,"map recenter")
	app.back()
	check(not app.ui.big and not app.paused,"back closes GPS")
	app.ui.action("warn3")
	check(app.warning=="stop","manual practice call")
	app.sim.impact(20)
	app.end()
	app.ui.action("practice_swap")
	check(app.page=="practice" and app.driver and app.sim==null and app.car.home,"return to practice garage")
	check(app.ui.hits.is_empty() and app.ui.fingers.is_empty(),"discard old targets")
	app.ride(101)
	for i in range(8,48,8):
		if app.sim.road.structure(i)==2:
			app.a.s=i*48+8
			app._process(0.016)
			check(app.ui.rain==0 and app.lights.visible,"sheltered in tunnel")
			break
	app.home()
	var offline=preload("res://link.gd").new()
	offline.endpoint="ws://127.0.0.1:1/"
	offline.start("create","")
	var failure={}
	for frame in 75:
		failure=offline.poll(0.1)
		if failure.has("error"):
			break
		await process_frame
	check(failure.get("error")=="network","offline failure")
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
		other.ui.action("warn1")
		if not await wait_for(func():return app.warning=="right","manual warning"): return
		other.back()
		if not await wait_for(func():return app.partner_pause,"remote pause"): return
		other.back()
		if not await wait_for(func():return not app.partner_pause,"remote resume"): return
		app.ui.fingers[1]="gas"
		if not await wait_for(func():return other.a.dist>1,"remote motion"): return
		compare_gps(app,other)
		other.link.ws.close(4002,"test disconnect")
		if not await wait_for(func():return app.waiting,"freeze"): return
		if not await wait_for(func():return not app.waiting and not other.waiting and other.link.lost==0,"reconnect"): return
		check(not other.driver and other.a.dist>0 and app.car.muddy and not other.car.muddy,"resume state and glass")
		compare_gps(app,other)
		# Simulate an unresponsive old connection while keeping the original
		# socket open until the first resume request reaches the server.
		var stale=other.link.ws
		other.link.lost=0.1
		other.link.auth={op="resume",ver=preload("res://road.gd").VERSION,code=other.link.code,token=other.link.token}
		other.link.connect_now()
		if not await wait_for(func():return not other.link or other.link.retry_pending,"occupied slot"): return
		if not other.link:
			check(false,"occupied slot returned "+other.error)
			quit(1)
			return
		stale.close(4002,"delayed disconnect")
		stale.poll()
		if not await wait_for(func():return not other.link or (other.link.lost==0 and not other.waiting),"retry occupied seat"): return
		check(other.page=="run" and not other.driver,"late seat recovery")
		if not other.link:
			quit(1)
			return
		other.set_process(false)
		other.link.ws.close(4002,"test disconnect before auth")
		if not await lose_restore_reply(other.link): return
		if not await lose_restore_reply(other.link): return
		other.set_process(true)
		if not await wait_for(func():return not other.link or (not app.waiting and not other.waiting and other.link.lost==0),"resume after two lost auth replies"): return
		check(other.page=="run" and not other.driver and other.a.seed==app.a.seed and other.snap.slot==1,"same navigator after lost auth")
		app.home()
		if not await wait_for(func():return other.page=="error","leave"): return
	app.queue_free()
	if other:
		other.queue_free()
	for i in 10:
		await process_frame
	print("client failures=",failed," online=","--online" in OS.get_cmdline_user_args())
	quit(int(failed>0))

func lose_restore_reply(peer):
	# Stop just after Link sends resume, before it can consume the reply.
	if not await wait_for(func():
		peer.poll(1.0/60)
		return peer.sent and peer.auth.op=="resume" and peer.session.is_empty() and peer.ws.get_ready_state()==WebSocketPeer.STATE_OPEN,
		"resume request sent"): return false
	if not await wait_for(func():
		peer.ws.poll()
		return peer.ws.get_available_packet_count()>0,
		"server sent replacement auth"): return false
	var discarded=JSON.parse_string(peer.ws.get_packet().get_string_from_utf8())
	var is_auth=discarded is Dictionary and peer.valid_key(discarded.get("session")) and peer.valid_key(discarded.get("token")) and discarded.token!=peer.token
	check(is_auth,"test drops replacement auth before Link receives it")
	if not is_auth:
		quit(1)
		return false
	peer.ws.close(4002,"test lost auth reply")
	return await wait_for(func():
		peer.ws.poll()
		return peer.ws.get_ready_state()==WebSocketPeer.STATE_CLOSED and app.waiting,
		"disconnect observed after auth loss")

func compare_gps(driver,nav):
	var g=nav.ui.gps
	g.configure(Rect2(30,30,540,300),nav.a,nav.d,1,Vector2.ZERO)
	g.paths(nav.sim.road)
	var t=floori(nav.a.s/2)*2
	for i in range(t,t+120,2):
		var row=g.samples[i]
		for branch in [false,true]:
			var from_driver=driver.sim.road.center(i,branch)
			var from_map=row.x+(row.y if branch else 0)
			check(g.project(from_driver,i).distance_to(g.project(from_map,i))<0.001,"peer route")
	check(not driver.ui.big and nav.a.seed==driver.a.seed and g.project(nav.a.x,nav.a.s)==g.anchor,"peer pose")
