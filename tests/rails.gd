extends SceneTree
const Drive=preload("res://drive.gd")
const Road=preload("res://road.gd")
const DT=1.0/60
var checks=0
var failures=0
class Lane extends "res://road.gd":
	func x(_s:float)->float: return 0.0
	func fork(_s:float)->float: return 0.0
	func grip(_s:float)->float: return 1.0
	func barrier(_i:int)->bool: return true
	func obstacle(_i:int)->Vector2: return Vector2(INF,INF)

func lane():
	var car=Drive.new(1,1,0)
	car.road=Lane.new(1,1,0)
	car.state.x=0.0
	car.state.yaw=0.0
	return car

func check(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func run(car,mode,seconds):
	var a=car.state
	var sides={}
	var side=1
	var held=0
	for tick in seconds*60:
		var steer=0.0
		match mode:
			"hold": steer=0.27
			"alternate":
				if car.contacts.has("edge%d"%side):
					side=-side
				steer=clampf((side*0.31-a.yaw)*1.3,-1,1)
			"clean": steer=clampf((atan((car.road.x(a.s+7)-a.x)/7)-a.yaw)*3,-1,1)
		car.control(steer,1 if mode!="clean" or a.v<14 else 0)
		car.step(DT)
		if not car.contacts.is_empty():
			held+=1
			for id in car.contacts:
				sides[id]=true
		if a.over: break
	print(mode," seed=",a.seed," time=%.2f mean_kmh=%.2f dist=%.2f damage=%.4f"%[a.time,a.dist*3.6/a.time,a.dist,a.damage]," impacts=",a.impact," end=",a.reason," contacts=",sides.keys()," ticks=",held)
	if mode=="alternate": check(sides.has("edge1") and sides.has("edge-1"),"both sides")
	return a

func _initialize():
	for mode in ["straight","hold","alternate"]:
		var a=run(lane(),mode,60)
		if mode=="straight":
			check(a.damage==0 and a.top>100,"unimpaired")
		else:
			check(a.reason=="damage" and a.dist<450,"full throttle "+mode)
	for seed_id in [503,7481,37,911]:
		var a=run(Drive.new(seed_id,1,0),"wall",45)
		var clean=run(Drive.new(seed_id,1,0),"clean",45)
		check(clean.damage==0 and a.over and a.dist<clean.dist,"real ride "+str(seed_id))
	var car=lane()
	car.state.merge({x=4.58,v=13.0,yaw=0.045},true)
	car.control(-0.35,0.65)
	for j in 30:
		car.step(DT)
	print("brush v=",car.state.v," wear=",car.state.damage)
	check(car.state.impact==1 and car.state.damage<0.03 and car.state.v>9,"brush")
	car=lane()
	car.state.merge({x=3.4,v=28.0,yaw=0.67},true)
	for j in 12: car.step(DT)
	check(car.state.reason=="crash","severe")
	var replay=at_fps(60)
	check(replay.reason=="damage" and replay==at_fps(30) and replay==at_fps(144),"fixed time wear")
	car=lane()
	for i in 36:
		# Separate identical nonfatal scrapes. Resetting only the approach
		# isolates cumulative wear from speed lost during previous hits.
		car.state.merge({x=4.4,yaw=0.12,v=18.0},true)
		car.control(0.18,1)
		for j in 26: car.step(DT)
		if car.state.over: break
		var wear=car.state.damage
		car.state.merge({x=0.0,yaw=0.0,v=0.0},true)
		car.control(0,0)
		for j in 45: car.step(DT)
		check(is_equal_approx(wear,car.state.damage),"no wear away from rail")
	print("separated scrapes ",car.state.impact," damage=",car.state.damage)
	check(car.state.reason=="damage" and car.state.impact>1,"repeated scrapes")
	var speeds=[]
	var turns=[]
	for wear in [0.0,0.4,0.8]:
		car=lane()
		car.state.damage=wear
		car.control(0,1)
		for j in 72: car.step(DT)
		speeds.append(car.state.v)
		car.state.v=8.0
		car.control(0.35,0)
		for j in 14: car.step(DT)
		turns.append(car.yaw_rate)
	check(speeds[0]>speeds[1] and speeds[1]>speeds[2],"power impairment")
	check(turns[0]>turns[1] and turns[1]>turns[2],"steering impairment")
	shared_damage()
	print("rails checks=",checks," failures=",failures)
	quit(int(failures>0))

func at_fps(fps):
	var car=lane()
	car.control(0.27,1)
	var clock=0
	for frame in 30*fps:
		clock+=60
		while clock>=fps:
			car.step(DT)
			clock-=fps
	return car.state

func shared_damage():
	var hub=preload("../server/rooms.gd").new()
	hub.enter(1,"local",{op="create",ver=Road.VERSION})
	var code=hub.users[1].code
	hub.enter(2,"local",{op="join",code=code,ver=Road.VERSION})
	var room=hub.rooms[code]
	room.game=lane()
	room.mode="run"
	var copy=lane()
	for t in 3600:
		room.game.control(0.27,1)
		room.players[room.driver].last=hub.now
		copy.control(0.27,1)
		copy.step(DT)
		hub.advance(DT)
		if t==240:
			var saved=room.game.state.duplicate()
			var token=hub.users[2].resume
			hub.drop(2)
			hub.advance(0.4)
			check(saved==room.game.state,"freeze")
			check(hub.enter(3,"local",{op="resume",code=code,token=token,ver=Road.VERSION})=="","rejoin")
		if room.mode=="end": break
	check(room.game.state==copy.state and copy.state.reason=="damage","replay")
	var token=hub.users[1].resume
	hub.drop(1)
	check(hub.enter(4,"local",{op="resume",code=code,token=token,ver=Road.VERSION})=="","driver resume")
	check(hub.snapshot(3).eligible and hub.snapshot(4).state==hub.snapshot(3).state,"shared damage")
