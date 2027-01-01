extends "res://rally_ui.gd"
const RU=["Лес","Серпантин","Пустыня","Зима","Посёлки","Побережье"]
const EN=["Forest","Mountains","Desert","Winter","Villages","Coast"]
const SETTINGS=["lang","mode","haptic","quality","volume","effects"]
const SIGNALS=["left","right","slow","stop"]
var wheel=0.0
var pan=Vector2.ZERO
var zoom=1.0
var big=false
var rain=0.0
var center=Vector2.ZERO
var radius=86.0
var brake=Rect2()
var accel=Rect2()
var left=Rect2()
var right=Rect2()
var gps=preload("res://gps.gd").new()
var drag_points={}
var before_drag={}
var instruments=[]
var trace_draw=false
var draw_us=0
var notices_dialog:AcceptDialog

func reset():
	# A resize or focus loss can replace the touch-up on Android.
	for key in before_drag:
		app.pref[key]=before_drag[key]
	if before_drag:
		AudioServer.set_bus_volume_linear(0,app.pref.volume*0.21)
	instruments.clear()
	fingers.clear()
	pointer.clear()
	drag_points.clear()
	before_drag.clear()
	hits.clear()
	sliders.clear()
	pending.clear()
	selected=-1
	focus_op=""
	wheel=0
	pan=Vector2.ZERO
	big=false
	zoom=1
	queue_redraw()

# CanvasItem retains its commands between changes. The navigator still
# follows the interpolated pose on every frame.
func refresh():
	if app.driver and state_key()=="run" and scene=="run":
		var a=app.a
		var next=[size,test_safe,app.pref.mode,app.pref.lang,app.pref.size,app.pref.opacity,
			tilt(),wheel,gas(),fingers.values().has("wheel"),a.gear,roundi(absf(a.v)*3.6),
			int(a.dist),a.damage>0,a.damage>=0.65,app.warning,app.elapsed<app.until,
			focus_op,hover,active("pause")]
		if instruments==next: return
		instruments=next
	else:
		instruments.clear()
	queue_redraw()

func _draw():
	if not app: return
	var started=Time.get_ticks_usec() if trace_draw else 0
	begin()
	if app.page=="run":
		if scene=="run": driving()
		else: overlay()
	elif app.page=="settings": settings()
	elif app.page=="credits": credits()
	else: menu()
	if app.preferences_error!=OK:
		var width=minf(470,safe.size.x-24)
		var notice=Rect2(safe.get_center().x-width*0.5,safe.end.y-48,width,36)
		draw_rect(notice,Color("10171bef"))
		caption(t("Не удалось сохранить или загрузить данные","Could not save or load local data"),notice,19,GOLD)
	if trace_draw: draw_us=Time.get_ticks_usec()-started

