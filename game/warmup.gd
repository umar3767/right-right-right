extends Control
# Exercise the actual Compatibility material variants before a seat is occupied.
# One per frame so the OS handles events during the first driver cache fill.
var fraction=0.0
var english=false

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("10171c"))
	var font=ThemeDB.fallback_font
	var x=roundf(size.x/2)-198
	var y=roundf(size.y/2)
	draw_string(font,Vector2(x,y-20),"RIGHT! RIGHT! RIGHT!",HORIZONTAL_ALIGNMENT_CENTER,396,32,Color("fff5df"))
	draw_rect(Rect2(x,y+6,396,5),Color("45535a"))
	draw_rect(Rect2(x,y+6,396*fraction,5),Color("ffb335"))
	draw_string(font,Vector2(x,y+52),"Preparing the road" if english else "Подготовка трассы",HORIZONTAL_ALIGNMENT_CENTER,396,20,Color("b3c4c7"))

func prepare(lang):
	english=lang==1
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index=10
	await RenderingServer.frame_post_draw
	var viewport=SubViewport.new()
	viewport.size=Vector2i(32,32)
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var camera=Camera3D.new()
	camera.environment=Environment.new()
	camera.environment.fog_enabled=true
	viewport.add_child(camera)
	viewport.add_child(DirectionalLight3D.new())
	var spot=SpotLight3D.new()
	viewport.add_child(spot)
	var probe=MeshInstance3D.new()
	probe.mesh=QuadMesh.new()
	probe.position.z=-1
	viewport.add_child(probe)
	var road=preload("res://world.gd").new()
	add_child(road)
	road.hide()
	road.materials()
	var car=preload("res://car.gd").new()
	viewport.add_child(car)
	car.hide()
	car.build(false,true,1,0)
	var list=[road.tarmac,road.patina,road.sky,road.plants,car.glass.material_override]
	for mesh in car.find_children("*","MeshInstance3D",true,false):
		var mat=mesh.get_active_material(0)
		if mat and not list.has(mat): list.append(mat)
	for i in list.size():
		probe.material_override=list[i]
		fraction=float(i+1)/(list.size()+2)
		queue_redraw()
		await RenderingServer.frame_post_draw
	viewport.free()
	road.free()
