extends RefCounted
const Road=preload("res://road.gd")
# SI units. X right, s forward. Rounded 1.86 x 4.04 m footprint.
const MASS=1120.0
const INERTIA=1660.0
const BASE=2.46
const G=9.81
const R=0.22
const HALF=Vector2(0.93-R,2.02-R)
const CRUSH_J=68000.0
var road
var state: Dictionary
var steer=0.0
var pedal=0.0
var yaw_rate=0.0
var lateral_v=0.0
var bounce=0.0
var shifting=0.0
var reverse=0.0
var peak=0.0
var tip_time=0.0
var contacts={}
var scrape=0.0
var resistance=0.0
var rubbing=0.0
var last_event_tick=-1
var cached_index=null
var objects=[]
var rails={}
var forward:Vector2
var right:Vector2

func _init(k:int,b:int,d:int):
	road=Road.new(k,b,d)
	state={seed=k,b=b,d=d,s=0.0,x=road.x(0),yaw=atan(road.slope(0)),v=0.0,
		time=0.0,dist=0.0,top=0.0,wheel=0.0,roll=0.0,over=false,impact=0,tick=0,damage=0.0,
		pitch=0.0,travel=0.0,slip=0.0,gear=1,rpm=900.0,throttle=0.0,reason=""}

func control(w:float,p:float):
	steer=clampf(w,-1,1)
	pedal=clampf(p,-1,1)

func impact(normal_speed:float,rigidity=1.0):
	if state.over:
		return
	if last_event_tick!=state.tick or contacts.is_empty():
		state.impact+=1
	bounce=minf(normal_speed,12)*0.047
	var energy=0.5*MASS*normal_speed*normal_speed*rigidity
	apply_damage(maxf(0,energy-6000)/96000,energy>=CRUSH_J)

func apply_damage(amount,severe=false):
	state.damage=minf(1,state.damage+amount)
	if severe or state.damage>=1:
		state.over=true
		state.reason="crash" if severe else "damage"
		state.damage=1.0
		state.v=0.0
		lateral_v=0.0

func gearbox(dt):
	var a=state
	var old=a.gear
	shifting=maxf(0,shifting-dt)
	if a.v<0 and reverse>0.6:
		a.gear=-1
	elif a.gear<1:
		a.gear=1
	elif shifting==0:
		var up=[0,8.3,15.4,22.7,30.1,34]
		if a.gear<5 and a.v>up[a.gear]:
			a.gear+=1
		elif a.gear>1 and a.v<up[a.gear-1]-2.5:
			a.gear-=1
	if old!=a.gear:
		shifting=0.21
	var ratio=[0,625,331,226,170,135][absi(a.gear)]
	a.rpm=lerpf(a.rpm,minf(900+absf(a.v)*ratio+a.throttle*340,7100),1-exp(-16*dt))

func step(dt:float):
	if state.over:
		return
	state.tick+=1
	for id in contacts.keys():
		if state.time-contacts[id]>0.52:
			contacts.erase(id)
	# Normal play runs at 60 Hz. Bound larger intervals supplied by tools.
	while dt>0.000001 and not state.over:
		var h=minf(1.0/60,dt)
		integrate(h)
		dt-=h

