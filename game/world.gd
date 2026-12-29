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
var detail=1

func setup(r,quality):
	road=r
	detail=quality
	reach=4+quality
	stream(0)

func stream(s,immediate=false):
	var index=floori(s/48)
	origin=index*48
	for k in chunks.keys():
		if k<index-2 or k>index+reach:
			chunks[k].visible=false
			spare.append(chunks[k])
			chunks.erase(k)
	if building!=null and (immediate or not worker.is_alive() or abs(building-index)<=1):
		var data=worker.wait_to_finish()
		if building>=index-2 and building<=index+reach:
			chunks[building]=install(data)
		building=null
	# Fill the forward horizon before the unused second rear chunk.
	for i in range(index-1,index+reach+1)+[index-2]:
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
	var line=m.lines[int(branch)]
	var a=line[t/2]
	var b=line[t/2+1]
	m.face(a+Vector3(left,h,0),a+Vector3(right,h,0),b+Vector3(right,h,0),b+Vector3(left,h,0),col)

func make_chunk(i):
	var m=Batch.new()
	for j in range(0,49,2):
		var p=point(i,j,0,0)
		m.lines[0].append(p)
		m.lines[1].append(p+Vector3.RIGHT*road.fork(i*48+j))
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
			elif structure==1:
				var beam=point(i,t,side*5.72,-0.05)
				var end=point(i,t+2,side*5.72,-0.05)
				m.face(beam,end,end+Vector3.DOWN*0.86,beam+Vector3.DOWN*0.86,"777473")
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
			# Contain the shoulder with a visible cut bank. A short return at
			# each change of section closes the exposed end of the guardrail.
			if not barrier:
				var foot=point(i,t,side*Road.BANK,-0.06,extra)
				var next=point(i,t+2,side*Road.BANK,-0.06,road.fork(s+2)*side>0)
				var ridge_up=Vector3(side*0.12,0.77,0)
				m.face(foot,next,next+ridge_up,foot+ridge_up,ground.darkened(0.3))
				m.face(foot+ridge_up,next+ridge_up,next+Vector3.RIGHT*side*1.1,foot+Vector3.RIGHT*side*1.1,ground)
			if t==0 and barrier!=road.barrier(i-1):
				var a=point(i,t,side*Road.LIMIT,0.32,extra)
				var c=point(i,t,side*Road.BANK,0.32,extra)
				m.box((a.x+c.x)/2,a.y,a.z,Road.BANK-Road.LIMIT,0.68,0.12,"898783")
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
	for side in [-1,1]:
		var trunk=road.trunk(i,side)
		if is_finite(trunk.x):
			pine(m,Vector3(trunk.x,road.height(trunk.y),i*48-trunk.y),road.trunk_scale(i,side),road.region(trunk.y),i*83)
	for j in (0 if structure else 12+4*reach):
		b=road.region(i*48+road.noise(i*83+j)*47,road.noise(i*83+j+613))
		var n=i*83+j
		var side=1 if j%2 else -1
		var t=road.noise(n)*47
		var branch=road.fork(i*48+t)*side>0
		var p=point(i,t,side*((18.0 if b in [1,4,5] else 10.6)+road.noise(n+23)*27),-0.25,branch)
		var f=0.75+road.noise(n+47)*0.85
		if b==5 and side==1:
			continue
		if b==1 or (b==5 and j%4==0):
			if j%3==1:
				pine(m,p,f,b,n)
			else:
				var h=(5+road.noise(n+831)*8)*f
				stone(m,p,3.4*f,h,"716963")
				if h>10:
					stone(m,p+Vector3.UP*h*0.66,2.53*f,0.23*h,"60694b")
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
			if b in [0,3]:
				pine(m,p,f,b,n)
			else:
				var top=p+Vector3(0.22*f,4.7*f,0)
				m.rod(p-Vector3.UP,top,0.24*f,0.1*f,"584737",5)
				stone(m,top,2.2*f,2.8*f,LEAF[b])
		var g=point(i,t,side*(5.4+road.noise(n+872)*1.9),-0.1,branch)
		for leaf in [-1,0,1]:
			var foot=g+Vector3.RIGHT*leaf*0.14
			var peak=foot+Vector3(leaf*0.13,f*(0.26+road.noise(n+leaf)*0.24),0)
			m.face(foot-Vector3.RIGHT*0.12,foot+Vector3.RIGHT*0.12,peak,peak,Color(LEAF[b]).lightened(0.1*abs(leaf)))
	if not structure:
		landmark(m,i)
		for j in 26+detail*9:
			var n=i*133+j
			var side=1 if j%2 else -1
			var t=road.noise(n+441)*48
			var type=road.region(i*48+t,road.noise(n+848))
			if type in [0,3] or (type==1 and j%3==0):
				var p=ridge(i,t,side,24+road.noise(n+874)*22)
				var col=Color(LEAF[type]).darkened(road.noise(n+752)*0.25)
				var top=p+Vector3.UP*(7+road.noise(n+43)*11)
				for axis in [Vector3.RIGHT,Vector3.BACK]:
					m.face(p-axis*3-Vector3.UP*4,p+axis*3-Vector3.UP*4,top,top,col)
		if road.region(i*48+24)==4:
			for side in [-1,1]:
				for j in range(0,48,4):
					var branch=road.fork(i*48+j)*side>0
					var a=point(i,j,side*7.25,0,branch)
					var b2=point(i,j+4,side*7.25,0,road.fork(i*48+j+4)*side>0)
					m.box(a.x,a.y+0.5,a.z,0.115,1.1,0.115,"635548")
					for height in [0.44,0.85]:
						m.rod(a+Vector3.UP*height,b2+Vector3.UP*height,0.05,0.05,"97826a",4)
	for t in [0,12,24,36]:
		for side in [-1,1]:
			var branch=road.fork(i*48+t)*side>0
			var p=point(i,t,(5.72 if barrier else 7.18)*side,0,branch)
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
		stone(m,Vector3(rock.x,road.height(rock.y),-24),Road.ROCK_RADIUS,1.18,"78655a")
	return m

