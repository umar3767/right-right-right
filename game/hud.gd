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
var rain=0.0
var center=Vector2.ZERO
var radius=86.0
var brake
var accel
const SETTINGS=["lang","mode","zero","gain","dead","size","opacity","quality","scale","shake","fps","volume","haptic","reduced","music","station","effects"]
var sliders={}
var left=Rect2()
var right=Rect2()
var selected=-1
var pressed=""
var pressed_until=0.0
var entered=0.0
var last_page=""
var font=ThemeDB.fallback_font

func t(ru,en):
	return en if app.pref.lang else ru

func reset():
	fingers.clear()
	hits.clear()
	sliders.clear()
	selected=-1
	wheel=0
	pan=Vector2.ZERO
	big=false
	zoom=1

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

func text_at(s,x,y,pt=22,col=PAPER,span=-1):
	draw_string(font,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_CENTER if span>0 else HORIZONTAL_ALIGNMENT_LEFT,span,pt,col)

func button(s,x,y,w,op,accent=false,h=55):
	var rect=Rect2(x,y,w,h)
	var disabled=(op=="OK" and app.code.length()!=6) or (op=="←" and app.code.is_empty()) or (op=="set2" and not sensor()) or (app.waiting and op!="home")
	var down=op==pressed and app.elapsed<pressed_until
	var bg=GOLD if accent else Color("263137f5")
	draw_rect(rect,bg.darkened(0.54 if disabled else (0.23 if down else 0)))
	draw_rect(Rect2(x,y+h-2,w,2),Color("00000050"))
	if down or (selected==hits.size() and not disabled):
		draw_rect(rect,PAPER,false,2)
	var pt=21
	while pt>14 and font.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>w-14:
		pt-=1
	text_at(s,x,y+h*0.5+pt*0.34+(2 if down else 0),pt,MUTED if disabled else (DARK if accent else PAPER),w)
	if not disabled:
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
	sliders.clear()
	area()
	var p=app.page
	if p!=last_page:
		last_page=p
		entered=app.elapsed
		selected=-1
	var fade=1.0 if app.pref.reduced else clampf((app.elapsed-entered)/0.16,0,1)
	modulate.a=0.8+0.2*fade if p!="run" else 1.0
	var w=size.x
	var h=size.y
	var o=app.pref
	var r=app.snap
	var role=t("Водитель","Driver") if app.driver else t("Штурман","Navigator")
	var loc=t(RU,EN)[app.b]
	var diff=t(["Легко","Обычно","Сложно"],["Easy","Normal","Hard"])[app.d]
	if p=="run":
		driving()
		if app.waiting or (app.partner_pause and not app.paused):
			hits.clear()
			draw_rect(Rect2(0,h/2-46,w,92),DARK)
			text_at(t("Восстанавливаем связь…","Reconnecting…") if app.waiting else t("Напарник поставил паузу","Partner paused"),0,h/2+8,26,PAPER,w)
			button(t("В гараж","Garage"),w/2-125,h/2+64,250,"home")
		elif app.paused:
			hits.clear()
			draw_rect(Rect2(0,0,w,h),Color("10141bc9"))
			button(t("Продолжить","Resume"),w/2-155,h/2-120,310,"pause",true)
			button(t("Радио ","Radio ")+str(o.music*25)+"%",w/2-155,h/2-51,310,"set14")
			button("►   "+["Transit","Mica","Shore"][o.station],w/2-155,h/2+18,310,"set15")
			button(t("В гараж","Garage"),w/2-155,h/2+88,310,"home")
		return
	if p in ["settings","end"]:
		draw_rect(Rect2(0,0,w,h),Color("111719db"))
	else:
		draw_rect(Rect2(0,0,inset+380,h),Color("11171bdc"))
	var top=(h-540)/2+8*(1-fade)
	draw_set_transform(Vector2(0,top))
	if p=="home":
		for j in 3:
			draw_set_transform(Vector2(inset+13+j*36,top+78+j*57),-0.045,Vector2(1.15,1))
			text_at("RIGHT!",2,4,58,Color.BLACK)
			text_at("RIGHT!",0,0,58,GOLD if j==2 else PAPER)
		draw_set_transform(Vector2(0,top))
		text_at("01    /    CO-OP      •      RALLY",inset+21,220,15,MUTED)
		for i in 4:
			row(t(["Играть","Настройки","Рекорды","Выход"],["Play","Settings","Records","Quit"])[i],240+i*66,["play","settings","records","quit"][i],i==0)
	elif p=="settings":
		var names=t(["Язык","Управление","Нейтраль","Чувствительность","Мёртвая зона","Размер кнопок","Прозрачность","Графика","Разрешение","Камера","Частота","Громкость","Вибрация","Меньше движения","Радио","Станция","Звуки машины"],["Language","Steering","Calibrate","Sensitivity","Dead zone","Button size","Opacity","Quality","Resolution","Camera motion","Frame rate","Master volume","Haptics","Reduced motion","Radio volume","Station","Car sounds"])
		var modes=t(["Руль","Наклон","Кнопки"],["Wheel","Tilt","Buttons"])
		var toggle=t(["Выкл","Вкл"],["Off","On"])
		var vals=[t("Русский","English"),modes[o.mode],t("Задать","Set") if sensor() else "—",str(o.gain+1),str((o.dead+1)*3)+"%",str(90+o.size*10)+"%",str(35+o.opacity*15)+"%",t(["Низкая","Средняя","Высокая"],["Low","Medium","High"])[o.quality],str(60+o.scale*20)+"%",str(o.shake),str(o.fps),str(o.volume*25)+"%",toggle[int(o.haptic)],toggle[int(o.reduced)],str(o.music*25)+"%",["Transit","Mica","Shore"][o.station],str(o.effects*25)+"%"]
		var half=(w-2*inset)/2
		for i in names.size():
			var x=inset+half*(i/9)
			var y=11+i%9*57
			text_at(names[i],x,y+31,19)
			button(vals[i],x+half-176,y,151,"set"+str(i),false,49)
			if i in [11,14,16]:
				var bar=Rect2(x+half-170,y,139,49)
				sliders["set"+str(i)]=bar
				for j in 4:
					draw_rect(Rect2(bar.position.x+35*j,y+41,33,4),GOLD if o[SETTINGS[i]]>j else MUTED.darkened(0.62))
		button(t("Назад","Back"),inset+half,467,half-25,"home",true,49)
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
			var hint=t(["Ведите руль пальцем.","Наклоняйте телефон.","Нажимайте стрелки."],["Drag the wheel to steer.","Tilt your phone.","Press the arrows."])[0 if o.mode==1 and not sensor() else o.mode]
			text_at(hint if app.driver else t("Нажмите на GPS и ведите карту.","Tap the GPS and drag the map."),inset+20,302,18)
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
		label({"crash":t("АВАРИЯ","CRASH"),"roll":t("ПЕРЕВОРОТ","ROLLOVER"),"damage":t("МАШИНА РАЗБИТА","WRECKED")}.get(app.a.reason,t("ЗАЕЗД ОКОНЧЕН","RUN OVER")),64)
		text_at("%d " % app.a.dist+t("м","m"),inset+18,144,57,GOLD)
		label(("%.1f "%app.a.time)+t("с","s")+"    /    "+str(int(app.a.top))+t(" км/ч"," km/h"),195)
		label(t("Рекорд   ","Best   ")+str(app.best)+t(" м"," m"),233)
		if app.link:
			if app.waiting:
				label(t("Ожидание связи…","Reconnecting…"),302)
			else:
				row((t("Отменить","Unready") if r.ready[int(r.slot)] else t("Готов","Ready"))+"    "+str(r.ready.count(true))+"/2",263,"ready",true)
			if r.slot==0 and not app.waiting:
				row(t("Сменить роли","Swap seats")+"   "+role,328,"swap")
				if r.ready.count(true)==2:
					row(t("Повтор","Replay"),393,"start",true)
		else:
			row(t("Ещё раз","Retry"),284,"start",true)
			row(t("Сменить роли","Swap seats"),352,"practice_swap")
		row(t("В гараж","Garage"),463,"home")
	else:
		if p=="records":
			label(t("ЛУЧШИЙ ЗАЕЗД","LONGEST DRIVE"),87)
			text_at(str(app.best)+t(" м"," m"),inset+20,174,51,GOLD)
		elif p=="connect":
			label(t("Соединяемся","Connecting")+".".repeat(1+int(app.elapsed*3)%3),120)
		else:
			label(t("Связь прервана","Disconnected"),91)
			var errors={"version":t("Обновите игру","Update the game"),"bad":t("Ошибка данных","Invalid data"),"full":t("Комната занята","Room full"),"code":t("Проверьте код","Check the code"),"limit":t("Повторите через минуту","Try again in a minute"),"closed":t("Комната закрыта","Room closed"),"expired":t("Сессия истекла","Session expired")}
			text_at(errors.get(app.error,t("Проверьте интернет","Check your connection")),inset+20,152)
		row(t("Назад","Back"),445,"home")
	for hit in hits:
		hit[0].position.y+=top

