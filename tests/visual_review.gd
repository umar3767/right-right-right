extends SceneTree
# Same script runs on the untouched game directory and on the refinement.
var app
var opts=OS.get_cmdline_user_args()
var folder
var failed=false

func _initialize():
	run.call_deferred()

func seat(tier,driver,biome=0,seed_value=502):
	app.pref.merge({automatic=tier==3,quality=mini(tier,2),scale=mini(tier,2),reduced=true,mode=0,lang=0,fps=60},true)
	app.graphics()
	app.driver=driver
	app.d=1
	app.b=biome
	app.ride(seed_value)
	if "--native" in opts: root.scaling_3d_scale=1
	if "--off" in opts: root.msaa_3d=Viewport.MSAA_DISABLED
	if "--2x" in opts: root.msaa_3d=Viewport.MSAA_2X
	if "--4x" in opts: root.msaa_3d=Viewport.MSAA_4X
	if "--capped" not in opts: Engine.max_fps=0
	app.focused=true
	app.paused=false
	app.world.stream(0,true)

func pose(s,clock,turn=0.0):
	var r=app.sim.road
	app.a.merge({s=float(s),x=r.x(s),yaw=atan(r.slope(s)),time=float(clock),wheel=float(turn)},true)
	app.world.stream(s,true)
	app._process(1.0/30)
	app.ui.queue_redraw()

func shot(key,clip=false):
	await process_frame
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	if im.save_jpg(folder+key+".jpg",0.97)!=OK: failed=true
	if not clip: print(key," s=",app.a.get("s",0)," wet=",app.ui.rain," scale=",root.scaling_3d_scale," MSAA=",root.msaa_3d)

func pictures():
	app.pref.reduced=true
	app.pref.automatic=false
	app.pref.scale=2
	app.pref.quality=2
	app.graphics()
	app._process(0)
	await shot("garage")
	for seat_driver in [true,false]:
		var key="driver" if seat_driver else "navigator"
		for tier in [0,1,3,2]:
			seat(tier,seat_driver)
			pose(0,12)
			await shot(key+str(tier))
		if seat_driver:
			for angle in [-1.0,0.5,1.0]:
				pose(0,12,angle)
				await shot("turn"+str(angle))
		else:
			app.ui.action("map")
			pose(0,12)
			await shot("map")
			app.ui.action("mapclose")
		app.ui.hide()
		pose(0,12)
		app.camera.fov=36
		app.camera.look_at(app.car.to_global(Vector3(-0.39,0.98,-0.26) if seat_driver else Vector3(0.42,1.025,-0.335)),app.car.global_basis.y)
		await shot(key+"-detail")
		if "--hands" in opts:
			var target=app.car.arms[1][1] if seat_driver else app.car.gps.get_node("Palm1")
			var center=target.to_global(Vector3(0.012,0,0.032))
			for i in 3:
				var offset=[Vector3(-0.04,0.102,0.233),Vector3(0.22,0.105,0.054),Vector3(0.14,0.037,-0.204)][i]
				app.camera.global_position=center+app.car.global_basis*offset
				app.camera.look_at(center,app.car.global_basis.y)
				await shot(key+"-study"+str(i))
		app.camera.fov=66
		app.ui.show()
		if "--quick" in opts: continue
		app.pref.reduced=false
		for i in 72:
			app.a.v=16.0
			app.a.roll=0.04*sin(i*0.17)
			if i==43: app.a.impact=1
			if not seat_driver:
				if i==20: app.ui.action("map")
				if i==36: app.ui.action("mapclose")
				if i==49: app.ui.action("warn0")
			pose(0.8*i,12+i*0.05,sin(TAU*i/48.0))
			await shot("frame%03d"%(i+int(not seat_driver)*72),true)
	if "--quick" in opts: return
	for b in 6:
		seat(2,false,b,502+b)
		pose(30,45)
		await shot("biome"+str(b))
		await outside("land"+str(b))
	for wet in [false,true]:
		var k=503
		while (preload("res://road.gd").new(k,1,1).weather(30)>0.5)!=wet: k+=1
		seat(2,false,1,k)
		print("asphalt seed=",k)
		pose(30,55)
		await outside("wet" if wet else "dry")
	seat(2,false)
	pose(30,180)
	await shot("night")
	for i in range(8,32,8):
		if app.sim.road.structure(i)==2:
			pose(i*48+9,80)
			await shot("tunnel")
			await outside("lights")
			break

func outside(key):
	app.car.hide()
	app.ui.hide()
	app.camera.position=Vector3(0,2.35,0)
	app.camera.rotation=Vector3(-0.105,-app.a.yaw,0)
	app.camera.fov=53
	await shot(key)
	app.ui.show()
	app.car.show()

func report(values):
	values.sort()
	var n=values.size()
	return "%.2f/%.2f/%.2f/%.2f"%[values[n/2],values[int(n*0.95)],values[int(n*0.99)],values[-1]]

func bench():
	var viewport=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport,true)
	var tiers=[1] if "--compare" in opts else [0,1,2,3]
	if "--auto" in opts: tiers=[3]
	for tier in tiers:
		for driver in [false,true]:
			var start=Time.get_ticks_usec()
			seat(tier,driver)
			var setup=(Time.get_ticks_usec()-start)/1000.0
			var frame=[]
			var cpu=[]
			var gpu=[]
			var draws=0
			var primitives=0
			var ram=OS.get_static_memory_usage()
			var prev=0
			var boundary=[]
			var old=0
			var n=360 if "--compare" in opts else 900
			for i in range(-60,n):
				var a=app.a
				var target=atan((app.sim.road.x(a.s+9)-a.x)/9)
				for tick in 2:
					app.sim.control(clampf((target-a.yaw)*3,-1,1),1 if a.v<10 else 0)
					app.sim.step(1.0/60)
				app._process(1.0/60)
				await process_frame
				var now=Time.get_ticks_usec()
				if i>=0:
					frame.append((now-prev)/1000.0)
					cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
					gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
					if app.world.origin!=old: boundary.append(frame.back())
					draws=maxi(draws,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
					primitives=maxi(primitives,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
				prev=now
				old=app.world.origin
			var build=[]
			app.world.stream(app.a.s,true)
			for i in 20:
				start=Time.get_ticks_usec()
				app.world.make_chunk(i)
				build.append((Time.get_ticks_usec()-start)/1000.0)
			print("tier=",tier," driver=",driver," scale=",root.scaling_3d_scale," msaa=",root.msaa_3d," frames=",n," m=",int(app.a.dist)," setup=",setup," wall=",report(frame)," boundary=",boundary.max()," draws=",draws," primitives=",primitives," static=",ram,"->",OS.get_static_memory_usage()," video=",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)," build=",report(build))
			print("viewport CPU=",report(cpu)," GPU=",report(gpu))
			if app.a.over or app.fallback: failed=true

func run():
	folder=OS.get_environment("RRR_REVIEW")+"/"
	DirAccess.make_dir_recursive_absolute(folder)
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	await RenderingServer.frame_post_draw
	print("first garage ms=",Time.get_ticks_msec()," size=",root.size," GPU=",RenderingServer.get_video_adapter_name())
	if "--bench" in opts: await bench()
	else: await pictures()
	app.queue_free()
	await create_timer(0.35).timeout
	quit(int(failed))
