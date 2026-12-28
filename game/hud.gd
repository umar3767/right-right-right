extends Control
const GOLD=Color("ffad46")
const PAPER=Color("f8edd7")
const DARK=Color("14191ef5")
const MUTED=Color("a5bdb5")
const RU=["Лес","Серпантин","Пустыня","Зима","Посёлки","Побережье"]
const EN=["Forest","Mountains","Desert","Winter","Villages","Coast"]
var app
var hits=[]
var fingers={}
var wheel=0.0
var pan=Vector2.ZERO
var zoom=1.0
var big=false
var inset=32.0
var mud=[]
var center=Vector2.ZERO
var radius=86.0
var brake
var accel
var font=ThemeDB.fallback_font

func t(ru,en):
	return en if app.pref.lang else ru

func reset():
	fingers.clear()
	wheel=0
	pan=Vector2.ZERO
	big=false
	zoom=1

func _ready():
	var rng=RandomNumberGenerator.new()
	rng.seed=9123
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 3:
		mud.append(Image.create(114,62,false,Image.FORMAT_RGBA8))
	for y in range(2,41):
		for x in range(3,110):
			var a=Vector2((x-57.0)/45,(y-22.0)/17).length()
			var texture=0.08*sin(x*0.48)+0.08*cos(y*0.74+x*0.32)+rng.randf_range(-0.14,0.14)
			var shade=rng.randf_range(0,0.12)+0.036*sin(x*0.32+y*0.54)
			for i in 3:
				if a+texture<0.82+i*0.121:
					mud[i].set_pixel(x,y,Color("4b3729").lightened(shade))
	for i in 3:
		mud[i]=ImageTexture.create_from_image(mud[i])

func text_at(s,x,y,pt=22,col=PAPER,span=-1):
	draw_string(font,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_CENTER if span>0 else HORIZONTAL_ALIGNMENT_LEFT,span,pt,col)

func button(s,x,y,w,op,accent=false,h=55):
	var rect=Rect2(x,y,w,h)
	draw_rect(rect,GOLD if accent else Color("263137f5"))
	draw_rect(Rect2(x,y+h-3,w,3),Color("00000047"))
	text_at(s,x,y+h*0.5+7,21,DARK if accent else PAPER,w)
	hits.append([rect,op])

func row(s,y,op,hot=false):
	button(s,inset+20,y,338,op,hot)

func label(s,y):
	text_at(s,inset+20,y,22,MUTED)

func area():
	if OS.has_feature("android"):
		var safe=DisplayServer.get_display_safe_area()
		var dims=DisplayServer.screen_get_size()
		inset=maxf(26,maxf(safe.position.x,dims.x-safe.end.x)*size.x/dims.x+12)