func landmark(m,i):
	# A fixed location in a zone, independent of streaming order and quality.
	var s=i*48+24
	var slot=posmod(i,16)
	if slot!=1+int(road.noise(5231+road.zone(s))*3):
		return
	var biome=road.region(s)
	var side=1 if biome==5 or road.noise(841+i)>0.5 else -1
	var p=ridge(i,24,side,22)
	var up=Vector3.UP
	if biome==5:
		stone(m,p-up*2,6,3,"756e62")
		for j in 4:
			m.rod(p+up*(0.6+3*j),p+up*(3.6+3*j),2.15-0.22*j,1.93-0.22*j,"e7ddbf" if j%2==0 else "ac4430",10)
		m.rod(p+up*12.6,p+up*13,2,2,"383f48",10)
		m.rod(p+up*13,p+up*14.4,1.1,1.1,"ffe3a0",10)
		m.rod(p+up*14.4,p+up*15.4,1.54,0.12,"853f29",10)
	elif biome in [2,4]:
		# Braced water tower.
		for x in [-1,1]:
			for z in [-1,1]:
				var foot=p+Vector3(x*1.9,-1.4,z*1.9)
				var top=p+Vector3(x*1.4,8,z*1.4)
				m.rod(foot,top,0.18,0.15,"514939",5)
				m.rod(foot+up*2,top-Vector3.RIGHT*x*2.8,0.065,0.065,"655844",4)
		m.rod(p+up*7.8,p+up*11.7,2.62,2.62,"875743",12)
		for y in [8,9.8,11.5]:
			m.rod(p+up*y,p+up*(y+0.16),2.68,2.68,"46494d",12)
		m.rod(p+up*11.7,p+up*13.2,2.88,0.14,"5a6366",12)
	else:
		for j in 4:
			var a=p+up*(j*4-1.5)
			m.rod(a,a+up*4,0.32,0.32,"d6ceba" if j%2 else "ae412c",6)
		m.rod(p+up*14.5,p+up*18,0.11,0.06,"34383f",5)
		for y in [10,13]:
			m.box(p.x,p.y+y,p.z,3,0.14,0.2,"424549")
			for x in [-1,1]:
				m.box(p.x+x*1.38,p.y+y,p.z,0.41,1.8,0.32,"cdc9b7")

func pine(m,p,f,b,n):
	var crown=Color(LEAF[b]).darkened(road.noise(n+129)*0.27)
	m.rod(p-Vector3.UP,p+Vector3.UP*4.5*f,0.235*f,0.12*f,"483f36",5)
	for k in 3:
		var base=p+Vector3.UP*(1.47+k*1.51)*f
		var tip=base+Vector3(0.11,3.5*f,0)
		var radius=(2.26-0.37*k)*f
		if detail==0:
			m.rod(base,tip,radius,0.03,crown.lightened(0.05*k),5)
		else:
			for j in 8:
				var corners=[]
				for h in [j,j+1]:
					var theta=h*PI/4+k*0.45
					var len=radius*(0.86+road.noise(n+h%8)*0.28)
					corners.append(base+Vector3(cos(theta)*len,0.47*(h%2),sin(theta)*len))
				m.face(corners[0],corners[1],tip,tip,crown.lightened(k*0.045))
		if b==3:
			m.rod(base+Vector3.UP*f,tip+Vector3.UP*0.2,radius*0.74,0.03,"d4e3ea",6)

func stone(m,p,w,h,col):
	m.rod(p,p+Vector3(0.1,h*0.66,0),w,w*0.78,col,6)
	m.rod(p+Vector3(0.1,h*0.66,0),p+Vector3(w*0.3,h,0),w*0.78,w*0.38,Color(col).lightened(0.08),6)

func house(m,p,f):
	m.box(p.x,p.y+1.3,p.z,5,4,4,"e1ca9f")
	m.box(p.x-1.38,p.y+3.92,p.z-0.63,0.42,1.64,0.42,"885547")
	m.box(p.x,p.y+1.22,p.z+2.01,0.87,2.45,0.06,"735343")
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
