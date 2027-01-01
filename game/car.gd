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
const WRIST=Vector3(0.026,-0.04,0.099)
var gps
var traveler
var home=false

const Body=preload("res://coachwork.gd")
const Halo=preload("res://halo.gd")
var halos
var finish
var beam
var drops
var glass
var muddy=false
var resolution=1
var driver_view=true

func build(garage,driver=true,difficulty=1,quality=1):
	home=garage
	driver_view=driver
	muddy=not garage and driver
	resolution=quality
	var name_key="garage" if garage else ("driver" if driver else "navigator")+str(mini(1,quality))
	var path="res://baked/"+name_key+".scn"
	if ResourceLoader.exists(path):
		var model=load(path).instantiate()
		add_child(model)
		surfaces(quality)
		if garage: return
		wheel=model.get_node("Wheel")
		tach=model.get_node("Tach")
		needle=model.get_node("Speed")
		lever=model.get_node("Lever")
		gps=model.get_node("GPS")
		for i in 2:
			sweep.append(model.get_node("Hinge%d/Blade"%i))
			arms.append([model.get_node("Arm%d"%i),wheel.get_node("Hand%d"%i),shoulder(2*i-1)])
	else:
		construct(garage,driver,quality)
		surfaces(quality)
	if not garage:
		windscreen(difficulty)
		mirrors()

func surfaces(tier):
	# One material per vehicle, also when multiple local clients share a pack.
	for mesh in find_children("*","MeshInstance3D",true,false):
		var mat=mesh.get_active_material(0)
		if mat is ShaderMaterial and mat.shader==preload("res://trim.gdshader"):
			if not finish: finish=mat.duplicate()
			mesh.material_override=finish
	var halo=Halo.new()
	if home:
		for side in [-1,1]:
			halo.add(Vector3(side*0.59,0.71,-2.027),Vector3.RIGHT*0.94,Vector3.UP*0.47,"ffdf9d91")
			halo.add(Vector3(side*0.68,0.72,1.98),Vector3.RIGHT*0.72,Vector3.UP*0.46,"ff391669")
			halo.add(Vector3(side*2.1,3.32,1.59),Vector3.RIGHT*3.8,Vector3.UP*0.87,"ffe2a376")
	else:
		for x in [-0.49,-0.302]:
			halo.add(Vector3(x,0.922,-0.372),Vector3.RIGHT*0.132,Vector3.UP*0.053,"ff992349")
		halo.add(Vector3(0,0.833,-0.371),Vector3.RIGHT*0.312,Vector3.UP*0.103,"ff922a7a")
		var fog=Halo.new()
		for side in [-1,1]:
			fog.add(Vector3(1.16*side,0.86,-9),Vector3.RIGHT*7.0,Vector3(0,0.43,15),"ffe6c62d")
		beam=fog.put(self)
		beam.name="Beams"
		beam.visible=false
	halos=halo.put(self)
	set_detail(tier)

func set_detail(tier):
	var lod=mini(1,tier)
	if lod!=mini(1,resolution) and not home:
		for i in arms.size():
			var hand=arms[i][1] if driver_view else gps.get_node("Palm%d"%i)
			apply_grip_lod(hand,driver_view,lod)
	resolution=tier
	if finish: finish.set_shader_parameter("tier",tier)
	Halo.tune(halos,tier)
	if beam and tier==0: beam.visible=false

func headlights(energy):
	beam.visible=resolution>0 and energy>0.45
	if beam.visible:
		beam.material_override.set_shader_parameter("gain",energy*(0.20 if resolution==2 else 0.12))

