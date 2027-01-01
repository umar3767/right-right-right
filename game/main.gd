extends Control
const Drive=preload("res://drive.gd")
const Car=preload("res://car.gd")
const World=preload("res://world.gd")
const Sound=preload("res://sound.gd")
const Link=preload("res://link.gd")
const Hud=preload("res://hud.gd")
const POSE_FIELDS=["s","x","v","yaw","wheel","roll","pitch","travel","time","rpm"]
var ui
var camera=Camera3D.new()
var sun=DirectionalLight3D.new()
var env=Environment.new()
var lights
var stage
var car
var world
var audio
var sim
var link
var departing=[]
var snap={}
var a={}
var previous_pose={}
var solo_pose={}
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
var preferences_path="user://road.cfg"
var preferences_error=OK
var preferences_load_error=OK
const DEFAULTS={automatic=true,lang=0,mode=0,zero=0.0,gain=2,dead=1,size=1,opacity=2,quality=1,shake=1,fps=30,volume=3,scale=1,haptic=false,reduced=false,music=2,station=0,effects=3}
var pref=DEFAULTS.duplicate()
var best=0
var trial=false
var partner_pause=false
var pause_retry=0.0
var warning=""
var until=0.0
var radio=preload("res://radio.gd").new()
var slow=0.0
var fallback=false
var head=Vector3.ZERO
var last_impact=0
var kick=0.0
var closing=false
var trace_frame=false
var physics_us=0
var tick_work_us=0
var frame_work_us=0

func restore(config:ConfigFile):
	pref=DEFAULTS.duplicate()
	saved=config
	var limits={lang=1,mode=2,gain=4,dead=3,size=2,opacity=3,quality=2,shake=2,scale=2,volume=4,music=4,station=2,effects=4}
	for k in pref:
		var value=saved.get_value("options",k,pref[k])
		if typeof(value)!=typeof(pref[k]):
			continue
		if limits.has(k) and (value<0 or value>limits[k]):
			continue
		if k=="fps" and value not in [30,60]:
			continue
		if k=="zero" and (not is_finite(value) or absf(value)>1):
			continue
		pref[k]=value
	if saved.has_section_key("options","quality") and not saved.has_section_key("options","automatic"):
		var old=saved.get_value("options","quality")
		pref.automatic=not (old is int and old in [0,1,2])
	var tilt=saved.get_value("options","tilt",false)
	if tilt is bool and tilt and not saved.has_section_key("options","mode"):
		pref.mode=1
	var record=saved.get_value("records","best",0)
	best=maxi(0,record) if record is int else 0

func _ready():
	var startup=Time.get_ticks_usec()/1000.0
	var path=preferences_path
	if OS.has_feature("windows") and not FileAccess.file_exists(path):
		for version in ["040rc3","040rc2","040rc1","Stage04","Stage03","Stage02"]:
			var legacy=OS.get_user_data_dir().get_base_dir().path_join("RightRightRight-%s/road.cfg"%version)
			if FileAccess.file_exists(legacy):
				path=legacy
				break
	var cfg=ConfigFile.new()
	if FileAccess.file_exists(path):
		preferences_load_error=cfg.load(path)
	preferences_error=preferences_load_error
	if preferences_load_error!=OK:
		cfg=ConfigFile.new()
	restore(cfg)
	add_child(radio)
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
	ui.resized.connect(ui.reset)
	apply_options()
	if preferences_error==OK and path!=preferences_path:
		options()
	if get_tree().current_scene==self and OS.has_feature("windows") and DisplayServer.get_name()!="headless":
		await warmup()
	get_tree().auto_accept_quit=false
	home()
	var args=OS.get_cmdline_user_args()
	if get_tree().current_scene==self and OS.has_feature("windows") and ("--rrr-soak" in args or "--rrr-measure" in args):
		ui.set_process_input(false)
		var benchmark=preload("res://benchmark.gd").new()
		benchmark.launch_ms=startup
		add_child(benchmark)
		benchmark.run.call_deferred(self)