func menu():
	var r=app.snap
	var edge=inset+panel_width+29
	var tilt=44.0
	var h=size.y
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(edge+tilt,0),Vector2(edge-12,h),Vector2(0,h)]),Color("0c1319ef"))
	draw_line(Vector2(edge+tilt,0),Vector2(edge-12,h),Color("81949d54"),2,true)
	var role=t("Водитель","Driver") if app.driver else t("Штурман","Navigator")
	var loc=t(RU,EN)[app.b]
	var diff=t(["Легко","Обычно","Сложно"],["Easy","Normal","Hard"])[app.d]
	var back=t("Назад","Back")
	var garage=t("В гараж","Garage")
	var start=t("Начать","Start")
	var ready=t("Готов","Ready") if not r.has("ready") or not r.ready[int(r.slot)] else t("Отменить","Unready")
	var n=r.get("ready",[]).count(true)
	match app.page:
		"home":
			for j in 3:
				var scale=minf(unit,panel_width/343.0)
				var slide=0.0 if app.pref.reduced else 1.0-smoothstep(j*0.13,1,transition)
				var x=inset+j*35*scale-24*slide
				var base=Vector2(x,top+(76+61*j)*unit)
				draw_set_transform_matrix(Transform2D(Vector2(scale*1.1,-scale*0.045),Vector2(-0.21*scale,scale),base))
				text_at("RIGHT!",3,5,63,Color("05090bc0"),-1,racing)
				text_at("RIGHT!",0,0,63,GOLD if j==2 else PAPER,-1,racing)
			draw_set_transform(Vector2.ZERO)
			for i in 4:
				var op=["play","settings","records","quit"][i]
				var box=slot(245+i*67,58)
				box.position.x-=11*(1-motion)*(1+i*0.53)
				button(box,t(["Играть","Настройки","Рекорды","Выход"],["Play","Settings","Records","Quit"])[i],op,i==0,op,true,23)
		"play":
			heading(t("Игра","Play"))
			eyebrow(t("ВДВОЁМ","CO-OP"),108)
			row(t("Создать комнату","Create room"),145,"create",true,"create")
			row(t("Войти по коду","Join by code"),212,"code",false,"code")
			eyebrow(t("В ОДИНОЧКУ","SOLO"),294)
			row(t("Тренировка","Practice"),330,"practice",false,"practice")
			row(back,452,"home",false,"back")
		"practice","lobby":
			var local=app.page=="practice"
			var host=local or r.slot==0
			if local:
				heading(t("Тренировка","Practice"),9)
			else:
				caption(t("Комната","Room"),slot(14,49),23,MUTED)
				caption(r.code.substr(0,3)+" "+r.code.substr(3),slot(14,49),34,GOLD,HORIZONTAL_ALIGNMENT_RIGHT,bold)
			field(t("Местность","Terrain"),loc,82,"biome",host)
			field(t("Сложность","Difficulty"),diff,147,"diff",host)
			field(t("Ваша роль","Your role"),role,212,"swap",host)
			if local:
				var hint=t(["Ведите руль пальцем.","Наклоняйте телефон.","Нажимайте стрелки."],["Drag the wheel to steer.","Tilt the phone to steer.","Press the arrows to steer."])[0 if app.pref.mode==1 and not sensor() else app.pref.mode]
				caption(hint if app.driver else t("Коснитесь GPS, чтобы открыть карту.","Tap the GPS to expand the map."),slot(286,28),18,PAPER)
				caption(t("Удерживайте тормоз для заднего хода.","Hold the brake to reverse.") if app.driver else t("Описывайте дорогу водителю.","Describe the road to the driver."),slot(316,28),18,MUTED)
				row(start,373,"start",true,"start")
			else:
				row(ready+"    "+str(n)+"/2",286,"ready",not app.waiting and n<2,"ready")
				if app.waiting: loading(t("Восстанавливаем связь","Reconnecting"),369)
				elif host:
					row(start,358,"start",true,"start",n==2)
				else:
					eyebrow(t("Ожидаем старта","Waiting for the host") if n==2 else t("Ожидаем готовности","Waiting for both players"),370)
			row(back if local else garage,452,"play" if local else "home",false,"back")
		"code":
			heading(t("Код комнаты","Room code"),8)
			var step=(panel_width+6)/6
			for j in 6:
				var r1=Rect2(inset+j*step,top+79*unit,step-6,48*unit)
				var current=j==app.code.length()
				draw_rect(r1,SURFACE if current else Color("1a262d"))
				draw_rect(Rect2(r1.position.x,r1.end.y-3,r1.size.x,3),GOLD if current else EDGE)
				caption(app.code.substr(j,1),r1,30,PAPER,HORIZONTAL_ALIGNMENT_CENTER,bold)
			var stride=(panel_width+9)/3
			for i in 12:
				var key=["1","2","3","4","5","6","7","8","9","←","0","OK"][i]
				var box=Rect2(inset+(i%3)*stride,top+(146+i/3*70)*unit,stride-9,61*unit)
				var c=surface(box,key,key=="OK")
				if key=="←": symbol(key,box.get_center(),c)
				else: caption(key,box,26,c,HORIZONTAL_ALIGNMENT_CENTER,bold)
			row(back,452,"play",false,"back")
		"end":
			var reason={"crash":t("Авария","Crash"),"roll":t("Переворот","Rollover"),"damage":t("Машина разбита","Wrecked")}
			heading(reason.get(app.a.reason,t("Финиш","Finish")),14)
			caption(str(int(app.a.dist))+t(" м"," m"),slot(86,74),56,GOLD,HORIZONTAL_ALIGNMENT_LEFT,bold)
			caption(("%.1f "%app.a.time)+t("с","s")+"    /    "+str(int(app.a.top))+t(" км/ч"," km/h"),slot(161,34),23)
			eyebrow(t("Рекорд   ","Best   ")+str(app.best)+t(" м"," m"),207)
			if app.link:
				if app.waiting: loading(t("Восстанавливаем связь","Reconnecting"),302)
				else:
					row(ready+"    "+str(n)+"/2",254,"ready",n<2,"ready")
					if r.slot==0:
						field(t("Ваша роль","Your role"),role,320,"swap")
						row(t("Повтор","Replay"),386,"start",true,"start",n==2)
					else: eyebrow(role,334)
			else:
				row(t("Ещё раз","Retry"),290,"start",true,"retry")
				row(t("Сменить роли","Swap seats"),358,"practice_swap",false,"swap")
			row(garage,458,"home",false,"home")
		"records":
			heading(t("Рекорды","Records"))
			eyebrow(t("ЛУЧШИЙ СОВМЕСТНЫЙ ЗАЕЗД","BEST CO-OP DRIVE"),153)
			caption(str(app.best)+t(" м"," m") if app.best else "—",slot(190,84),57,GOLD,HORIZONTAL_ALIGNMENT_LEFT,bold)
			if not app.best: eyebrow(t("Пока нет завершённых заездов","No finished runs yet"),290)
			row(back,452,"home",false,"home")
		"connect":
			heading(t("Подключение","Connection"))
			loading(t("Соединяемся","Connecting"),212)
			row(t("Отмена","Cancel"),452,"home",false,"back")
		"error":
			heading(t("Нет связи","Disconnected"))
			var errors={"version":t("Обновите игру","Update the game"),"bad":t("Ошибка данных","Invalid data"),"full":t("Комната занята","Room full"),"code":t("Проверьте код комнаты","Check the room code"),"limit":t("Повторите через минуту","Try again in a minute"),"closed":t("Комната закрыта","Room closed"),"expired":t("Сессия истекла","Session expired")}
			caption(errors.get(app.error,t("Сервер недоступен","Server unavailable")),slot(170,58),23)
			row(back,452,"home",true,"back")