func integrate(dt):
	var a=state
	a.time+=dt
	var edge=absf(road.lateral(a.s,a.x))
	var loose=smoothstep(3.85,5.1,edge)
	var grip=road.grip(a.s)*(1-0.29*a.damage)*(1-0.27*loose)
	var previous=a.v
	a.throttle=maxf(pedal,0)
	a.wheel=move_toward(a.wheel,steer,dt*(5.6 if absf(steer)<absf(a.wheel) else 4.2))
	gearbox(dt)
	var braking=pedal< -0.1 and a.v>0
	if pedal< -0.1:
		if a.v<=0.01:
			reverse+=dt
		a.v=move_toward(a.v,-5.0 if reverse>0.6 else 0.0,dt*(3 if reverse>0.6 else -pedal*9.35*grip))
	else:
		reverse=0
		var thrust=minf(4950,72000/maxf(1,absf(a.v)))*(1-0.65*a.damage)
		var force=thrust*pedal*(0.18 if shifting>0 else 1.0)
		var drag=225+0.52*a.v*a.v
		var accel=minf(4.9*grip,(force-drag)/MASS)
		if pedal>0.1:
			a.v=clampf(a.v+accel*dt,minf(a.v,0),33)
		else:
			a.v=move_toward(a.v,0,dt*(0.59+drag/MASS))
	a.v=move_toward(a.v,0,dt*loose*minf(4.5,absf(a.v)*0.6))
	var speed=absf(a.v)
	var longitudinal=(a.v-previous)/dt
	# Bicycle model, steering rack softens with speed. The friction circle
	# limits cornering under braking. Unloaded rear axle rotates more easily.
	var lock=0.50*(1-0.31*a.damage)/(1+0.0075*speed*speed)
	var demand=tan(a.wheel*lock)*a.v/BASE
	var load=demand*a.v/G
	var transfer=clampf(-longitudinal*0.53/(G*BASE),-0.13,0.21)
	var available=grip*sqrt(maxf(0.25,1-pow(longitudinal/(G*grip),2)))
	var excess=maxf(0,absf(load)-available)
	var target_rate=demand*(1+transfer*0.76)/(1+excess/maxf(available,0.15))
	yaw_rate=lerpf(yaw_rate,target_rate,1-exp(-dt*(12+transfer*6)))
	var slide=-signf(load)*speed*minf(0.25,excess*(0.095+maxf(0,transfer)*0.42))
	lateral_v=move_toward(lateral_v,slide,dt*G*grip)
	a.slip=atan2(-lateral_v,maxf(1,speed))
	var tip=absf(load)>1.9 and edge>3.8 and speed>28 and not braking
	tip_time=tip_time+dt if tip else maxf(0,tip_time-dt*2)
	a.roll=lerpf(a.roll,clampf(yaw_rate*a.v/G*0.073,-0.09,0.09)+signf(load)*tip_time*2.85,1-exp(-9*dt))
	a.pitch=lerpf(a.pitch,clampf(-transfer*0.24,-0.05,0.035),1-exp(-dt*7))
	var rut=sin(a.s*2.7)*(1-grip+loose)*0.014
	bounce+=((rut-a.travel)*124-bounce*13)*dt
	a.travel+=bounce*dt
	if absf(a.roll)>0.78 and tip_time>0.32:
		a.over=true
		a.reason="roll"
		a.impact+=1
		return
	a.top=maxf(a.top,a.v*3.6)
	var start=a.s
	# Limit corner travel to less than the rounding radius, even in reverse.
	var steps=maxi(1,ceili((speed+absf(lateral_v)+2.25*absf(yaw_rate))*dt/0.18))
	var h=dt/steps
	scrape=0.0
	for j in steps:
		a.yaw=clampf(a.yaw+h*yaw_rate,-1.32,1.32)
		forward=Vector2(sin(a.yaw),cos(a.yaw))
		right=Vector2(forward.y,-forward.x)
		var delta=(forward*a.v+right*lateral_v)*h
		a.s+=delta.y
		a.x+=delta.x
		check_objects()
		if edge>1.05 and not a.over:
			boundaries()
		if a.over:
			break
	# Only actual loaded contacts wear the body. Integrate the strongest
	# sliding contact once per physics interval, independent of segment count.
	# Resistance decays between bounces, with no wear in free flight.
	if not a.over:
		rubbing=clampf(rubbing+dt*(1 if scrape>0 else -0.18),0,0.12)
		scrape*=0.42+0.58*smoothstep(0,0.12,rubbing)
		resistance=maxf(scrape,move_toward(resistance,0,dt*4.0))
		a.v=move_toward(a.v,0,dt*resistance*7.5)
		if scrape>0:
			apply_damage(dt*scrape*1.08)
	if a.s>peak:
		a.dist+=minf(a.s-peak,maxf(0,a.s-start))*sqrt(1+road.slope(a.s)**2)
		peak=a.s