func warmup():
	set_process(false)
	set_physics_process(false)
	ui.set_process_input(false)
	ui.hide()
	var loader=preload("res://warmup.gd").new()
	add_child(loader)
	await loader.prepare(pref.lang)
	var selected=Vector2i(b,d)
	# Draw both seats through the live presentation path. The beam first
	# reaches different meshes at dusk than it does in the starting pose.
	for seat in [true,false]:
		driver=seat
		b=0 if seat else 1
		d=2
		ride(503 if seat else 7481)
		paused=true
		loader.fraction=0.94 if seat else 1.0
		loader.queue_redraw()
		world.stream(0,true)
		present_ride(0.0,a)
		await RenderingServer.frame_post_draw
		a.s=243.0
		a.x=sim.road.x(a.s)
		a.yaw=atan(sim.road.slope(a.s))
		a.time=27.0
		world.stream(a.s,true)
		present_ride(0.0,a)
		await RenderingServer.frame_post_draw
	driver=true
	b=selected.x
	d=selected.y
	loader.free()
	ui.show()
	ui.set_process_input(true)
	set_process(true)
	set_physics_process(true)

func _exit_tree():
	if radio:
		radio.stop()
	if link:
		link.send("leave")
		link.ws.poll()
		link.ws.close()

func graphics():
	fallback=false
	slow=0
	if pref.automatic:
		pref.quality=1
		pref.scale=1
	Engine.max_fps=(30 if OS.has_feature("mobile") else 60) if pref.automatic else pref.fps
	get_viewport().scaling_3d_scale=[0.6,0.8,1.0][pref.scale]
	sun.shadow_enabled=pref.quality==2
	sun.directional_shadow_max_distance=42
	render_tier(pref.quality)

func render_tier(tier):
	get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][tier]
	if car: car.set_detail(tier)
	env.adjustment_enabled=tier>0
	env.adjustment_contrast=1.04
	env.adjustment_saturation=0.975
	env.adjustment_brightness=1.015
	if page!="run": env.fog_height_density=0.0

func apply_options():
	if not stage: graphics()
	AudioServer.set_bus_volume_linear(0,pref.volume*0.21)

func options():
	apply_options()
	# A damaged or temporarily unreadable file may still contain recoverable data.
	if preferences_load_error!=OK:
		return preferences_load_error
	for k in pref:
		saved.set_value("options",k,pref[k])
	saved.set_value("records","best",best)
	# Keep the previous file until a complete, verified write is ready to replace it.
	var temporary="%s.%d.tmp"%[preferences_path,OS.get_process_id()]
	preferences_error=saved.save(temporary)
	if preferences_error==OK and FileAccess.get_file_as_string(temporary)!=saved.encode_to_text():
		preferences_error=ERR_FILE_CORRUPT
	if preferences_error==OK:
		preferences_error=DirAccess.rename_absolute(temporary,preferences_path)
	if preferences_error!=OK:
		if FileAccess.file_exists(temporary):
			DirAccess.remove_absolute(temporary)
		push_warning("Preferences could not be saved (%s)"%error_string(preferences_error))
	return preferences_error

func clear_stage():
	previous_pose.clear()
	if stage:
		remove_child(stage)
		stage.queue_free()
	world=null
	audio=null
	lights=null
	stage=Node3D.new()
	add_child(stage)
	car=Car.new()
	stage.add_child(car)
	ui.reset()
	paused=false
	pause_retry=0
	packet=0
	partner_pause=false
	warning=""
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
	car.garage_set(0 if fallback else pref.quality)
	env.fog_height_density=0.0
	env.adjustment_saturation=1.02
	env.adjustment_contrast=1.025
	env.adjustment_brightness=1.01
	camera.near=0.18
	camera.fov=43
	env.ambient_light_color=Color("fff1df")
	env.background_color=Color("343239")
	env.ambient_light_energy=0.43
	env.fog_density=0.017
	env.fog_light_color=Color("534435")
	sun.light_color=Color.WHITE
	sun.light_energy=0.46
	for i in [-1,1]:
		var lamp=OmniLight3D.new()
		lamp.position=Vector3(i*1.6,3.1,-1.2)
		lamp.light_color=Color("ffcc85") if i==-1 else Color("a4d5eb")
		lamp.light_energy=3.2
		lamp.omni_range=6
		stage.add_child(lamp)
	var rim=OmniLight3D.new()
	rim.position=Vector3(-1.3,2.54,2.32)
	rim.light_color=Color("ffb862")
	rim.light_energy=3.27
	rim.omni_range=5.1
	stage.add_child(rim)

