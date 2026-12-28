extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.pref.quality=0
	app.pref.scale=0
	app.pref.fps=60
	Engine.max_fps=60
	root.scaling_3d_scale=0.6
	app.driver=false
	app.b=1
	app.d=2
	app.ride(7481)
	var start=Time.get_ticks_msec()
	var last=Time.get_ticks_usec()
	var frames=[]
	var draws=0
	var peak=0
	var minute=1
	var stalls=0
	var total_frames=0
	var worst=0.0
	var worst_position=0.0
	while Time.get_ticks_msec()-start<1800000:
		await process_frame
		# The benchmark has no operator. Resume if another window took focus.
		if not app.focused or app.paused:
			app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			app.paused=false
		if app.page!="run" or app.world.chunks.size()>7:
			printerr("FAIL trip ",app.a)
			quit(1)
			return
		var now=Time.get_ticks_usec()
		frames.append((now-last)/1000.0)
		total_frames+=1
		if frames[-1]>50:
			stalls+=1
		if frames[-1]>worst:
			worst=frames[-1]
			worst_position=app.a.s
		last=now
		peak=maxi(peak,app.world.chunks.size())
		draws=maxi(draws,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		if now/1000.0-start>=minute*60000:
			frames.sort()
			var n=frames.size()
			print("minute=",minute," n=",n," tick=",app.a.tick," metres=",int(app.a.dist)," chunks=",peak," draws=",draws," bytes=",OS.get_static_memory_usage()," p50=",frames[n/2]," p95=",frames[int(n*0.95)]," p99=",frames[int(n*0.99)]," worst=",frames[-1])
			frames.clear()
			minute+=1
	print("elapsed_ms=",Time.get_ticks_msec()-start," metres=",app.a.dist," frames=",total_frames," over_50ms=",stalls," worst_ms=",worst," at_s=",worst_position," fallback=",app.fallback," resolution=",root.size)
	var failed=app.a.dist<12000
	app.queue_free()
	for j in 10:
		await process_frame
	quit(int(failed))
