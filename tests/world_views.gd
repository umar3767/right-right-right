extends SceneTree
var app
var dir
var failures=0
func _initialize():
	run.call_deferred()

func shot(key,s,time=12.0,outside=false):
	var a=app.a
	var road=app.sim.road
	a.s=s
	a.x=road.x(s)
	a.yaw=atan(road.slope(s))
	a.time=time
	app.world.stream(s,true)
	app._process(1.0/60)
	app.ui.visible=not outside
	if outside:
		app.car.hide()
		app.camera.position=Vector3(0,2.35,0)
		app.camera.rotation=Vector3(-0.105,-a.yaw,0)
		app.camera.fov=53
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var frame=root.get_texture().get_image()
	if frame.save_jpg(dir+key+".jpg",0.94)!=OK:
		failures+=1
	print(key," s=",s," wet=",road.weather(s)," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	app.car.show()
	app.camera.fov=66

func run():
	var label="before" if "--before" in OS.get_cmdline_user_args() else "after"
	var phone=root.size.x==1152
	dir=ProjectSettings.globalize_path("res://../docs/screens/refinement/stage02/"+label+("-phone" if phone else "")+"/")
	DirAccess.make_dir_recursive_absolute(dir)
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.pref.merge({mode=0,lang=0,quality=0 if phone else 1,reduced=true,scale=0 if phone else 2},true)
	root.scaling_3d_scale=0.6 if phone else 1.0
	app.sun.shadow_enabled=false
	app.driver=false
	app.d=1
	for b in 6:
		app.b=b
		app.ride(502+b)
		await shot("biome"+str(b),0)
		if not phone:
			await shot("land"+str(b),30,65,true)
	app.b=0
	app.ride(502)
	if not phone:
		await shot("curve",65,54,true)
		await shot("fork",139,35,true)
		await shot("merge",222,50,true)
		await shot("transition",302,74,true)
		for i in range(8,32,8):
			var kind=app.sim.road.structure(i)
			if kind:
				await shot("bridge" if kind==1 else "tunnel",i*48-18,36,true)
				await shot("span" if kind==1 else "exit",i*48+63,49,true)
		await shot("night",39,180)
		await shot("dusk",95,92)
	app.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	print("world views failures=",failures)
	quit(int(failures>0))
