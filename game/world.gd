extends Node3D
const Batch=preload("res://mesh.gd")
const Road=preload("res://road.gd")
const GROUND=["67754d","88786c","c59966","cfdbdc","919251","baab82"]
const LEAF=["315636","475840","a4944d","577572","787837","568168"]
var road
var chunks={}
var origin=0
var reach=5
const PAVEMENT=["887664","4f5255","b09576","a6b3bc","716253","515659"]
const VERGE=["a39880","8d8b80","c4a677","e0e7e9","937957","adab99"]

var spare=[]
var worker=Thread.new()
var building=null

func setup(r,quality):
	road=r
	reach=4+quality
	stream(0,true)

func stream(s,immediate=false):
	var index=floori(s/48)
	origin=index*48
	for k in chunks.keys():
		if k<index-2 or k>index+reach:
			chunks[k].visible=false
			spare.append(chunks[k])
			chunks.erase(k)
	if building!=null and (not worker.is_alive() or abs(building-index)<=1):
		var data=worker.wait_to_finish()
		if building>=index-2 and building<=index+reach:
			chunks[building]=install(data)
		building=null
	for i in range(index-2,index+reach+1):
		if not chunks.has(i):
			if immediate or abs(i-index)<=1:
				chunks[i]=install(make_chunk(i))
			elif building==null:
				building=i
				worker.start(make_chunk.bind(i))
		if chunks.has(i):
			chunks[i].position.z=origin-i*48

func install(batch):
	if spare.is_empty():
		return batch.put(self)
	var node=spare.pop_back()
	node.mesh=batch.st.commit()
	node.visible=true
	return node

func _exit_tree():
	if worker.is_started():
		worker.wait_to_finish()

func point(i,t,offset,elevation,branch=false):
	var s=i*48+t
	return Vector3(road.center(s,branch)+offset,road.height(s)+elevation,-t)

func ribbon(m,i,t,left,right,h,col,branch=false):
	if left>right:
		var swap=left
		left=right
		right=swap
	m.face(point(i,t,left,h,branch),point(i,t,right,h,branch),point(i,t+2,right,h,branch),point(i,t+2,left,h,branch),col)

func make_chunk(i):
	var m=Batch.new()
	var b=road.region(i*48+24)
	var structure=road.structure(i)
	var barrier=road.barrier(i)
	for t in range(0,48,2):
		var s=i*48+t
		var ground=tint(GROUND,s)
		var surface=tint(PAVEMENT,s).darkened(0.14*road.weather(s))
		var shoulder=tint(VERGE,s)
		if structure==1:
			ribbon(m,i,t,-90,90,-4.0,"446170")
			ribbon(m,i,t,-5.76,5.76,-0.04,"656568")
		else:
			ribbon(m,i,t,-88,88,-0.055,ground)
		for side in [-1,1]:
			var extra=road.fork(s)*side>0
			if structure==0:
				bank(m,i,t,side,ground)
			for branch in [false,true]:
				if branch and absf(road.fork(s+1))<0.001:
					continue
				var dh=-0.016 if branch else 0.0
				ribbon(m,i,t,side*4.1,side*5.18,dh-0.012,shoulder,branch)
				ribbon(m,i,t,side*4.1,side*3.62,dh,surface.darkened(0.075),branch)
				ribbon(m,i,t,side*3.62,side*2.25,dh,surface,branch)
				ribbon(m,i,t,side*2.25,side*1.62,dh,surface.lightened(0.05),branch)
				ribbon(m,i,t,side*1.62,0,dh,surface,branch)
				if absf(road.fork(s+1))<0.1 or absf(road.fork(s+1))>8.6:
					ribbon(m,i,t,side*3.83-0.065,side*3.83+0.065,dh+0.008,"dcd7c3",branch)
				if side==1 and t%8<4 and (not branch or absf(road.fork(s+1))>5):
					ribbon(m,i,t,-0.067,0.067,dh+0.011,"e2c389",branch)
			if structure==2:
				var p=point(i,t,side*Road.LIMIT,-0.1)
				var q=point(i,t+2,side*Road.LIMIT,-0.1)
				var arch=Vector3(-side*1.3,1.6,0)
				var up=Vector3.UP*3.7
				m.face(p,q,q+up,p+up,"474646")
				m.face(p+up,q+up,q+up+arch,p+up+arch,"353637")
				m.face(p+Vector3.UP*0.72,q+Vector3.UP*0.72,q+Vector3.UP*0.86,p+Vector3.UP*0.86,"c48a44")
				if t%12==0:
					m.box(p.x-side*1.38,p.y+4.92,p.z,0.46,0.16,1.55,"ffdfa5")
			if barrier:
				var a=point(i,t,Road.LIMIT*side,0.48,extra)
				var c=point(i,t+2,Road.LIMIT*side,0.48,road.fork(s+2)*side>0)
				for j in 2:
					var lift=Vector3.UP*j*0.15
					m.face(a+lift,c+lift,c+lift+Vector3.UP*0.145,a+lift+Vector3.UP*0.145,"8b959b" if j==0 else "c3c9c7")
				if t%4==0:
					m.box(a.x,a.y-0.18,a.z,0.13,0.88,0.13,"62666b")
		if structure==2:
			ribbon(m,i,t,-4.32,4.32,5.195,"303338")
		if structure==1 and t%16==0:
			var base=point(i,t,0,-2.2)
			m.box(base.x,base.y,base.z,8,4.2,1.32,"545963")
	for j in (0 if structure else 12+4*reach):
		b=road.region(i*48+road.noise(i*83+j)*47,road.noise(i*83+j+613))
		var n=i*83+j
		var side=1 if j%2 else -1
		var t=road.noise(n)*47
		var branch=road.fork(i*48+t)*side>0
		var p=point(i,t,side*((12.6 if b in [1,4,5] else 8.3)+road.noise(n+23)*27),-0.25,branch)
		var f=0.75+road.noise(n+47)*0.85
		if b==5 and side==1:
			continue
		if b==1 or (b==5 and j%4==0):
			stone(m,p,3.4*f,10*f,"716963")
		elif b==4 and j%5==0:
			house(m,p,f)
		elif b==2:
			if j%4==1:
				m.rod(p,p+Vector3.UP*3*f,0.21,0.15,"657951")
				for k in [-1,1]:
					m.rod(p+Vector3.UP*f,p+Vector3(k*0.65,1.35*f,0),0.13,0.13,"546941")
					m.rod(p+Vector3(k*0.65,1.35*f,0),p+Vector3(k*0.65,2*f,0),0.13,0.1,"657951")
			else:
				stone(m,p,f,1.2*f,"ac6844")
		else:
			var top=p+Vector3(0.22*f,4.7*f,0)
			m.rod(p-Vector3.UP,top,0.24*f,0.1*f,"584737",5)
			if b in [0,3]:
				for k in 3:
					var base=p+Vector3.UP*(1.7+k*1.4)*f
					m.rod(base,base+Vector3.UP*3.4*f,(1.8-0.29*k)*f,0.03,Color(LEAF[b]).lightened(k*0.08),6)
					if b==3:
						m.rod(base+Vector3.UP*f,base+Vector3.UP*3.5*f,(1.4-0.22*k)*f,0.04,"e2eeee",6)
			else:
				stone(m,top,2.2*f,2.8*f,LEAF[b])
		var g=point(i,t,side*(5.4+road.noise(n+872)*1.9),-0.1,branch)
		m.rod(g,g+Vector3(0.19,f*0.52,0),0.26,0.02,LEAF[b],4)
	for t in [0,12,24,36]:
		for side in [-1,1]:
			var branch=road.fork(i*48+t)*side>0
			var p=point(i,t,5.65*side,0,branch)
			m.box(p.x,p.y+0.41,p.z,0.15,0.87,0.14,"e9e6d2")
			m.box(p.x,p.y+0.73,p.z,0.16,0.17,0.15,"b33c27")
			if not structure and t==12 and road.noise(i+324)>0.44:
				var direction=signf(road.slope(i*48+35)-road.slope(i*48))
				if side==-direction:
					chevron(m,p,direction)
	if structure==2 and i%2==0:
		var mouth=point(i,0,0,0)
		m.box(mouth.x,mouth.y+5.7,0,19,1.25,0.9,"615d56")
		for side in [-1,1]:
			m.box(mouth.x+side*7.6,mouth.y+2.5,0,4,5.2,0.9,"716e60")
	var rock=road.obstacle(i)
	if is_finite(rock.x):
		stone(m,Vector3(rock.x,road.height(rock.y),-24),0.86,1.18,"78655a")
	return m

