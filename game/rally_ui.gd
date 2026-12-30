extends Control
# Shared drawing and hit geometry for the HUD and the garage.
const GOLD=Color("ffb335")
const PAPER=Color("fff5df")
const DARK=Color("10171c")
const MUTED=Color("b3c4c7")
const SURFACE=Color("26343df5")
const EDGE=Color("45535a")
const MINT=Color("97d8ac")
var app
var hits=[]
var fingers={}
var sliders={}
var selected=-1
var pressed=""
var pressed_until=0.0
var entered=0.0
var last_page=""
var scene=""
var hover=Vector2(-1,-1)
var pointer={}
var safe=Rect2()
var test_safe=Rect2()
var inset=32.0
var panel_width=372.0
var unit=1.0
var top=0.0
var motion=1.0
var font:Font
var bold=FontVariation.new()
var racing=FontVariation.new()
var labels=[]
var measuring=false
var metrics={}
var transition=0.0
var pending={}
var last_focus={}
var focus_op=""
var disabled_ops=[]

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	theme=Theme.new()
	theme.default_font=ThemeDB.fallback_font
	theme.default_font_size=21
	font=theme.default_font
	for face in [bold,racing]:
		face.base_font=font
	bold.variation_embolden=0.56
	racing.variation_embolden=1.41
	theme.set_font("heading","Rally",bold)
	theme.set_color("accent","Rally",GOLD)
	focus_mode=Control.FOCUS_ALL
	grab_focus()

func t(ru,en):
	return en if app.pref.lang else ru

func area():
	safe=Rect2(Vector2.ZERO,size)
	if test_safe.has_area():
		safe=test_safe
	elif OS.has_feature("android"):
		var raw=Rect2(DisplayServer.get_display_safe_area())
		var factor=size/Vector2(DisplayServer.screen_get_size())
		if raw.has_area():
			safe=safe.intersection(Rect2(raw.position*factor,raw.size*factor))
	if not safe.has_area(): safe=Rect2(Vector2.ZERO,size)
	unit=clampf(safe.size.y/540.0,0.82,1.08)
	inset=safe.position.x+clampf(safe.size.x*0.036,30,64)
	panel_width=clampf(safe.size.x*0.303,342,438)
	top=safe.get_center().y-270*unit

func text_at(s,x,y,pt=21,col=PAPER,span=-1,face=null):
	if not face: face=font
	draw_string(face,Vector2(roundf(x),roundf(y)),str(s),HORIZONTAL_ALIGNMENT_CENTER if span>0 else HORIZONTAL_ALIGNMENT_LEFT,span,pt,col)

func caption(s,rect,pt=21,col=PAPER,align=HORIZONTAL_ALIGNMENT_LEFT,face=null):
	if not face: face=font
	var pixels=roundi(pt)
	# Reuse shaped widths for the live instruments. Bound the changing odometer.
	var key=[s,pixels,face==bold]
	if not metrics.has(key):
		if metrics.size()>=384: metrics.clear()
		metrics[key]=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	var width=metrics[key]
	while pixels>14 and width>rect.size.x-1:
		pixels-=1
		width=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	var x=rect.position.x
	if align==HORIZONTAL_ALIGNMENT_CENTER: x+=(rect.size.x-width)/2
	if align==HORIZONTAL_ALIGNMENT_RIGHT: x+=rect.size.x-width
	var y=rect.get_center().y+(face.get_ascent(pixels)-face.get_descent(pixels))/2
	text_at(s,x,y,pixels,col,-1,face)
	if measuring: labels.append([s,rect,width,pixels])

func cut(r,c,bevel=10.0):
	var a=r.position
	var b=r.end
	draw_colored_polygon(PackedVector2Array([a,Vector2(b.x,a.y),b-Vector2(0,bevel),b-Vector2(bevel,0),Vector2(a.x,b.y)]),c)

func line(points,col,width=2.6):
	draw_polyline(PackedVector2Array(points),col,width,true)

