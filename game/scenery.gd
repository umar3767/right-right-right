extends "res://mesh.gd"
# One opaque batch, one contiguous road mesh and one cutout atlas per chunk.
var bed=SurfaceTool.new()
var leaves=SurfaceTool.new()
var planted=false
var rows=[]

func _init():
	super()
	bed.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish(tarmac,plants):
	var mesh=st.commit()
	bed.set_material(tarmac)
	bed.commit(mesh)
	if planted:
		leaves.set_material(plants)
		leaves.commit(mesh)
	return mesh

func pavement(a,b):
	for index in QUAD:
		var row=a if index<2 else b
		var p=row.ends[int(index in [1,2])]
		bed.set_normal(row.normal)
		bed.set_uv(Vector2((p.x-row.x)/row.w,(p.x-row.other)/row.w2))
		bed.set_uv2(row.climate)
		bed.set_color(row.color)
		bed.add_vertex(p)

func card(p,w,h,tile,angle,col):
	var axis=Vector3(cos(angle),0,sin(angle))*w*0.5
	var corners=[p-axis,p+axis,p+axis+Vector3.UP*h,p-axis+Vector3.UP*h]
	var start=Vector2(tile%4,tile/4)
	var uv=[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2.ZERO]
	for k in QUAD:
		leaves.set_color(Color(col).darkened(0.21 if k<2 else 0))
		leaves.set_normal(Vector3.UP)
		leaves.set_uv((start+uv[k])/Vector2(4,2))
		leaves.add_vertex(corners[k])
	planted=true

func tree(p,f,b,n,nearby=false):
	var broad=b in [4,5]
	var tile=3 if broad else (2 if b==3 else n%2)
	var h=(8.4 if broad else (14.2 if tile==1 else 11.2))*f
	var w=(7.6 if broad else (5.5 if tile==1 else 6.3))*f
	var shade=Color("fff0ca") if b==4 else Color.WHITE
	shade=shade.darkened(0.035*(n%6))
	var angle=0.29*sin(n)
	card(p-Vector3.UP*h*0.038,w,h,tile,angle,shade)
	if nearby:
		card(p-Vector3.UP*h*0.038,w*0.95,h,tile,angle+1.57,shade.darkened(0.08))
		var bark=Color("59493f")
		rod(p-Vector3.UP*0.34,p+Vector3.UP*h*(0.52 if broad else 0.79),0.205*f,0.049*f,bark,6)
		for j in (0 if broad else 6):
			var theta=j*2.4+n
			var span=Vector3(cos(theta),0,sin(theta))*w*(0.24+0.057*sin(n+j))
			var base=p+Vector3.UP*h*((0.44 if tile==1 else 0.31)+j*0.063)
			var tip=base+span+Vector3.UP*(1.4 if broad else 0.24)
			rod(base,tip,0.078*f,0.018*f,bark,3)
			if tile!=2:
				card(tip-Vector3.UP*w*0.17,w*0.42,w*0.27,6,theta,shade.darkened(0.26))

# Irregular stratified rock. The collidable boulder keeps its full radius
# around bumper height and all rings stay inside the simulated circle.
func stone(p,w,h,col,n,cap,solid=false):
	var prev=[]
	for k in 4:
		var row=[]
		for j in 8:
			var theta=j*TAU/8+0.19*n
			var r=[1.0,1.0,0.81,0.47][k]*w
			if not solid:
				r*=1.0+0.21*sin(j*2+n)
				if k==3: r*=1.22+0.43*sin(n)
				if col=="894633": r*=1.0+0.19*k
			if not solid or k>1:
				r*=0.85+0.15*sin(n+j*91+k)
			var y=[-0.41,0.39,0.72,1.0][k]+(0.024 if col=="894633" else (0.064 if solid else 0.145))*sin(j*8+n)
			row.append(p+Vector3(cos(theta)*r,h*y,sin(theta)*r))
		if k>0:
			for j in 8:
				var tint=Color(col).lerp(Color(cap),[0,0,0.11,0.52][k])
				var c=tint.darkened(0.07*(3-k)+0.159*sin(j*4+n))
				face(prev[j],row[j],row[j-1],prev[j-1],c)
		prev=row
	for j in 8:
		face(p+Vector3.UP*h*1.08,prev[j],prev[j-1],prev[j-1],cap)

func house(p,n):
	var x=p.x
	var y=p.y
	var z=p.z
	var wall=["c5b689","b08765","d3cdb6","a99579"][n%4]
	var roof=["713c32","434a49","86513b"][n%3]
	box(x,y+0.68,z,6,5.6,7,wall)
	box(x,y-0.3,z,6.15,1.4,7.13,"746d62")
	loft([[x,y+3.48,z,6,7],[x,y+5.42,z,0.03,7]],wall)
	box(x+1.43,y+4.75,z-1.7,0.56,2.24,0.61,"714434")
	box(x+1.43,y+5.87,z-1.7,0.68,0.19,0.75,"4a3b32")
	for k in [-1,1]:
		var peak=p+Vector3(0,5.57,3.95)
		var eave=p+Vector3(k*3.64,3.24,3.95)
		var back=Vector3.FORWARD*7.9
		face(peak,eave,eave+back,peak+back,roof)
		rod(peak,eave,0.105,0.105,"dfd2b6",4)
		box(eave.x,eave.y-0.04,z,0.15,0.18,7.94,"473c34")
		for j in [-1,0,1]:
			var pos=p+Vector3(k*3.045,1.84,j*2.21)
			box(pos.x,pos.y,pos.z,0.14,1.56,1.25,"faf0d8")
			box(pos.x+k*0.08,pos.y,pos.z,0.1,1.29,1.03,"344454")
			box(pos.x+k*0.14,pos.y,pos.z,0.04,1.32,0.075,"ded5bc")
		box(x+k*1.91,y+1.73,z+3.53,1.36,1.47,0.09,"e7deca")
		box(x+k*1.91,y+1.73,z+3.59,1.16,1.26,0.08,"31404a")
		box(x+k*1.91,y+1.73,z+3.65,0.075,1.32,0.05,"f7e6c9")
	box(x,y+1.18,z+3.59,1.19,2.42,0.11,"573f33")
	box(x,y+2.53,z+3.87,1.67,0.14,0.99,roof)
	box(x,y+0.05,z+3.94,1.72,0.35,0.88,"827770")

func cactus(p,f):
	rod(p-Vector3.UP*0.34,p+Vector3.UP*3.7*f,0.24,0.16,"546740",7)
	for k in [-1,1]:
		var base=p+Vector3.UP*f*(1.37+0.36*k)
		var elbow=base+Vector3(k*0.71,0.34,0)
		rod(base,elbow,0.16,0.14,"68774a",5)
		rod(elbow,elbow+Vector3.UP*f*1.13,0.14,0.11,"708149",5)
