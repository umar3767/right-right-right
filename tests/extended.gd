extends SceneTree
const Rooms=preload("../server/rooms.gd")
const Drive=preload("res://drive.gd")
const Road=preload("res://road.gd")
const World=preload("res://world.gd")
const DT=1.0/60
var failures=0
var count=0

func check(ok,label):
	count+=1
	if not ok:
		failures+=1
		if failures<12:
			printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	if "--reconnect-only" in OS.get_cmdline_user_args():
		recovery()
		print("reconnect checks=",count," failures=",failures)
		quit(int(failures>0))
		return
	var weather_changes=0
	var transitions={}
	var structures={}
	for seed_id in 100:
		for biome in 6:
			for level in 3:
				var road=Road.new(seed_id,biome,level)
				var replica=Road.new(seed_id,biome,level)
				check(road.region(0)==biome and road.route.size()==6,"spawn")
				var sample=Drive.new(seed_id,biome,level)
				for j in 240:
					follow(sample)
				check(not sample.state.over and sample.state.damage==0 and sample.state.dist>16,"spawn traversal")
				var seen={}
				for j in 6:
					var s=Road.ZONE*j
					seen[road.region(s)]=true
					var next=road.region(s+Road.ZONE)
					transitions[road.region(s)*10+next]=true
					if absf(road.weather(s)-road.weather(s+Road.ZONE))>0.01:
						weather_changes+=1
					for offset in [0,192,288,384]:
						var t=s+offset
						var idx=floori(t/48)
						var label=[seed_id,biome,level,t]
						structures[road.structure(idx)]=true
						check(absf(road.height(t+1)-road.height(t))<0.21 and absf(road.slope(t))<1.31,label)
						check(absf(road.grip(t-0.001)-road.grip(t+0.001))<0.001 and absf(road.weather(t-0.001)-road.weather(t+0.001))<0.001,label)
						check(road.center(t,true)==replica.center(t,true) and road.height(t)==replica.height(t),label)
						check(road.region(t)==replica.region(t) and road.weather(t)==replica.weather(t),label)
						if road.structure(idx):
							check(is_inf(road.obstacle(idx).x) and is_zero_approx(road.fork(t)),label)
				check(seen.size()==6,"six zones")
	check(standard_transitions(transitions) and weather_changes>0 and structures.size()==3,"coverage")
	print("zones seed/start/level=1800 directed pairs=",transitions.values().count(true)," weather changes=",weather_changes)
	var world=World.new()
	root.add_child(world)
	var drive=Drive.new(7,3,1)
	world.setup(drive.road,0)
	var mesh=world.make_chunk(4).st.commit().surface_get_arrays(0)
	world.make_chunk(-10)
	var copy=world.make_chunk(4).st.commit().surface_get_arrays(0)
	check(mesh==copy,"mesh order")
	for k in [-500000,0,1,2,4,7,8,10,500000]:
		var start=k*48
		world.stream(start)
		check(world.origin==start and world.chunks.size()<=7 and world.chunks.has(k),"origin")
		for branch in [false,true]:
			var l=world.point(k,48,0,0,branch)+Vector3(0,0,48)
			var r=world.point(k+1,0,0,0,branch)
			check(l.is_equal_approx(r) and absf(r.x-drive.road.center(start+48,branch))<0.001,"GPS mesh seam")
		await process_frame
	world.queue_free()
	await process_frame
	physics()
	network()
	recovery()
	print("extended checks=",count," failures=",failures)
	quit(int(failures>0))

func standard_transitions(table):
	for i in 6:
		for j in 6:
			if i!=j and not table.get(10*i+j,false):
				return false
	return true

func follow(car):
	var a=car.state
	var target=atan((car.road.x(a.s+8)-a.x)/8)
	car.control(clampf((target-a.yaw)*3,-1,1),1 if a.v<10 else 0)
	car.step(DT)

func at_frame_rate(fps):
	var car=Drive.new(417,2,2)
	var accumulator=0
	# Integer clock avoids a rounding-dependent final tick.
	for frame in 60*fps:
		accumulator+=60
		while accumulator>=fps:
			follow(car)
			accumulator-=fps
	return car.state