func _draw():
	if not app:
		return
	hits.clear()
	area()
	var p=app.page
	var w=size.x
	var h=size.y
	var o=app.pref
	var r=app.snap
	var role=t("Водитель","Driver") if app.driver else t("Штурман","Navigator")
	var loc=t(RU,EN)[app.b]
	var diff=t(["Легко","Обычно","Экстрим"],["Easy","Normal","Extreme"])[app.d]
	if p=="run":
		driving()
		if app.waiting:
			draw_rect(Rect2(0,h/2-46,w,92),DARK)
			text_at(t("Восстанавливаем связь…","Reconnecting…"),0,h/2+8,26,PAPER,w)
		elif app.paused:
			draw_rect(Rect2(0,0,w,h),Color("10141bc9"))
			button(t("Продолжить","Resume"),w/2-155,h/2-68,310,"pause",true)
			button(t("В гараж","Garage"),w/2-155,h/2+4,310,"home")
		return
	if p in ["settings","end"]:
		draw_rect(Rect2(0,0,w,h),Color("111719db"))
	else:
		draw_rect(Rect2(0,0,inset+380,h),Color("11171bdc"))
	var top=(h-540)/2
	draw_set_transform(Vector2(0,top))
	if p=="home":
		for j in 3:
			draw_set_transform(Vector2(inset+13+j*36,78+j*57),-0.045,Vector2(1.15,1))
			text_at("RIGHT!",2,4,58,Color.BLACK)
			text_at("RIGHT!",0,0,58,GOLD if j==2 else PAPER)
		draw_set_transform(Vector2(0,top))
		for i in 4:
			row(t(["Играть","Настройки","Рекорды","Выход"],["Play","Settings","Records","Quit"])[i],240+i*66,["play","settings","records","quit"][i],i==0)
	elif p=="settings":
		var names=t(["Язык","Управление","Нейтраль","Чувствительность","Мёртвая зона","Размер кнопок","Прозрачность","Графика","Разрешение","Камера","Частота","Громкость"],["Language","Steering","Calibrate","Sensitivity","Dead zone","Button size","Opacity","Quality","Resolution","Camera motion","Frame rate","Volume"])
		var vals=[t("Русский","English"),t("Наклон","Tilt") if tilt() else t("Руль","Wheel"),t("Задать","Set") if sensor() else "—",str(o.gain+1),str((o.dead+1)*3)+"%",str(90+o.size*10)+"%",str(35+o.opacity*15)+"%",t(["Низкая","Средняя","Высокая"],["Low","Medium","High"])[o.quality],str(60+o.scale*20)+"%",str(o.shake),str(o.fps),str(o.volume*25)+"%"]
		var half=(w-2*inset)/2
		for i in 12:
			var x=inset+half*(i/6)
			var y=38+i%6*62
			text_at(names[i],x,y+34,20)
			button(vals[i],x+half-212,y,186,"set"+str(i))
		row(t("Назад","Back"),444,"home",true)
	elif p=="play":
		label(t("СОВМЕСТНАЯ ИГРА","CO-OP"),68)
		row(t("Создать комнату","Create room"),92,"create",true)
		row(t("Войти по коду","Join by code"),158,"code")
		row(t("Обучение","Practice"),247,"practice")
		row(t("Назад","Back"),446,"home")
	elif p=="practice" or p=="lobby":
		var local=p=="practice"
		var host=local or r.slot==0
		label(t("ОБУЧЕНИЕ","PRACTICE") if local else t("КОМНАТА   ","ROOM   ")+r.code,52)
		if host:
			row(loc,72,"biome")
			row(diff,136,"diff")
			row(role+"    ⇄",200,"swap")
		else:
			label(loc+"   /   "+diff,110)
			label(role,180)
		if local:
			text_at(t("Поворачивайте руль пальцем.","Drag the wheel to steer.") if app.driver else t("Нажмите на GPS и ведите карту.","Tap the GPS and drag the map."),inset+20,302,18)
			text_at(t("Удерживайте тормоз для R.","Hold brake to reverse.") if app.driver else t("Описывайте дорогу водителю.","Describe the road to the driver."),inset+20,330,18)
			row(t("Начать","Start"),365,"start",true)
		else:
			var n=r.ready.count(true)
			row((t("Готов","Ready") if not r.ready[int(r.slot)] else t("Отменить","Unready"))+"    "+str(n)+"/2",277,"ready",true)
			if app.waiting:
				label(t("Ожидание связи…","Reconnecting…"),380)
			elif n==2 and host:
				row(t("Начать","Start"),348,"start",true)
			else:
				label(t("Ожидание напарника","Waiting for partner"),380)
		row(t("В гараж","Garage"),448,"home")
	elif p=="code":
		label(t("КОД КОМНАТЫ","ROOM CODE"),55)
		text_at(app.code.rpad(6,"_"),inset+20,111,38,GOLD,336)
		for i in 12:
			var key=["1","2","3","4","5","6","7","8","9","←","0","OK"][i]
			button(key,inset+20+i%3*114,140+i/3*68,106,key,key=="OK")
		row(t("Назад","Back"),446,"play")
	elif p=="end":
		label(t("ЗАЕЗД ОКОНЧЕН","RUN OVER"),64)
		text_at("%d " % app.a.dist+t("м","m"),inset+18,144,57,GOLD)
		label(("%.1f "%app.a.time)+t("с","s")+"    /    "+str(int(app.a.top))+t(" км/ч"," km/h"),195)
		label(t("Рекорд   ","Best   ")+str(app.best)+t(" м"," m"),233)
		if app.link:
			row(t("Готов","Ready")+"    "+str(r.ready.count(true))+"/2",263,"ready",true)
			if r.slot==0:
				row(t("Сменить роли","Swap seats")+"   "+role,328,"swap")
				if r.ready.count(true)==2:
					row(t("Повтор","Replay"),393,"start",true)
		else:
			row(t("Ещё раз","Retry"),284,"start",true)
			row(t("Сменить роли","Swap seats"),352,"practice")
		row(t("В гараж","Garage"),463,"home")
	else:
		if p=="records":
			label(t("ЛУЧШИЙ ЗАЕЗД","LONGEST DRIVE"),87)
			text_at(str(app.best)+t(" м"," m"),inset+20,174,51,GOLD)
		elif p=="connect":
			label(t("Соединяемся…","Connecting…"),120)
		else:
			label(t("Связь прервана","Disconnected"),91)
			var errors={"full":t("Комната занята","Room full"),"code":t("Проверьте код","Check the code"),"limit":t("Повторите через минуту","Try again in a minute"),"closed":t("Комната закрыта","Room closed"),"expired":t("Сессия истекла","Session expired")}
			text_at(errors.get(app.error,t("Проверьте интернет","Check your connection")),inset+20,152)
		row(t("Назад","Back"),445,"home")
	for hit in hits:
		hit[0].position.y+=top

