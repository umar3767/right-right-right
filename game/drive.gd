extends RefCounted
const Road = preload("res://road.gd")
var road
var state: Dictionary
var steer = 0.0
var pedal = 0.0
var yaw_rate = 0.0
var bounce = 0.0
var shifting = 0.0
var contact = false
var reverse = 0.0
var peak = 0.0
var hit = null
var tip_time = 0.0

func _init(k: int,b: int,d: int):
	road = Road.new(k,b,d)
	state = {seed=k,b=b,d=d,s=0.0,x=road.x(0),yaw=atan(road.slope(0)),v=0.0,
		time=0.0,dist=0.0,top=0.0,wheel=0.0,roll=0.0,over=false,impact=0,tick=0,damage=0.0,
		pitch=0.0,travel=0.0,slip=0.0,gear=1,rpm=900.0,throttle=0.0,reason=""}

func control(w: float,p: float):
	steer = clampf(w,-1,1)
	pedal = clampf(p,-1,1)

func impact(speed: float):
	if state.over:
		return
	state.impact += 1
	bounce = minf(speed,12)*0.047
	state.damage = minf(1,state.damage+pow(maxf(0,speed-3)/13,1.32))
	if state.damage>=1:
		state.over = true
		state.reason = "crash" if speed>=16 else "damage"
	state.v *= -0.18

func gearbox(dt):
	var a = state
	var old = a.gear
	shifting = maxf(0,shifting-dt)
	if a.v<0:
		a.gear = -1
	elif a.gear<1:
		a.gear = 1
	elif shifting==0:
		if a.gear<5 and a.v>a.gear*6.65:
			a.gear += 1
		elif a.gear>1 and a.v<(a.gear-1)*6.65-1.8:
			a.gear -= 1
	if old!=a.gear:
		shifting = 0.21
	var ratio = [0,760,410,281,211,170][absi(a.gear)]
	var revs = 900+absf(a.v)*ratio+a.throttle*340
	a.rpm = lerpf(a.rpm,minf(revs,7100),1-exp(-16*dt))

func step(dt: float):
	var a = state
	if a.over:
		return
	a.tick += 1
	a.time += dt
	var edge = absf(road.lateral(a.s,a.x))
	var grip = road.grip(a.s)*(1-0.19*a.damage)
	var loose = smoothstep(3.85,5.1,edge)
	var previous = a.v
	a.throttle = maxf(pedal,0)
	a.wheel = move_toward(a.wheel,steer,3.3*dt)
	gearbox(dt)
	if pedal < -0.1:
		if a.v <= 0.01:
			reverse += dt
		a.v = move_toward(a.v,-5.0 if reverse>0.6 else 0.0,dt*(3 if reverse>0.6 else -pedal*10*grip))
	else:
		reverse = 0
		var power = (5.6-0.085*absf(a.v))*(1-0.48*a.damage)*sqrt(grip)*pedal
		if shifting>0:
			power *= 0.18
		a.v = move_toward(a.v,33.0-10*a.damage if pedal>0.1 else 0.0,dt*(power if pedal>0.1 else 1.25))
	# Rolling resistance falls at crawling speed. Even a damaged car must
	# be able to pull off a snowy shoulder, including in reverse.
	a.v = move_toward(a.v,0,dt*loose*minf(4.5,absf(a.v)*0.6))
	var speed = absf(a.v)
	var demand = a.wheel*clampf(a.v*0.13,-0.8,1.15)*(1-a.damage*0.23)
	var load_g = demand*a.v/9.81
	var excess = maxf(0,absf(load_g)-grip*(1-loose*0.3))
	a.slip = lerpf(a.slip,signf(demand)*minf(0.38,excess*0.21),1-exp(-dt*6))
	yaw_rate = lerpf(yaw_rate,demand*sqrt(grip)/(1+excess*0.45),1-exp(-dt*13))
	a.yaw = clampf(a.yaw+dt*yaw_rate,-1.32,1.32)
	var tip = absf(load_g)>2.25 and edge>3.8
	tip_time = tip_time+dt if tip else maxf(0,tip_time-dt*2)
	a.roll = lerpf(a.roll,clampf(load_g*0.035,-0.09,0.09)+signf(load_g)*tip_time*2.7,1-exp(-9*dt))
	a.pitch = lerpf(a.pitch,clampf((a.v-previous)/dt*0.005,-0.05,0.035),1-exp(-dt*7))
	var rut = sin(a.s*2.7)*(1-grip+loose)*0.014
	bounce += ((rut-a.travel)*124-bounce*13)*dt
	a.travel += bounce*dt
	if absf(a.roll)>0.78 and tip_time>0.32:
		a.over = true
		a.reason = "roll"
		a.impact += 1
		return
	var path = a.yaw-a.slip
	var ds = cos(path)*a.v*dt
	a.s += ds
	a.x += sin(path)*a.v*dt
	if a.s > peak:
		a.dist += minf(a.s-peak,maxf(ds,0))*sqrt(1+road.slope(a.s)**2)
		peak = a.s
	a.top = maxf(a.top,a.v*3.6)
	var i = floori(a.s/Road.CHUNK)
	var rock = road.obstacle(i)
	var clearance = Vector2(a.x,a.s).distance_to(rock)
	if hit!=null and (hit!=i or clearance>2):
		hit=null
	if hit != i and clearance<1.65:
		hit = i
		impact(speed)
		a.x = rock.x-signf(rock.x-road.x(a.s))*1.66
	var offset = road.lateral(a.s,a.x)
	var limit = Road.LIMIT-0.85 if road.barrier(i) else 6.0
	if absf(offset)>limit:
		var side = signf(offset)
		var branch = absf(a.x-road.x(a.s))>absf(offset)
		var heading = atan(road.center(a.s+0.5,branch)-road.center(a.s-0.5,branch))
		a.x += side*limit-offset
		if not contact:
			var normal = maxf(0,a.v*sin(path-heading)*side)
			if normal>1.3:
				impact(normal)
			contact = true
		a.yaw = lerp_angle(a.yaw,heading,0.46)
		yaw_rate *= 0.35
		a.v = move_toward(a.v,0,minf(6,absf(a.v)*0.8)*dt)
	elif absf(offset)<limit-0.22:
		contact = false
