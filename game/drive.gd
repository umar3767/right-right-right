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

func _init(k: int,b: int,d: int):
	road = Road.new(k,b,d)
	state = {seed=k,b=b,d=d,s=0.0,x=road.x(0),yaw=atan(road.slope(0)),v=0.0,
		time=0.0,dist=0.0,top=0.0,wheel=0.0,over=false,impact=0,tick=0}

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
	var ds = cos(a.yaw)*a.v*dt
	a.s += ds
	a.x += sin(a.yaw)*a.v*dt
	if a.s > peak:
		a.dist += minf(a.s-peak,maxf(ds,0))*sqrt(1+road.slope(a.s)**2)
		peak = a.s
	a.top = maxf(a.top,a.v*3.6)
	var i = floori(a.s/Road.CHUNK)
	var rock = road.obstacle(i)
	if hit != i and Vector2(a.x,a.s).distance_to(rock)<1.65:
		hit = i
		impact(absf(a.v))
	outside = outside+dt if edge>6.0 else 0.0
	if outside>0.42 or edge>9:
		a.over = true
