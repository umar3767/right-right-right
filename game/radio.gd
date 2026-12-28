extends AudioStreamPlayer
var current=-1

func tune(station,level):
	volume_linear=level*0.068
	if level==0:
		if playing and not stream_paused:
			stream_paused=true
		return
	if stream_paused:
		stream_paused=false
	if current!=station:
		var tape=load("res://baked/track%d.ogg"%station)
		tape.loop=true
		stream=tape
		current=station
		play()