func loading(s,y):
	var box=slot(y,44)
	var p=box.position+Vector2(17,22)
	var angle=0.0 if app.pref.reduced else app.elapsed*4
	draw_arc(p,12,angle,angle+4.7,28,GOLD,3,true)
	caption(s,Rect2(box.position+Vector2(45,0),box.size-Vector2(45,0)),21)

func overlay():
	draw_rect(Rect2(Vector2.ZERO,size),Color("080f15ca"))
	var w=clampf(safe.size.x*0.32,340,430)
	var x=safe.get_center().x-w/2
	var y=safe.get_center().y-160*unit+8*(1-motion)
	cut(Rect2(x-30,y-24,w+60,368*unit),Color("121c23fa"),22)
	draw_rect(Rect2(x-30,y-24,72,4),GOLD)
	var title=t("Пауза","Paused")
	if scene=="reconnect": title=t("Восстанавливаем связь…","Reconnecting…")
	if scene=="partner": title=t("Пауза у напарника","Partner paused")
	caption(title,Rect2(x,y,w,62*unit),30,PAPER,HORIZONTAL_ALIGNMENT_CENTER,bold)
	if scene=="pause":
		button(Rect2(x,y+86*unit,w,62*unit),t("Продолжить","Resume"),"pause",true,"resume")
		button(Rect2(x,y+160*unit,w,62*unit),t("Станция   ","Station   ")+["Transit","Mica","Shore"][app.pref.station],"station",false,"radio")
	else:
		var phase=0.0 if app.pref.reduced else app.elapsed*3
		draw_arc(Vector2(x+w/2,y+149*unit),23,phase,phase+4.8,36,GOLD,4,true)
	button(Rect2(x,y+239*unit,w,61*unit),t("В гараж","Garage"),"home",false,"home")

