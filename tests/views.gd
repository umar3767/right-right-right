extends SceneTree
var app
func _initialize():
	run.call_deferred()

func shot(key):
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	var dir=ProjectSettings.globalize_path("res://../build/")
	DirAccess.make_dir_recursive_absolute(dir)
	im.save_png(dir+key+".png")
	print(key," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," memory=",OS.get_static_memory_usage())

func run():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	await shot("garage")
	app.page="settings"
	await shot("settings")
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
	app.ui.big=true
	await shot("map")
	app.driver=true
	app.b=0
	app.ride(303)
	for i in 3:
		app.d=i
		await shot("driver"+str(i))
	app.end()
	await shot("results")
	quit()