func join(op):
	if link:
		return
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
	var tier=0 if fallback else pref.quality
	world.setup(sim.road,tier)
	car.build(false,driver,d,tier)
	render_tier(tier)
	head=Vector3.ZERO
	last_impact=0
	kick=0
	lights=SpotLight3D.new()
	lights.position=Vector3(0,0.81,-2.2)
	lights.rotation.x=-0.052
	lights.light_color=Color("ffeac2")
	lights.spot_range=52
	lights.spot_angle=32
	lights.spot_attenuation=1.4
	lights.spot_angle_attenuation=1.1
	car.add_child(lights)
	audio=Sound.new()
	stage.add_child(audio)
	camera.near=0.035
	camera.fov=66
	update_camera(0.0,a)
	env.fog_density=[0.015,0.012,0.009][pref.quality]
	env.ambient_light_energy=0.83

func end():
	page="end"
	paused=false
	ui.reset()
	if not trial and snap.get("eligible",false) and int(a.dist)>best:
		best=int(a.dist)
		options()
	audio.players[3].volume_linear=0.16*pref.effects
	audio.players[3].play()
	for i in audio.players.size():
		if i!=3:
			audio.players[i].stop()

func sync_pause():
	link.send("pause",{value=paused})
	pause_retry=elapsed+0.6

func _notification(what):
	if not ui or closing:
		return
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()
	elif what==NOTIFICATION_OS_MEMORY_WARNING:
		reduce_load(true)
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		focused=false
		previous_pose.clear()
		AudioServer.set_bus_mute(0,true)
		ui.reset()
		if page=="run":
			paused=true
			if link:
				sync_pause()
				link.ws.poll()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		focused=true
		AudioServer.set_bus_mute(0,false)
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		back()

func back():
	if is_instance_valid(ui.notices_dialog):
		ui.close_notices()
	elif page=="run":
		if waiting or (partner_pause and not paused): return
		if ui.big:
			ui.action("mapclose")
			return
		ui.reset()
		paused=not paused
		previous_pose.clear()
		if link:
			sync_pause()
	elif page=="credits":
		page="settings"
	elif page in ["code","practice"]:
		page="play"
	elif page!="home":
		home()
	else:
		shutdown()

func shutdown():
	if closing:
		return
	closing=true
	set_process(false)
	set_physics_process(false)
	ui.set_process_input(false)
	radio.stop()
	if is_instance_valid(audio):
		for player in audio.players:
			player.stop()
	# Playback stops on the mixer thread. Allow it to drop the active
	# streams before the engine destroys the resource cache.
	await get_tree().create_timer(0.18).timeout
	get_tree().quit()

func _physics_process(dt):
	if page!="run" or waiting or partner_pause or (link and link.lost>0):
		return
	var started=Time.get_ticks_usec() if trace_frame else 0
	var w=0.0
	var gas=0.0
	if not paused and focused and driver:
		w=ui.steering(dt)
		gas=ui.gas()
	if link:
		packet+=dt
		if driver and not paused and focused and packet>=0.05:
			packet=0
			link.send("drive",{w=w,p=gas})
	elif not paused and focused:
		if not driver:
			var target=atan((sim.road.x(a.s+9)-a.x)/9)
			w=clampf((target-a.yaw)*3,-1,1)
			gas=1 if a.v<10 else 0
		sim.control(w,gas)
		for key in POSE_FIELDS:
			previous_pose[key]=a[key]
		previous_pose.tick=a.tick
		sim.step(dt)
		if a.over:
			end()
	if trace_frame: tick_work_us+=Time.get_ticks_usec()-started