func arrow(p,dir,c,w=6.0):
	line([p+Vector2(-dir*w,-w),p+Vector2(dir*w*0.12,0),p+Vector2(-dir*w,w)],c,2.8)

func symbol(key,p,c):
	draw_set_transform(p)
	match key:
		"play","start","retry","resume":
			draw_colored_polygon(PackedVector2Array([Vector2(-7,-10),Vector2(11,0),Vector2(-7,10)]),c)
		"settings":
			for j in 3:
				var y=j*8-8
				var x=[4,-5,1][j]
				draw_line(Vector2(-12,y),Vector2(12,y),c,2,true)
				draw_rect(Rect2(x-2,y-3,4,6),c)
		"records":
			line([Vector2(-8,-10),Vector2(8,-10),Vector2(7,0),Vector2.ZERO+Vector2(0,5),Vector2(-7,0),Vector2(-8,-10)],c)
			for k in [-1,1]:
				line([Vector2(k*8,-7),Vector2(k*13,-7),Vector2(k*12,-2),Vector2(k*6,1)],c,2)
			draw_line(Vector2(0,4),Vector2(0,10),c,3)
			draw_line(Vector2(-7,10),Vector2(7,10),c,3)
		"quit":
			draw_arc(Vector2.ZERO,10,-1.0,PI+1,28,c,2.6,true)
			draw_line(Vector2(0,-12),Vector2.ZERO,c,3)
		"home","back","leave":
			arrow(Vector2(-10,0),-1,c,8)
			draw_line(Vector2(-9,0),Vector2(12,0),c,2.5,true)
		"create","in","out":
			draw_line(Vector2(-10,0),Vector2(10,0),c,3)
			if key!="out": draw_line(Vector2(0,-10),Vector2(0,10),c,3)
		"code":
			for j in 9: draw_rect(Rect2((j%3-1)*9-2,(j/3-1)*9-2,4,4),c)
		"practice","wheel":
			draw_arc(Vector2.ZERO,11,0,TAU,32,c,2.4,true)
			draw_line(Vector2(-10,-2),Vector2(10,-2),c,2.6)
			draw_line(Vector2(0,-2),Vector2(0,10),c,3)
			draw_circle(Vector2(0,-2),3.8,c)
		"pause":
			for i in [-1,1]: draw_rect(Rect2(i*5-2.5,-10,5,20),c)
		"ready","check","OK":
			line([Vector2(-10,0),Vector2(-3,7),Vector2(10,-8)],c,3.3)
		"center":
			draw_arc(Vector2.ZERO,8,0,TAU,28,c,2.5,true)
			for i in 4:
				var v=Vector2.RIGHT.rotated(i*PI/2)
				draw_line(v*5,v*13,c,2.5,true)
		"mapclose","close":
			for i in [-1,1]: draw_line(Vector2(-8,-8*i),Vector2(8,8*i),c,3,true)
		"swap","practice_swap":
			for i in [-1,1]:
				arrow(Vector2(11*i,-5*i),i,c)
				draw_line(Vector2(10,-5*i),Vector2(-10,-5*i),c,2)
		"radio":
			draw_line(Vector2(-11,-7),Vector2(6,-14),c,2,true)
			draw_rect(Rect2(-11,-7,22,16),c,false,2)
			draw_circle(Vector2(-4,1),3.6,c)
			draw_line(Vector2(3,0),Vector2(8,0),c,2)
		"tilt":
			line([Vector2(-12,0),Vector2(6,-10),Vector2(12,1),Vector2(-6,11),Vector2(-12,0)],c)
		"buttons":
			arrow(Vector2(-11,0),-1,c,7)
			arrow(Vector2(11,0),1,c,7)
		"←":
			line([Vector2(-12,0),Vector2(-5,-8),Vector2(12,-8),Vector2(12,8),Vector2(-5,8),Vector2(-12,0)],c)
			for i in [-1,1]: draw_line(Vector2(0,-3*i),Vector2(6,3*i),c,2)
	draw_set_transform(Vector2.ZERO)

