extends Node3D
const Batch=preload("res://mesh.gd")
const Road=preload("res://road.gd")
const GROUND=["67754d","88786c","c59966","cfdbdc","919251","baab82"]
const LEAF=["315636","475840","a4944d","577572","787837","568168"]
var road
var chunks={}
var origin=0
var reach=5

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
	m.face(point(i,t,left,h,branch),point(i,t,right,h,branch),point(i,t+2,right,h,branch),point(i,t+2,left,h,branch),col)

func make_chunk(i):
	var m=Batch.new()
	var b=road.biome
	for t in range(0,48,2):
		var ground=Color(GROUND[b]).darkened(0.035*road.noise(i*48+t))
		ribbon(m,i,t,-88,88,-0.06,ground)
		for branch in [true,false]:
			if branch and absf(road.fork(i*48+t+1))<0.1:
				continue
			var dh=-0.018 if branch else 0.0
			ribbon(m,i,t,-5.1,5.1,dh-0.012,"a19b89" if b!=3 else "e5eff4",branch)
			ribbon(m,i,t,-4.1,4.1,dh,"555659" if b!=3 else "939ea3",branch)
			for side in [-1,1]:
				if absf(road.fork(i*48+t))<0.1 or absf(road.fork(i*48+t))>8.6:
					ribbon(m,i,t,side*3.83-0.07,side*3.83+0.07,dh+0.008,"eee8cc",branch)
			if t%8<4:
				ribbon(m,i,t,-0.075,0.075,dh+0.011,"e2c389",branch)
	for j in 24:
		var n=i*83+j
		var side=1 if j%2 else -1
		var t=road.noise(n)*47
		var branch=road.fork(i*48+t)*side>0
		var p=point(i,t,side*(7.8+road.noise(n+23)*23),-0.25,branch)
		var f=0.65+road.noise(n+47)
		if b==5 and side==1:
			continue
		if b==1 or (b==5 and j%4==0):
			stone(m,p,2.5*f,6*f,"716963")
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
			m.rod(p,top,0.24*f,0.1*f,"584737",5)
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
			if b in [1,5] and side==1:
				for u in range(t,t+12,3):
					m.rod(point(i,u,5.65,0.64,road.fork(i*48+u)>0),point(i,u+3,5.65,0.64,road.fork(i*48+u+3)>0),0.104,0.104,"9baba9",5)
	if b==5:
		for t in range(0,48,2):
			var offset=maxf(road.fork(i*48+t),0)+8
			ribbon(m,i,t,offset,88,-0.037,"478b99")
	if i%3==1:
		var p=point(i,10,-6,0,road.fork(i*48+10)<0)
		m.box(p.x,p.y+1,p.z,0.08,2,0.07,"898987")
		m.rod(p+Vector3.UP*2,p+Vector3(0,2,0.06),0.62,0.62,"cc4125",3)
		m.rod(p+Vector3(0,2,0.07),p+Vector3(0,2,0.08),0.46,0.46,"ffdc98",3)
	var rock=road.obstacle(i)
	if is_finite(rock.x):
		stone(m,Vector3(rock.x,road.height(rock.y),-24),0.86,1.18,"78655a")
	return m

func stone(m,p,w,h,col):
	m.rod(p,p+Vector3(0.1,h*0.66,0),w,w*0.78,col,6)
	m.rod(p+Vector3(0.1,h*0.66,0),p+Vector3(w*0.3,h,0),w*0.78,w*0.38,Color(col).lightened(0.08),6)

func house(m,p,f):
	m.box(p.x,p.y+1.6,p.z,5,3.5,4,"e1ca9f")
	m.loft([[p.x,p.y+3.3,p.z,5.8,4.7],[p.x,p.y+4.7*f,p.z,0.15,4.7]],"874835")
	for side in [-1,1]:
		m.box(p.x+side*2.51,p.y+1.8,p.z,0.05,1.1,1.1,"38434a")
		m.box(p.x+side*1.35,p.y+1.8,p.z+2.01,1.1,1.1,0.05,"38434a")