# The bake and source-only fallback share exactly the same geometry.
func construct(garage,driver,quality):
	home=garage
	driver_view=driver
	resolution=quality
	var m=Body.new(quality)
	m.band=1
	if garage:
		exterior(m)
	else:
		m.pad(0,0.42,0,1.8,0.08,3.48,0.05,INK)
	# Crown and two press lines run into the scuttle.
	m.shell([[0,0.817,-1.381,1.78,1.136,0.127],[0,0.884,-1.381,1.74,1.05,0.108],
		[0,0.919,-1.35,1.55,0.94,0.08],[0,0.947,-1.27,1.23,0.78,0.06]],"2765b4",5)
	for side in [-1,1]:
		m.rod(Vector3(side*0.55,0.917,-1.751),Vector3(side*0.58,0.95,-0.988),0.006,0.018,"477dc0")
		for j in 6:
			m.pad(side*0.32,0.951,-1.091-0.032*j,0.202,0.011,0.021,0.009,INK)
		var x=side*0.87
		m.shell([[x,0.89,-0.98,0.13,0.158,0.049],[x*0.95,1.162,-0.756,0.124,0.134,0.042],
			[x*0.85,1.55,-0.39,0.122,0.155,0.048]],MILK)
		m.rod(Vector3(x*0.966,0.89,-0.936),Vector3(x*0.818,1.52,-0.344),0.054,0.052,"35373d",10)
		m.shell([[x,0.89,1.61,0.146,0.29,0.052],[x*0.85,1.57,1.154,0.118,0.196,0.043]],MILK)
		m.shell([[x,0.93,0.56,0.09,0.129,0.027],[x*0.85,1.56,0.567,0.088,0.115,0.021]],TRIM)
		m.pad(x,0.938,0.26,0.112,0.073,2.478,0.046,INK)
		m.pad(x*0.959,0.776,0.12,0.13,0.3,2.18,0.054,TRIM)
		m.pad(side*0.986,1.035,-0.745,0.302,0.164,0.149,0.066,INK)
		m.pad(side*0.986,1.035,-0.672,0.24,0.12,0.02,0.009,"727d82")
		m.pad(side*0.769,0.875,-0.17,0.052,0.067,0.32,0.025,"111317")
		m.rod(Vector3(side*0.742,0.882,-0.26),Vector3(side*0.735,0.869,-0.095),0.012,0.009,"b6b6b2")
		seat(m,side)
	m.shell([[0,1.507,0.397,1.575,1.737,0.123],[0,1.567,0.39,1.563,1.691,0.14],
		[0,1.603,0.39,1.413,1.572,0.21],[0,1.618,0.394,1.134,1.267,0.252]],MILK,5)
	m.band=0
	m.pad(0,1.503,-0.406,1.548,0.073,0.133,0.048,TRIM)
	m.rod(Vector3(0,1.497,-0.465),Vector3(0,1.403,-0.472),0.026,0.016,INK)
	m.pad(0,1.384,-0.465,0.331,0.113,0.066,0.029,INK)
	m.pad(0,1.384,-0.434,0.297,0.084,0.011,0.005,"657272")
	if garage: windscreen(1)
	cabin(m)
	if not garage:
		occupants(m,driver)
		wheel.name="Wheel"
		tach.name="Tach"
		needle.name="Speed"
		lever.name="Lever"
		gps.name="GPS"
		for i in 2:
			sweep[i].get_parent().name="Hinge%d"%i
			sweep[i].name="Blade"
			arms[i][0].name="Arm%d"%i
			arms[i][1].name="Hand%d"%i
	m.put(self)
	if garage: workshop()

