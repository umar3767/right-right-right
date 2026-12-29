extends SceneTree
var app
func _initialize():
	run.call_deferred()

func tap(op):
	for hit in app.ui.hits:
		if hit[1]==op:
			for down in [true,false]:
				var event=InputEventScreenTouch.new()
				event.position=hit[0].get_center()
				event.pressed=down
				app.ui._input(event)
			return
	printerr("FAIL no target ",op," in ",app.page)
	quit(1)

func shot(key):
	for i in 8:
		if app.page=="run":
			app.paused=key in ["pause","reconnect"]
		await process_frame
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	var dir=ProjectSettings.globalize_path("res://../build/"+str(root.size.x)+"/")
	DirAccess.make_dir_recursive_absolute(dir)
	if im.save_png(dir+key+".png")!=OK:
		printerr("FAIL screenshot ",key)
		quit(1)
	if "--docs" in OS.get_cmdline_user_args():
		var docs=ProjectSettings.globalize_path("res://../docs/rc2/")
		DirAccess.make_dir_recursive_absolute(docs)
		if im.save_jpg(docs+key+".jpg",0.87)!=OK:
			printerr("FAIL docs ",key)
			quit(1)
	print(key," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," memory=",OS.get_static_memory_usage())

func run():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.pref.mode=0
	app.pref.quality=1
	app.pref.lang=0
	app.pref.reduced=true
	app.pref.scale=1
	root.scaling_3d_scale=0.8
	app.pref.size=1
	app.pref.opacity=2
	app.pref.fps=30
	app.set_physics_process(false)
	await shot("garage")
	tap("settings")
	if app.page!="settings" or app.pref.lang!=0:
		printerr("FAIL settings entry")
		quit(1)
		return
	await shot("settings")
	tap("set0")
	await shot("english")
	tap("set0")
	tap("home")
	for page in ["records","home","play","practice","play","code"]:
		if app.page!=page:
			await RenderingServer.frame_post_draw
			if page=="play" and app.page=="practice":
				app.back()
			else:
				tap(page)
		if app.page!=page:
			printerr("FAIL page ",page)
			quit(1)
			return
		if page!="home":
			await shot(page)
	for page in ["error","connect"]:
		app.page=page
		await shot(page)
	app.page="lobby"
	app.snap={ready=[false,true],code="123456",slot=0}
	await shot("lobby")
	for i in 6:
		app.b=i
		app.driver=false
		app.ride(502+i)
		app.paused=false
		app.a.time=180 if i==3 else 0
		await shot("place"+str(i))
	app.b=0
	app.ride(502)
	var r=app.sim.road
	for kind in ["transition","bridge","tunnel","rain","junction"]:
		var target=0.0
		match kind:
			"transition": target=288.0
			"junction": target=128.0
			"bridge","tunnel":
				for i in range(8,33,8):
					if r.structure(i)==(1 if kind=="bridge" else 2):
						target=i*48-16
						break
			"rain":
				for j in 40:
					if r.weather(j*768+128)>0.65:
						target=j*768+128
						break
				app.a.time=176.34
		app.a.s=target
		app.a.x=r.x(target)
		app.a.yaw=atan(r.slope(target))
		app.world.stream(target,true)
		await shot(kind)
		if kind=="rain" and app.ui.rain<0.65:
			printerr("FAIL missing rain")
			quit(1)
			return
	app.ui.big=true
	await shot("map")
	app.driver=true
	app.b=0
	app.ride(303)
	for i in 3:
		app.d=i
		app.ride(303)
		await shot("driver"+str(i))
	app.pref.mode=2
	app.a.damage=0.7
	app.a.gear=3
	app.a.v=14
	app.a.rpm=4520
	app.a.wheel=0.43
	app.warning="left"
	app.until=app.elapsed+5
	await shot("buttons")
	app.paused=true
	await shot("pause")
	app.waiting=true
	await shot("reconnect")
	app.waiting=false
	app.a.dist=2634
	app.a.time=208.3
	app.a.top=92.2
	app.a.reason="crash"
	app.end()
	await shot("results")
	app.queue_free()
	for j in 10:
		await process_frame
	quit()