func network(dt):
	var m=link.poll(dt)
	if m.has("error"):
		error=m.error
		home()
		page="error"
		return
	if m.is_empty():
		if link.lost>0:
			if not waiting: ui.reset()
			waiting=true
		return
	if page=="run" and m.mode=="run" and m.state.tick<a.tick:
		return
	var recovering=waiting
	var was_blocked=waiting or partner_pause
	snap=m
	waiting=m.wait
	partner_pause=m.paused.size()==2 and m.paused[1-int(m.slot)]
	if was_blocked!=(waiting or partner_pause):
		ui.reset()
	b=int(m.b)
	d=int(m.d)
	driver=m.slot==m.driver
	if m.mode=="lobby":
		page="lobby"
	elif m.mode=="run":
		if page!="run":
			ride(int(m.state.seed))
			paused=not focused
			a=m.state.duplicate()
			waiting=m.wait
			partner_pause=m.paused[1-int(m.slot)]
		if recovering and not waiting:
			a=m.state.duplicate()
			head=Vector3.ZERO
			last_impact=a.impact
		if m.paused[int(m.slot)]!=paused and not m.wait and elapsed>=pause_retry:
			sync_pause()
		warning=m.warn
		for key in ["time","dist","top","tick","impact","over","damage","rpm","gear","throttle","slip"]:
			a[key]=m.state[key]
	elif m.mode=="end" and page!="end":
		if not sim:
			ride(int(m.state.seed))
		a=m.state
		end()

func _process(dt):
	var started=Time.get_ticks_usec() if trace_frame else 0
	elapsed+=dt
	radio.tune(pref.station,pref.music if focused else 0)
	for item in departing.duplicate():
		item[0].poll()
		if elapsed>item[1] or item[0].get_ready_state()==WebSocketPeer.STATE_CLOSED:
			item[0].close()
			departing.erase(item)
	if link:
		network(dt)
	if page in ["run","end"]:
		if page=="run" and link and snap.has("state"):
			for key in ["s","x","v","yaw","wheel","roll","pitch","travel"]:
				a[key]=lerpf(a.get(key,0.0),snap.state.get(key,0.0),1.0 if waiting or partner_pause or paused else 1-exp(-22*dt))
		var pose=render_pose(Engine.get_physics_interpolation_fraction())
		present_ride(dt,pose)
		if page=="run":
			audio.mix(a,sim.road,0 if paused or partner_pause or waiting else pref.effects*0.25)
	else:
		var phase=0.0 if pref.reduced else elapsed*0.24
		var aspect=size.x/maxf(size.y,1)
		camera.fov=rad_to_deg(2*atan(0.704/minf(2.12,aspect)))
		camera.position=Vector3(3.62+0.24*sin(phase),1.76+0.09*cos(phase),-4.77)
		camera.look_at(Vector3(0.99,0.84,0.81))
	if (pref.automatic or pref.fps==60) and page=="run" and not fallback and focused and not waiting and not paused and not partner_pause:
		var threshold=0.041 if Engine.max_fps==30 else 0.022
		slow=maxf(0,slow+(minf(dt,0.1) if dt>threshold else -dt*1.5))
		if slow>4:
			reduce_load()
	ui.refresh()
	if trace_frame:
		physics_us=tick_work_us
		tick_work_us=0
		frame_work_us=Time.get_ticks_usec()-started

