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

func check_navigator(hand,detail):
	var mesh=hand.mesh
	var mat=hand.material_override
	var arrays=mesh.surface_get_arrays(0)
	check(mesh.get_meta("source_uid","")=="eae97cc2a742413cb5338ab942b12c1e","Elena FF Sh1")
	check(arrays[Mesh.ARRAY_INDEX].size()==3*(28994 if detail else 10436),"Sh1 LOD")
	check(mat.shader==preload("res://navigator/skin.gdshader"),"navigator shader")
	check(mat.get_shader_parameter("skin")==load("res://navigator/hand_Co.jpeg"),"authored skin")
	check(mat.get_shader_parameter("detail")==detail,"skin tier")
	if detail:
		check(mat.get_shader_parameter("relief")==load("res://navigator/hand_No.png"),"normal map")
		check(mat.get_shader_parameter("roughness_map")==load("res://navigator/hand_Ro.jpeg"),"roughness")
	var points=arrays[Mesh.ARRAY_VERTEX]
	check(arrays[Mesh.ARRAY_TANGENT].size()==points.size()*4,"UV tangent frame")
	# Five separate islands in hand_Co, independent of LOD topology.
	for nail in [Vector2(388,316),Vector2(386,380),Vector2(446,319),Vector2(447,380),Vector2(385,429)]:
		var count=0
		for uv in arrays[Mesh.ARRAY_TEX_UV]:
			if (uv*512).distance_to(nail)<14: count+=1
		check(count>12,"source nail island")
	var front=0
	var rear=0
	for p in points:
		# GPS shell uses a 32 mm horizontal corner radius and 71 mm depth.
		var gap=Vector2(maxf(p.x+0.032,0),maxf(absf(p.z)-0.0035,0)).length()-0.032
		check(gap>=0 and (p.z<0 or p.x> -0.020),"case and screen clearance")
		if gap<0.0016:
			if p.z>0.010: front+=1
			if p.z< -0.030: rear+=1
	check(front>2 and rear>20,"contact on both sides of GPS")

func check_grip_tier(car,driver,tier):
	var glove_lod=mini(tier,1) if driver else 0
	var palm_lod=0 if driver else mini(tier,1)
	for i in 2:
		var glove=car.arms[i][1]
		var palm=car.gps.get_node("Palm%d"%i)
		check(glove.mesh.resource_path=="res://glove%d.res"%glove_lod,"driver grip mesh tier")
		check(glove.material_override.get_shader_parameter("detail")==bool(glove_lod),"driver grip material tier")
		check(palm.mesh.resource_path=="res://palm%d.res"%palm_lod,"navigator grip mesh tier")
		var skin=palm.material_override
		check(skin.get_shader_parameter("detail")==bool(palm_lod),"navigator grip material tier")
		check((skin.get_shader_parameter("relief")!=null)==bool(palm_lod),"navigator relief tier")
		check((skin.get_shader_parameter("roughness_map")!=null)==bool(palm_lod),"navigator roughness tier")

func check_grip_switch(app,source,driver):
	var car=app.car
	var sibling=preload("res://car.gd").new()
	sibling.build(false,driver,2,2)
	source.surfaces(2)
	var grips=[]
	for model in [car,source]:
		for i in 2:
			for hand in [model.arms[i][1],model.gps.get_node("Palm%d"%i)]:
				grips.append([hand,hand.get_parent(),hand.transform])
	for tier in [0,0,1,2]:
		app.render_tier(tier)
		source.set_detail(tier)
		check_grip_tier(car,driver,tier)
		check_grip_tier(source,driver,tier)
		check_grip_tier(sibling,driver,2)
		for entry in grips:
			check(entry[0].get_parent()==entry[1] and entry[0].transform==entry[2],"quality switch preserves grip pose")
	sibling.free()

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
				check(hand.material_override.get_shader_parameter("glove") and bare.material_override.shader!=hand.material_override.shader,"role materials")
				check(signf(hand.basis.determinant())==2*j-1 and signf(bare.basis.determinant())==2*j-1,"mirrored hands")
				check(hand.material_override!=source.arms[j][1].material_override and hand.material_override!=car.arms[1-j][1].material_override,"independent wrist materials")
				check_navigator(bare,not driver and q>0)
				var grip=bare.transform
				for reduced in [true,false]:
					app.a.roll=0.05
					app.a.travel=0.04
					car.animate(app.a,0,reduced)
					check(bare.transform==grip and bare.get_parent()==car.gps,"GPS grip follows motion")
				app.a.roll=0.0
				app.a.travel=0.0
				for point in hand.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					var radial=Vector2(point.x+0.193,point.y).length()-0.193
					check(Vector2(radial,point.z).length()>=0.01899,"wheel clearance")
			if q==2:
				check_grip_switch(app,source,driver)
			check_grip_tier(car,driver,q)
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
	check_grip_tier(app.car,false,0)
	app.queue_free()
	await create_timer(0.3).timeout
	print("rendering checks=",checks," failures=",failures)
	quit(int(failures>0))