func section(x,y,w,title):
	caption(title,Rect2(x,top+y*unit,w,32*unit),17,GOLD,HORIZONTAL_ALIGNMENT_LEFT,bold)
	draw_line(Vector2(x,top+(y+40)*unit),Vector2(x+w,top+(y+40)*unit),EDGE,1.5)

func credits():
	draw_rect(Rect2(Vector2.ZERO,size),Color("0b141bf2"))
	var w=minf(safe.size.x-94,1120)
	var x=safe.get_center().x-w/2
	caption(t("Авторы моделей","Model credits"),Rect2(x,top+18*unit,w-220,58*unit),32,PAPER,HORIZONTAL_ALIGNMENT_LEFT,bold)
	button(Rect2(x+w-191,top+18*unit,191,58*unit),t("Назад","Back"),"settings",false,"back")
	section(x,99,w,t("ШТУРМАН","NAVIGATOR"))
	var lines=[
		"Rigged hand  ·  Elena FF (@elenaferfor)",
		"https://sketchfab.com/models/eae97cc2a742413cb5338ab942b12c1e",
		t("Адаптация для игры — поза, зеркальное отражение, материалы и детализация.",
			"Game adaptation includes posing, mirroring, materials and levels of detail."),
		"CC BY-SA 4.0   ·   https://creativecommons.org/licenses/by-sa/4.0/",
		"https://github.com/umar3767/right-right-right/tree/refinement/0.4.0/assets/navigator"
	]
	for i in lines.size():
		caption(lines[i],Rect2(x,top+(153+42*i)*unit,w,40*unit),21,PAPER if i%2==0 else MUTED)
	button(Rect2(x,top+403*unit,minf(w,390),57*unit),t("Лицензии Godot и библиотек","Godot and library licenses"),"notices")

func show_notices():
	if is_instance_valid(notices_dialog): return
	notices_dialog=AcceptDialog.new()
	notices_dialog.title=t("Лицензии Godot и библиотек","Godot and library licenses")
	notices_dialog.exclusive=true
	var text=TextEdit.new()
	text.editable=false
	text.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	text.add_theme_color_override("font_readonly_color",PAPER)
	for file in ["godot-license.txt","godot-copyright.txt"]:
		text.text+=FileAccess.get_file_as_string("res://notices/"+file)+"\n\n"
	notices_dialog.add_child(text)
	add_child(notices_dialog)
	notices_dialog.confirmed.connect(close_notices)
	notices_dialog.canceled.connect(close_notices)
	notices_dialog.popup_centered(Vector2i(minf(safe.size.x-36,900),minf(safe.size.y-36,520)))

func close_notices():
	notices_dialog.hide()
	notices_dialog.queue_free()
	notices_dialog=null

