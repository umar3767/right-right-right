extends SceneTree
var app
var ui
var failures=0
var checks=0
func _initialize():
	run.call_deferred()

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func touch(index,p,down=true,canceled=false):
	var e=InputEventScreenTouch.new()
	e.index=index
	e.position=p
	e.pressed=down
	e.canceled=canceled
	ui._input(e)

func run():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	ui=app.ui
	app.focused=true
	app.set_physics_process(false)
	check(ui.SETTINGS==["lang","mode","haptic","quality","volume","effects"],"only approved settings")
	var rect=Rect2(50,300,340,56)
	ui.hits=[[rect,"settings"]]
	ui.last_page="home"
	touch(1,rect.get_center())
	check(app.page=="home","wait until release")
	touch(1,Vector2.ZERO,false)
	check(app.page=="home","release outside cancels")
	app.home()
	ui.hits=[[rect,"settings"]]
	touch(2,rect.get_center())
	touch(2,rect.get_center(),false,true)
	check(app.page=="home","cancelled press")
	settings()
	save_failure()
	inputs()
	devices()
	interpolation()
	print("interface checks=",checks," failures=",failures)
	app.queue_free()
	await process_frame
	await create_timer(0.26).timeout
	quit(int(failures>0))

func settings():
	var config=ConfigFile.new()
	var prior=app.DEFAULTS.duplicate()
	prior.erase("automatic")
	prior.erase("mode")
	prior.merge({tilt=true,quality=2,scale=2,zero=0.24,dead=3,gain=4,music=1,station=2,reduced=true,shake=0,volume=1,effects=2,haptic=true,opacity=1,size=0,fps=60},true)
	for k in prior:
		config.set_value("options",k,prior[k])
	config.set_value("records","best",2147)
	config.set_value("extra","untouched","original")
	app.restore(config)
	check(app.pref.mode==1 and not app.pref.automatic,"old tilt and explicit graphics")
	for k in prior:
		if k!="tilt": check(app.pref[k]==prior[k],k)
	app.graphics()
	app.options()
	var roundtrip=ConfigFile.new()
	check(roundtrip.load("user://road.cfg")==OK,"config reload")
	check(roundtrip.get_value("extra","untouched")=="original" and roundtrip.get_value("records","best")==2147,"preserve unknown data")
	app.restore(roundtrip)
	check(app.pref.reduced and app.pref.station==2 and app.pref.music==1 and app.pref.shake==0,"legacy values")
	var invalid=ConfigFile.new()
	invalid.set_value("options","mode",-1)
	invalid.set_value("options","volume","bad")
	invalid.set_value("options","quality",5)
	invalid.set_value("options","zero",NAN)
	invalid.set_value("options","fps",120)
	invalid.set_value("options","tilt","invalid")
	app.restore(invalid)
	check(app.pref==app.DEFAULTS,"defaults and corrupt values")
	app.graphics()
	check(app.pref.automatic and Engine.max_fps==60,"auto target")
	for i in 4:
		app.elapsed+=0.3
		ui.action("quality")
		check(app.pref.automatic==(i==3) and app.pref.quality==[0,1,2,1][i],"graphics choice")
		check(absf(root.scaling_3d_scale-[0.6,0.8,1.0,0.8][i])<0.001 and app.sun.shadow_enabled==(i==2),"graphics effect")
	for i in 3:
		ui.action("mode"+str(i))
		check(app.pref.mode==i,"steering")
	ui.action("mode0")
	ui.action("haptic")
	check(app.pref.haptic,"vibration")
	ui.action("station")
	check(app.pref.station==0,"no garage station")
	app.restore(ConfigFile.new())
	app.graphics()
	app.options()

func save_failure():
	var original=app.preferences_path
	app.preferences_path="user://stage01-save-test.cfg"
	var blocked="%s.%d.tmp"%[app.preferences_path,OS.get_process_id()]
	app.best=2147
	check(app.options()==OK,"write settings and record")
	var before=FileAccess.get_file_as_string(app.preferences_path)
	check(DirAccess.make_dir_absolute(blocked)==OK,"inject unwritable temporary path")
	app.best=2784
	check(app.options()!=OK and app.preferences_error!=OK,"surface storage failure")
	check(app.best==2784 and FileAccess.get_file_as_string(app.preferences_path)==before,"preserve in-memory and on-disk record")
	check(DirAccess.remove_absolute(blocked)==OK,"release injected failure")
	check(app.options()==OK and app.preferences_error==OK,"retry saves and clears warning")
	var recovered=ConfigFile.new()
	check(recovered.load(app.preferences_path)==OK and recovered.get_value("records","best")==2784,"replacement loads complete record")
	var last=FileAccess.get_file_as_string(app.preferences_path)
	app.preferences_load_error=ERR_FILE_CANT_READ
	app.preferences_error=ERR_FILE_CANT_READ
	app.best=9999
	check(app.options()==ERR_FILE_CANT_READ and FileAccess.get_file_as_string(app.preferences_path)==last,"preserve source after a load failure")
	app.preferences_load_error=OK
	app.preferences_error=OK
	DirAccess.remove_absolute(app.preferences_path)
	app.best=0
	app.preferences_path=original

