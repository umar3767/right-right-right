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
	var label="before" if "--before" in OS.get_cmdline_user_args() else "after"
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
	for pair in [["front",Vector3(0,1.19,-3.55)],["side",Vector3(4.12,1.18,0)],["quarter",Vector3(3.1,1.8,-3.55)]]:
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
		await shot(key+"-angle")
	app.queue_free()
	await process_frame
	quit(int(failures>0))