func driving():
	var w=size.x
	var h=size.y
	var a=app.a
	var o=app.pref
	if app.driver:
		var f=0.9+o.size*0.1
		radius=89*f
		center=Vector2(inset+radius+21,h-radius-26)
		var color=Color(1,0.96,0.87,0.35+o.opacity*0.15)
		if o.mode==2:
			left=Rect2(inset,h-145*f,108*f,113*f)
			right=Rect2(inset+122*f,h-145*f,108*f,113*f)
			for rect in [left,right]:
				draw_rect(rect,Color("10141b80"))
				var sign_x=-1 if rect==left else 1
				var tip=rect.get_center()+Vector2(12*sign_x,0)
				draw_rect(rect,GOLD if wheel*sign_x>0 else color,false,3)
				for j in [-1,1]:
					draw_line(tip,tip+Vector2(-23*sign_x,j*28),color,8,true)
		elif not tilt():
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
		var words=t(["Влево","Вправо","Тише","Стоп"],["Left","Right","Slow","Stop"])
		for j in 4:
			button(words[j],inset+(j%2)*124,h-137+(j/2)*62,115,"warn"+str(j),j==3)
	var gear="R" if a.gear<0 else "D"+str(int(a.gear))
	var readout="%s   %03d "%[gear,roundi(absf(a.v)*3.6)]+t("км/ч","km/h")
	draw_rect(Rect2(inset,12,173,48),DARK)
	text_at(readout,inset,44,22,GOLD,173)
	if a.damage>0:
		var shade=GOLD if a.damage<0.65 else Color("ff745c")
		draw_rect(Rect2(inset,61,173,34),DARK)
		text_at(t("Урон ","Damage ")+str(roundi(a.damage*100))+"%",inset,85,18,shade,173)
	if not app.warning.is_empty() and (app.link or app.elapsed<app.until):
		var idx=["left","right","slow","stop"].find(app.warning)
		if idx>=0:
			draw_rect(Rect2(w/2-95,75,190,56),GOLD)
			text_at(t(["ВЛЕВО","ВПРАВО","ТИШЕ","СТОП"],["LEFT","RIGHT","SLOW","STOP"])[idx],w/2-95,113,27,DARK,190)
	draw_rect(Rect2(w/2-79,12,158,48),DARK)
	text_at(str(int(a.dist))+t(" м"," m"),w/2-78,45,24,PAPER,156)
	button("II",w-inset-66,12,64,"pause")

