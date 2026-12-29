extends SceneTree
const Drive=preload("res://drive.gd")
const DT=1.0/60
var failures=0
var checks=0

# Instrumented straight test lane. Exercises the same solver as streamed roads.
class Lane extends "res://road.gd":
	var stone=INF
	var mu=1.0
	var entry=false
	func x(_s:float)->float: return 0.0
	func height(_s:float)->float: return 0.0
	func fork(_s:float)->float: return 0.0
	func grip(_s:float)->float: return mu
	func barrier(i:int)->bool: return not entry or i>=1
	func structure(_i:int)->int: return 0
	func obstacle(i:int)->Vector2: return Vector2(stone,24) if i==0 else Vector2(INF,INF)

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func lane(v=0.0,x=0.0,s=0.0,yaw=0.0):
	var car=Drive.new(1,1,0)
	car.road=Lane.new(1,1,0)
	car.state.merge({v=float(v),x=float(x),s=float(s),yaw=yaw},true)
	return car

func run_ticks(car,n):
	for tick in n:
		car.step(DT)

func _initialize():
	var car=lane()
	car.control(0,1)
	for j in 15:
		run_ticks(car,60)
		print("t=",j+1," km/h=",snapped(car.state.v*3.6,0.1)," gear=",car.state.gear)
		if j==9: check(car.state.v>24 and car.state.v<30,"10 s acceleration")
	for grip in [1.0,0.63]:
		car=lane(100/3.6)
		car.road.mu=grip
		car.control(0,-1)
		while car.state.v>0.01 and car.state.tick<600:
			car.step(DT)
		print("100-0 mu=",grip," metres=",car.state.s," ticks=",car.state.tick)
		check(car.state.s*grip>38 and car.state.s*grip<47 and car.state.pitch<0,"stopping distance")
		run_ticks(car,25)
		check(car.state.v==0,"reverse interlock")
		run_ticks(car,40)
		check(car.state.gear==-1 and car.state.v<0,"reverse")
	for v in [3,12,25]:
		car=lane(v)
		car.state.wheel=1
		car.control(1,0)
		run_ticks(car,15)
		print("turn v=",v," yaw rate=",car.yaw_rate," roll=",car.state.roll," slip=",car.state.slip)
		if v==3: check(car.yaw_rate>0.42 and car.yaw_rate<0.75,"parking radius")
		if v==25: check(car.yaw_rate<0.52 and car.state.slip>0.01,"understeer")
	for v in [0.7,3,8,12,28]:
		car=lane(v,0,21.11)
		car.road.stone=0
		run_ticks(car,14)
		var a=car.state
		print("rock ",v," -> s=",a.s," v=",a.v," impact=",a.impact," impairment=",a.damage," reason=",a.reason)
		check(a.impact==1 and a.s<21.2,"bumper and single event "+str(v))
		check(a.over==(v>=12) and (v<12 or a.reason=="crash"),"fatal threshold")
		check((a.damage>0)==(v>3),"impairment")
	car=lane(30,1.92,19)
	car.road.stone=0
	run_ticks(car,23)
	check(car.state.impact==0,"clearance")
	car=lane(33,0,19)
	car.road.stone=0
	car.step(0.26)
	check(car.state.over and car.state.s<21.3,"swept crossing")
	car=lane(30,4.47,6,0.09)
	run_ticks(car,9)
	print("rail scrape ",car.state)
	check(car.state.v>23 and car.state.v<30 and car.state.yaw<0.09 and not car.state.over and car.state.impact==1,"shallow slide")
	car=lane(19,3.32,8,0.93)
	run_ticks(car,5)
	check(car.state.over and car.state.reason=="crash","lateral rail")
	car=lane(8,0,21.1)
	car.road.stone=0
	car.control(0,1)
	run_ticks(car,100)
	check(car.state.impact==1 and car.state.s<21.2 and not car.state.over,"sustained contact")
	car.state.s=18
	car.state.v=14
	run_ticks(car,25)
	check(car.state.impact==2 and car.state.over,"second strike")
	# End-on rail returns and reverse travel use the same rounded footprint.
	car=lane(24,5.4,44)
	car.road.entry=true
	run_ticks(car,10)
	print("rail end ",car.state.s," ",car.state.reason," ",car.contacts)
	check(car.state.over and car.state.s<46 and car.state.impact==1,"rail return")
	car=lane(-4,0,27.0)
	car.road.stone=0
	run_ticks(car,12)
	check(car.state.s>=26.87 and car.state.impact==1 and not car.state.over,"reverse bumper")
	car=lane(29,1.78,20.5)
	car.road.stone=0
	run_ticks(car,18)
	print("rock tangent ",car.state.v," ",car.state.impact," ",car.state.yaw)
	check(car.state.v>22 and car.state.impact==1 and not car.state.over,"rock tangent")
	car=lane(22,3.45,12)
	car.lateral_v=15
	run_ticks(car,8)
	check(car.state.reason=="crash","broadside with straight wheels")
	car=lane(15,0,0)
	car.state.wheel=0.7
	car.control(0.7,0)
	run_ticks(car,18)
	var dry_slip=absf(car.state.slip)
	var dry_yaw=absf(car.state.yaw)
	var ice=lane(15)
	ice.road.mu=0.63
	ice.state.wheel=0.7
	ice.control(0.7,0)
	run_ticks(ice,18)
	check(absf(ice.state.slip)>dry_slip and absf(ice.state.yaw)<dry_yaw,"surface cornering")
	var trail=lane(15)
	trail.state.wheel=0.7
	trail.control(0.7,-0.8)
	run_ticks(trail,18)
	print("coast vs trail slip ",dry_slip," ",trail.state.slip)
	check(absf(trail.state.slip)>dry_slip and trail.state.pitch<0,"brake slip")
	# Same real tree on host, replica and both resumed seats.
	var rooms=preload("../server/rooms.gd").new()
	check(rooms.enter(8,"local",{op="create",ver=2})=="version","reject RC1")
	var ver=preload("res://road.gd").VERSION
	rooms.enter(1,"local",{op="create",ver=ver})
	var code=rooms.users[1].code
	rooms.enter(2,"local",{op="join",code=code,ver=ver})
	var replica=Drive.new(303,0,1)
	car=Drive.new(303,0,1)
	rooms.rooms[code].game=car
	rooms.rooms[code].mode="run"
	var tree
	for i in range(0,100):
		tree=car.road.trunk(i,1)
		if is_finite(tree.x):
			check(tree==replica.road.trunk(i,1),"trunk geometry")
			break
	for sim in [car,replica]:
		var yaw=atan(sim.road.slope(tree.y)+0.19)
		sim.state.merge({s=tree.y-2.4*cos(yaw),x=tree.x-2.4*sin(yaw),yaw=yaw,v=22.0},true)
	for i in 3:
		replica.step(DT)
		rooms.advance(DT)
	print("trunk ",tree,car.contacts," ",car.state.reason)
	check(car.state==replica.state and car.state.over and car.state.impact==1,"shared tree crash")
	var frozen=car.state.duplicate()
	for id in [1,2]:
		var token=rooms.users[id].resume
		rooms.drop(id)
		rooms.advance(0.4)
		check(rooms.enter(id+2,"local",{op="resume",ver=ver,code=code,token=token})=="","resume")
		var snap=rooms.snapshot(id+2)
		check(snap.mode=="end" and snap.slot==id-1 and snap.state==frozen,"no repeated event")
	print("vehicle checks=",checks," failures=",failures)
	quit(int(failures>0))
