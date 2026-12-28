extends Control
const Drive=preload("res://drive.gd")
const Car=preload("res://car.gd")
const World=preload("res://world.gd")
const Sound=preload("res://sound.gd")
const Link=preload("res://link.gd")
const Hud=preload("res://hud.gd")
var ui
var camera=Camera3D.new()
var sun=DirectionalLight3D.new()
var env=Environment.new()
var stage
var car
var world
var audio
var sim
var link
var departing=[]
var snap={}
var a={}
var page="home"
var error=""
var code=""
var b=0
var d=1
var driver=true
var paused=false
var waiting=false
var focused=true
var elapsed=0.0
var packet=0.0
var saved=ConfigFile.new()
var pref={lang=0,tilt=false,zero=0.0,gain=2,dead=1,size=1,opacity=2,quality=1,shake=1,fps=30,volume=3,scale=1}
var best=0
var trial=false

func _ready():
	saved.load("user://road.cfg")
	for k in pref:
		pref[k]=saved.get_value("options",k,pref[k])
	best=saved.get_value("records","best",0)
	add_child(camera)
	camera.near=0.035
	camera.far=340
	camera.current=true
	add_child(sun)
	sun.rotation_degrees=Vector3(-52,-32,0)
	var sky=WorldEnvironment.new()
	sky.environment=env
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff1df")
	env.fog_enabled=true
	add_child(sky)
	ui=Hud.new()
	ui.app=self
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	options()
	home()

func options():
	Engine.max_fps=pref.fps
	AudioServer.set_bus_volume_linear(0,pref.volume*0.21)
	get_viewport().scaling_3d_scale=[0.6,0.8,1.0][pref.scale]
	sun.shadow_enabled=pref.quality==2
	sun.directional_shadow_max_distance=42
	for k in pref:
		saved.set_value("options",k,pref[k])
	saved.set_value("records","best",best)
	saved.save("user://road.cfg")

func clear_stage():
	if stage:
		remove_child(stage)
		stage.queue_free()
	stage=Node3D.new()
	add_child(stage)
	car=Car.new()
	stage.add_child(car)
	ui.reset()
	paused=false
	waiting=false

func home():
	if link:
		link.send("leave")
		link.ws.poll()
		departing.append([link.ws,elapsed+2.0])
	link=null
	snap={}
	sim=null
	a={}
	page="home"
	clear_stage()
	car.garage_set()
	camera.fov=42
	env.ambient_light_color=Color("fff1df")
	env.background_color=Color("343239")
	env.ambient_light_energy=0.54
	env.fog_density=0.028
	env.fog_light_color=Color("796651")
	sun.light_energy=0.46
	for i in [-1,1]:
		var lamp=OmniLight3D.new()
		lamp.position=Vector3(i*1.6,3.1,-1.2)
		lamp.light_color=Color("ffcc85") if i==-1 else Color("a4d5eb")
		lamp.light_energy=2.6
		lamp.omni_range=6
		stage.add_child(lamp)

func join(op):
	page="connect"
	snap={}
	link=Link.new()
	link.start(op,code)

func ride(k):
	clear_stage()
	sim=Drive.new(k,b,d)
	trial=not link
	page="run"
	a=sim.state
	world=World.new()
	stage.add_child(world)
	world.setup(sim.road,pref.quality)
	car.build(false,driver)
	audio=Sound.new()
	stage.add_child(audio)
	camera.fov=68
	env.fog_density=[0.015,0.012,0.009][pref.quality]+(0.004 if sim.road.rain else 0.0)
	env.ambient_light_energy=0.83

func end():
	page="end"
	paused=false
	ui.reset()
	if not trial and int(a.dist)>best:
		best=int(a.dist)
		options()
	audio.players[3].volume_linear=0.85
	audio.players[3].play()
	for i in [0,1,2,4]:
		audio.players[i].stop()

func _notification(what):
	if not ui:
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		focused=false
		ui.reset()
		if link:
			link.send("drive",{w=0,p=0})
		if page=="run":
			paused=true
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		focused=true
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		back()

func back():
	if page=="run":
		ui.reset()
		paused=not paused
	elif page!="home":
		home()

func _physics_process(dt):
	if page!="run" or waiting or (link and link.lost>0):
		return
	var w=0.0
	var gas=0.0
	if not paused and focused and driver:
		w=ui.steering(dt)
		gas=ui.gas()
	if link:
		packet+=dt
		if driver and packet>=0.05:
			packet=0
			link.send("drive",{w=w,p=gas})
	elif not paused and focused:
		if not driver:
			var target=atan((sim.road.x(a.s+9)-a.x)/9)
			w=clampf((target-a.yaw)*3,-1,1)
			gas=1 if a.v<10 else 0
		sim.control(w,gas)
		sim.step(dt)
		if a.over:
			end()

func network(dt):
	var m=link.poll(dt)
	if m.has("error"):
		error=m.error
		home()
		page="error"
		return
	if m.is_empty():
		if link.lost>0:
			ui.reset()
			waiting=true
		return
	snap=m
	waiting=m.wait
	if waiting:
		ui.reset()
	b=int(m.b)
	d=int(m.d)
	driver=m.slot==m.driver
	if m.mode=="lobby":
		page="lobby"
	elif m.mode=="run":
		if page!="run":
			ride(int(m.state.seed))
			a=m.state.duplicate()
			waiting=m.wait
		for key in ["time","dist","top","tick","impact","over"]:
			a[key]=m.state[key]
	elif m.mode=="end" and page!="end":
		if not sim:
			ride(int(m.state.seed))
		a=m.state
		end()

func _process(dt):
	elapsed+=dt
	for item in departing.duplicate():
		item[0].poll()
		if elapsed>item[1] or item[0].get_ready_state()==WebSocketPeer.STATE_CLOSED:
			item[0].close()
			departing.erase(item)
	if link:
		network(dt)
	if page in ["run","end"]:
		if page=="run" and link and snap.has("state"):
			for key in ["s","x","v","yaw","wheel","roll"]:
				a[key]=lerpf(a.get(key,0.0),snap.state.get(key,0.0),1-exp(-18*dt))
		var r=sim.road
		world.stream(a.s)
		world.position=Vector3(-a.x,-r.height(a.s),a.s-world.origin)
		car.rotation.y=-a.yaw
		car.rotation.z=a.get("roll",0.0)
		car.rotation.x=atan((r.height(a.s+2)-r.height(a.s-2))/4.0)
		var shake=sin(a.s*1.2)*pref.shake*minf(absf(a.v)*0.00021,0.005)
		camera.transform=car.transform*Transform3D(Basis(Vector3.RIGHT,-0.185+shake),Vector3(-0.39 if driver else 0.39,1.293+shake,0.146))
		car.animate(a)
		var light=0.5+0.5*cos(a.time*TAU/360.0)
		var sky=Color("192239").lerp(Color("a4b5b6") if r.rain else Color("adc9d4"),light)
		env.background_color=sky
		env.fog_light_color=sky
		env.ambient_light_color=Color("8b98bc").lerp(Color("fff1df"),light)
		env.ambient_light_energy=0.47+light*0.36
		sun.light_energy=0.12+light*0.79
		if page=="run":
			audio.mix(a,r,ui.gas() if driver else 0)
	else:
		camera.position=Vector3(3.62+0.32*sin(elapsed*0.24),1.77+0.12*cos(elapsed*0.24),-4.69)
		camera.look_at(Vector3(1.2,0.84,0.81))
	ui.queue_redraw()
