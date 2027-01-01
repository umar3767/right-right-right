extends Node
var root
var log_file
var capture=false
# Run against either the project or the embedded pack from its Windows export.
var args=OS.get_cmdline_user_args()
var app
var spikes=0
var stage="init"
var previous=0
var frame=[]
var cpu=[]
var gpu=[]
var draw=0
var triangles=0
var peak=0
var samples=0
var since=0
var distance=0.0
var last_count=0
var last_chunk=0
var begin_draw=0
var submit=0
var trace=false
var over100=0
var wanted_tier=""
var duration_override=0
var biome_override=-1
var seed_override=-1
var launch_ms=0.0
var drive_bench=false
var phase_peaks=PackedFloat64Array([0,0,0,0,0,0])

func steer_driver():
	if not drive_bench: return
	var a=app.a
	app.ui.wheel=clampf((atan((app.sim.road.x(a.s+9)-a.x)/9)-a.yaw)*3,-1,1)
	app.ui.fingers[-1]="wheel"
	if a.v<10:
		app.ui.fingers[-2]="gas"
	else:
		app.ui.fingers.erase(-2)

func record(line):
	print(line)
	if log_file:
		log_file.store_line(line)
		log_file.flush()

func stamp(label):
	record(str(label," ms=",Time.get_ticks_usec()/1000.0))

func shot(name):
	if capture:
		var path=OS.get_environment("RRR_CAPTURE").path_join(name+".jpg")
		if root.get_texture().get_image().save_jpg(path,0.95)!=OK:
			printerr("FAIL capture ",path)
			get_tree().quit(1)

func report(a):
	a.sort()
	var n=a.size()
	if not n: return "unavailable"
	return "%.3f/%.3f/%.3f/%.3f"%[a[n/2],a[int(n*0.95)],a[int(n*0.99)],a[-1]]

