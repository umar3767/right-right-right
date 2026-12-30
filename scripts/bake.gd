extends SceneTree
# Rebuild from project root with godot --headless --path game --script ../scripts/bake.gd
const OUT="res://baked/"
const RATE=16000
const PARTS=[
	[104,[38,43,41,36,38,46,43,33],[14,-1,10,9,5,-1,7,12,9,5,-1,14,17,16,-1,9]],
	[89,[33,40,38,36,33,31,38,40],[12,19,-1,15,14,10,7,-1,9,-1,15,19,22,19,17,-1]],
	[121,[41,45,43,38,41,36,40,43],[7,5,2,-1,9,14,10,-1,17,-1,14,12,7,9,5,2]]
]
static func hz(note):
	return 440.0*pow(2,(note-69)/12.0)

static func render(index):
	var part=PARTS[index]
	var step=roundi(RATE*30.0/part[0])
	var samples=step*64
	var pcm=PackedByteArray()
	pcm.resize(samples*2)
	var random=RandomNumberGenerator.new()
	random.seed=881+index
	for beat in 64:
		var bar=beat/8
		var root=part[1][bar]
		var tone=part[2][beat%16]
		var bass=TAU*hz(root+(7 if beat%8==6 else 0))
		var lead=TAU*hz(part[1][0]+12+tone+(12 if bar==6 else 0))
		var pad=TAU*hz(root+12)
		for j in step:
			var t=j/float(RATE)
			var held=(beat%8*step+j)/float(RATE)
			var accent=exp(-t*11)
			var fade=minf(1,j/80.0)*minf(1,(step-j)/140.0)
			var noise=random.randf_range(-1,1)
			var v=0.13*(sin(held*pad)+sin(held*pad*1.498))*sin(PI*(beat%8+j/float(step))/8.0)
			v+=0.25*sin(bass*t+0.45*sin(bass*t))*exp(-t*(4 if beat%2==0 else 12))*fade
			if tone>=0:
				v+=0.21*sin(lead*t+sin(lead*t*(index+1))*accent)*exp(-t*6)*fade
			if beat%4==0:
				v+=0.39*sin(t*330+10*(1-exp(-t*55)))*exp(-t*19)
			if beat%4==2:
				v+=(0.18*noise+0.09*sin(1180*t))*exp(-t*24)
			v+=noise*exp(-t*76)*(0.09 if beat%2 else 0.035)
			pcm.encode_s16((beat*step+j)*2,int(clampf(v,-1,1)*30000))
	return pcm


func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	if "--models-only" in OS.get_cmdline_user_args():
		quit(models())
		return
	preload("landscape.gd").new().bake(self)
	if "--landscape-only" in OS.get_cmdline_user_args():
		quit()
		return
	masks()
	if models()!=0:
		quit(1)
		return
	effects()
	for i in 3:
		var path=ProjectSettings.globalize_path(OUT+"track%d"%i)
		var pcm=FileAccess.open(path+".pcm",FileAccess.WRITE)
		pcm.store_buffer(render(i))
		pcm.close()
		var log=[]
		var status=OS.execute("ffmpeg",["-hide_banner","-loglevel","error","-y","-f","s16le","-ar",str(RATE),"-ac","1","-i",path+".pcm","-c:a","libvorbis","-q:a","5",path+".ogg"],log,true)
		DirAccess.remove_absolute(path+".pcm")
		if status!=0:
			printerr("FAIL ffmpeg ",log)
			quit(1)
			return
	print("Baked original surfaces, nine effects and three radio tracks")
	quit()

func models():
	for key in ["garage","driver0","driver1","navigator0","navigator1"]:
		var car=preload("res://car.gd").new()
		car.construct(key=="garage",key.begins_with("driver"),0 if key.ends_with("0") else 1)
		var model=Node3D.new()
		model.name="Model"
		for child in car.get_children():
			car.remove_child(child)
			model.add_child(child)
		for node in model.find_children("*","",true,false):
			node.owner=model
		car.free()
		var scene=PackedScene.new()
		var err=scene.pack(model)
		model.free()
		if err==OK: err=ResourceSaver.save(scene,OUT+key+".scn",ResourceSaver.FLAG_COMPRESS)
		if err!=OK:
			printerr("FAIL packing ",key," ",err)
			return 1
	print("Baked garage and both seat models")
	return 0

