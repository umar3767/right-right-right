extends RefCounted
const Road = preload("res://road.gd")
var road
var state: Dictionary
var steer = 0.0
var pedal = 0.0
var outside = 0.0
var reverse = 0.0
var peak = 0.0
var hit = -999
var tip_time = 0.0

func _init(k: int,b: int,d: int):
	road = Road.new(k,b,d)
	state = {seed=k,b=b,d=d,s=0.0,x=road.x(0),yaw=atan(road.slope(0)),v=0.0,
		time=0.0,dist=0.0,top=0.0,wheel=0.0,roll=0.0,over=false,impact=0,tick=0}

func control(w: float,p: float):
	steer = clampf(w,-1,1)
	pedal = clampf(p,-1,1)

func impact(speed: float):
	state.impact += 1
	if speed >= 7.5:
		state.over = true
	state.v *= -0.18

func step(dt: float):
	var a = state
	if a.over:
		return
	a.tick += 1
	a.time += dt
	var edge = absf(road.lateral(a.s,a.x))
	var grip = [1.0,0.92,0.84][road.level] * (0.83 if road.rain or road.biome==3 else 1.0)
	a.wheel = move_toward(a.wheel,steer,3.3*dt)
	if pedal < -0.1:
		if a.v <= 0.01:
			reverse += dt
		a.v = move_toward(a.v,-5.0 if reverse>0.6 else 0.0,dt*(3 if reverse>0.6 else 10*grip))
	else:
		reverse = 0
		a.v = move_toward(a.v,33.0 if pedal>0.1 else 0.0,dt*(5.2 if pedal>0.1 else 1.25))
	if edge > 4.1:
		a.v = move_toward(a.v,0,dt*4)
	a.yaw = clampf(a.yaw + dt*a.wheel*clampf(a.v*0.13,-0.8,1.15)*grip,-1.32,1.32)
	# Estimate lateral load from speed and yaw rate. A sustained hard
	# turn on the shoulder can lift a wheel, a brief correction cannot.
	var load_g = a.wheel*minf(1.15,absf(a.v)*0.13)*absf(a.v)*grip/9.81
	var tip = absf(load_g)>1.85 and edge>3.8
	tip_time = tip_time+dt if tip else maxf(0,tip_time-dt*2)
	a.roll = lerpf(a.roll,clampf(load_g*0.035,-0.09,0.09)+signf(load_g)*tip_time*2.7,1-exp(-9*dt))
	if absf(a.roll)>0.78 and tip_time>0.32:
		a.over=true
		a.impact+=1
	var ds = cos(a.yaw)*a.v*dt
	a.s += ds
	a.x += sin(a.yaw)*a.v*dt
	if a.s > peak:
		a.dist += minf(a.s-peak,maxf(ds,0))*sqrt(1+road.slope(a.s)**2)
		peak = a.s
	a.top = maxf(a.top,a.v*3.6)
	var i = floori(a.s/Road.CHUNK)
	var rock = road.obstacle(i)
	var clearance = Vector2(a.x,a.s).distance_to(rock)
	if hit==i and clearance>2:
		hit=-999
	if hit != i and clearance<1.65:
		hit = i
		impact(absf(a.v))
	outside = outside+dt if edge>6.0 else 0.0
	if outside>0.42 or edge>9:
		a.over = true
