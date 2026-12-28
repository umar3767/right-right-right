extends SceneTree
const Rooms=preload("../server/rooms.gd")
const Road=preload("res://road.gd")
const Drive=preload("res://drive.gd")
var failures=0
var checks=0
var h=Rooms.new()
var seq=0

func check(value):
	checks+=1
	if not value:
		failures+=1
		printerr("FAIL ",checks)

func send(id,op,values={}):
	seq+=1
	var m={op=op,session=h.users[id].session,seq=seq}
	m.merge(values)
	return h.command(id,m)

func _initialize():
	for k in range(100):
		for b in range(6):
			for d in range(3):
				var a=Road.new(k,b,d)
				var copy=Road.new(k,b,d)
				for i in range(-2,12):
					var s=i*48
					check(a.x(s)==copy.x(s) and absf(a.slope(s))<1.3 and absf(a.x(s-0.001)-a.x(s+0.001))<0.004)
					check(absf(a.lateral(s,a.center(s,true)))<0.000001 and a.lateral(s,a.x(s))==0)
					var rock=a.obstacle(i)
					check(is_inf(rock.x) or absf(a.lateral(rock.y,rock.x))>4)
	check(h.enter(1,"a",{ver=Road.VERSION,op="create"})=="")
	var c=h.users[1].code
	check(h.enter(2,"b",{ver=Road.VERSION,op="join",code="invalid"})=="code")
	check(h.enter(2,"b",{ver=Road.VERSION,op="join",code=c})=="")
	check(h.enter(3,"c",{ver=Road.VERSION,op="join",code=c})=="full")
	check(not send(2,"setup",{b=2,d=1}) and not send(1,"start"))
	check(send(1,"ready") and send(2,"ready") and send(1,"start"))
	check(not send(2,"drive",{w=0,p=1}) and not send(1,"drive",{w=2,p=1}))
	check(send(1,"drive",{w=0,p=1}))
	h.advance(0.1)
	var t=h.users[2].resume
	h.drop(2)
	h.advance(29)
	check(h.snapshot(1).state.tick==1 and h.snapshot(1).wait)
	check(h.enter(4,"a",{op="resume",ver=Road.VERSION,code=c,token=t})=="")
	var car=h.rooms[c].game
	car.impact(7)
	check(not car.state.over)
	car.impact(8)
	check(not car.state.over and car.state.damage>0.4)
	car.impact(13)
	h.advance(0.1)
	check(h.snapshot(4).mode=="end" and send(1,"swap"))
	check(send(1,"ready") and send(4,"ready") and send(1,"start") and h.snapshot(4).driver==1)
	h.drop(4)
	h.advance(31)
	check(h.rooms.is_empty() and h.users.is_empty())
	var sim=Drive.new(1,2,0)
	sim.control(0,-1)
	for i in 90:
		sim.step(1.0/60)
	check(sim.state.s<0 and sim.state.dist==0)
	var slide=Drive.new(4,0,0)
	slide.state.v=32
	slide.state.wheel=1
	slide.control(1,1)
	for i in 26:
		slide.state.x=slide.road.x(slide.state.s)+4.2
		slide.step(1.0/60)
	check(slide.state.over and absf(slide.state.roll)>0.78)
	var ttl=Rooms.new()
	check(ttl.enter(7,"b",{op="create",ver=Road.VERSION})=="")
	var stale=ttl.users[7].code
	ttl.advance(601)
	check(ttl.enter(8,"b",{op="join",code=stale,ver=Road.VERSION})=="code")
	check(ttl.enter(9,"b",{op="create",ver=0})=="version")
	var off=Drive.new(6,3,1)
	off.state.x+=6.5
	off.step(0.1)
	check(not off.state.over)
	off.step(0.35)
	check(not off.state.over and off.state.damage==0 and absf(off.road.lateral(off.state.s,off.state.x))<=6.001)
	var safe=Drive.new(6,3,1)
	safe.state.s=100
	safe.state.x=safe.road.x(100)
	safe.step(0.1)
	check(safe.state.dist==0)
	print("core checks=",checks," failures=",failures)
	quit(int(failures>0))
