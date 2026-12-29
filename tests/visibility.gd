extends SceneTree
# Differential render test. Only the test process can substitute the clean
# passenger material. Compare the same pixels with identical pose and world.
var app
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func capture():
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.ui.hide()
	app.pref.reduced=false
	app.driver=false
	app.ride(303)
	var clean=app.car.glass.material_override
	for i in 3:
		app.driver=true
		app.d=i
		app.pref.quality=i
		app.sun.shadow_enabled=i==2
		root.scaling_3d_scale=[0.6,0.8,1.0][i]
		app.ride(303)
		app.world.stream(0,true)
		app.a.merge({v=17.0,rpm=3800.0,wheel=0.46,roll=0.071,travel=0.017,pitch=-0.034,impact=1},true)
		app._process(0.033)
		var pane=app.car.glass
		var mud=pane.material_override
		for zoom in [58,72]:
			app.camera.fov=zoom
			app.camera.near=0.052
			if zoom==72:
				app.camera.translate_object_local(Vector3(0.07,0.015,-0.08))
				app.camera.rotate_object_local(Vector3.UP,-0.14)
			var dirty=await capture()
			app.world.hide()
			var hidden=await capture()
			app.world.show()
			pane.material_override=clean
			var clear=await capture()
			pane.material_override=mud
			var protected=0
			var covered=0
			var leaks=0
			var errors=0
			var size=dirty.get_size()
			for y in range(0,size.y,3):
				for x in range(0,size.x,3):
					var ray=Vector2(x,y)*app.size/Vector2(size)
					var start=app.car.to_local(app.camera.project_ray_origin(ray))
					var dir=app.car.global_basis.inverse()*app.camera.project_ray_normal(ray)
					var p=start+dir*((-0.46-start.z)/dir.z)
					var before=dirty.get_pixel(x,y)
					var changed=before!=clear.get_pixel(x,y)
					# No influence below the dash, on the side or on the mirror.
					var mirror=absf(p.x)<0.105 and absf(p.y-1.39)<0.026
					if y>size.y*0.66 or absf(p.x)>0.99 or mirror:
						protected+=1
						errors+=int(changed)
					if absf(p.x)<0.51 and p.y>1.205 and p.y<1.31:
						covered+=int(changed)
						leaks+=int(before!=hidden.get_pixel(x,y))
			print("level=",i," fov=",zoom," protected=",protected," errors=",errors," covered=",covered," leaks=",leaks)
			check(protected>5000 and errors==0,"cabin, mirror and side occlusion")
			check(covered>1000 and leaks==0,"opaque sightline")
	app.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	print("visibility checks=",checks," failures=",failures)
	quit(int(failures>0))