func leg(nav,seed,seconds):
	stage="navigator" if nav else "driver"
	app.driver=not nav
	app.b=biome_override if biome_override>=0 else (1 if nav else 0)
	app.d=2
	if seed_override>=0: seed=seed_override
	var before=Time.get_ticks_usec()
	app.ride(seed)
	app.world.trace_stream=trace
	app.ui.trace_draw=trace
	app.trace_frame=trace
	record(str(stage," seed=",seed," setup_ms=",(Time.get_ticks_usec()-before)/1000.0))
	# Real practice physics. Supply steering in the harness only for the driver leg.
	drive_bench=not nav
	var minute=1
	var start=Time.get_ticks_msec()
	var leg_start=frame.size()
	var leg_spikes=spikes
	var leg_over100=over100
	var last_pose_tick=0
	previous=Time.get_ticks_usec()
	var first=true
	while Time.get_ticks_msec()-start<seconds*1000 or (capture and app.a.tick<120):
		if not app.focused or app.paused:
			app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			app.paused=false
		last_count=app.world.chunks.size()
		last_chunk=app.world.origin
		if trace and nav and last_pose_tick<120 and app.a.tick>=120:
			app.ui.action("map")
		if trace and nav and last_pose_tick<240 and app.a.tick>=240:
			app.ui.action("mapclose")
		last_pose_tick=app.a.tick
		await get_tree().process_frame
		var now=Time.get_ticks_usec()
		var ms=(now-previous)/1000.0
		previous=now
		if app.link or app.page!="run" or app.a.over or app.world.chunks.size()>app.world.reach+3:
			printerr("FAIL ",stage," ",app.a)
			get_tree().quit(1)
			return
		var stream=app.world.stream_times
		if trace:
			var timings=[stream.x,stream.y,stream.z,app.physics_us,app.frame_work_us,app.ui.draw_us]
			for k in timings.size(): phase_peaks[k]=maxf(phase_peaks[k],timings[k]/1000.0)
		if ms>50:
			spikes+=1
			if ms>100: over100+=1
			if spikes<=40:
				record(str("spike ",stage," at_ms=",now/1000.0," tick=",app.a.tick," s=",app.a.s," frame_ms=",ms," draw_ms=",submit/1000.0," chunks=",last_count,"->",app.world.chunks.size()," origin_change=",last_chunk!=app.world.origin," light=",app.lights.visible," rain=",app.ui.rain," map=",app.ui.big))
				if trace:
					record(str("phases stream_wait_build_install_us=",stream," physics_us=",app.physics_us," process_us=",app.frame_work_us," hud_draw_us=",app.ui.draw_us))
		frame.append(ms)
		var c=RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		var g=RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		if c>0: cpu.append(c)
		if g>0: gpu.append(g)
		peak=maxi(peak,app.world.chunks.size())
		draw=maxi(draw,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		triangles=maxi(triangles,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		samples+=1
		if first:
			first=false
			stamp(stage+" first frame")
		if Time.get_ticks_msec()-start>=minute*60000:
			record(str(stage," minute=",minute," tick=",app.a.tick," m=",int(app.a.dist)," chunks=",peak," draws=",draw," primitives=",triangles," static_bytes=",OS.get_static_memory_usage()," spikes=",spikes))
			minute+=1
		if capture and app.a.tick>=120:
			shot(stage)
			break
	distance+=app.a.dist
	drive_bench=false
	app.ui.fingers.erase(-1)
	app.ui.fingers.erase(-2)
	if trace:
		record(str(stage," frames=",frame.size()-leg_start," p50/p95/p99/max=",report(frame.slice(leg_start))," over50=",spikes-leg_spikes," over100=",over100-leg_over100," tier=",app.world.detail," cap=",Engine.max_fps," s=",app.a.s))
	app.set_physics_process(true)

func run(main):
	app=main
	root=get_tree().root
	get_tree().physics_frame.connect(steer_driver)
	capture=OS.has_feature("editor") and OS.has_environment("RRR_CAPTURE")
	trace="--rrr-measure" in args
	for arg in args:
		if arg.begins_with("--tier="): wanted_tier=arg.get_slice("=",1)
		if arg.begins_with("--seconds="): duration_override=clampi(int(arg.get_slice("=",1)),1,1800)
		if arg.begins_with("--biome="): biome_override=clampi(int(arg.get_slice("=",1)),0,5)
		if arg.begins_with("--seed="): seed_override=maxi(0,int(arg.get_slice("=",1)))
	log_file=FileAccess.open("user://profile.txt",FileAccess.WRITE)
	record(str(ProjectSettings.get_setting("application/config/version")," ",RenderingServer.get_video_adapter_name()))
	if trace:
		record(str("start_ms=",launch_ms," os=",OS.get_version()," cpu=",OS.get_processor_name()," display_hz=",DisplayServer.screen_get_refresh_rate()," tick_hz=",Engine.physics_ticks_per_second))
	stamp("scene ready")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	RenderingServer.frame_pre_draw.connect(func():begin_draw=Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func():submit=Time.get_ticks_usec()-begin_draw)
	if OS.has_feature("editor") and "--warmup" in args:
		await app.warmup()
		app.home()
		stamp("warmup complete")
	if trace and wanted_tier in ["low","medium","high"] and not app.pref.automatic:
		record(str("startup_tier=",app.pref.quality))
	if not "--direct" in args:
		await RenderingServer.frame_post_draw
		stamp("garage drawn")
		for i in 60: await get_tree().process_frame
		shot("garage")
	if trace:
		app.pref.automatic=wanted_tier in ["","auto"]
		app.pref.quality=["low","medium","high"].find(wanted_tier) if not app.pref.automatic else 1
		if app.pref.quality<0:
			push_error("Unknown measurement tier")
			get_tree().quit(2)
			return
		app.pref.scale=app.pref.quality
		app.pref.fps=60
		app.graphics()
		if "--uncapped" in args:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			Engine.max_fps=0
	else:
		app.pref.quality=0
		app.pref.scale=0
		app.pref.fps=60
		Engine.max_fps=60
		root.scaling_3d_scale=0.6
	since=Time.get_ticks_msec()
	var duration=900 if "--rrr-soak" in args else 4
	if duration_override>0: duration=duration_override
	await leg(true,7481,duration)
	if app.link or app.page!="run" or app.a.over: return
	await leg(false,503,duration)
	record(str("elapsed_ms=",Time.get_ticks_msec()-since," total_m=",distance," frames=",samples," chunks=",peak," draws=",draw," primitives=",triangles," spikes=",spikes," over100=",over100," resolution=",root.size," p50/p95/p99/max wall=",report(frame)," viewport_cpu=",report(cpu)," viewport_gpu=",report(gpu)))
	if trace:
		record(str("peak_ms wait/build/install/physics/process/hud=",phase_peaks))
	app.set_process(false)
	app.set_physics_process(false)
	app.home()
	app.radio.stop()
	await get_tree().create_timer(0.35).timeout
	get_tree().quit(int("--rrr-soak" in args and distance<12000))
