extends "res://mesh.gd"

# Section sweeps for painted sheet metal, vinyl and fabric. Keep each moving
# assembly in a single indexed surface. Atlas bands share the same sampler.
var band=0
var detail=1
static var material:StandardMaterial3D

func _init(quality=1):
	super()
	detail=quality
	if not material:
		material=StandardMaterial3D.new()
		material.vertex_color_use_as_albedo=true
		material.albedo_texture=load("res://baked/trim.res")
		material.roughness=0.69
		material.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(material)

func vertex(p,n,u,v,color):
	st.set_color(Color(color))
	st.set_normal(n)
	st.set_uv(Vector2(u,(band+0.05+0.9*v)/3))
	st.add_vertex(p)

# Each section is [centre x,y,z, width, depth, corner radius].
func shell(rows,color,steps=3):
	var last=[]
	var up=Vector3.UP
	var segments=mini(steps,2) if detail==0 else steps
	for k in rows.size():
		var r=rows[k]
		var center=Vector3(r[0],r[1],r[2])
		var radius=minf(r[5],minf(r[3],r[4])*0.499)
		var row=[]
		for c in 4:
			var base=center+Vector3((1 if c==0 or c==3 else -1)*(r[3]/2-radius),0,(-1 if c<2 else 1)*(r[4]/2-radius))
			for j in segments+1:
				var axis=Vector3.RIGHT.rotated(up,(c+j/float(segments))*PI/2)
				row.append([base+axis*radius,axis])
		for j in row.size():
			var next=(j+1)%row.size()
			var p=row[j][0]
			var q=row[next][0]
			if last:
				var axis=p-last[j][0]
				var other=q-last[next][0]
				var n=(row[j][1]*axis.y-up*axis.dot(row[j][1])).normalized()
				var m=(row[next][1]*other.y-up*other.dot(row[next][1])).normalized()
				var a=j/float(row.size())
				var b=(j+1)/float(row.size())
				var v=k/float(rows.size()-1)
				var w=(k-1)/float(rows.size()-1)
				vertex(p,n,a,v,color)
				vertex(q,m,b,v,color)
				vertex(last[next][0],m,b,w,color)
				vertex(p,n,a,v,color)
				vertex(last[next][0],m,b,w,color)
				vertex(last[j][0],n,a,w,color)
			if k==0 or k==rows.size()-1:
				var normal=up if k else -up
				for pt in [center,q,p] if k else [center,p,q]:
					vertex(pt,normal,0.5+(pt.x-center.x)/r[3],0.5+(pt.z-center.z)/r[4],color)
		last=row

func pad(x,y,z,w,h,d,r,color):
	var b=minf(r*0.52,minf(h*0.34,minf(d,w)*0.22))
	shell([[x,y-h/2,z,w-2*b,d-2*b,r-b],[x,y-h/2+b,z,w,d,r],
		[x,y+h/2-b,z,w,d,r],[x,y+h/2,z,w-2*b,d-2*b,r-b]],color)

# Smooth continuous tube around the dashboard Z axis.
func hoop(center,radius,tube,color,n=40):
	if detail==0:
		n=int(n*0.7)
	for i in n:
		for j in 8:
			for d in [Vector2i(0,0),Vector2i(1,1),Vector2i(1,0),Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]:
				var u=(i+d.x)/float(n)
				var v=(j+d.y)/8.0
				var axis=Vector3.RIGHT.rotated(Vector3.BACK,u*TAU)
				var normal=axis*cos(v*TAU)+Vector3.BACK*sin(v*TAU)
				vertex(center+axis*radius+normal*tube,normal,u,v,color)

func put(parent):
	st.index()
	return super(parent)

