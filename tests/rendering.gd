extends SceneTree
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
		if failures<8: printerr("FAIL ",label)
		failures+=1

func _initialize():
	run.call_deferred()

func run():
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	for tier in [2,0,1,3]:
		app.pref.automatic=tier==3
		app.pref.quality=tier
		app.pref.scale=tier
		app.graphics()
		var q=1 if tier==3 else tier
		for driver in [true,false]:
			app.driver=driver
			app.ride(502)
			var car=app.car
			var world=app.world
			check(root.msaa_3d==q and world.detail==q and car.resolution==q,"AA and tier")
			check(car.finish.get_shader_parameter("tier")==q and world.tarmac.get_shader_parameter("tier")==q,"finish")
			check(car.halos.visible==(q>0) and app.env.adjustment_enabled==(q>0),"light budget")
			check(car.muddy==driver and (car.glass.material_override.albedo_texture!=null)==driver,"role glass")
			app.ui.action("map")
			check(app.ui.big!=driver,"map isolation")
			app.ui.action("mapclose")
			world.stream(0,true)
			var batch=world.make_chunk(0)
			var clone=world.make_chunk(0)
			check(batch.leaves==clone.leaves and batch.posts==clone.posts,"repeatable scatter")
			var chunk=world.chunks[0]
			check(chunk.get_child(0).multimesh.instance_count*16==batch.leaves.size(),"cutout count")
			check(chunk.get_child(1).multimesh.instance_count==8,"road markers")
			world.stream(48*8,true)
			check(world.chunks[8].get_child(0).multimesh.instance_count==0,"no stale trees in tunnel")
			world.stream(0,true)
			check(world.chunks.size()+world.spare.size()<=7+q,"bounded reuse")
			check(car.has_node("Model"),"baked scene")
			var source=preload("res://car.gd").new()
			source.construct(false,driver,q)
			for j in 2:
				var hand=car.arms[j][1]
				var bare=car.gps.get_node("Palm%d"%j)
				check(hand.mesh==source.arms[j][1].mesh and bare.mesh==source.gps.get_node("Palm%d"%j).mesh,"fallback equality")
				check(hand.material_override.get_shader_parameter("glove") and not bare.material_override.get_shader_parameter("glove"),"role materials")
				check(signf(hand.basis.determinant())==2*j-1,"mirrored hands")
				check(hand.material_override!=source.arms[j][1].material_override and hand.material_override!=car.arms[1-j][1].material_override,"independent wrist materials")
				var plates=0
				for color in bare.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
					if color.a<0.5: plates+=1
				check(plates==5*24*5,"five fitted nail plates")
				for point in hand.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					var radial=Vector2(point.x+0.193,point.y).length()-0.193
					check(Vector2(radial,point.z).length()>=0.01899,"wheel clearance")
				for point in bare.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					check(point.x>=0 or absf(point.z)>=0.0355,"tablet clearance")
			source.free()
			if driver:
				app.focused=true
				app.paused=false
				# Establish the initial road slope and heading before measuring motion.
				app._process(1.0/60)
				for reduced in [true,false]:
					app.pref.reduced=reduced
					for sign_x in [-1,1]:
						var key="ui_left" if sign_x<0 else "ui_right"
						Input.action_press(key)
						var start_bend=car.arms[1][1].material_override.get_shader_parameter("bend")
						for tick in 40:
							var prev=car.arms[1][1].global_position
							app._physics_process(1.0/60)
							if tick==17: app.sim.impact(4.0)
							app._process(1.0/60)
							check(car.arms[1][1].global_position.distance_to(prev)<0.03,"grip continuity")
							for arm in car.arms:
								var bend=arm[1].material_override.get_shader_parameter("bend")
								check(bend.length()<0.018,"bounded wrist flexion")
								var wrist=arm[1].to_global(car.WRIST+Vector3(bend.x,bend.y,0))
								check(arm[0].to_global(Vector3.UP).distance_to(wrist)<0.0001,"cuff anchor")
						Input.action_release(key)
						check(start_bend.distance_to(car.arms[1][1].material_override.get_shader_parameter("bend"))>0.002,"steering flexes wrist")
						check(is_equal_approx(app.a.wheel,float(sign_x)) and is_equal_approx(car.wheel.rotation.z,-sign_x*1.26),"full lock")
			await process_frame
	app.reduce_load(true)
	check(root.msaa_3d==0 and not app.car.halos.visible and app.world.detail==0,"fallback")
	app.queue_free()
	await create_timer(0.3).timeout
	print("rendering checks=",checks," failures=",failures)
	quit(int(failures>0))
