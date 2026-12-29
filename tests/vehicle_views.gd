extends SceneTree

var app
var folder
var failures=0

func _initialize():
	run.call_deferred()

func shot(key):
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	if im.save_jpg(folder+key+".jpg",0.94)!=OK:
		failures+=1
	print(key," ",im.get_size()," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

func run():
	var label="before" if "--before" in OS.get_cmdline_user_args() else ("phone" if root.size.x==1152 else "after")
	folder=ProjectSettings.globalize_path("res://../docs/screens/refinement/stage01/"+label+"/")
	DirAccess.make_dir_recursive_absolute(folder)
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.pref.merge({mode=0,lang=0,quality=1,reduced=true,scale=2,size=1,opacity=2},true)
	root.scaling_3d_scale=1
	app.sun.shadow_enabled=false
	app.set_physics_process(false)
	await shot("garage")
	app.set_process(false)
	app.ui.hide()
	for pair in [["front",Vector3(0,1.19,-4.4)],["side",Vector3(4.12,1.18,0)],["quarter",Vector3(3.1,1.8,-3.55)]]:
		app.camera.position=pair[1]
		app.camera.look_at(Vector3(0,0.78,0))
		await shot(pair[0])
	for driver in [false,true]:
		app.driver=driver
		app.d=1
		app.b=0
		app.ride(303)
		app.world.stream(0,true)
		app.ui.show()
		app.paused=false
		app._process(1.0/60)
		var key="driver" if driver else "navigator"
		await shot(key)
		app.camera.translate_object_local(Vector3(0.105,0.015,-0.14))
		app.camera.rotate_object_local(Vector3.UP,-0.2)
		app.camera.fov=60
		app.ui.queue_redraw()
		await shot(key+"-angle")
	if label=="after":
		app.pref.reduced=false
		for level in 3:
			app.d=level
			app.pref.quality=level
			app.sun.shadow_enabled=level==2
			root.scaling_3d_scale=[0.6,0.8,1.0][level]
			app.ride(303)
			var a=app.a
			var road=app.sim.road
			for i in 48:
				var target=i*768+32
				if road.weather(target)>0.65:
					a.s=target
					break
			a.x=road.x(a.s)
			a.yaw=atan(road.slope(a.s))
			a.time=175.32 if level==2 else 0.32
			a.v=19
			a.rpm=4140
			a.gear=3
			a.wheel=0.71
			a.roll=0.058
			a.pitch=-0.035
			a.impact=1
			app.world.stream(a.s,true)
			app._process(1.0/30)
			await shot("weather"+str(level))
	app.queue_free()
	await process_frame
	quit(int(failures>0))