func settings():
	var o=app.pref
	draw_rect(Rect2(Vector2.ZERO,size),Color("0b141bf2"))
	var w=minf(safe.size.x-94,1120)
	var x=safe.get_center().x-w/2
	var half=(w-54)/2
	var second=x+half+54
	var line_height=58*unit
	caption(t("Настройки","Settings"),Rect2(x,top+18*unit,w-220,line_height),35,PAPER,HORIZONTAL_ALIGNMENT_LEFT,bold)
	button(Rect2(x+w-191,top+18*unit,191,line_height),t("Назад","Back"),"home",false,"back")
	section(x,99,half,t("УПРАВЛЕНИЕ","CONTROLS"))
	section(second,99,half,t("ЭКРАН","DISPLAY"))
	var box=Rect2(x,top+158*unit,half,line_height)
	var modes=t(["Руль","Наклон","Кнопки"],["Wheel","Tilt","Buttons"])
	var stride=(half+6)/3
	for i in 3:
		var r=Rect2(x+stride*i,box.position.y,stride-6,line_height)
		var c=surface(r,"mode"+str(i),o.mode==i)
		symbol(["wheel","tilt","buttons"][i],r.position+Vector2(25,r.size.y/2),c)
		caption(modes[i],Rect2(r.position+Vector2(45,0),r.size-Vector2(49,0)),19,c,HORIZONTAL_ALIGNMENT_LEFT,bold)
	box.position.y=top+227*unit
	var color=surface(box,"haptic")
	caption(t("Вибрация","Vibration"),box.grow_individual(-17,0,-120,0),21,color)
	var toggle=Rect2(box.end.x-76,box.get_center().y-13,55,26)
	draw_rect(toggle,GOLD if o.haptic else Color("55646c"))
	draw_rect(Rect2(toggle.position+Vector2(32 if o.haptic else 3,3),Vector2(20,20)),DARK if o.haptic else PAPER)
	if o.mode==1:
		var line=Rect2(x,top+294*unit,half,line_height)
		if sensor():
			button(line,t("Сбросить наклон","Calibrate tilt"),"zero",false,"tilt",true,19)
		else:
			caption(t("Нет датчика наклона. Активен руль.","Tilt unavailable. Wheel active."),line,17,MUTED)
	for i in 2:
		var row_rect=Rect2(second,top+(158+i*69)*unit,half,line_height)
		var ink=surface(row_rect,"set0" if i==0 else "quality")
		var options=t(["Авто","Низкая","Средняя","Высокая"],["Auto","Low","Medium","High"])
		var value=t("Русский","English") if i==0 else options[0 if o.automatic else o.quality+1]
		caption([t("Язык","Language"),t("Графика","Graphics")][i],row_rect.grow_individual(-16,0,-half*0.55,0),21,ink)
		caption(value,row_rect.grow_individual(-half*0.44,0,-43,0),21,ink,HORIZONTAL_ALIGNMENT_RIGHT,bold)
		arrow(Vector2(row_rect.end.x-18,row_rect.get_center().y),1,GOLD,7)
	button(Rect2(second,top+294*unit,half,line_height),t("Авторы моделей","Model credits"),"credits",false,"",true,19)
	section(x,365,w,t("ЗВУК","SOUND"))
	for i in 2:
		var key=["volume","effects"][i]
		var pos=x if i==0 else second
		var bar=Rect2(pos,top+419*unit,half,91*unit)
		var c=surface(bar,key,false,true,Color("19262e"))
		var title=bar.grow_individual(-17,0,-84,-bar.size.y*0.48)
		caption([t("Общая громкость","Master volume"),t("Двигатель и эффекты","Engine and effects")][i],title,20,c)
		caption(str(o[key]*25)+"%",bar.grow_individual(-half+78,0,-16,-bar.size.y*0.48),20,GOLD,HORIZONTAL_ALIGNMENT_RIGHT,bold)
		var start=Vector2(pos+22,bar.end.y-25*unit)
		var span=half-44
		sliders[key]=Rect2(start.x,bar.position.y,span,bar.size.y)
		var knob=start+Vector2.RIGHT*span*o[key]/4.0
		draw_line(start,start+Vector2.RIGHT*span,Color("566774"),6)
		draw_line(start,knob,GOLD,6)
		for k in 5: draw_circle(start+Vector2.RIGHT*k*span/4.0,4,PAPER if k<=o[key] else MUTED)
		draw_rect(Rect2(knob-Vector2(7,12),Vector2(14,24)),PAPER if active(key) else GOLD)

