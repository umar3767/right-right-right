extends SceneTree
const Drive=preload("res://drive.gd")
const World=preload("res://world.gd")
func _initialize():
	run.call_deferred()

func run():
	var car=Drive.new(7481,1,2)
	var world=World.new()
	root.add_child(world)
	world.setup(car.road,0)
	var peak=0
	var frames=0
	var baseline=OS.get_static_memory_usage()
	var a=car.state
	for i in 72000:
		var target=atan((car.road.x(a.s+7)-a.x)/7)
		car.control(clampf((target-a.yaw)*3,-1,1),1 if a.v<10 else 0)
		car.step(1.0/60)
		if a.over:
			printerr("unexpected collision ",a.dist)
			quit(1)
			return
		if i%60==0:
			world.stream(a.s)
			peak=maxi(peak,world.chunks.size())
			if not world.chunks.has(floori(a.s/48.0)):
				printerr("missing road ",a.s)
				quit(1)
				return
			await process_frame
			frames+=1
	var growth=OS.get_static_memory_usage()-baseline
	print("long trip metres=",int(a.dist)," ticks=",a.tick," peak_chunks=",peak," memory_delta=",growth)
	quit(int(peak>7 or growth>16000000 or a.dist<12000 or a.tick!=72000))