# Cache only the adjacent chunks. Convert s differences to float32 vectors
# locally, keeping the authoritative distance in double precision.
func check_objects():
	var i=floori(state.s/Road.CHUNK)
	if cached_index!=i:
		cached_index=i
		objects.clear()
		rails.clear()
		for k in range(i-1,i+2):
			var rock=road.obstacle(k)
			if is_finite(rock.x):
				objects.append([rock.x,k*48+24,Road.ROCK_RADIUS,"rock%d"%k])
			for side in [-1,1]:
				var tree=road.trunk(k,side)
				if is_finite(tree.x):
					objects.append([tree.x,k*48+(10 if side<0 else 36),0.20*road.trunk_scale(k,side),"tree%d/%d"%[k,side]])
	for item in objects:
		if absf(state.s-item[1])<3.3 and absf(state.x-item[0])<3.3:
			point_contact(Vector2(item[0]-state.x,item[1]-state.s),item[2],item[3])

func point_contact(p,radius,id,rigidity=1.0):
	var local=Vector2(right.dot(p),forward.dot(p))
	var closest=local.clamp(-HALF,HALF)
	var diff=closest-local
	var distance=diff.length()
	var depth=R+radius-distance
	if depth<=0:
		return
	if distance<0.00001:
		var gap=HALF-local.abs()
		if gap.x<gap.y:
			diff=Vector2(-1 if local.x>=0 else 1,0)
			depth+=gap.x
		else:
			diff=Vector2(0,-1 if local.y>=0 else 1)
			depth+=gap.y
	var n=(right*diff.x+forward*diff.y).normalized()
	resolve(n,p+n*radius,depth,id,rigidity)

func boundaries():
	var start=floori((state.s-2.35)/2)*2
	for t in range(start,start+8,2):
		if t>state.s+2.35:
			break
		if not rails.has(t):
			var i=floori(t/48.0)
			var rail=road.barrier(i)
			var ends=t%48==0 and rail!=road.barrier(i-1)
			var edges=[]
			for side in [-1,1]:
				var x=road.edge(t,side,rail)
				edges.append([side,x,road.edge(t+2,side,rail),rail,ends])
			rails[t]=edges
		for e in rails[t]:
			var side=e[0]
			var p=Vector2(e[1]-state.x,t-state.s)
			if side*p.x>4.8:
				continue
			var line=Vector2(e[2]-e[1],2)
			var n=Vector2(-2,line.x).normalized()*side
			var id="edge%d"%side
			var stiffness=0.93 if e[3] else 0.66
			var corner=right*HALF.x*signf(-n.dot(right))+forward*HALF.y*signf(-n.dot(forward))
			var along=(corner-p).dot(line)/line.length_squared()
			var depth=R-(corner-p).dot(n)
			if depth>0 and along>=0 and along<=1:
				resolve(n,corner-n*R,depth,id,stiffness)
			elif depth>0 and absf(p.x)<2.4:
				point_contact(p,0,id,stiffness)
			if e[4]:
				var end=road.edge(t,side,true)
				var offset=clampf((state.x-end)*side,0,absf(road.edge(t,side,false)-end))
				point_contact(Vector2(end+side*offset-state.x,t-state.s),0.06,"end%d/%d"%[t,side])

func resolve(n,arm,depth,id,rigidity):
	var a=state
	if a.over:
		return
	a.x+=n.x*(depth+0.001)
	a.s+=n.y*(depth+0.001)
	var velocity=forward*a.v+right*lateral_v
	var closing=-velocity.dot(n)
	if closing<=0:
		return
	var fresh=not contacts.has(id) or 0.5*MASS*closing*closing*rigidity>=CRUSH_J
	contacts[id]=a.time
	# Repeated overlap gets separation and friction, never repeated crush.
	if fresh and closing>0.18 and (a.tick!=last_event_tick or 0.5*MASS*closing*closing*rigidity>=CRUSH_J):
		impact(closing,rigidity)
		last_event_tick=a.tick
		if a.over:
			return
	var tangent=velocity+n*closing
	if id.begins_with("edge") or id.begins_with("end"):
		var sliding=clampf((tangent.length()-0.4)/8.0,0,1.8)
		var load=0.65+0.35*minf(1,closing/0.25)
		scrape=maxf(scrape,sliding*rigidity*load)
	var impulse=MASS*closing*(1.08 if fresh else 1.0)
	var friction=minf(tangent.length()*MASS,impulse*0.39)
	var change=n*impulse-tangent.normalized()*friction
	velocity+=change/MASS
	yaw_rate=clampf(yaw_rate-arm.cross(change)/INERTIA*0.38,-1.6,1.6)
	a.v=velocity.dot(forward)
	lateral_v=velocity.dot(right)