func map_view():
	var a=app.a
	var r=app.sim.road
	var w=size.x
	var h=size.y
	var device=app.car.gps
	var pos=app.camera.unproject_position(device.to_global(Vector3(0,0,0.042)))
	var f=pos.distance_to(app.camera.unproject_position(device.to_global(Vector3(0.135,0,0.042))))/0.77
	var rect=Rect2(pos-Vector2(0.77,0.45)*f,Vector2(1.54,0.90)*f)
	if big:
		rect=Rect2(w*0.47,h*0.16,w*0.53-inset-86,h*0.66)
	var ink=Color("253d32")
	draw_rect(rect.grow(9),DARK)
	draw_rect(rect,Color("adc29b"))
	var scale=rect.size.y/[148,116,87][app.d]*zoom
	var q=rect.get_center()+Vector2(0,rect.size.y*0.26)+pan
	var grid=25*scale
	if grid>10:
		var x=rect.position.x+fposmod(q.x-rect.position.x,grid)
		var y=rect.position.y+fposmod(q.y-rect.position.y,grid)
		while x<rect.end.x:
			draw_line(Vector2(x,rect.position.y),Vector2(x,rect.end.y),Color("445c491e"),1)
			x+=grid
		while y<rect.end.y:
			draw_line(Vector2(rect.position.x,y),Vector2(rect.end.x,y),Color("445c491e"),1)
			y+=grid
	for branch in [false,true]:
		var prev
		var stride=[2,3,5][app.d]
		var reach=[320,225,135][app.d]
		for j in range(-170,reach+1,stride):
			var s=floor(a.s/stride)*stride+j
			var next=q+Vector2(r.center(s,branch)-a.x,a.s-s).rotated(-a.yaw)*scale
			if prev!=null and rect.grow(-4).has_point(next) and rect.grow(-4).has_point(prev):
				draw_line(prev,next,ink,clampf(3*scale,3,8))
			prev=next
	if app.d==0:
		for k in range(-1,5):
			var rock=r.obstacle(floori(a.s/48)+k)
			if is_finite(rock.x):
				var marker=q+Vector2(rock.x-a.x,a.s-rock.y).rotated(-a.yaw)*scale
				if rect.grow(-5).has_point(marker):
					draw_circle(marker,4,Color("c96736"))
	if rect.grow(-14).has_point(q):
		draw_circle(q,11,Color("e2ebb9"))
		draw_colored_polygon(PackedVector2Array([q+Vector2(0,-11),q+Vector2(8,8),q+Vector2(0,5),q+Vector2(-8,8)]),ink)
	hits.append([rect,"map"])
	if big:
		var length=10 if scale>5 else 25
		var start=Vector2(rect.position.x+16,rect.end.y-14)
		draw_line(start,start+Vector2.RIGHT*length*scale,ink,3)
		text_at(str(length)+t(" м"," m"),start.x,start.y-8,16,ink)
		for i in 4:
			button(["−","+","◎","×"][i],rect.end.x+13,rect.position.y+i*68,58,["out","in","center","mapclose"][i])