func driving():
	var a=app.a
	var o=app.pref
	var l=safe.position.x+23
	var end=safe.end-Vector2(22,19)
	var y=safe.position.y+14
	if app.driver:
		var f=(0.9+o.size*0.1)*minf(1.05,unit)
		var color=Color(1,0.97,0.87,0.35+o.opacity*0.15)
		radius=85*f
		center=Vector2(l+radius+16,end.y-radius-9)
		if o.mode==2:
			left=Rect2(l,end.y-118*f,110*f,118*f)
			right=Rect2(left.end.x+12,end.y-118*f,110*f,118*f)
			for rect in [left,right]:
				var dir=-1 if rect==left else 1
				var down=dir*wheel>0.01
				cut(rect,Color("10171cc5") if not down else GOLD)
				var p=rect.get_center()+Vector2(dir*10,0)
				line([p+Vector2(-19*dir,-21),p,p+Vector2(-19*dir,21)],DARK if down else color,7)
		elif not tilt():
			var c=GOLD if fingers.values().has("wheel") else color
			draw_circle(center,radius,Color("0b11183a"))
			draw_arc(center,radius,0,TAU,48,Color("0a1216b0"),18,true)
			draw_arc(center,radius,0,TAU,48,c,10,true)
			var turn=wheel*1.9
			for angle in [0.0,PI,PI/2]:
				draw_line(center,center+Vector2.RIGHT.rotated(turn+angle)*radius,c,8,true)
			draw_circle(center,23,DARK,true,-1,true)
			draw_circle(center,20,c,false,3,true)
			draw_arc(center,radius,turn-1.68,turn-1.46,6,GOLD,13,true)
		accel=Rect2(end.x-101*f,end.y-158*f,101*f,158*f)
		brake=Rect2(accel.position.x-126*f,end.y-121*f,111*f,121*f)
		for rect in [accel,brake]:
			var down=gas()==(1 if rect==accel else -1)
			var c=GOLD if down else color
			draw_rect(rect,c)
			draw_rect(rect.grow(-3),Color("202831ea") if down else Color("0c141ad5"))
			var spacing=(rect.size.y-56)/5
			for j in 5:
				var p=rect.position+Vector2(16,15+j*spacing)
				draw_rect(Rect2(p.x,p.y-2,rect.size.x-32,4),c)
		for rect in [accel,brake]:
			var c=GOLD if gas()==(1 if rect==accel else -1) else color
			caption("+" if rect==accel else "− / R",Rect2(rect.position.x,rect.end.y-46,rect.size.x,40),23,c,HORIZONTAL_ALIGNMENT_CENTER,bold)
	else:
		map_view()
		var words=t(["Влево","Вправо","Тише","Стоп"],["Left","Right","Slow","Stop"])
		for j in 4:
			var box=Rect2(l+(j%2)*137,end.y-(2-j/2)*70,128,62)
			var c=surface(box,"warn"+str(j),j==3,true,Color("101b23ec"))
			caption(words[j],box,21,c,HORIZONTAL_ALIGNMENT_CENTER,bold)
	var gear="R" if a.gear<0 else "D"+str(int(a.gear))
	var panel=Rect2(l,y,191,49)
	var distance=Rect2(safe.get_center().x-82,y,164,49)
	draw_rect(distance,Color("0b141bea"))
	draw_rect(panel,Color("0b141bea"))
	draw_rect(Rect2(l,y,48,49),GOLD)
	caption(gear,Rect2(l,y,48,49),21,DARK,HORIZONTAL_ALIGNMENT_CENTER,bold)
	caption("%03d"%roundi(absf(a.v)*3.6),Rect2(l+53,y,72,49),26,PAPER,HORIZONTAL_ALIGNMENT_CENTER,bold)
	caption(t("км/ч","km/h"),Rect2(l+126,y+3,62,46),16,MUTED)
	if a.damage>0:
		var shade=GOLD if a.damage<0.65 else Color("ff8763")
		cut(Rect2(l,y+52,191,32),DARK)
		caption(t("Потеря тяги","Power loss"),Rect2(l+10,y+52,174,32),17,shade)
	var mid=safe.get_center().x
	if not app.warning.is_empty() and (app.link or app.elapsed<app.until):
		var idx=SIGNALS.find(app.warning)
		if idx>=0:
			var alert=Rect2(mid-105,y+57,210,54)
			cut(alert,GOLD)
			caption(t(["ВЛЕВО","ВПРАВО","ТИШЕ","СТОП"],["LEFT","RIGHT","SLOW","STOP"])[idx],alert,25,DARK,HORIZONTAL_ALIGNMENT_CENTER,bold)
	caption(str(int(a.dist))+t(" м"," m"),distance,23,PAPER,HORIZONTAL_ALIGNMENT_CENTER,bold)
	var pause=Rect2(end.x-67,y,67,60)
	var pc=surface(pause,"pause",false,true,Color("0b141bea"))
	symbol("pause",pause.get_center(),pc)