func present_ride(dt,pose):
	var r=sim.road
	world.stream(pose.s)
	var rows={}
	var dx=sin(pose.yaw)
	var ds=cos(pose.yaw)
	world.position=Vector3(-pose.x,-r.deck(pose.s,pose.x,rows),pose.s-world.origin)
	car.rotation.y=-pose.yaw
	car.rotation.z=pose.roll+atan((r.deck(pose.s-dx,pose.x+ds,rows)-r.deck(pose.s+dx,pose.x-ds,rows))/2)
	car.position.y=pose.travel
	car.rotation.x=pose.pitch+atan((r.deck(pose.s+2*ds,pose.x+2*dx,rows)-r.deck(pose.s-2*ds,pose.x-2*dx,rows))/4.0)
	update_camera(dt,pose)
	var wet=r.weather(pose.s)
	var tunnel=r.structure(floori(pose.s/48))==2
	if tunnel:
		wet=0.0
	ui.rain=wet
	car.animate(pose,wet,pref.reduced)
	var light=0.5+0.5*cos(pose.time*TAU/360.0)
	car.rear(pose,r,light)
	var sky=Color("192239").lerp(Color("abc5d4").lerp(Color("868f97"),wet),light)
	var warmth=r.mix_at([0.05,0,0.44,0,0.17,0.06],pose.s)
	# Leave headroom for snow and sunlit sand before the LDR target clips.
	var exposure=1.0-light*(1.0-wet*0.65)*r.mix_at([0,0,0.15,0.29,0,0],pose.s)
	sky=sky.lerp(Color("ffe4bf"),warmth*light)
	var tier=world.detail
	env.fog_density=[0.014,0.0105,0.008][tier]+0.004*wet
	env.fog_height=-2.0
	env.fog_height_density=[0.0,0.014,0.024][tier]*(0.45+wet*0.55)
	env.fog_sun_scatter=[0.0,0.055,0.105][tier]*light
	env.adjustment_saturation=0.97+warmth*0.16-wet*0.055
	env.adjustment_contrast=1.013+0.032*light
	env.adjustment_brightness=1.04-0.036*light
	sun.light_color=Color("ffead2").lerp(Color("cad5e7"),wet)
	world.atmosphere(pose,sky,wet,light)
	env.background_color=sky
	env.fog_light_color=sky
	env.ambient_light_color=Color("8b98bc").lerp(Color("fff1df"),light)
	env.ambient_light_energy=(0.47+light*0.36)*exposure
	sun.light_energy=(0.12+light*0.79)*exposure
	lights.light_energy=4.8 if tunnel else 4.8*(1-light)+wet*1.25
	lights.visible=lights.light_energy>0.25
	car.headlights(lights.light_energy)


func reduce_load(memory=false):
	fallback=true
	render_tier(0)
	if world:
		world.trim(memory)
	if memory:
		ui.metrics.clear()
		ui.gps.samples.clear()
		ui.gps.band=null
	get_viewport().scaling_3d_scale=0.6
	sun.shadow_enabled=false
	Engine.max_fps=30

func render_pose(fraction):
	if link or paused or not focused or page!="run" or not is_physics_processing() or previous_pose.get("tick",-2)!=a.tick-1:
		return a
	for key in POSE_FIELDS:
		solo_pose[key]=lerpf(previous_pose[key],a[key],fraction)
	solo_pose.gear=a.gear
	return solo_pose

func update_camera(dt,pose):
	if last_impact!=a.impact:
		last_impact=a.impact
		kick=0.014
	kick*=exp(-10*dt)
	var motion=0.0 if pref.reduced else pref.shake*0.72
	var bump=sin(pose.s*1.2)*minf(absf(pose.v)*0.00016,0.004)
	var target=Vector3(-pose.roll*0.22,bump-pose.travel*0.37,pose.pitch*0.58)*motion
	head=Vector3.ZERO if pref.reduced else head.lerp(target,1-exp(-10*dt))
	var eye=Vector3(-0.39 if driver else 0.39,1.302,0.262)+head
	var view=Basis.from_euler(Vector3(-0.211+head.z*0.52-kick*motion,0,-head.x*0.76))
	camera.transform=car.transform*Transform3D(view,eye)