func stone(m,p,w,h,col):
	m.rod(p,p+Vector3(0.1,h*0.66,0),w,w*0.78,col,6)
	m.rod(p+Vector3(0.1,h*0.66,0),p+Vector3(w*0.3,h,0),w*0.78,w*0.38,Color(col).lightened(0.08),6)

func house(m,p,f):
	m.box(p.x,p.y+1.6,p.z,5,3.5,4,"e1ca9f")
	m.loft([[p.x,p.y+3.3,p.z,5.8,4.7],[p.x,p.y+4.0+f,p.z,0.15,4.7]],"874835")
	for side in [-1,1]:
		m.box(p.x+side*2.51,p.y+1.8,p.z,0.05,1.1,1.1,"38434a")
		m.box(p.x+side*1.35,p.y+1.8,p.z+2.01,1.1,1.1,0.05,"38434a")

func tint(palette,s):
	var n=road.zone(s)
	return Color(palette[road.route[posmod(n,6)]]).lerp(Color(palette[road.route[posmod(n+1,6)]]),road.blend(s))

func ridge(i,t,side,offset):
	var s=i*48+t
	var p=point(i,t,side*offset,-0.04,road.fork(s)*side>0)
	var rise=road.mix_at([6,24,5,14,3,16],s)
	var sea=road.mix_at([0,0,0,0,0,1],s) if side>0 else 0
	var hill=(0.7+0.21*sin(s*0.053+side+offset)+0.12*sin(s*0.16+road.key%25))
	p.y+=rise*hill*smoothstep(13,92,offset)*(1-sea)
	return p

func bank(m,i,t,side,ground):
	var s=i*48+t
	var sea=road.mix_at([0,0,0,0,0,1],s) if side>0 else 0
	var a=ridge(i,t,side,7)
	var b=ridge(i,t+2,side,7)
	for offset in [19,43,85]:
		var c=ridge(i,t+2,side,offset)
		var d=ridge(i,t,side,offset)
		var col=ground.darkened(0.06).lerp(Color("547e89"),sea)
		if offset==85:
			col=col.lerp(Color("536679"),0.5)
		if side>0:
			m.face(a,d,c,b,col)
		else:
			m.face(a,b,c,d,col)
		a=d
		b=c

func chevron(m,p,dir):
	m.box(p.x,p.y+1.05,p.z,0.06,2.1,0.06,"696b68")
	m.box(p.x,p.y+1.79,p.z,1.66,0.89,0.09,"ede8d6")
	for k in [-1,0,1]:
		for side in [-1,1]:
			var a=p+Vector3(k*0.5-dir*0.24,1.79+side*0.42,0.052)
			var b=a+Vector3(dir*0.31,-side*0.42,0)
			m.face(a,b,b+Vector3.RIGHT*0.22,a+Vector3.RIGHT*0.22,"c23b29")