func map_view():
	if app.driver: return
	var device=app.car.gps
	var pos=app.camera.unproject_position(device.to_global(Vector3(0,0,0.042)))
	var f=pos.distance_to(app.camera.unproject_position(device.to_global(Vector3(0.135,0,0.042))))/0.77
	var half=Vector2(0.77,0.45)*f
	var box=Rect2(pos-half,half*2)
	if big:
		var start=safe.position+Vector2(safe.size.x*0.415,100)
		box=Rect2(start,safe.end-start-Vector2(111,44))
	if not box.is_finite() or box.size.x<48 or box.size.y<48: return
	pan=gps.configure(box,app.a,app.d,zoom,pan)
	gps.render(self,app.sim.road,big)
	if focus_op=="map":
		selected=hits.size()
		draw_rect(box.grow(6),GOLD,false,3)
	hits.append([box,"map"])
	if big:
		var stride=minf(80,(box.size.y+16)/4)
		for j in 4:
			var key=["out","in","center","mapclose"][j]
			var rect=Rect2(box.end.x+23,box.position.y+j*stride,65,stride-8)
			var enabled_now=(j!=0 or zoom>0.63) and (j!=1 or zoom<2.7)
			var c=surface(rect,key,false,enabled_now)
			symbol(key,rect.get_center(),c)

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

func target(p):
	for i in range(hits.size()-1,-1,-1):
		if hits[i][0].has_point(p): return hits[i][1]
	return ""

func adjust(key,position):
	var bar=sliders[key]
	var level=clampi(roundi(4*(position.x-bar.position.x)/bar.size.x),0,4)
	if level!=app.pref[key]:
		app.pref[key]=level
		AudioServer.set_bus_volume_linear(0,app.pref.volume*0.21)

func _input(e):
	if e is InputEventMouseMotion:
		hover=e.position
		return
	if e is InputEventScreenTouch and (not e.pressed or e.canceled):
		var op=pointer.get(e.index,"")
		var was=fingers.get(e.index)
		pointer.erase(e.index)
		fingers.erase(e.index)
		drag_points.erase(e.index)
		if e.canceled and was in ["wheel","left","right"]: wheel=0
		if sliders.has(op):
			if e.canceled: app.pref[op]=before_drag.get(op,app.pref[op])
			before_drag.erase(op)
			app.options()
		elif not e.canceled and app.focused and op!="" and target(e.position)==op and enabled(op) and (scene=="" or state_key()==scene):
			action(op)
		return
	if not app.focused or (last_page!="" and app.page!=last_page): return
	if e is InputEventKey:
		key_input(e)
		return
	if e is InputEventScreenDrag:
		var key=pointer.get(e.index,"")
		if sliders.has(key): adjust(key,e.position)
		elif fingers.get(e.index)=="wheel":
			wheel=clampf(wheel+e.relative.x/radius*(0.6+app.pref.gain*0.2),-1,1)
		elif drag_points.has(e.index):
			if drag_points.size()==2:
				var other=drag_points.keys()[0] if drag_points.keys()[1]==e.index else drag_points.keys()[1]
				var d=drag_points[other]
				zoom=clampf(zoom*e.position.distance_to(d)/maxf(8,drag_points[e.index].distance_to(d)),0.63,2.7)
			else: pan+=e.relative
			drag_points[e.index]=e.position
		elif key!="" and target(e.position)!=key: pointer.erase(e.index)
		return
	if not e is InputEventScreenTouch: return
	selected=-1
	focus_op=""
	hover=Vector2(-1,-1)
	var p=e.position
	var op=target(p)
	if op!="":
		if op=="map" and big:
			if drag_points.size()<2: drag_points[e.index]=p
		elif pointer.is_empty() and enabled(op):
			pointer[e.index]=op
			if sliders.has(op):
				before_drag[op]=app.pref[op]
				adjust(op,p)
		return
	if app.page=="run" and app.driver and not app.paused and not app.waiting and not app.partner_pause:
		if app.pref.mode==2 and (left.has_point(p) or right.has_point(p)):
			fingers[e.index]="left" if left.has_point(p) else "right"
		elif app.pref.mode!=2 and not tilt() and center.distance_to(p)<radius+23 and not fingers.values().has("wheel"):
			fingers[e.index]="wheel"
		elif accel.has_point(p): fingers[e.index]="gas"
		elif brake.has_point(p): fingers[e.index]="brake"

