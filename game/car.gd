extends Node3D
const Batch=preload("res://mesh.gd")
const INK="212128"
const TRIM="32353b"
const MILK="2460aa"
const SEAT="427073"
const GOLD="ffab40"
var wheel
var tach
var lever
var sweep=[]
var dials=[]
var mirror
var reflection
var mirror_time=-1.0
var needle
var wheels=[]
var arms=[]
var gps
var traveler
var home=false

func build(garage,driver=true):
	home=garage
	var m=Batch.new()
	if not garage:
		m.box(0,0.64,0,1.78,0.10,3.56,TRIM)
		m.loft([[0,0.865,-1.427,1.77,0.98],[0,0.925,-1.427,1.69,0.98]],MILK)
	else:
		m.loft([[0,0.22,0,1.69,3.54],[0,0.48,0,1.85,3.91],[0,0.87,0.03,1.8,3.83],[0,0.94,0.06,1.76,3.47]],MILK)
	for x in [-0.58,0.58]:
		m.loft([[x,0.918,-1.42,0.139,0.87],[x,0.957,-1.37,0.065,0.72]],"356eb9")
		for j in 5:
			m.box(x*0.52,0.947,-1.13-0.043*j,0.18,0.012,0.022,INK)
	m.box(0,0.56,0,1.87,0.085,3.95,INK)
	m.box(0,0.37,-1.96,1.91,0.17,0.14,TRIM)
	m.box(0,0.69,-1.925,1.74,0.235,0.062,INK)
	for j in 4:
		m.box(0,0.61+j*0.045,-1.961,0.72,0.015,0.025,"77726b")
	m.box(0,0.36,-2.04,0.76,0.124,0.04,INK)
	for j in 11:
		m.box((j-5)*0.061,0.36,-2.065,0.014,0.117,0.015,"525760")
	for side in [-1,1]:
		m.rod(Vector3(side*0.63,0.39,-2.029),Vector3(side*0.63,0.39,-2.062),0.125,0.125,INK,12)
		m.rod(Vector3(side*0.63,0.39,-2.062),Vector3(side*0.63,0.39,-2.071),0.088,0.088,"ffda8a",12)
		m.box(side*0.932,0.46,0,0.043,0.047,2.97,"f9e3ae")
		m.box(side*0.923,0.697,0.62,0.014,0.033,2.47,"568acd")
		m.box(side*0.936,0.68,0.52,0.02,0.39,0.011,INK)
		m.box(0.586*side,0.71,-1.968,0.38,0.159,0.034,"fff5cf")
		m.box(0.831*side,0.71,-1.968,0.093,0.159,0.034,"ec862b")
		m.box(0.68*side,0.71,1.949,0.41,0.21,0.07,"ba3823")
		m.box(0.92*side,0.81,0.52,0.03,0.045,0.23,INK)
		for z in [-1.23,1.23]:
			for j in 10:
				var p=Vector3(0,0.38,0).rotated(Vector3.RIGHT,(j-5)*0.31)
				var q=p.rotated(Vector3.RIGHT,0.31)
				var axle=Vector3(side*0.94,0.356,z)
				m.rod(axle+p,axle+q,0.032,0.032,INK,5)
			var w=Batch.new()
			var dir=Vector3.RIGHT*side
			w.rod(-dir*0.125,dir*0.125,0.355,0.355,"18191e",16)
			w.rod(dir*0.125,dir*0.14,0.22,0.22,"b1ada0",12)
			for j in 6:
				var p=Vector3(0,0.14,0).rotated(dir,j*TAU/6)
				w.rod(p+dir*0.14,p+dir*0.15,0.041,0.04,INK,5)
			var tire=w.put(self)
			tire.position=Vector3(side*0.837,0.36,z)
			wheels.append(tire)
		var x=side*0.87
		m.rod(Vector3(x,0.89,-0.98),Vector3(x*0.85,1.56,-0.39),0.062,0.055,TRIM,5)
		m.rod(Vector3(x,0.89,1.61),Vector3(x*0.85,1.56,1.19),0.105,0.07,MILK,5)
		m.box(x*0.94,1.23,0.56,0.077,0.67,0.12,TRIM)
		m.box(x,0.94,0.21,0.09,0.075,2.54,INK)
		m.box(x*0.95,0.8,0,0.09,0.26,2.1,TRIM)
		m.box(side*0.986,1.035,-0.745,0.28,0.145,0.13,INK)
		m.box(side*0.986,1.035,-0.672,0.23,0.112,0.02,"727d82")
		m.box(side*0.794,0.899,-0.17,0.038,0.049,0.36,"111317")
		m.box(side*0.768,0.899,-0.16,0.033,0.02,0.13,"8f928e")
		m.loft([[side*0.39,0.55,0.39,0.64,0.21],[side*0.39,1.24,0.54,0.56,0.16]],SEAT)
		m.box(side*0.39,1.346,0.55,0.35,0.201,0.14,SEAT)
		for j in 6:
			m.box(side*0.39,0.7+j*0.084,0.302+j*0.018,0.5,0.012,0.025,"709091")
	m.loft([[0,1.53,0.39,1.58,1.72],[0,1.6,0.39,1.43,1.58]],MILK)
	m.box(0,1.503,-0.415,1.53,0.058,0.105,TRIM)
	m.box(0,1.43,-0.492,0.034,0.17,0.04,INK)
	m.box(0,1.384,-0.465,0.318,0.107,0.053,INK)
	m.box(0,1.384,-0.434,0.293,0.084,0.01,"657272")
	m.loft([[0,0.68,-0.708,1.69,0.56],[0,0.976,-0.732,1.75,0.54],[0,1.006,-0.74,1.72,0.47]],TRIM)
	m.box(0,0.897,-0.433,1.67,0.026,0.027,"79736b")
	for x in [-0.734,-0.071,0.076,0.724]:
		m.box(x,0.947,-0.44,0.132,0.085,0.05,INK)
		for j in 4:
			m.box(x,0.918+j*0.018,-0.409,0.119,0.005,0.01,"77777d")
	m.box(0,0.812,-0.414,0.277,0.112,0.056,INK)
	m.box(0,0.833,-0.381,0.158,0.029,0.012,GOLD)
	for j in 6:
		m.box((j-2.5)*0.03,0.79,-0.38,0.022,0.015,0.015,"989383")
	for side in [-1,1]:
		m.rod(Vector3(side*0.114,0.832,-0.388),Vector3(side*0.114,0.832,-0.366),0.018,0.018,TRIM,10)
	m.box(0,0.871,-0.381,0.146,0.012,0.018,"090c12")
	var stick=Batch.new()
	stick.rod(Vector3.ZERO,Vector3.UP*0.174,0.023,0.013,"87898c")
	stick.loft([[0,0.144,0,0.053,0.051],[0,0.193,0,0.074,0.073],[0,0.211,0,0.056,0.046]],INK)
	stick.box(0,0.212,0,0.036,0.003,0.031,"777875")
	lever=stick.put(self)
	lever.position=Vector3(0,0.71,-0.186)
	for side in [-1,1]:
		var blade=Batch.new()
		blade.rod(Vector3.ZERO,Vector3(0.29,0.035,0.035),0.009,0.008,INK,5)
		blade.box(0.34,0.041,0.036,0.49,0.012,0.017,"15171a")
		var hinge=Node3D.new()
		add_child(hinge)
		hinge.position=Vector3(-0.305+side*0.397,0.984,-0.944)
		hinge.rotation.x=0.77
		sweep.append(blade.put(hinge))
	m.loft([[-0.39,0.947,-0.544,0.53,0.255],[-0.39,1.087,-0.549,0.44,0.21]],INK)
	for x in [-0.49,-0.302]:
		m.rod(Vector3(x,0.991,-0.45),Vector3(x,0.991,-0.39),0.089,0.089,"15161b",16)
		var marks=Batch.new()
		for j in 13:
			var p=Vector3(x,0.991,-0.386)+Vector3(-0.072,0,0).rotated(Vector3.BACK,-j*0.33+0.4)
			marks.box(p.x,p.y,p.z,0.006,0.011 if j%2 else 0.015,0.004,"ff5429" if x>-0.4 and j>=10 else GOLD)
		marks.box(x,0.952,-0.384,0.045,0.009,0.003,GOLD)
		dials.append(marks.put(self))
	var dial=Batch.new()
	dial.box(-0.033,0,0,0.071,0.005,0.004,"ff6629")
	needle=dial.put(self)
	needle.position=Vector3(-0.49,0.991,-0.379)
	tach=needle.duplicate()
	add_child(tach)
	tach.position.x=-0.302
	var glow=StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo=true
	glow.emission_enabled=true
	glow.emission=Color("ff8e2e")
	for node in dials+[needle,tach]:
		node.material_override=glow
	var rim=Batch.new()
	for j in 24:
		var p=Vector3.RIGHT*0.193
		rim.rod(p.rotated(Vector3.BACK,j*TAU/24),p.rotated(Vector3.BACK,(j+1)*TAU/24),0.019,0.019,"16161b",6)
	rim.box(0,0,0,0.37,0.048,0.031,INK)
	rim.box(0,0,0,0.162,0.087,0.062,TRIM)
	rim.box(0,0,0.035,0.074,0.009,0.01,"beb19a")
	wheel=rim.put(self)
	wheel.position=Vector3(-0.39,0.95,-0.272)
	wheel.rotation.x=-0.27
	if not garage:
		for i in [-1,1]:
			var hand=Batch.new()
			hand.rod(Vector3(0,-0.043,0.018),Vector3(0,0.054,0),0.041,0.039,"191d25",9)
			hand.rod(Vector3(0,-0.023,0.036),Vector3(-i*0.049,0.024,0.023),0.022,0.016,"383e47",7)
			hand.box(0,-0.013,0.055,0.048,0.009,0.008,"c58d4b")
			for j in 4:
				hand.rod(Vector3(i*0.031,0.016*j,0.017),Vector3(-i*0.027,0.016*j,-0.009),0.009,0.01,"535661",6)
			var palm=hand.put(wheel)
			palm.position=Vector3(0.19*i,0.002,0)
			var sleeve=Batch.new()
			sleeve.rod(Vector3.ZERO,Vector3.UP,0.064,0.035,"27354a",7)
			arms.append([sleeve.put(self),palm,Vector3(-0.39+0.235*i,0.75,0.136)])
		var px=0.39 if driver else -0.39
		m.rod(Vector3(px,0.72,0.17),Vector3(px,1.195,0.19),0.23,0.206,"456561")
		m.rod(Vector3(px,1.19,0.118),Vector3(px,1.445,0.146),0.119,0.139,"bb7952")
		m.rod(Vector3(px,1.352,0.16),Vector3(px,1.49,0.142),0.151,0.116,"412d28")
		var device=Batch.new()
		device.box(0,0,0,0.31,0.207,0.071,INK)
		device.box(0,0,0.037,0.27,0.167,0.01,"647665" if driver else "a3b58a")
		device.box(0.12,0.125,0,0.021,0.095,0.025,TRIM)
		for side in [-1,1]:
			device.rod(Vector3(side*0.17,-0.23,0.32),Vector3(side*0.16,-0.032,0.02),0.07,0.046,"514740")
			device.rod(Vector3(side*0.159,-0.069,0.028),Vector3(side*0.16,0.026,0.035),0.044,0.034,"292e37",8)
			device.rod(Vector3(side*0.161,-0.052,0.051),Vector3(side*0.135,0.009,0.052),0.019,0.014,"484c50",8)
		gps=device.put(self)
		gps.position=Vector3(0.42,1.044,-0.335)
		gps.rotation.x=-0.19
	m.put(self)
	if not garage:
		mirrors()