func exterior(m):
	m.shell([[0,0.174,0,1.59,3.52,0.22],[0,0.26,0,1.75,3.74,0.192],
		[0,0.48,0,1.844,3.91,0.131],[0,0.74,0,1.83,3.9,0.129],
		[0,0.852,0.02,1.804,3.843,0.132],[0,0.921,0.056,1.75,3.57,0.14]],MILK,6)
	m.pad(0,0.558,0,1.872,0.071,3.965,0.16,"1a202a")
	m.pad(0,0.355,-1.88,1.88,0.232,0.29,0.126,"333940")
	m.pad(0,0.27,-1.848,1.837,0.082,0.3,0.107,"171b20")
	m.pad(0,0.35,1.832,1.855,0.193,0.326,0.127,TRIM)
	m.pad(0,0.704,-1.932,1.761,0.233,0.099,0.048,"151a21")
	m.pad(0,0.36,-2.021,0.785,0.128,0.039,0.019,"121419")
	for j in 15:
		m.box((j-7)*0.046,0.36,-2.043,0.009,0.107,0.012,"454851")
	for j in 5:
		m.pad(0,0.624+j*0.039,-1.983,0.731,0.013,0.027,0.006,"87888a")
	m.rod(Vector3(0,0.703,-1.982),Vector3(0,0.703,-2.007),0.067,0.058,"d7d5c9",20)
	m.rod(Vector3(0,0.703,-2.007),Vector3(0,0.703,-2.01),0.052,0.052,MILK,20)
	for j in 3:
		m.box((j-1)*0.021,0.706,-2.013,0.011,0.047-j*0.009,0.004,"ffe0a9")
	for side in [-1,1]:
		var x=side*0.62
		for ring in [[0.123,-2.028,"11151c"],[0.103,-2.038,"797c7b"],[0.086,-2.048,"ffcf72"]]:
			m.rod(Vector3(x,0.389,-2.01),Vector3(x,0.389,ring[1]),ring[0],ring[0],ring[2],20)
		m.pad(side*0.59,0.708,-1.987,0.387,0.169,0.044,0.021,"bbb5a1")
		for j in 2:
			m.pad(side*(0.504+j*0.177),0.711,-2.005,0.17,0.141,0.025,0.012,"fff4ce")
		m.pad(side*0.824,0.708,-1.967,0.093,0.156,0.098,0.042,"ec862b")
		for j in 13:
			m.box(side*(0.429+j*0.027),0.711,-2.019,0.004,0.119,0.003,"e0d7bb")
		m.pad(side*0.679,0.711,1.925,0.386,0.213,0.084,0.038,"ae3026")
		m.pad(side*0.689,0.757,1.967,0.311,0.041,0.012,0.006,"ffa847")
		m.pad(side*0.91,0.444,0,0.046,0.034,1.834,0.016,"fde4a3")
		m.rod(Vector3(side*0.923,0.672,-1.38),Vector3(side*0.923,0.704,1.51),0.007,0.009,"7099cc")
		for z in [-0.853,0.543]:
			m.rod(Vector3(side*0.917,0.565,z),Vector3(side*0.918,0.856,z),0.006,0.005,"172f53")
			m.rod(Vector3(side*0.919,0.856,z),Vector3(side*0.885,0.928,z),0.006,0.005,"172f53")
		m.pad(side*0.916,0.8,0.363,0.023,0.076,0.249,0.011,INK)
		m.pad(side*0.933,0.812,0.363,0.041,0.022,0.207,0.012,"aeb1b4")
		for z in [-1.23,1.23]:
			for j in 16:
				var v=Vector3(0,0.376,0).rotated(Vector3.RIGHT,(j-8)*PI/16)
				var hub=Vector3(side*0.934,0.354,z)
				m.rod(hub+v,hub+v.rotated(Vector3.RIGHT,PI/16),0.031,0.031,INK,6)
			var w=Body.new(resolution)
			var dir=Vector3.RIGHT*side
			var count=32 if resolution else 20
			w.rod(-dir*0.093,dir*0.092,0.354,0.354,"12151a",count)
			w.rod(dir*0.092,dir*0.125,0.354,0.322,"191b20",count)
			w.rod(dir*0.125,dir*0.134,0.322,0.253,"1c1e21",count)
			w.band=1
			w.rod(dir*0.134,dir*0.141,0.231,0.219,"b5b3ae",count)
			w.rod(dir*0.141,dir*0.145,0.2,0.195,"3e4449",count)
			for j in 8:
				var ray=Vector3.UP.rotated(dir,j*PI/4)
				w.rod(ray*0.056+dir*0.156,ray*0.195+dir*0.15,0.037,0.024,"ccc7bc",6)
				if j%2==0:
					w.rod(ray*0.066+dir*0.183,ray*0.066+dir*0.197,0.012,0.011,INK,6)
			w.rod(dir*0.145,dir*0.193,0.065,0.048,"a19c92",16)
			var tire=w.put(self)
			tire.position=Vector3(side*0.833,0.356,z)
			wheels.append(tire)

