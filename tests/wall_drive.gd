extends SceneTree
const DT=1.0/60
func _initialize():
	run.call_deferred()

func save(key):
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	return image.save_jpg(ProjectSettings.globalize_path("res://../docs/screens/refinement/stage02/after/"+key+".jpg"),0.94)==OK

func run():
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.driver=true
	app.pref.merge({mode=0,lang=0,quality=1,reduced=true},true)
	app.d=0
	app.b=1
	app.ride(503)
	app.focused=true
	app.paused=false
	for i in 6:
		app._process(DT)
		await process_frame
	var tap=InputEventScreenTouch.new()
	tap.position=app.ui.accel.get_center()
	tap.pressed=true
	app.ui._input(tap)
	var held=app.ui.gas()==1
	var captured=false
	for i in 2700:
		if not app.focused or app.paused:
			app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			app.paused=false
			app.ui.fingers.clear()
			app.ui._input(tap)
		held=held and app.ui.gas()==1
		app._physics_process(DT)
		app._process(DT)
		if app.a.over: break
		if app.a.damage>0.52 and not captured:
			captured=await save("scrape")
		if i%4==0: await process_frame
	for i in 5:
		await process_frame
	var a=app.a
	var ok=held and captured and app.page=="end" and a.reason=="damage" and a.damage==1
	print("driver touch=",held," mode=",app.page," metres=",a.dist," tick=",a.tick," wear=",a.damage," end=",a.reason)
	if not await save("wreck"): ok=false
	app.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	quit(int(not ok))