func gravity_value():
	var g=Input.get_gravity()
	return g if g.length()>1 else Input.get_accelerometer()

func sensor():
	return gravity_value().length()>1

func tilt():
	return app.pref.mode==1 and sensor()

func steering(dt):
	var o=app.pref
	var keys=int(Input.is_action_pressed("ui_right"))-int(Input.is_action_pressed("ui_left"))
	if keys:
		wheel=move_toward(wheel,keys,dt*(2+o.gain))
	elif tilt():
		var v=gravity_value().normalized().x-o.zero
		var dead=0.03*(o.dead+1)
		var goal=signf(v)*maxf(absf(v)-dead,0)*(1.8+0.62*o.gain)
		wheel=lerpf(wheel,clampf(goal,-1,1),1-exp(-10*dt))
	elif o.mode==2:
		var steer=int(fingers.values().has("right"))-int(fingers.values().has("left"))
		wheel=move_toward(wheel,steer,dt*(2+o.gain))
	elif not fingers.values().has("wheel"):
		wheel=move_toward(wheel,0,dt*4)
	return wheel

func gas():
	if fingers.values().has("brake") or Input.is_action_pressed("ui_down"):
		return -1
	return 1 if fingers.values().has("gas") or Input.is_action_pressed("ui_up") else 0