func driving():
	var w=size.x
	var h=size.y
	var a=app.a
	var o=app.pref
	if app.sim.road.rain:
		for j in 72:
			var p=Vector2(fposmod(j*119.1,w),fposmod(j*71+app.elapsed*470,h*0.58))
			draw_line(p,p+Vector2(-3,13),Color("d6f1ff73"),1.4)
	if app.driver:
		draw_texture_rect(mud[app.d],Rect2(Vector2.ZERO,size),false)
		var f=0.9+o.size*0.1
		radius=89*f
		center=Vector2(inset+radius+21,h-radius-26)
		var color=Color(1,0.96,0.87,0.35+o.opacity*0.15)
		if not tilt():
			draw_arc(center,radius,0,TAU,48,color,13,true)
			for i in 3:
				draw_line(center,center+Vector2.RIGHT.rotated([0,PI,PI/2][i]+wheel*1.9)*radius,color,11)
			draw_circle(center,25,color)
		accel=Rect2(w-inset-103*f,h-181*f,94*f,151*f)
		brake=Rect2(accel.position.x-124*f,h-150*f,105*f,120*f)
		for rect in [accel,brake]:
			draw_rect(rect,Color(0.11,0.12,0.14,0.44))
			draw_rect(rect,GOLD if gas()==(1 if rect==accel else -1) else color,false,4)
			for j in 5:
				var q=rect.position+Vector2(16,15+j*13)
				draw_line(q,q+Vector2(rect.size.x-32,0),color,4)
			text_at("+" if rect==accel else "− / R",rect.position.x,rect.end.y-16,22,color,rect.size.x)
	else:
		map_view()
	draw_rect(Rect2(w/2-79,12,158,48),DARK)
	text_at(str(int(a.dist))+t(" м"," m"),w/2-78,45,24,PAPER,156)
	button("II",w-inset-66,12,64,"pause")

func map_view():
	var a=app.a
	var r=app.sim.road
	var w=size.x
	var h=size.y
	var pos=app.camera.unproject_position(app.car.gps.global_position)
	var f=h*0.243
	var rect=Rect2(pos-Vector2(0.77,0.45)*f,Vector2(1.54,0.90)*f)
	if big:
		rect=Rect2(w*0.49,h*0.16,w*0.41,h*0.66)
	var ink=Color("253d32")
	draw_rect(rect.grow(9),DARK)
	draw_rect(rect,Color("adc29b"))
	var scale=rect.size.y/116*zoom
	var q=rect.get_center()+Vector2(0,rect.size.y*0.26)+pan
	for branch in [false,true]:
		var prev
		for j in range(-90,141):
			var s=floor(a.s/2)*2+j*2
			var next=q+Vector2(r.center(s,branch)-a.x,a.s-s).rotated(-a.yaw)*scale
			if prev!=null and rect.grow(-4).has_point(next) and rect.grow(-4).has_point(prev):
				draw_line(prev,next,ink,clampf(3*scale,3,8))
			prev=next
	if rect.grow(-14).has_point(q):
		draw_circle(q,11,Color("e2ebb9"))
		draw_colored_polygon(PackedVector2Array([q+Vector2(0,-11),q+Vector2(8,8),q+Vector2(0,5),q+Vector2(-8,8)]),ink)
	hits.append([rect,"map"])
	if big:
		for i in 4:
			button(["−","+","◎","×"][i],rect.end.x+13,rect.position.y+i*68,58,["out","in","center","mapclose"][i])

