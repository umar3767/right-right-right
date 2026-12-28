extends Node
var players=[]
var gear=1
var hit=0
static var bank=[]

static func prepare():
	if bank.is_empty():
		for k in 9:
			bank.append(load("res://baked/fx%d.res"%k))

func _ready():
	prepare()
	for k in bank.size():
		var p=AudioStreamPlayer.new()
		p.stream=bank[k]
		p.volume_db=-80
		add_child(p)
		players.append(p)
		if k not in [3,7]:
			p.play()

func mix(a,road,volume):
	var speed=absf(a.v)
	var wet=road.weather(a.s)
	var dirt=1.0-road.grip(a.s)
	var shoulder=smoothstep(3.9,4.8,absf(road.lateral(a.s,a.x)))
	players[0].pitch_scale=clampf(a.rpm/1550,0.58,4.7)
	players[0].volume_linear=volume*(0.13+0.09*a.throttle)
	players[5].pitch_scale=players[0].pitch_scale*0.993
	players[5].volume_linear=volume*(0.06+0.16*a.throttle)
	players[1].volume_linear=volume*speed/50.0
	players[2].volume_linear=volume*(0.16*wet+speed*(0.003+shoulder*0.012))
	players[4].volume_linear=volume*absf(a.slip)*0.95
	players[6].pitch_scale=0.52+speed/22.0
	players[6].volume_linear=volume*minf(0.47,dirt*speed*0.054+absf(a.travel)*7)
	players[8].pitch_scale=road.mix_at([1.2,0.47,0.71,0.59,1.05,0.25],a.s)
	players[8].volume_linear=volume*0.19
	if hit!=a.impact:
		players[3].volume_linear=volume*0.72
		players[3].play()
		hit=a.impact
	if gear!=a.gear:
		players[7].volume_linear=volume*0.38
		players[7].play()
		gear=a.gear
	if volume==0:
		players[3].stop()
		players[7].stop()
