extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.pref.quality=1
	app.pref.reduced=false
	app.pref.mode=0
	app.pref.station=0
	app.pref.shake=1
	root.scaling_3d_scale=0.8
	app.driver=not "--navigator" in OS.get_cmdline_user_args()
	app.b=0
	app.d=2
	app.ride(20261228)
	app.set_physics_process(false)
	Engine.max_fps=0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var samples=[]
	var draw_calls=0
	var peak=0
	var prev=Time.get_ticks_usec()
	for i in 420:
		var s=i*0.55
		app.a.s=s
		app.a.dist=s
		if i%3==0: app.ui.wheel=sin(i*0.014)*0.5
		app.a.x=app.sim.road.x(s)
		app.a.yaw=atan(app.sim.road.slope(s))
		app.a.v=22
		app.a.time=i/30.0
		await process_frame
		var now=Time.get_ticks_usec()
		if i>=60:
			samples.append((now-prev)/1000.0)
			draw_calls=maxi(draw_calls,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			peak=maxi(peak,OS.get_static_memory_usage())
		prev=now
	samples.sort()
	print("driver" if app.driver else "navigator"," n=360 ms p50=",samples[180]," p95=",samples[342]," p99=",samples[356]," worst=",samples[-1]," max_draws=",draw_calls," peak_bytes=",peak)
	app.queue_free()
	# The mixer processes stop commands on its own clock. Ten uncapped
	# frames can finish before the next audio buffer is mixed.
	Engine.max_fps=60
	await process_frame
	await create_timer(0.25).timeout
	quit()