func key_input(e):
	if not e.pressed or e.echo: return
	var k=e.keycode
	if k==KEY_ESCAPE:
		app.back()
		return
	if app.page=="code":
		if (k>=KEY_0 and k<=KEY_9) or (k>=KEY_KP_0 and k<=KEY_KP_9):
			action(str(k-KEY_KP_0 if k>=KEY_KP_0 else k-KEY_0))
			focus_op=""
			selected=-1
			return
		if k==KEY_BACKSPACE: action("←"); return
		if k in [KEY_ENTER,KEY_KP_ENTER] and focus_op=="":
			if enabled("OK"): action("OK")
			return
	if hits.is_empty(): return
	if selected>=hits.size(): selected=-1
	var arrows=k in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]
	if arrows and scene=="run" and app.driver: return
	if big and arrows and focus_op=="map":
		pan+=Vector2(int(k==KEY_RIGHT)-int(k==KEY_LEFT),int(k==KEY_DOWN)-int(k==KEY_UP))*32
		return
	if k in [KEY_LEFT,KEY_RIGHT] and focus_op in ["volume","effects","quality","set0","haptic"]:
		action(focus_op,-1 if k==KEY_LEFT else 1)
		return
	if k==KEY_TAB or arrows:
		var step=-1 if e.shift_pressed or k in [KEY_UP,KEY_LEFT] else 1
		var next=posmod(selected+step,hits.size()) if selected>=0 else (0 if step>0 else hits.size()-1)
		if arrows and selected>=0:
			var direction={KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN,KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT}[k]
			var best=INF
			for i in hits.size():
				var d=hits[i][0].get_center()-hits[selected][0].get_center()
				if d.dot(direction)<1: continue
				var score=d.dot(direction)+absf(d.cross(direction))*2
				if score<best:
					next=i
					best=score
		selected=next
		focus_op=hits[selected][1]
		last_focus[scene]=focus_op
	elif k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
		var op=hits[maxi(0,selected)][1]
		if enabled(op): action(op)

func action(op,step=1):
	var o=app.pref
	if not enabled(op): return
	if app.link and op in ["ready","start","swap","biome","diff"]:
		pending[op]=app.elapsed+0.36
	if op in ["pause","station","start","swap","quality","haptic"] and op==pressed and app.elapsed<pressed_until: return
	pressed=op
	pressed_until=app.elapsed+0.14
	if o.haptic and OS.has_feature("android") and op!="haptic":
		Input.vibrate_handheld(16,0.25)
	if op.begins_with("warn"):
		if app.driver or app.paused or app.partner_pause or app.waiting: return
		var kind=SIGNALS[int(op.substr(4))]
		if app.link: app.link.send("warn",{kind=kind})
		else:
			app.warning=kind
			app.until=app.elapsed+2
		return
	if op.begins_with("mode"):
		o.mode=int(op.substr(4))
		if o.mode==1 and sensor(): o.zero=gravity_value().normalized().x
		app.options()
		return
	match op:
		"set0": o.lang=1-o.lang
		"zero": o.zero=gravity_value().normalized().x
		"haptic": o.haptic=not o.haptic
		"quality":
			var choice=posmod((0 if o.automatic else o.quality+1)+step,4)
			o.automatic=choice==0
			o.quality=maxi(0,choice-1)
			o.scale=o.quality
			app.graphics()
		"volume","effects": o[op]=clampi(o[op]+step,0,4)
		"station":
			if app.page!="run" or not app.paused: return
			o.station=(o.station+1)%3
		"set13": o.reduced=not o.reduced
		_:
			dispatch(op)
			return
	app.options()

func dispatch(op):
	match op:
		"quit": app.shutdown()
		"notices": show_notices()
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
		"map": big=not app.driver and app.page=="run"
		"mapclose":
			big=false
			drag_points.clear()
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