func gravity_value():
	var g=Input.get_gravity()
	return g if g.length()>1 else Input.get_accelerometer()

func sensor():
	return gravity_value().length()>1

func tilt():
	return app.pref.tilt and sensor()

func steering(dt):
	var o=app.pref
	if tilt():
		var v=gravity_value().normalized().x-o.zero
		var dead=0.03*(o.dead+1)
		var goal=signf(v)*maxf(absf(v)-dead,0)*(1.8+0.62*o.gain)
		wheel=lerpf(wheel,clampf(goal,-1,1),1-exp(-10*dt))
	elif not fingers.values().has("wheel"):
		wheel=move_toward(wheel,0,dt*4)
	return wheel

func gas():
	if fingers.values().has("brake"):
		return -1
	return 1 if fingers.values().has("gas") else 0

func _input(e):
	if e is InputEventScreenDrag:
		match fingers.get(e.index):
			"wheel":
				wheel=clampf(wheel+e.relative.x/radius,-1,1)
			"pan":
				pan=(pan+e.relative).limit_length(size.y*0.45)
		return
	if not e is InputEventScreenTouch:
		return
	if not e.pressed or e.canceled:
		fingers.erase(e.index)
		return
	var p=e.position
	for i in range(hits.size()-1,-1,-1):
		if hits[i][0].has_point(p):
			var op=hits[i][1]
			if op=="map" and big:
				fingers[e.index]="pan"
			else:
				action(op)
			return
	if app.page=="run" and app.driver and not app.paused and not app.waiting:
		if not tilt() and center.distance_to(p)<radius+23:
			fingers[e.index]="wheel"
		elif accel.has_point(p):
			fingers[e.index]="gas"
		elif brake.has_point(p):
			fingers[e.index]="brake"

func action(op):
	var o=app.pref
	if op.begins_with("set"):
		var i=int(op.substr(3))
		var k=o.keys()[i]
		match i:
			1:
				o.tilt=not o.tilt and sensor()
				o.zero=gravity_value().normalized().x
			2:
				o.zero=gravity_value().normalized().x
			10:
				o.fps=90-o.fps
			_:
				o[k]=(int(o[k])+1)%[2,2,2,5,4,3,4,3,3,3,2,5][i]
		app.options()
		return
	match op:
		"quit": get_tree().quit()
		"home": app.home()
		"pause": app.back()
		"create": app.join("create")
		"code":
			app.code=""
			app.page=op
		"OK":
			if app.code.length()==6:
				app.join("join")
		"←": app.code=app.code.left(-1)
		"swap","start","ready","biome","diff":
			var b=(app.b+int(op=="biome"))%6
			var d=(app.d+int(op=="diff"))%3
			if app.link:
				if op in ["biome","diff"]:
					app.link.send("setup",{b=b,d=d})
				else:
					app.link.send(op)
			else:
				app.b=b
				app.d=d
				if op=="swap":
					app.driver=not app.driver
				if op=="start":
					app.ride(randi_range(1,2147483646))
		"map": big=true
		"mapclose":
			big=false
			pan=Vector2.ZERO
		"in": zoom=minf(zoom*1.3,2.7)
		"out": zoom=maxf(zoom/1.3,0.63)
		"center": pan=Vector2.ZERO
		_:
			if op.is_valid_int():
				if app.code.length()<6:
					app.code+=op
			else:
				app.page=op
