extends RefCounted
# Heading-up. Forward (sin yaw, cos yaw) in (x,s) becomes (0,-1).
# Subtract the double-precision station before converting to screen vectors.
const INK=Color("152f20")
const LCD=Color("adc694")
const PALE=Color("f3f5bf")
var rect:Rect2
var anchor:Vector2
var scale:float
var bearing:Vector2
var x:float
var station:float
var road
var samples={}
var band=null

func configure(box:Rect2,pose,level,zoom,offset):
	rect=box
	x=pose.x
	station=pose.s
	bearing=Vector2(cos(pose.yaw),sin(pose.yaw))
	scale=box.size.y/[148.0,116.0,87.0][level]*zoom
	var start=box.position+box.size*Vector2(0.5,0.735)
	anchor=(start+offset).clamp(box.position+Vector2(24,24),box.end-Vector2(24,24))
	return anchor-start

func project(px:float,s:float)->Vector2:
	var dx=px-x
	var dy=station-s
	return anchor+Vector2(dx*bearing.x+dy*bearing.y,dy*bearing.x-dx*bearing.y)*scale

func window(r):
	var current=floori(station/48)
	if road!=r:
		road=r
		samples.clear()
		band=null
	if band==current: return
	band=current
	# Retain overlapping bands during forward and reverse streaming.
	for t in samples.keys():
		if t<current*48-480 or t>current*48+528:
			samples.erase(t)
	for t in range(current*48-480,current*48+529,2):
		if not samples.has(t):
			samples[t]=Vector2(r.x(t),r.fork(t))

# Clip both ends even when neither endpoint is inside the window.
func clip(a:Vector2,b:Vector2,box:Rect2):
	var v=b-a
	var first=0.0
	var last=1.0
	for k in 2:
		if absf(v[k])<0.000001:
			if a[k]<box.position[k] or a[k]>box.end[k]: return []
		else:
			var u=(box.position[k]-a[k])/v[k]
			var w=(box.end[k]-a[k])/v[k]
			first=maxf(first,minf(u,w))
			last=minf(last,maxf(u,w))
			if first>=last: return []
	return [a+first*v,a+last*v]

func paths(r):
	window(r)
	var box=rect.grow(-5)
	# The inverse transform preserves distances. No sample outside the
	# farthest corner plus a segment can contribute to the clipped path.
	var reach=(anchor-rect.position).max(rect.end-anchor)
	var radius=mini(478,ceili(reach.length()/scale)+6)
	var start=floori(station/2)*2
	var lines=[]
	for branch in [false,true]:
		var strip=PackedVector2Array()
		var prev
		var split=false
		for t in range(start-radius/2*2,start+radius+1,2):
			var sample=samples[t]
			if branch and sample.y==0 and not split:
				if strip.size()>1: lines.append(strip)
				strip=PackedVector2Array()
				prev=null
				continue
			if branch and prev==null and sample.y!=0 and samples.has(t-2) and samples[t-2].y==0:
				prev=project(samples[t-2].x,t-2)
			split=sample.y!=0
			var pt=project(sample.x+(sample.y if branch else 0),t)
			if prev!=null:
				if box.has_point(prev) and box.has_point(pt):
					if strip.is_empty(): strip.append(prev)
					strip.append(pt)
				else:
					# Skip pairs wholly outside the same edge.
					if maxf(prev.x,pt.x)<box.position.x or minf(prev.x,pt.x)>box.end.x or maxf(prev.y,pt.y)<box.position.y or minf(prev.y,pt.y)>box.end.y:
						prev=pt
						continue
					var segment=clip(prev,pt,box)
					if not segment.is_empty():
						if strip.is_empty(): strip.append(segment[0])
						strip.append(segment[1])
					if not box.has_point(pt):
						if strip.size()>1: lines.append(strip)
						strip=PackedVector2Array()
			prev=pt
		if strip.size()>1: lines.append(strip)
	return lines

func render(ui,r,large):
	ui.draw_rect(rect.grow(10),Color("0f1716"))
	ui.draw_rect(rect.grow(5),Color("4b5a49"),false,2)
	ui.draw_rect(rect,LCD)
	var step=25*scale
	if step>=12:
		for axis in 2:
			var grid=rect.position[axis]+fposmod(anchor[axis]-rect.position[axis],step)
			while grid<rect.end[axis]:
				var a=rect.position
				var b=rect.end
				a[axis]=grid
				b[axis]=grid
				ui.draw_line(a,b,Color("304c3225"),1)
				grid+=step
	var lines=paths(r)
	var width=clampf(scale*2.5,3.4,7.2)
	for pass_id in 2:
		for line in lines:
			ui.draw_polyline(line,PALE if not pass_id else INK,width+(2.2 if not pass_id else 0.0),true)
	if large:
		var length=10 if scale>5 else 25
		var p=Vector2(rect.position.x+14,rect.end.y-12)
		if anchor.distance_to(p)>maxf(80,length*scale+28):
			ui.draw_rect(Rect2(p-Vector2(5,27),Vector2(maxf(length*scale,48)+10,33)),Color("adc694e8"))
			ui.draw_line(p,p+Vector2.RIGHT*length*scale,INK,3)
			ui.text_at(str(length)+ui.t(" м"," m"),p.x,p.y-6,15,INK)
	# The pivot is the vehicle centre. The tip always points along the body,
	# including reverse, countersteer and lateral slip.
	var f=1.26 if large else 1.0
	var polygon=PackedVector2Array()
	for p in [Vector2(0,-15),Vector2(11,11),Vector2(0,6),Vector2(-11,11)]:
		polygon.append(anchor+p*f)
	ui.draw_circle(anchor,16*f,PALE,true,-1,true)
	ui.draw_colored_polygon(polygon,INK)
	ui.draw_circle(anchor,2.4*f,PALE)