func physics():
	for b in 6:
		for sign_x in [-1,1]:
			for direction in [-1,1]:
				var bogged=Drive.new(12,b,2)
				var a=bogged.state
				a.x+=sign_x*(4.75 if bogged.road.barrier(0) else 6.0)
				a.damage=0.95
				for tick in 360:
					var target=atan((bogged.road.x(a.s+direction*6)-a.x)*direction/6)
					bogged.control(clampf(direction*(target-a.yaw)*3,-1,1),direction)
					bogged.step(DT)
				check(not a.over and direction*a.s>1 and absf(bogged.road.lateral(a.s,a.x))<4.1,["shoulder recovery",b,sign_x,direction,a.s])
	var baseline=at_frame_rate(60)
	check(baseline.tick==3600 and baseline==at_frame_rate(30) and baseline==at_frame_rate(144),"render independence")
	for k in 3:
		check(Road.GRIP[k]>Road.GRIP[k+1],"surface order")
	var car=Drive.new(11,0,1)
	var other=Drive.new(11,0,1)
	for frame in 150:
		for tick in 2:
			for sim in [car,other]:
				var a=sim.state
				sim.control(clampf((atan((sim.road.x(a.s+9)-a.x)/9)-a.yaw)*3,-1,1),1)
				sim.step(DT)
	check(car.state==other.state and car.state.gear>1 and car.state.top>36,"shifts and replay")
	var old=car.state.v
	car.control(0,-1)
	for n in 15:
		car.step(DT)
	check(car.state.v<old and car.state.pitch<0,"brake transfer")
	car=Drive.new(9,1,0)
	car.state.v=24
	car.control(1,0)
	for n in 18:
		car.step(DT)
	var skid=absf(car.state.slip)
	check(skid>0.01 and absf(car.state.roll)>0.005,"slip and roll")
	car.control(0,0)
	for n in 100:
		car.step(DT)
	check(absf(car.state.slip)<skid and not car.state.over,"skid recovery")
	car=Drive.new(3,0,1)
	car.impact(2.9)
	check(car.state.damage==0,"minor")
	car.impact(9)
	car.step(DT)
	check(car.state.travel>0 and car.state.damage>0 and not car.state.over,"suspension")
	car.impact(18)
	check(car.state.reason=="crash" and car.state.over,"catastrophic")
	car=Drive.new(41,0,2)
	for k in 50:
		var rock=car.road.obstacle(k)
		if is_finite(rock.x):
			car.state.s=rock.y-1.7
			car.state.x=rock.x
			car.state.yaw=0
			car.state.v=11
			car.step(DT)
			break
	check(car.state.impact==1 and car.state.damage>0,"physical rock")
	car=Drive.new(0,1,0)
	car.peak=9
	car.control(0,1)
	for i in 40:
		car.step(DT)
	check(car.state.dist==0,"reverse replay")

func network():
	var hub=Rooms.new()
	check(hub.enter(1,"local",{ver=Road.VERSION,op="create"})=="","create")
	var code=hub.users[1].code
	check(hub.enter(2,"local",{ver=Road.VERSION,op="join",code=code})=="","join")
	var link=preload("res://link.gd").new()
	link.code=code
	var packet=JSON.parse_string(JSON.stringify(hub.snapshot(1)))
	check(link.valid_snapshot(packet),"lobby roundtrip")
	packet.slot=0.1
	check(not link.valid_snapshot(packet),"invalid seat")
	var session=hub.users[1].session
	var nav=hub.users[2].session
	check(not hub.command(1,{op="ready",session=nav,seq=1}),"wrong session")
	check(hub.command(1,{op="ready",session=session,seq=2}),"driver ready")
	for seq in [2,1,-1,2.5,INF,NAN,"3",null]:
		check(not hub.command(1,{op="ready",session=session,seq=seq}),"stale or invalid")
	check(hub.command(2,{op="ready",session=nav,seq=1}) and hub.command(1,{op="start",session=session,seq=3}),"start")
	check(not hub.command(1,{op="warn",kind="left",seq=4,session=session}),"driver cannot signal")
	check(not hub.command(2,{op="warn",kind="arbitrary",seq=2,session=nav}),"warning schema")
	for kind in ["left","right","slow","stop"]:
		var msg={op="warn",kind=kind,seq=hub.users[2].seq+1,session=nav}
		check(hub.command(2,msg) and hub.snapshot(1).warn==kind,"warning")
		msg.seq+=1
		check(not hub.command(2,msg),"warning cooldown")
		hub.advance(2.1)
		check(hub.snapshot(1).warn=="","warning expiry")
	check(hub.command(2,{op="pause",value=true,seq=24,session=nav}),"pause")
	var tick=hub.snapshot(1).state.tick
	hub.advance(1)
	check(hub.snapshot(1).state.tick==tick and not hub.snapshot(1).eligible,"frozen")
	check(hub.command(2,{op="pause",value=false,seq=25,session=nav}),"unpause")
	var resume=hub.users[2].resume
	hub.drop(2)
	hub.advance(29.9)
	check(hub.enter(3,"b",{ver=Road.VERSION,op="resume",code=code,token="wrong"})=="expired","token")
	check(hub.enter(3,"b",{ver=Road.VERSION,op="resume",code=code,token=resume})=="","restore")
	check(hub.users[3].resume!=resume and hub.users[3].session!=nav,"rotated")
	hub.rooms[code].game.impact(17)
	hub.advance(DT)
	packet=JSON.parse_string(JSON.stringify(hub.snapshot(1)))
	check(link.valid_snapshot(packet),"finished roundtrip")
	for k in ["seed","tick","gear","v","x","s","time","yaw","wheel","travel","rpm"]:
		var broken=packet.duplicate(true)
		broken.state[k]=-1e25
		check(not link.valid_snapshot(broken),"range "+k)
	packet.eligible=false
	check(not link.valid_snapshot(packet),"record requires valid finish")
	packet.eligible=true
	packet.state.damage=-1
	check(not link.valid_snapshot(packet),"invalid damage")
	check(hub.snapshot(1).eligible and hub.snapshot(1).state==hub.snapshot(3).state,"shared finish")
	hub.drop(3)
	hub.advance(30.01)
	check(hub.enter(4,"b",{ver=Road.VERSION,op="resume",code=code,token=resume})=="code","timeout")
	check(Rooms.new().enter(5,"b",{ver=Road.VERSION,op="resume",code=code,token=resume})=="code","restart")

