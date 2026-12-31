extends RefCounted
var surface=SurfaceTool.new()
var count=0

func _init():
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func add(center,x,y,col):
	for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		surface.set_uv(uv)
		surface.set_color(Color(col))
		surface.add_vertex(center+x*(uv.x-0.5)+y*(uv.y-0.5))
	count+=1

func put(parent):
	var node=MeshInstance3D.new()
	node.name="Halos"
	node.mesh=surface.commit()
	node.material_override=ShaderMaterial.new()
	node.material_override.shader=preload("res://halo.gdshader")
	# Resolve after the gauge lenses, irrespective of transparent object order.
	node.material_override.render_priority=2
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

static func tune(node,tier):
	node.visible=tier>0
	node.material_override.set_shader_parameter("gain",1.0 if tier==2 else 0.68)