# A single shared rear-facing strip. Sample only the road already passed.
func mirrors():
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	reflection=Image.create(112,32,false,Image.FORMAT_RGB8)
	mirror=ImageTexture.create_from_image(reflection)
	mat.albedo_texture=mirror
	for side in [-1,0,1]:
		var node=MeshInstance3D.new()
		var quad=QuadMesh.new()
		quad.size=Vector2(0.218,0.102) if side else Vector2(0.282,0.076)
		quad.material=mat
		node.mesh=quad
		node.position=Vector3(side*0.986,1.035,-0.66) if side else Vector3(0,1.384,-0.426)
		add_child(node)

func rear(a,road,light):
	if absf(a.time-mirror_time)<0.12:
		return
	mirror_time=a.time
	var ground=Color("4a5753").darkened(0.38*(1-light))
	reflection.fill(Color("a7b9c1").darkened(0.64*(1-light)))
	reflection.fill_rect(Rect2i(0,9,112,23),ground)
	for j in 23:
		var back=96.0/(j+2)
		var width=2+j*2
		var x=clampi(roundi(56+(a.x-road.x(a.s-back)-back*sin(a.yaw))*width/4.1),-48,160)
		var from=clampi(x-width,0,112)
		var to=clampi(x+width,0,112)
		if to>from:
			reflection.fill_rect(Rect2i(from,j+9,to-from,1),Color("787572").darkened(0.46*(1-light)))
			if x>0 and x<112 and fposmod(a.s-back,8)<4:
				reflection.set_pixel(x,j+9,Color("e4d6b5"))
	mirror.update(reflection)

