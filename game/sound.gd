extends Node
var players=[]
var gear=0
var hit=0
var fade=0.0
func _ready():
	var rng=RandomNumberGenerator.new()
	rng.seed=176
	for k in 5:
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
			var v=[0.41*sin(phase)+0.27*sin(phase*2)+0.14*sin(phase*3)+0.08*noise,low,noise*0.24,(noise*0.5+sin(phase*1.4)*0.43)*exp(-12*t),sin(phase*6+sin(phase))*0.25][k]
			data.encode_s16(i*2,int(v*30000))
		stream.data=data
		if k!=3:
			stream.loop_end=22050
			stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		var p=AudioStreamPlayer.new()
		p.stream=stream
		p.volume_db=-80
		add_child(p)
		players.append(p)
		if k!=3:
			p.play()

func mix(a,road,load_value):
	var speed=absf(a.v)
	var next=mini(4,int(speed/7))
	players[0].pitch_scale=0.74+speed*0.23/(1+next*0.53)
	players[0].volume_linear=0.15+0.11*maxf(load_value,0)
	players[1].volume_linear=speed/42.0
	players[2].volume_linear=(0.19 if road.rain else 0.0)+speed*(0.018 if absf(road.lateral(a.s,a.x))>4 else 0.004)
	players[4].volume_linear=clampf((absf(a.wheel)*speed-10)/23,0,0.36)
	if next!=gear or hit!=a.impact or (a.over and not is_processing()):
		players[3].volume_linear=0.8 if hit!=a.impact or a.over else 0.23
		players[3].play()
		gear=next
		hit=a.impact