func seat(m,side):
	var x=side*0.39
	m.band=2
	m.pad(x,0.58,0.18,0.617,0.159,0.61,0.076,SEAT)
	m.shell([[x,0.55,0.422,0.635,0.229,0.074],[x,1.087,0.548,0.585,0.205,0.082],
		[x,1.207,0.569,0.526,0.196,0.083],[x,1.24,0.569,0.44,0.151,0.066]],SEAT)
	for sign_x in [-1,1]:
		m.rod(Vector3(x+sign_x*0.087,1.213,0.56),Vector3(x+sign_x*0.087,1.312,0.56),0.013,0.013,"acada9")
		m.rod(Vector3(x+sign_x*0.229,0.675,0.341),Vector3(x+sign_x*0.201,1.18,0.472),0.081,0.061,"325559",10)
	m.pad(x,1.376,0.561,0.349,0.201,0.193,0.081,"395f64")
	for j in 6:
		m.pad(x,0.717+j*0.082,0.339+j*0.019,0.395,0.064,0.034,0.016,"567c7c")
	m.band=1

func windscreen(difficulty):
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		for j in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
			var u=(i+j.x)/20.0
			var v=float(j.y)
			var f=u*2-1
			surface.set_uv(Vector2(u,v))
			surface.set_normal(Vector3(-0.084*f,-0.666,0.746).normalized())
			surface.add_vertex(on_glass(f,v))
	surface.index()
	glass=MeshInstance3D.new()
	glass.name="Windshield"
	glass.mesh=surface.commit()
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	if muddy:
		mat.albedo_texture=load("res://baked/mud%d.res"%difficulty)
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold=0.46
		mat.roughness=0.96
	else:
		mat.albedo_color=Color("7295a34a" if home else "8ba4aa0a")
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness=0.32
		if home:
			mat.rim_enabled=true
			mat.rim=0.39
			mat.rim_tint=0.24
	glass.material_override=mat
	add_child(glass)
	if home:
		return
	var streak=QuadMesh.new()
	streak.size=Vector2(0.002,0.021)
	var rain=StandardMaterial3D.new()
	rain.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	rain.albedo_color=Color("d6f1ff55")
	rain.render_priority=1
	streak.material=rain
	drops=MultiMesh.new()
	drops.transform_format=MultiMesh.TRANSFORM_3D
	drops.mesh=streak
	drops.instance_count=96
	var holder=MultiMeshInstance3D.new()
	holder.multimesh=drops
	holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(holder)

func on_glass(f,v):
	return Vector3(f*lerpf(0.743,0.867,v),lerpf(1.527,0.918,v),lerpf(-0.418,-0.967,v)-0.046*(1-f*f))

func rain_on_glass(time,wet):
	drops.visible_instance_count=int(wet*drops.instance_count)
	for j in drops.visible_instance_count:
		var f=fposmod(j*1.13451,1.92)-0.96
		var v=fposmod(j*0.30821+time*(0.73+0.11*(j%4)),0.94)+0.03
		var p=on_glass(f,v)+Vector3(0,-0.002,0.003)
		drops.set_instance_transform(j,Transform3D(Basis.from_euler(Vector3(0.735,0,-0.12)),p))