func animate(a,wet=0):
	wheel.rotation.z=-a.wheel*1.26
	needle.rotation.z=0.4-absf(a.v)*0.116
	tach.rotation.z=0.4-a.rpm*0.00055
	lever.rotation.x=lerpf(lever.rotation.x,0.38 if a.gear<0 else -0.15+0.035*a.gear,0.24)
	for wiper in sweep:
		wiper.rotation.z=(0.5-0.5*cos(a.time*5.8))*1.35*smoothstep(0.0,0.4,wet)
	needle.material_override.emission_energy_multiplier=0.32+0.25*(1-cos(a.time*TAU/360))
	for w in wheels:
		w.rotation.x=-a.s/0.355
		w.rotation.y=-a.wheel*0.38 if w.position.z<0 else 0.0
	for arm in arms:
		var delta=to_local(arm[1].global_position)-arm[2]
		arm[0].position=arm[2]
		arm[0].basis=Basis(Quaternion(Vector3.UP,delta.normalized())).scaled_local(Vector3(1,delta.length(),1))
	gps.position.y=1.044+0.003*sin(a.time*3)

func garage_set():
	build(true)
	var m=Batch.new()
	for k in 4:
		var x=1.29-k*0.11
		var z=2.31-k*0.11
		var y=0.002+k*0.002
		var col=["474342","3e3b39","343232","292829"][k]
		for j in 24:
			var a=TAU*j/24
			var b=TAU*(j+1)/24
			var p=Vector3(x*signf(cos(a))*sqrt(absf(cos(a))),y,z*signf(sin(a))*sqrt(absf(sin(a))))
			var q=Vector3(x*signf(cos(b))*sqrt(absf(cos(b))),y,z*signf(sin(b))*sqrt(absf(sin(b))))
			var center=Vector3(0,y,0)
			m.face(p,center,q,q,col)
	for k in 9:
		m.box(k*1.56-6,0.001,0,0.016,0.004,13,"393838")
		m.box(0,0.001,k*1.56-6,15,0.004,0.016,"393838")
		m.box(-4.81,1.47,2.67+k*0.134,0.26,0.42,0.11,"a53b28" if k%3 else "aab3ab")
	m.box(0,-0.106,0,18,0.2,15,"575452")
	m.box(0,2.5,4.7,18,5,0.2,"716e66")
	m.box(-5,2.5,0,0.2,5,14,"655e54")
	m.box(0,4.4,0,18,0.22,12,"383837")
	for j in 18:
		m.box(0,0.1+j*0.178,4.52,5.31,0.156,0.08,"47514e")
	for side in [-1,1]:
		m.box(side*2.82,2.1,4.42,0.26,4.2,0.29,"302d2b")
		m.box(side*1.61,0,0,0.08,0.012,6,"c6903c")
		m.box(side*2.1,3.44,1.6,2.46,0.16,0.45,INK)
		m.box(side*2.1,3.351,1.6,2.26,0.033,0.32,"fff2b4")
		for i in 4:
			var p=Vector3(side*2.2,0.235*i,2.75)
			m.rod(p,p+Vector3.UP*0.22,0.41,0.41,"24242a",14)
	m.box(-3.4,0.6,1.24,0.87,1.2,3.4,"853f2b")
	for i in 6:
		m.box(-2.946,0.17+i*0.18,1.24,0.044,0.026,3.3,"b3a484")
		m.box(-4.84,1.99,i*0.29,0.12,0.61,0.046,"bcb6ab")
		m.box(-4.84,2.28,i*0.29,0.14,0.09,0.16,"ae6338")
	m.put(self)
