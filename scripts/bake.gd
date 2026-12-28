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
	masks()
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

func save(resource,name):
	var result=ResourceSaver.save(resource,OUT+name+".res",ResourceSaver.FLAG_COMPRESS)
	if result!=OK:
		printerr("FAIL saving ",name)
		quit(1)

func masks():
	var mud=[]
	var rng=RandomNumberGenerator.new()
	rng.seed=9123
	for i in 3:
		mud.append(Image.create(456,248,false,Image.FORMAT_RGBA8))
	for y in range(0,155):
		for x in range(0,456):
			var dx=x-228.0
			var dy=y-84.0
			var a=Vector2(dx/199,dy/68).length()
			var texture=0.049*sin(x*0.134+y*0.12)+0.048*cos(y*0.21+x*0.09)+rng.randf_range(-0.086,0.086)
			var shade=rng.randf_range(0,0.046)+0.017*sin(x*0.032+y*0.17)+0.019*cos(dx*0.12+sin(dy/8))+0.014*cos(Vector2(dx+64,dy-93).length()*0.38+0.8*sin(dx/16))
			for i in 3:
				if a+texture<0.84+i*0.13 or (absf(dy)<36+i*6 and absf(dx)<124+i*24):
					mud[i].set_pixel(x,y,Color("49372b").lightened(shade))
	for i in 3:
		save(ImageTexture.create_from_image(mud[i]),"mud%d"%i)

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
