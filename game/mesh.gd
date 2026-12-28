extends RefCounted
# Flat-shaded, vertex-coloured batches. UV density is fixed in metres.
var st=SurfaceTool.new()
var count=0
# Main and alternate centre samples for this road batch.
var lines=[[],[]]
const QUAD=[0,2,1,0,3,2]
const TRIANGLE=[0,2,1]
static var paint: StandardMaterial3D
func _init():
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not paint:
		paint=StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo=true
		paint.cull_mode=BaseMaterial3D.CULL_DISABLED
		paint.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var im=Image.create(128,128,false,Image.FORMAT_RGB8)
		var rng=RandomNumberGenerator.new()
		rng.seed=819
		for y in 128:
			for x in 128:
				var v=rng.randf_range(0.87,1.0)-0.022*sin(TAU*(x+y*3)/128)
				im.set_pixel(x,y,Color(v,v,v))
		im.generate_mipmaps()
		paint.albedo_texture=ImageTexture.create_from_image(im)
	st.set_material(paint)

func face(a,b,c,d,col):
	var norm=(b-a).cross(d-a).normalized()
	if norm.is_zero_approx():
		return
	var u=a.distance_to(b)*0.44
	var v=a.distance_to(d)*0.44
	var uv=[Vector2.ZERO,Vector2(u,0),Vector2(u,v),Vector2(0,v)]
	var pts=[a,b,c,d]
	# Cones, end caps and foliage use coincident last corners.
	for j in TRIANGLE if c==d else QUAD:
		st.set_color(Color(col))
		st.set_normal(norm)
		st.set_uv(uv[j])
		st.add_vertex(pts[j])
	count+=1

func loft(rings,col):
	var prev
	for r in rings:
		var p=Vector3(r[0],r[1],r[2])
		var x=Vector3.RIGHT*r[3]*0.5
		var z=Vector3.BACK*r[4]*0.5
		var row=[p-x-z,p-x+z,p+x+z,p+x-z]
		if prev:
			for j in 4:
				face(prev[j],prev[(j+1)%4],row[(j+1)%4],row[j],col)
		else:
			face(row[3],row[2],row[1],row[0],col)
		prev=row
	face(prev[0],prev[1],prev[2],prev[3],col)

func box(x,y,z,w,h,l,col):
	loft([[x,y-h*0.5,z,w,l],[x,y+h*0.5,z,w,l]],col)

func rod(a:Vector3,b:Vector3,r:float,q:float,col,n=7):
	var axis=(b-a).normalized()
	var side=axis.cross(Vector3.UP if absf(axis.y)<0.96 else Vector3.RIGHT).normalized()
	var f=side
	for i in n:
		var g=side.rotated(axis,TAU*(i+1)/n)
		face(a+r*f,a+r*g,b+q*g,b+q*f,col)
		face(b,b+q*f,b+q*g,b+q*g,col)
		face(a,a+r*g,a+r*f,a+r*f,col)
		f=g

func put(parent):
	var inst=MeshInstance3D.new()
	inst.mesh=st.commit()
	parent.add_child(inst)
	return inst