func save(resource,name):
	var result=ResourceSaver.save(resource,OUT+name+".res",ResourceSaver.FLAG_COMPRESS)
	if result!=OK:
		printerr("FAIL saving ",name)
		quit(1)

func masks():
	var rng=RandomNumberGenerator.new()
	rng.seed=9123
	var clay=FastNoiseLite.new()
	clay.seed=7201
	clay.frequency=0.012
	clay.fractal_octaves=5
	var masks=[]
	for i in 3:
		masks.append(Image.create(768,384,false,Image.FORMAT_RGBA8))
	for y in 384:
		for x in 768:
			var patch=clay.get_noise_2d(x,y)
			var grit=clay.get_noise_2d(x*5,y*5)
			var run=clay.get_noise_2d(x*8,y*0.85)
			var arc=Vector2(x-206,y-424).length()+grit*2
			var wiped=smoothstep(115,121,arc)*(1-smoothstep(366,371,arc))
			var streak=wiped*(0.054+0.019*sin(arc*0.52)+0.013*cos(arc*2.1))
			var grain=rng.randf_range(-0.034,0.034)
			var value=0.34+patch*0.34+grit*0.14+run*0.075+grain+streak
			var edge=minf(minf(x,767-x)*1.25,minf(y,383-y))
			# Only the upper seal can have pinholes. Lower, forward sightlines
			# and the centre of the screen stay solid at every difficulty.
			var depth=edge+patch*23+grit*13+run*8+grain*240
			var c=Color("291d19").lerp(Color("c19a68"),clampf(value,0,1))
			if grit+run*0.38>0.39:
				c=c.darkened(0.23)
			for i in 3:
				if y<98 and depth<32-i*10:
					continue
				masks[i].set_pixel(x,y,c.darkened(0.32*(1-smoothstep(8,48,depth))))
	# Fine pebbled vinyl, brushed trim and upholstery in three padded bands.
	var atlas=Image.create(256,384,false,Image.FORMAT_RGB8)
	for y in 384:
		for x in 256:
			var v=rng.randf_range(0.79,1.0)
			if y>=256:
				v-=0.085*sin(x*1.47+y*0.84)
			elif y>=128:
				v=0.95+0.03*sin(y*2.12)+0.02*clay.get_noise_2d(x,y*30)
			atlas.set_pixel(x,y,Color(v,v,v))
	atlas.generate_mipmaps()
	save(ImageTexture.create_from_image(atlas),"trim")
	for i in 3:
		masks[i].generate_mipmaps()
		save(ImageTexture.create_from_image(masks[i]),"mud%d"%i)

func effects():
	var rng=RandomNumberGenerator.new()
	rng.seed=176
	for k in 9:
		var stream=AudioStreamWAV.new()
		stream.mix_rate=22050
		stream.format=AudioStreamWAV.FORMAT_16_BITS
		var data=PackedByteArray()
		data.resize(44100)
		var low=0.0
		for i in 22050:
			var t=i/22050.0
			var phase=TAU*t*40
			var noise=rng.randf_range(-1,1)
			low=lerpf(low,noise,0.084)
			var v=0.0
			match k:
				0: v=0.41*sin(phase)+0.27*sin(phase*2)+0.14*sin(phase*3)+0.08*noise
				1: v=low
				2: v=noise*0.24
				3: v=(noise*0.50+sin(phase*1.4)*0.43)*exp(-12*t)
				4: v=sin(phase*6+sin(phase))*0.25
				5: v=sin(phase*1.5+0.77*sin(phase))*0.39+low*0.47
				6: v=low*(0.35+0.65*pow(sin(phase*0.45),6))
				7: v=(low+sin(phase*1.78)*0.38)*exp(-36*t)
				8: v=low*(0.6+0.3*cos(TAU*t))+sin(phase*19+sin(TAU*t*7))*0.055*pow(sin(PI*t),24)
			data.encode_s16(i*2,int(clampf(v,-1,1)*30000))
		data.resize(44100+512)
		stream.data=data
		if k not in [3,7]:
			stream.loop_end=22050
			stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		save(stream,"fx%d"%k)