func cabin(m):
	m.shell([[0,0.635,-0.733,1.633,0.475,0.101],[0,0.833,-0.72,1.703,0.571,0.098],
		[0,0.956,-0.717,1.746,0.563,0.104],[0,0.989,-0.718,1.741,0.544,0.098],
		[0,1.006,-0.739,1.676,0.45,0.068]],"3d4045",5)
	m.pad(0,0.899,-0.436,1.63,0.014,0.027,0.006,"968d7d")
	m.pad(0.409,0.796,-0.435,0.447,0.159,0.024,0.011,TRIM)
	m.pad(0.409,0.839,-0.417,0.107,0.028,0.025,0.012,INK)
	for x in [-0.713,-0.071,0.076,0.724]:
		m.pad(x,0.948,-0.437,0.135,0.092,0.056,0.021,"15171e")
		for j in 5:
			m.pad(x,0.918+j*0.015,-0.409,0.116,0.005,0.008,0.002,"777d82")
		m.pad(x,0.949,-0.403,0.022,0.012,0.009,0.004,"a8a496")
	m.pad(0,0.812,-0.428,0.289,0.128,0.088,0.028,INK)
	m.pad(0,0.833,-0.381,0.158,0.029,0.012,0.005,GOLD)
	for j in 6:
		m.box((j-2.5)*0.03,0.79,-0.38,0.022,0.015,0.015,"989383")
	for side in [-1,1]:
		m.rod(Vector3(side*0.114,0.832,-0.388),Vector3(side*0.114,0.832,-0.366),0.021,0.018,TRIM,14)
	m.pad(0,0.871,-0.381,0.146,0.012,0.018,0.005,"090c12")
	for x in [-0.39,-0.24]:
		m.rod(Vector3(x,0.716,-0.65),Vector3(x,0.505,-0.531),0.013,0.013,"6b6966")
		m.pad(x,0.512,-0.516,0.082,0.126,0.03,0.013,INK)
		for j in 6:
			m.box(x,0.465+0.018*j,-0.498,0.072,0.005,0.007,"636468")
	m.pad(0,0.578,-0.16,0.212,0.247,0.767,0.081,TRIM)
	var stick=Body.new(resolution)
	stick.rod(Vector3.ZERO,Vector3.UP*0.174,0.023,0.013,"87898c")
	stick.pad(0,0.179,0,0.077,0.069,0.077,0.035,INK)
	stick.box(0,0.214,0,0.036,0.003,0.031,"777875")
	lever=stick.put(self)
	lever.position=Vector3(0,0.71,-0.186)
	for side in [-1,1]:
		var blade=Batch.new()
		blade.rod(Vector3.ZERO,Vector3(0.29,0.035,0),0.009,0.008,INK,5)
		blade.box(0.34,0.041,0,0.49,0.012,0.017,"15171a")
		var hinge=Node3D.new()
		add_child(hinge)
		hinge.position=Vector3(-0.305+side*0.397,0.974,-1.023)
		hinge.rotation.x=0.735
		sweep.append(blade.put(hinge))
	instruments(m)
	var rim=Body.new(resolution)
	rim.hoop(Vector3.ZERO,0.193,0.019,"151920",56)
	for side in [-1,1]:
		rim.rod(Vector3(0.049*side,-0.009,0),Vector3(0.188*side,0.012,0),0.031,0.02,INK,10)
		rim.rod(Vector3(0.063*side,-0.005,0.028),Vector3(0.159*side,0.01,0.02),0.008,0.004,"888682")
		rim.rod(Vector3(0.016*side,-0.017,0),Vector3(0.057*side,-0.184,0),0.019,0.012,TRIM,8)
	rim.pad(0,-0.004,0.009,0.154,0.097,0.063,0.031,TRIM)
	rim.rod(Vector3(0,0,0.039),Vector3(0,0,0.044),0.029,0.026,"181d24",18)
	for j in 3:
		rim.box((j-1)*0.01,0,0.046,0.005,0.023-j*0.004,0.002,"d6bf92")
	rim.rod(Vector3(-0.009,0.193,0),Vector3(0.009,0.193,0),0.02,0.02,"cf8f40",12)
	wheel=rim.put(self)
	wheel.position=Vector3(-0.39,0.952,-0.259)
	wheel.rotation.x=-0.32