func _input(e):
	if e is InputEventScreenTouch and (not e.pressed or e.canceled):
		var was=fingers.get(e.index)
		fingers.erase(e.index)
		if e.canceled and was in ["wheel","left","right"]:
			wheel=0
		return
	if not app.focused or app.page!=last_page and not last_page.is_empty():
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			app.back()
		elif not hits.is_empty():
			if e.keycode in [KEY_TAB,KEY_DOWN,KEY_RIGHT,KEY_UP,KEY_LEFT]:
				selected=posmod(selected+(-1 if e.keycode in [KEY_UP,KEY_LEFT] else 1),hits.size())
			elif e.keycode in [KEY_SPACE,KEY_ENTER] and selected>=0 and selected<hits.size():
				action(hits[selected][1])
		return
	if e is InputEventScreenDrag:
		var key=fingers.get(e.index)
		if sliders.has(key):
			var rect=sliders[key]
			var level=clampi(roundi(4*(e.position.x-rect.position.x)/rect.size.x),0,4)
			var setting=SETTINGS[int(key.substr(3))]
			if app.pref[setting]!=level:
				app.pref[setting]=level
				app.options()
			return
		match fingers.get(e.index):
			"wheel":
				wheel=clampf(wheel+e.relative.x/radius*(0.6+app.pref.gain*0.2),-1,1)
			"pan":
				pan=(pan+e.relative).limit_length(size.y*0.45)
		return
	if not e is InputEventScreenTouch:
		return
	selected=-1
	var p=e.position
	for i in range(hits.size()-1,-1,-1):
		if hits[i][0].has_point(p):
			var op=hits[i][1]
			if sliders.has(op):
				fingers[e.index]=op
			if op=="map" and big:
				fingers[e.index]="pan"
			else:
				action(op)
			return
	if app.page=="run" and app.driver and not app.paused and not app.waiting and not app.partner_pause:
		if app.pref.mode==2 and (left.has_point(p) or right.has_point(p)):
			fingers[e.index]="left" if left.has_point(p) else "right"
		elif app.pref.mode!=2 and not tilt() and center.distance_to(p)<radius+23:
			fingers[e.index]="wheel"
		elif accel.has_point(p):
			fingers[e.index]="gas"
		elif brake.has_point(p):
			fingers[e.index]="brake"

func action(op):
	var o=app.pref
	pressed=op
	pressed_until=app.elapsed+0.16
	if o.haptic and OS.has_feature("android") and op!="set12":
		Input.vibrate_handheld(16,0.25)
	if op.begins_with("warn"):
		if app.driver or app.paused or app.partner_pause or app.waiting:
			return
		var kind=["left","right","slow","stop"][int(op.substr(4))]
		if app.link:
			app.link.send("warn",{kind=kind})
		else:
			app.warning=kind
			app.until=app.elapsed+2
		return
	if op.begins_with("set") and op.substr(3).is_valid_int():
		var i=int(op.substr(3))
		var k=SETTINGS[i]
		match i:
			1:
				o.mode=(o.mode+1)%3
				if o.mode==1 and not sensor():
					o.mode=2
				o.zero=gravity_value().normalized().x
			2:
				o.zero=gravity_value().normalized().x
			12,13:
				o[k]=not o[k]
			10:
				o.fps=90-o.fps
			_:
				o[k]=(int(o[k])+1)%[2,3,2,5,4,3,4,3,3,3,2,5,2,2,5,3,5][i]
		app.options()
		return
	match op:
		"quit": get_tree().quit()
		"practice_swap":
			app.home()
			app.driver=not app.driver
			app.page="practice"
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
		"map": big=not app.driver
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