func recovery():
	var hub=Rooms.new()
	check(hub.enter(1,"host",{ver=Road.VERSION,op="create"})=="","recovery host")
	var code=hub.users[1].code
	check(hub.enter(2,"guest",{ver=Road.VERSION,op="join",code=code})=="","recovery guest")
	var original={ver=Road.VERSION,op="resume",code=code,token=hub.users[2].resume,session=hub.users[2].session}
	check(hub.command(2,{op="ready",seq=1,session=original.session}),"ready before disconnect")
	var legacy=original.duplicate()
	legacy.erase("session")
	hub.drop(2)
	check(hub.enter(3,"guest",legacy)=="","legacy resume with current token")
	check(hub.enter(4,"other",original)=="expired","occupied seat rejects even valid credentials")
	# The client did not receive the rotated credentials from this attempt.
	hub.advance(10)
	hub.drop(3)
	check(hub.enter(4,"other",legacy)=="expired","prior token alone cannot restore")
	var wrong=original.duplicate()
	wrong.session=hub.users[1].session
	check(hub.enter(4,"other",wrong)=="expired","other participant session cannot restore")
	wrong.session=[]
	check(hub.enter(4,"other",wrong)=="expired","invalid session proof cannot restore")
	check(hub.enter(9,"other",{ver=Road.VERSION,op="create"})=="","separate room created")
	wrong.code=hub.users[9].code
	wrong.session=original.session
	hub.drop(9)
	check(hub.enter(4,"other",wrong)=="expired","prior credentials are restricted to their room")
	check(hub.enter(4,"guest",original)=="","lost auth can restore again")
	if not hub.users.has(4):
		return
	check(hub.snapshot(4).slot==1 and hub.snapshot(4).ready[1] and hub.rooms[code].players.size()==2,"same seat and readiness")
	var received={ver=Road.VERSION,op="resume",code=code,token=hub.users[4].resume,session=hub.users[4].session}
	hub.drop(4)
	check(hub.enter(5,"guest",received)=="","resume with last delivered auth")
	hub.drop(5)
	check(hub.enter(6,"other",original)=="expired","superseded credentials cannot restore")
	check(hub.enter(6,"guest",received)=="","last delivered auth retained through lost reply")
	if not hub.users.has(6):
		return
	var current=hub.users[6].session
	check(not hub.command(6,{op="ping",seq=1,session=received.session}),"stale session rejected")
	check(not hub.command(6,{op="setup",seq=1,session=current,b=1,d=2}),"guest authority preserved")
	check(hub.command(6,{op="ping",seq=2,session=current}),"new auth acknowledged")
	var acknowledged={ver=Road.VERSION,op="resume",code=code,token=hub.users[6].resume,session=current}
	hub.drop(6)
	check(hub.enter(7,"other",received)=="expired","acknowledgement retires prior credentials")
	hub.advance(29)
	check(hub.enter(7,"guest",acknowledged)=="","acknowledgement permits a fresh recovery window")
	hub.drop(7)
	hub.advance(1)
	check(hub.enter(8,"guest",acknowledged)=="code","lost reply keeps the exact original expiry")