func instruments(m):
	m.shell([[-0.392,0.902,-0.544,0.501,0.272,0.05],[-0.392,1.045,-0.544,0.476,0.288,0.053],
		[-0.392,1.086,-0.55,0.435,0.253,0.059],[-0.392,1.103,-0.561,0.371,0.221,0.068]],INK)
	var marks=Batch.new()
	var covers=Batch.new()
	for x in [-0.49,-0.302]:
		var center=Vector3(x,0.958,-0.389)
		m.rod(center-Vector3.BACK*0.075,center,0.094,0.091,"090c12",36)
		m.hoop(center,0.09,0.004,"88847b",36)
		covers.rod(center+Vector3.BACK*0.012,center+Vector3.BACK*0.013,0.088,0.088,"748994",32)
		for j in 41:
			var axis=Vector3.LEFT.rotated(Vector3.BACK,0.66-4.46*j/40)
			var p=center+axis*0.082+Vector3.BACK*0.002
			marks.rod(p,p-axis*(0.012 if j%5==0 else 0.006),0.0016 if j%5==0 else 0.00085,0.001,"ff4723" if x>-0.4 and j>=34 else "ffd294",4)
			if j%10==0:
				var number=int(j/10)*(2 if x>-0.4 else 40)
				var digits=str(number)
				for k in digits.length():
					digit(marks,center+axis*0.058+Vector3((k-(digits.length()-1)*0.5)*0.01,0,0.003),int(digits[k]))
		marks.box(x,0.919,-0.386,0.042,0.005,0.002,GOLD)
		m.rod(center,center+Vector3.BACK*0.011,0.009,0.006,"9f8772",12)
	dials.append(marks.put(self))
	var cover=covers.put(self)
	var clear=StandardMaterial3D.new()
	clear.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	# The instrument lenses are backlit. Keep the translucent tint independent
	# of shadow samples through the windscreen at MSAA coverage boundaries.
	clear.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	clear.albedo_color=Color("56728217")
	cover.material_override=clear
	var dial=Batch.new()
	dial.rod(Vector3(0.011,0,0),Vector3(-0.074,0,0),0.0035,0.0017,"ff4822",5)
	needle=dial.put(self)
	needle.position=Vector3(-0.49,0.958,-0.382)
	tach=needle.duplicate()
	add_child(tach)
	tach.position.x=-0.302
	for node in dials+[needle,tach]:
		var glow=StandardMaterial3D.new()
		glow.vertex_color_use_as_albedo=true
		glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		node.material_override=glow

func digit(m,p,n):
	var bits=[63,6,91,79,102,109,125,7,127,111][n]
	for i in 7:
		if bits&(1<<i):
			var x=[0,1,1,0,-1,-1,0][i]
			var y=[2,1,-1,-2,-1,1,0][i]
			m.box(p.x+x*0.003,p.y+y*0.003,p.z,0.006 if x==0 else 0.0014,0.0014 if x==0 else 0.006,0.001,"fff0ca")

func shoulder(i):
	return Vector3(-0.39+0.256*i,0.658,0.135)

func grip(parent,glove,side,lod):
	var hand=MeshInstance3D.new()
	var mat=ShaderMaterial.new()
	mat.resource_local_to_scene=true
	if glove:
		mat.shader=preload("res://grip.gdshader")
		mat.set_shader_parameter("weave",load("res://baked/trim.res"))
		mat.set_shader_parameter("glove",true)
	else:
		mat.shader=preload("res://navigator/skin.gdshader")
		mat.set_shader_parameter("skin",load("res://navigator/hand_Co.jpeg"))
	hand.material_override=mat
	apply_grip_lod(hand,glove,lod)
	parent.add_child(hand)
	hand.scale.x=side
	hand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return hand

func apply_grip_lod(hand,glove,lod):
	var mat:ShaderMaterial=hand.material_override
	if not mat.resource_local_to_scene:
		# Baked scenes made before runtime LOD shared the navigator material.
		mat=mat.duplicate()
		mat.resource_local_to_scene=true
		hand.material_override=mat
	hand.mesh=load("res://%s%d.res"%["glove" if glove else "palm",lod])
	mat.set_shader_parameter("detail",lod>0)
	if not glove:
		mat.set_shader_parameter("relief",load("res://navigator/hand_No.png") if lod>0 else null)
		mat.set_shader_parameter("roughness_map",load("res://navigator/hand_Ro.jpeg") if lod>0 else null)