func state_key():
	if app.page=="run":
		if app.waiting: return "reconnect"
		if app.paused: return "pause"
		if app.partner_pause: return "partner"
		return "run"
	return app.page

func begin():
	hits.clear()
	labels.clear()
	sliders.clear()
	disabled_ops.clear()
	area()
	var key=state_key()
	if scene!=key:
		scene=key
		entered=app.elapsed
		focus_op=last_focus.get(scene,"")
		selected=-1
		pointer.clear()
		fingers.clear()
	selected=-1
	last_page=app.page
	transition=clampf((app.elapsed-entered)/0.21,0,1)
	motion=1.0 if app.pref.reduced else 1-pow(1-clampf((app.elapsed-entered)/0.19,0,1),3)
	modulate.a=1 if scene=="run" else 0.46+0.54*motion

func enabled(op):
	if pending.get(op,0.0)>app.elapsed: return false
	if app.waiting and op!="home": return false
	if op=="OK": return app.code.length()==6
	if op=="←": return not app.code.is_empty()
	if op.is_valid_int(): return app.code.length()<6
	return true

func active(op):
	return (pressed==op and app.elapsed<pressed_until) or pointer.values().has(op)

func surface(r,op,accent=false,allowed=true,base=SURFACE):
	var on=allowed and enabled(op)
	var focused=on and focus_op==op
	var over=on and r.has_point(hover)
	var down=on and active(op)
	var bg=theme.get_color("accent","Rally") if accent else base
	if down: bg=bg.darkened(0.28)
	elif over or focused: bg=bg.lightened(0.13)
	if not on: bg=Color("192229")
	if not app.pref.reduced and scene!="run" and on:
		var delay=minf(0.35,hits.size()*0.048)
		bg.a*=0.25+0.75*smoothstep(delay,1.0,transition)
	cut(r,bg,minf(11,r.size.y*0.16))
	if focused or down:
		draw_rect(r.grow(-2),PAPER,false,2)
	if on:
		if focused: selected=hits.size()
		var pad=clampf((65-r.size.y)/2,0,3)
		hits.append([r.grow_individual(0,pad,0,pad),op])
	else: disabled_ops.append(op)
	return (DARK if accent else PAPER) if on else Color("93a2a7")

func button(r,s,op,accent=false,icon="",allowed=true,pt=22):
	var c=surface(r,op,accent,allowed)
	var pad=20
	var move=2 if active(op) else 0
	var a=r.position+Vector2(0,move)
	if not icon.is_empty():
		symbol(icon,Vector2(a.x+32,r.get_center().y+move),c)
		pad=61
	if not s.is_empty():
		caption(s,Rect2(a.x+pad,a.y,r.size.x-pad-34,r.size.y),pt,c,HORIZONTAL_ALIGNMENT_LEFT,bold)
		if accent: arrow(r.end-Vector2(18,r.size.y/2-move),1,c,7)

func slot(y,h=57):
	return Rect2(inset,top+y*unit,panel_width,h*unit)

func row(s,y,op,hot=false,icon="",allowed=true,h=57):
	button(slot(y,h),s,op,hot,icon,allowed)

func eyebrow(s,y):
	caption(s,slot(y,30),17,MUTED,HORIZONTAL_ALIGNMENT_LEFT,bold)

func heading(s,y=24):
	caption(s,slot(y,57),34,PAPER,HORIZONTAL_ALIGNMENT_LEFT,bold)
	draw_rect(Rect2(inset,top+(y+61)*unit,48,4),GOLD)

func field(name,value,y,op,editable=true):
	var r=slot(y)
	var c=PAPER
	if editable:
		c=surface(r,op)
		arrow(Vector2(r.end.x-15,r.get_center().y),1,c)
	else: cut(r,Color("1c272d"))
	caption(name,Rect2(r.position+Vector2(16,0),Vector2(r.size.x*0.41,r.size.y)),17,MUTED)
	caption(value,Rect2(r.position+Vector2(r.size.x*0.44,0),Vector2(r.size.x*0.56-36,r.size.y)),21,c,HORIZONTAL_ALIGNMENT_RIGHT,bold)