func interpolation():
	app.driver=false
	app.focused=true
	app.ride(502)
	app.set_physics_process(true)
	app.a.s=47.98
	app.a.x=app.sim.road.x(app.a.s)
	app.a.v=8.0
	app._physics_process(1.0/60)
	var authoritative=app.a.duplicate()
	check(authoritative.s>48.0,"advance the fixed step across a chunk edge")
	for fraction in [0.0,0.25,0.5,0.75,1.0]:
		var pose=app.render_pose(fraction)
		check(is_equal_approx(pose.s,lerpf(47.98,authoritative.s,fraction)),"sample continuous pose across origin edge")
	check(app.a==authoritative,"render interpolation leaves simulation state intact")
	app.back()
	check(app.render_pose(0.0).s==authoritative.s,"pause uses latest pose")
	app.back()
	check(app.render_pose(0.0).s==authoritative.s,"resume clears prior pose")
	app.ride(503)
	check(app.render_pose(0.0).s==0.0,"ride reset cannot interpolate from previous route")
	app.set_physics_process(false)
	app.home()

func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	ui._input(e)

func inputs():
	app.home()
	ui.last_page="home"
	ui.hits=[[Rect2(10,10,200,56),"play"],[Rect2(10,76,200,56),"settings"]]
	key(KEY_TAB)
	key(KEY_DOWN)
	key(KEY_ENTER)
	check(app.page=="settings","keyboard")
	ui.action("credits")
	check(app.page=="credits","model attribution")
	check(FileAccess.get_file_as_string("res://notices/godot-license.txt").contains("Godot Engine contributors"),"engine license")
	check(FileAccess.get_file_as_string("res://notices/godot-copyright.txt").contains("License:"),"engine dependencies")
	ui.area()
	ui.show_notices()
	check(is_instance_valid(ui.notices_dialog),"engine notices modal")
	app.back()
	check(ui.notices_dialog==null and app.page=="credits","back closes notices before credits")
	app.back()
	check(app.page=="settings","return from attribution")
	ui.last_page="settings"
	ui.hits=[[Rect2(10,50,200,60),"volume"]]
	ui.sliders.volume=Rect2(10,50,200,60)
	touch(0,Vector2(20,60))
	check(app.pref.volume==0 and AudioServer.get_bus_volume_linear(0)<0.001,"mute")
	var e=InputEventScreenDrag.new()
	e.index=0
	e.position=Vector2(250,60)
	ui._input(e)
	check(app.pref.volume==4,"drag clamp")
	touch(0,e.position,false,true)
	check(app.pref.volume==3,"cancel restores slider")
	key(KEY_ESCAPE)
	check(app.page=="home","back")
	app.page="code"
	ui.last_page="code"
	ui.hits=[[Rect2(0,0,100,62),"1"]]
	ui.focus_op=""
	key(KEY_ENTER)
	check(app.code.is_empty(),"incomplete Enter cannot insert a digit")
	for k in [KEY_0,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6]: key(k)
	check(app.code=="012345" and ui.enabled("OK"),"six digits and leading zero")
	key(KEY_BACKSPACE)
	check(app.code=="01234" and not ui.enabled("OK"),"delete")
	key(KEY_ESCAPE)
	check(app.page=="play","code back")

func devices():
	app.driver=false
	app.ride(502)
	app.paused=false
	ui.last_page="run"
	ui.hits=[[Rect2(200,200,300,160),"map"]]
	touch(0,Vector2(220,210))
	touch(0,Vector2(220,210),false)
	check(ui.big,"expand")
	touch(0,Vector2(220,210))
	var e=InputEventScreenDrag.new()
	e.index=0
	e.position=Vector2(240,230)
	e.relative=Vector2(20,20)
	ui._input(e)
	check(ui.pan==e.relative,"drag pan")
	touch(1,Vector2(310,230))
	e.index=1
	e.position=Vector2(380,230)
	ui._input(e)
	check(ui.zoom==2.0,"two finger zoom")
	touch(1,e.position,false)
	touch(0,Vector2.ZERO,false)
	ui.action("center")
	check(ui.pan==Vector2.ZERO and ui.drag_points.is_empty(),"recenter")
	app.back()
	check(not ui.big and not app.paused,"close before pause")
	app.back()
	ui.action("station")
	check(app.pref.station==1 and app.pref.music==2,"radio in pause")
	app.back()
	for i in 3:
		app.a.s=[191.5,-49.21,384.0][i]
		app.a.x=app.sim.road.center(app.a.s,true)+1.9
		app.a.yaw=0.58
		app.a.slip=-0.12
		app.a.v=-3.0
		app._process(0.016)
		var face=-app.car.basis.z
		var g=ui.gps
		g.configure(Rect2(0,0,320,240),app.a,1,1,Vector2.ZERO)
		var ahead=g.project(app.a.x+face.x,app.a.s-face.z)-g.anchor
		check(absf(ahead.x)<0.0001 and ahead.y<0,"arrow vs 3D vehicle")
		check(absf(app.world.position.x+app.a.x)<0.00001 and absf(app.world.origin+app.world.position.z-app.a.s)<0.00001,"floating origin")
	app.slow=4.1
	app._process(0.03)
	check(app.fallback and Engine.max_fps==30 and not app.sun.shadow_enabled and absf(root.scaling_3d_scale-0.6)<0.001,"auto fallback")
	app.home()
	app.driver=true