func sleeve(parent,driver):
	var m=Body.new(resolution)
	m.band=2
	var cloth="253347" if driver else "574a41"
	# The gathered fabric falls asymmetrically over a tapered knit cuff.
	var cuff="16191f" if driver else "41362e"
	var rings=[[0,65],[0.46,60],[0.65,53],[0.7,55],[0.76,47],[0.80,49],
		[0.835,45],[0.86,50],[0.88,47],[0.89,39],[0.9,39],[0.92,38],[0.98,37],[1,36],[1.008,30],[1.004,20]]
	var count=12 if resolution==0 else 20
	var last=[]
	for k in rings.size():
		var row=[]
		var t=float(rings[k][0])
		for j in count:
			var a=j*TAU/count
			var n=Vector3(cos(a),0,-sin(a))
			var bunch=sin(3*a+k*0.6)+0.6*cos(5*a-0.7*k)
			var r=rings[k][1]+(2.6 if k<9 else 0.45)*bunch
			var h=t+(0.009*sin(2*a+k*0.8) if k>1 and k<10 else 0.0)
			row.append(n*r*(0.001 if driver else 0.00088)+Vector3.UP*h)
		if k>0:
			for j in count:
				var q=(j+1)%count
				for corner in [Vector2i(j,1),Vector2i(q,1),Vector2i(q,0),Vector2i(j,1),Vector2i(q,0),Vector2i(j,0)]:
					var i=corner.x
					var p=row[i] if corner.y else last[i]
					var axis=row[i]-last[i]
					var normal=Vector3(p.x,0,p.z).normalized()
					var slope=axis.dot(normal)/maxf(0.001,0.34*axis.y)
					m.vertex(p,(normal-Vector3.UP*slope).normalized(),float(i)/count,float(k+corner.y-1)/rings.size(),cloth if k<10 else cuff)
		last=row
	return m.put(parent)

func reach(arm,elbow,wrist):
	var axis=wrist-elbow
	arm.position=elbow
	arm.basis=Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(1,axis.length(),1))

func occupants(m,driver):
	for i in [-1,1]:
		var palm=grip(wheel,true,i,mini(1,resolution) if driver else 0)
		# Rotate the whole grasp onto the circular rim, just above the spokes.
		palm.rotate_z(i*0.36)
		palm.position=Vector3(0.193*i,0,0).rotated(Vector3.BACK,i*0.36)
		arms.append([sleeve(self,true),palm,shoulder(i)])
	var px=0.39 if driver else -0.39
	m.rod(Vector3(px,0.72,0.17),Vector3(px,1.195,0.19),0.23,0.206,"456561")
	m.rod(Vector3(px,1.19,0.118),Vector3(px,1.445,0.146),0.119,0.139,"bb7952")
	m.rod(Vector3(px,1.352,0.16),Vector3(px,1.49,0.142),0.151,0.116,"412d28")
	var device=Body.new(resolution)
	device.pad(0,0,0,0.31,0.207,0.071,0.032,INK)
	device.box(0,0,0.037,0.27,0.167,0.01,"647665" if driver else INK)
	device.box(0.12,0.125,0,0.021,0.095,0.025,TRIM)
	gps=device.put(self)
	for side in [-1,1]:
		var palm=grip(gps,false,side,0 if driver else mini(1,resolution))
		palm.name="Palm%d"%int(side>0)
		palm.position=Vector3(0.155*side,-0.012-side*0.014,0)
		reach(sleeve(gps,false),Vector3(side*0.269,-0.282,0.39),palm.transform*Vector3(0.046,-0.052,0.046))
	gps.position=Vector3(0.42,1.044,-0.335)
	gps.rotation.x=-0.19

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

func animate(a,wet=0,reduced=false):
	rain_on_glass(a.time,wet)
	wheel.rotation.z=-a.wheel*1.26
	needle.rotation.z=0.66-absf(a.v)*3.6*4.46/160
	tach.rotation.z=0.66-a.rpm*4.46/8000
	lever.rotation.x=lerpf(lever.rotation.x,0.38 if a.gear<0 else -0.15+0.035*a.gear,0.24)
	for wiper in sweep:
		wiper.rotation.z=(0.5-0.5*cos(a.time*5.8))*1.35*smoothstep(0.0,0.4,wet)
	for w in wheels:
		w.rotation.x=-a.s/0.355
		w.rotation.y=-a.wheel*0.38 if w.position.z<0 else 0.0
	for arm in arms:
		var grip_frame=wheel.transform*arm[1].transform
		var wrist=grip_frame*WRIST
		var elbow=arm[2]+Vector3((wrist.x-arm[2].x)*0.14,(wrist.y-0.99)*0.17,0)
		# Bend the wrist towards the moving elbow in mirrored hand space.
		# Only the heel and gauntlet move. All contact points stay on the rim.
		var toward=grip_frame.basis.transposed()*(elbow-wrist).normalized()
		var bend=Vector2(toward.x,toward.y+0.45).limit_length(0.85)*0.021
		arm[1].material_override.set_shader_parameter("bend",bend)
		reach(arm[0],elbow,wrist+grip_frame.basis*Vector3(bend.x,bend.y,0))
	var sway=0.0 if reduced else 0.003*sin(a.time*3)-0.18*a.travel
	gps.position.y=1.044+clampf(sway,-0.008,0.008)
	gps.rotation.z=0 if reduced else -0.12*a.roll

