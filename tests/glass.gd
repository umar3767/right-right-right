extends SceneTree
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	check(not "mud" in app.ui,"no HUD mask")
	for driver in [true,false,true]:
		for level in 3:
			app.d=level
			app.driver=driver
			app.pref.quality=level
			app.pref.reduced=false
			app.pref.shake=2
			app.ride(303)
			app._process(0.016)
			var glass=app.car.glass
			var arrays=glass.mesh.surface_get_arrays(0)
			var mat=glass.material_override
			check(app.car.muddy==driver and glass.get_parent()==app.car,"seat")
			check(mat.billboard_mode==BaseMaterial3D.BILLBOARD_DISABLED and not mat.no_depth_test,"depth")
			if driver:
				check(mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,"binary opacity")
				var image=mat.albedo_texture.get_image()
				var gaps=0
				var holes=0
				for y in range(0,image.get_height(),3):
					for x in range(0,image.get_width(),3):
						if image.get_pixel(x,y).a<1:
							gaps+=1
							if y>=98:
								holes+=1
				check(gaps>0 and holes==0,"opaque road and edge flecks")
			else:
				check(mat.albedo_texture==null and mat.albedo_color.a<0.06,"clean")
			var car=app.car
			var p=glass.global_transform*arrays[Mesh.ARRAY_VERTEX][10]
			var projection=app.camera.unproject_position(p)
			app.camera.translate_object_local(Vector3(0.14,0.01,-0.12))
			check((glass.global_transform*arrays[Mesh.ARRAY_VERTEX][10]).is_equal_approx(p) and projection.distance_to(app.camera.unproject_position(p))>5,"parallax")
			for sign_x in [-1,1]:
				app.a.wheel=sign_x
				app.a.yaw=sign_x*0.77
				app.a.pitch=-0.04
				app.a.roll=0.07*sign_x
				app.a.travel=0.022
				app.a.impact+=1
				app.a.v=26
				app._process(0.1)
				app.camera.fov=52 if sign_x<0 else 78
				car.animate(app.a,1.0)
				check(car.glass.material_override==mat and car.drops.visible_instance_count>0,"weather invariant")
				for j in arrays[Mesh.ARRAY_VERTEX].size():
					var point=arrays[Mesh.ARRAY_VERTEX][j]
					var uv=arrays[Mesh.ARRAY_TEX_UV][j]
					check(absf(point.x)<=0.868 and point.y>=0.917 and point.y<=1.528 and point.z< -0.415,"frame")
					check(absf(point.y-lerpf(1.527,0.918,uv.y))<0.001 and absf(point.x-(uv.x*2-1)*lerpf(0.743,0.867,uv.y))<0.001,"glass UV")
					check(-app.camera.to_local(glass.to_global(point)).z>app.camera.near,"near plane")
				check(app.head.length()>0 and app.head.length()<0.06,"damped movement")
				app.pref.reduced=true
				app._process(0.05)
				check(app.head==Vector3.ZERO,"reduced")
				app.pref.reduced=false
			await process_frame
	app.queue_free()
	await process_frame
	# Flush the nine effect players and the radio on the mixer thread.
	await create_timer(0.35).timeout
	print("glass checks=",checks," failures=",failures)
	quit(int(failures>0))