func garage_set(tier=1):
	build(true,true,1,tier)

func workshop():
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
	m.box(0,-0.106,0,18,0.2,15,"55565a")
	m.box(0,2.5,4.7,18,5,0.2,"716e66")
	m.box(-5,2.5,0,0.2,5,14,"524e48")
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
	# Steel frame, inspection lamps and the wall-mounted tool rack.
	m.box(-3.4,0.6,1.24,0.87,1.2,3.4,"853f2b")
	m.box(-3.4,1.22,1.24,0.98,0.08,3.52,"342f2d")
	m.box(-4.88,1.87,1.23,0.1,1.35,3.58,"282d30")
	for k in 12:
		m.box(-4.814,1.36+k*0.094,1.23,0.016,0.011,3.46,"454749")
	for j in 3:
		m.box(-4.8,1.89,-0.54+j*1.77,0.12,1.37,0.038,"777464")
	for z in [-1.17,3.45]:
		m.box(-4.69,2.1,z,0.36,4.2,0.24,"2b3339")
		m.box(-4.5,2.1,z,0.02,4.2,0.062,"79716c")
		m.box(0,3.87,z,10.3,0.34,0.2,"242931")
		m.box(0,3.68,z,10.3,0.05,0.27,"515356")
	for j in 4:
		var z=-0.53+j*0.91
		m.box(-4.84,3.05,z+0.42,0.13,0.85,0.9,"151d26")
		for h in 2:
			m.box(-4.76,2.86+0.38*h,z+0.42,0.02,0.329,0.805,"7195a3" if h else "4b6578")
	m.box(-4.71,2.59,1.23,0.42,0.065,3.62,INK)
	m.box(-4.53,2.54,1.23,0.142,0.063,3.09,"ffe0aa")
	m.box(-4.72,1.11,-2.65,0.36,2.26,2.07,"252930")
	for k in 3:
		m.box(-4.49,0.32+k*0.61,-2.65,0.53,0.056,2.1,"635549")
		for j in 4:
			m.box(-4.41,0.55+k*0.61,-3.3+j*0.37,0.28,0.41,0.29,"6c3731" if j%2 else "555e5e")
	for k in 3:
		m.box(-3.37,1.44,2.44-k*0.21,0.19,0.35,0.146,"375166" if k else "ae522c")
		m.box(-3.37,1.64,2.44-k*0.21,0.06,0.049,0.075,"cac2a9")
	for j in 4:
		m.box(-3.07,1.44,-0.15+j*0.1,0.083,0.36,0.075,"343940")
		m.box(-3.07,1.42,-0.15+j*0.1,0.086,0.14,0.082,"d9b65b")
	for side in [-1,1]:
		for j in 11:
			m.box(side*1.75,0.001,-2.35+j*0.46,0.21,0.008,0.038,"d1a05c")
		m.box(side*2.86,3.36,4.36,0.49,0.6,0.11,"4f4c46")
		for j in 5:
			m.box(side*2.86,3.18+0.086*j,4.27,0.31,0.024,0.1,"171f24")
	m.box(0,3.41,4.33,5.48,0.39,0.32,"3c4548")
	for j in 3:
		m.box(-4.82,3.81+j*0.115,1.25,0.066,0.062,8.29,"302b2b")
	m.box(-3.78,2.04,4.53,1.45,4.07,0.08,"43474a")
	for j in 7:
		m.box(-3.78,0.36+j*0.53,4.461,1.41,0.031,0.09,"302a26")
	for i in 6:
		m.box(-2.946,0.17+i*0.18,1.24,0.044,0.026,3.3,"b3a484")
		m.box(-4.84,1.99,i*0.29,0.12,0.61,0.046,"bcb6ab")
		m.box(-4.84,2.28,i*0.29,0.14,0.09,0.16,"ae6338")
	m.put(self)
