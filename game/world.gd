extends Node3D
const Batch=preload("res://scenery.gd")
const Road=preload("res://road.gd")
const GROUND=["596039","686556","cd9c62","dadfdf","929444","8d835b"]
const PAVEMENT=["96836d","4d5054","bc9367","b3c0ca","89694e","555557"]
const ROCK=["767369","696561","b06a44","7a8588","837364","877963"]
const CAP=["646d43","818073","de985c","eff6fa","ada065","95886a"]
var tarmac=ShaderMaterial.new()
var patina=ShaderMaterial.new()
var plants=ShaderMaterial.new()
var leaf_mesh=QuadMesh.new()
var post_mesh
var sky=ShaderMaterial.new()
var backdrop=MeshInstance3D.new()
var road
var chunks={}
var origin=0
var reach=5
var spare=[]
var worker=Thread.new()
var building=null
var detail=1
# Optional benchmark counters in microseconds: worker wait, synchronous build, mesh commit.
var trace_stream=false
var stream_times=Vector3.ZERO

func setup(r,quality):
	road=r
	detail=quality
	reach=4+quality
	materials()
	stream(0)

func materials():
	tarmac.shader=preload("res://rally.gdshader")
	tarmac.set_shader_parameter("aggregate",load("res://baked/aggregate.res"))
	patina.shader=preload("res://weathered.gdshader")
	patina.set_shader_parameter("aggregate",load("res://baked/aggregate.res"))
	plants.shader=preload("res://leaves.gdshader")
	plants.set_shader_parameter("atlas",load("res://baked/foliage.res"))
	leaf_mesh.material=plants
	var marker=Batch.new()
	marker.st.set_material(patina)
	marker.box(0,0.51,0,0.12,1.05,0.13,"dedbc7")
	marker.box(0,0.90,0,0.135,0.22,0.15,"423f39")
	marker.box(0,0.94,0.08,0.09,0.11,0.02,"e56736")
	post_mesh=marker.st.commit()
	surface_quality()
	sky.shader=preload("res://horizon.gdshader")
	sky.set_shader_parameter("panorama",load("res://baked/horizon.res"))
	var screen=CylinderMesh.new()
	screen.top_radius=266
	screen.bottom_radius=266
	screen.height=420
	screen.cap_top=false
	screen.cap_bottom=false
	screen.radial_segments=64
	screen.material=sky
	backdrop.mesh=screen
	backdrop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(backdrop)

func surface_quality():
	plants.set_shader_parameter("coverage",detail>0)
	tarmac.set_shader_parameter("tier",detail)
	patina.set_shader_parameter("tier",detail)

func atmosphere(a,haze,wet,light):
	backdrop.position=Vector3(-position.x,55-position.y,-position.z)
	backdrop.rotation.y=road.key%19
	sky.set_shader_parameter("haze",haze)
	tarmac.set_shader_parameter("sky_light",haze)
	sky.set_shader_parameter("climate",Vector3(light,wet,road.mix_at([0.04,0.15,-0.046,0.091,-0.04,-0.07],a.s)))

func stream(s,immediate=false):
	if trace_stream: stream_times=Vector3.ZERO
	var index=floori(s/48)
	if index*48==origin and building==null and chunks.size()==reach+3:
		return
	origin=index*48
	for k in chunks.keys():
		if k<index-2 or k>index+reach:
			chunks[k].visible=false
			spare.append(chunks[k])
			chunks.erase(k)
	if building!=null and (immediate or not worker.is_alive() or abs(building-index)<=1):
		var started=Time.get_ticks_usec() if trace_stream else 0
		var data=worker.wait_to_finish()
		if trace_stream: stream_times.x+=Time.get_ticks_usec()-started
		if building>=index-2 and building<=index+reach:
			chunks[building]=install(data)
		building=null
	# Fill the forward horizon before the unused second rear chunk.
	for i in range(index-1,index+reach+1)+[index-2]:
		if not chunks.has(i):
			if immediate or abs(i-index)<=1:
				chunks[i]=build_now(i)
			elif building==null:
				building=i
				if worker.start(make_chunk.bind(i))!=OK:
					building=null
					chunks[i]=build_now(i)
		if chunks.has(i):
			chunks[i].position.z=origin-i*48

func build_now(index):
	var started=Time.get_ticks_usec() if trace_stream else 0
	var batch=make_chunk(index)
	if trace_stream: stream_times.y+=Time.get_ticks_usec()-started
	return install(batch)

func install(batch):
	var started=Time.get_ticks_usec() if trace_stream else 0
	var node=MeshInstance3D.new() if spare.is_empty() else spare.pop_back()
	node.mesh=batch.finish(tarmac)
	instances(node,0,leaf_mesh,batch.leaves)
	instances(node,1,post_mesh,batch.posts)
	if node.get_child_count()>2: node.get_child(2).free()
	if batch.lamps.count:
		var glow=batch.lamps.put(node)
		preload("res://halo.gd").tune(glow,detail)
	if not node.get_parent():
		add_child(node)
	node.visible=true
	if trace_stream: stream_times.z+=Time.get_ticks_usec()-started
	return node

func instances(parent,slot,mesh,data):
	var item
	if parent.get_child_count()<=slot:
		item=MultiMeshInstance3D.new()
		parent.add_child(item)
		item.multimesh=MultiMesh.new()
		item.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		item.multimesh.use_custom_data=slot==0
		item.multimesh.mesh=mesh
	else:
		item=parent.get_child(slot)
	var mm=item.multimesh
	var count=data.size()/(16 if slot==0 else 12)
	if mm.instance_count!=count: mm.instance_count=count
	if count: mm.buffer=data
	item.visible=count>0
	item.visibility_range_end=0 if slot==0 else 172

func _exit_tree():
	if worker.is_started():
		worker.wait_to_finish()

func trim(memory):
	# detail is read by the builder. Finish its job before changing the LOD.
	if worker.is_started():
		worker.wait_to_finish()
		building=null
	reach=4
	detail=0
	surface_quality()
	for chunk in chunks.values():
		if chunk.get_child_count()>2: chunk.get_child(2).hide()
	if memory:
		for k in chunks.keys():
			if k*48>origin+reach*48:
				chunks[k].queue_free()
				chunks.erase(k)
		for node in spare: node.queue_free()
		spare.clear()

func point(i,t,offset,elevation,branch=false):
	var s=i*48+t
	var x=road.center(s,branch)+offset
	return Vector3(x,road.deck(s,x)+elevation,-t)

func section(i,t):
	var s=i*48+t
	var x=road.x(s)
	var fork=road.fork(s)
	var w=road.stretch(s)
	var w2=road.stretch(s,true)
	var y=road.height(s)
	var bank=road.bank_angle(s)
	var col=tint(PAVEMENT,s)
	col.a=road.mix_at([0,1,0,0,0,1],s)
	var shadow=1.0-road.mix_at([0.15,0.08,0.02,0.1,0.05,0.05],s)*(0.5+0.5*sin(s*0.33+sin(s*0.16)))
	if road.structure(i)==2:
		var portal=minf(fposmod(s,96),96-fposmod(s,96))
		shadow=lerpf(shadow,0.48+0.085*cos((t-4)*TAU/12),smoothstep(0,6,portal))
	var row={x=x,other=x+fork,w=w,w2=w2,color=col,climate=Vector2(road.weather(s),shadow),
		normal=Vector3(-bank,1,(road.height(s+1)-road.height(s-1))/2).normalized(),
		ends=[],rails=[],ground=tint(GROUND,s),sea=road.mix_at([0,0,0,0,0,1],s),
		rise=road.mix_at([11,32,6,17,2,22],s),s=s}
	for side in [-1,1]:
		for rail in [false,true]:
			var px=road.edge(s,side,rail)
			var p=Vector3(px,y+(px-x)*bank,-t)
			if rail: row.rails.append(p)
			else: row.ends.append(p)
	return row

func make_chunk(i):
	var m=Batch.new()
	m.st.set_material(patina)
	var kind=road.structure(i)
	var rail=road.barrier(i)
	for t in range(0,49,2):
		m.rows.append(section(i,t))
	for j in 24:
		var a=m.rows[j]
		var b=m.rows[j+1]
		m.pavement(a,b)
		for k in 2:
			var side=k*2-1
			if kind==1:
				bridge(m,a,b,k,j)
			else:
				terrain(m,a,b,k)
			if kind==2:
				tunnel(m,a,b,k,j,i)
			elif rail:
				guard(m,a.rails[k],b.rails[k],side,j)
			else:
				var lip=Vector3(side*0.42,0.62+0.16*sin(a.s*0.43),0)
				var lip2=Vector3(side*0.42,0.62+0.16*sin(b.s*0.43),0)
				var toe=Vector3.RIGHT*side*1.49
				var p=a.ends[k]
				var q=b.ends[k]
				m.face(p,q,q+lip2,p+lip,a.ground.darkened(0.06))
				m.face(p+lip,q+lip2,q+toe,p+toe,a.ground)
			if j==0 and rail!=road.barrier(i-1):
				var p=a.rails[k]
				var q=a.ends[k]
				m.box((p.x+q.x)/2,p.y+0.34,p.z,absf(q.x-p.x),0.68,0.12,"898783")
			if kind!=2 and j%6==0:
				var foot=a.rails[k] if rail else a.ends[k]+Vector3.UP*0.36
				var p=foot+Vector3.RIGHT*side*0.21
				m.post(p)
				var turn=road.slope(a.s+18)-road.slope(a.s-12)
				if not kind and absf(turn)>0.29 and side*turn<0 and j%12==6:
					chevron(m,p,-side)
	if not kind:
		for row in m.rows:
			if absf(row.other-row.x)>11.0*maxf(row.w,row.w2):
				var mid=(row.x+row.other)*0.5
				var p=Vector3(mid,road.deck(row.s,mid)-0.09,i*48-row.s)
				var grass=Color("889955") if road.region(row.s)!=3 else Color("efffff")
				m.card(p,1.12,0.56,5,road.noise(row.s)*2.5,grass)
		populate(m,i)
		landmark(m,i)
	var rock=road.obstacle(i)
	if is_finite(rock.x):
		var b=road.region(rock.y)
		m.stone(Vector3(rock.x,road.deck(rock.y,rock.x),-24),Road.ROCK_RADIUS,1.22,ROCK[b],i,CAP[b],true)
	return m

func guard(m,p,q,side,j):
	var last=Vector3(0.048*side,0.40,0)
	for edge in [Vector2(0,0.5),Vector2(0.065,0.59),Vector2(0,0.7),Vector2(0.065,0.79)]:
		var d=Vector3(edge.x*side,edge.y,0)
		m.face(p+last,q+last,q+d,p+d,"bfc4bd" if d.x!=0 else "69757d")
		last=d
	if j%2==0:
		m.box(p.x+side*0.123,p.y+0.38,p.z,0.14,0.81,0.14,"575c5c")

func bridge(m,a,b,k,j):
	var p=a.ends[k]
	var q=b.ends[k]
	# Twin steel ribs trace the deck, including on curved spans.
	var shift=Vector3.RIGHT*(2*k-1)*0.46
	var foot=a.rails[k]+shift
	var next=b.rails[k]+shift
	var u=fposmod(a.s,96)/96.0
	var v=u+2.0/96
	var arch=foot+Vector3.UP*(0.72+43*u*(1-u))
	var end=next+Vector3.UP*(0.72+43*v*(1-v))
	m.rod(arch,end,0.255,0.255,"465857",6)
	m.rod(foot+Vector3.UP*1.14,next+Vector3.UP*1.14,0.073,0.073,"586764",4)
	if j%2==0:
		m.rod(foot,arch,0.078,0.078,"465554",4)
	if k==0 and j%6==0 and u>0.16 and u<0.84:
		var across=a.rails[1]-shift+Vector3.UP*(0.72+43*u*(1-u))
		m.rod(arch,across,0.17,0.17,"465857",5)
	var drop=Vector3.DOWN*1.05
	m.face(p,q,q+drop,p+drop,"7b7469")
	var x=a.x
	var z=p.z
	if k==0:
		m.face(p+drop,a.ends[1]+drop,b.ends[1]+drop,q+drop,"5a5d5c")
		var water=Vector3(0,-10,z)
		var offset=Vector3.RIGHT*150
		var along=Vector3.FORWARD*2
		m.face(water-offset,water+offset,water+offset+along,water-offset+along,"486875")
		if (j==0 and road.structure(floori(a.s/48)-1)!=1) or (j==23 and road.structure(floori(b.s/48))!=1):
			var row=a if j==0 else b
			for side in 2:
				var start=row.ends[side]
				for dist in [1.49,6,13,24,45,92,140]:
					var stop=hillside(row,side,dist)
					var toe=Vector3(start.x,-10,start.z)
					m.face(start,stop,Vector3(stop.x,-10,stop.z),toe,row.ground.darkened(0.25))
					start=stop
			m.box(row.x,(row.ends[0].y-11)/2,row.ends[0].z,2*Road.BANK*row.w,row.ends[0].y+9,0.66,"726d60")
		if j%8==0:
			m.box(x,p.y-1.22,z,13.78,0.86,1.86,"867f73")
			for side in [-1,1]:
				m.box(x+side*4,(p.y-12)/2,z,1.55,p.y+10,1.8,"68655c")

func tunnel(m,a,b,k,j,i):
	var side=k*2-1
	var p=a.rails[k]
	var q=b.rails[k]
	var last=Vector3.ZERO
	var mouth=(j==0 and i%2==0) or (j==23 and i%2!=0)
	var path=[Vector3.UP*0.56,Vector3.UP*3.25,Vector3(-side*0.52,4.33,0),Vector3(-side*1.67,5.22,0),Vector3(-side*3.47,5.78,0)]
	var colors=["514e49","776f62","5a5752","4a4948","373839"]
	for h in path.size():
		var d=path[h]
		m.face(p+last,q+last,q+d,p+d,colors[h])
		if j%3==0:
			m.face(p+last,p+d,p+d+Vector3(0,0.0,-0.26)+Vector3.LEFT*side*0.035,p+last+Vector3(0,0,-0.26)+Vector3.LEFT*side*0.035,"393833")
		if mouth:
			var v=p if j==0 else q
			var out=Vector3(side*6,0,0)
			m.face(v+last,v+d,v+d+out,v+last+out,"91897d")
		last=d
	var stripe=Vector3(-side*0.045,0.82,0)
	var stripe_top=stripe+Vector3.UP*0.18
	m.face(p+stripe,q+stripe,q+stripe_top,p+stripe_top,"ce883e")
	if j%6==2:
		m.box(p.x-side*1.37,p.y+4.86,p.z,0.44,0.17,1.5,"ffe7b8")
		m.lamps.add(p+Vector3(-side*1.37,4.77,0.79),Vector3.RIGHT*2.9,Vector3.UP*2.0,"ffd891bc")
	if k==0:
		var end=last*Vector3(-1,1,1)
		m.face(p+last,q+last,b.rails[1]+end,a.rails[1]+end,"35373a")
		if mouth:
			var row=a if j==0 else b
			var v=row.rails[0]
			var w=row.rails[1]
			m.face(v+last,w+end,w+end+Vector3.UP*2.9,v+last+Vector3.UP*2.9,"938d82")
			m.box(row.x,(v.y+w.y)/2+7.18,v.z,26,2.8,0.68,"716d63")
			for foot in [v,w]:
				var side_sign=signf(foot.x-row.x)
				m.box(foot.x+side_sign*1.9,foot.y+6.3,v.z,10.6,1.07,0.61,"797871")
				m.box(foot.x+side_sign*4.1,foot.y+2.52,v.z,7.92,7.16,0.56,"807d75")
				for band in 5:
					m.box(foot.x+side_sign*0.31,foot.y+0.34+band*0.46,v.z,0.48,0.43,0.76,"c9be93" if band%2 else "4c4841")
			for sign_x in [-1,1]:
				m.stone(Vector3(row.x+sign_x*16,v.y,v.z),8,10,"686561",i,"646643")

func hillside(row,k,distance):
	var side=2*k-1
	var s=row.s
	var p=row.ends[k]+Vector3.RIGHT*side*distance
	var h=(0.78+0.21*sin(s*0.054+side+distance*0.28)+0.14*sin(s*0.16+road.key%25)+0.06*sin(s*0.73))
	p.y+=row.rise*h*smoothstep(2,54,distance)
	if k==1:
		p.y=lerpf(p.y,-5,row.sea*smoothstep(0,13,distance))
	return p

func ridge(i,t,side,offset):
	var row=section(i,t)
	return hillside(row,int(side>0),offset-7)

func terrain(m,a,b,k):
	var p=a.ends[k]
	var q=b.ends[k]
	for dist in [1.49,6,13,24,45,92,140]:
		var u=hillside(a,k,dist)
		var v=hillside(b,k,dist)
		var shade=0.08+0.06*sin(a.s*0.39+k)
		var color=a.ground.darkened(shade if dist>2 else 0.18)
		if dist>=24 and k==1:
			color=color.lerp(Color("426d7e"),a.sea)
		if k:
			m.face(p,u,v,q,color)
		else:
			m.face(p,q,v,u,color)
		p=u
		q=v

# Stations are reused by props. Only the designated collision partners
# appear inside the closed banks. Horizontal detail varies only beyond them.
func populate(m,i):
	for k in 2:
		var side=k*2-1
		var tree=road.trunk(i,side)
		if is_finite(tree.x):
			var p=Vector3(tree.x,road.deck(tree.y,tree.x),i*48-tree.y)
			m.tree(p,road.trunk_scale(i,side),road.region(tree.y),absi(i*83),true)
		for j in 24:
			var row=m.rows[j]
			var n=31000+i*139+k*57+j
			var b=road.region(row.s,road.noise(n+84))
			var lush=b in [0,3]
			var f=0.65+0.73*road.noise(n)
			var pos=hillside(row,k,0.66)
			pos.y+=0.26 if not road.barrier(i) else -0.07
			if b!=3 and road.noise(n+45)>[0.23,0.57,0.84,1.0,0.41,0.59][b]:
				var grass=Color(["7eaa69","a9b189","d2b37c","ffffff","abb856","bdac82"][b])
				m.card(pos,2.8*f,0.84*f,5,side*1.18,grass)
			if j%3==1 and b not in [2,3] and (k==0 or b!=5):
				var bush=hillside(row,k,2.1)-Vector3.UP*0.22
				m.card(bush,4*f,2.36*f,4,side*0.8,Color.WHITE)
				m.card(bush,3*f,2*f,4,-side*0.4,Color.WHITE)
			if b==5 and k==1:
				continue
			if j%6==2 and b!=4 and (b!=2 or road.noise(n+304)>0.36):
				var cliff=b in [1,5] or (b==2 and road.noise(n+615)>0.6)
				var r=(4.7 if cliff else 1.61)*f
				var p=hillside(row,k,2+r*1.85)
				var h=r*(2.27 if cliff else 0.88)
				m.stone(p,r,h,ROCK[b],n,CAP[b])
				if b==2 and cliff:
					m.stone(p+Vector3.RIGHT*side*17,8,13*f,"894633",n+9,"bd7544")
			if b==4:
				if j%12==5 and (k or road.noise(i+j)>0.34):
					m.house(hillside(row,k,9.6+road.noise(n)*6),absi(n))
				if j%2==0:
					var a=hillside(row,k,1.8)
					var next=hillside(m.rows[j+2],k,1.8)
					if j==22: m.box(next.x,next.y+0.61,next.z,0.13,1.31,0.13,"534435")
					m.box(a.x,a.y+0.61,a.z,0.13,1.31,0.13,"534435")
					for height in [0.54,1.07]:
						m.rod(a+Vector3.UP*height,next+Vector3.UP*height,0.064,0.064,"947557",4)
				if j==8 and k:
					var p=hillside(row,k,3.1)
					m.rod(p,p+Vector3.UP*7,0.165,0.09,"59453a",6)
					m.box(p.x,p.y+6.69,p.z,2.56,0.12,0.13,"4a4438")
					for shift in [-1,1]:
						m.box(p.x+shift,p.y+6.86,p.z,0.13,0.27,0.12,"aaa89b")
			if j%3==0 and (lush or j%2==0):
				var p=hillside(row,k,3.4+4*road.noise(n+61))-Vector3.UP*0.21
				if b==2:
					if road.noise(n+83)<0.45: continue
					m.cactus(p,f)
				elif b!=1 or road.noise(n+10)>0.25:
					m.tree(p,f,b,absi(n),true)
			if b==2:
				continue
			var layers=(2+detail) if lush else (1+detail)
			for layer in layers:
				var id=n+731*layer
				var d=12+layer*9+road.noise(id+49)*9
				if b==4: d+=12
				var p=hillside(row,k,d)-Vector3.UP*1.8
				p.z+=road.noise(id+336)*1.94
				m.tree(p,0.94+road.noise(id+127)*0.91,b,absi(id))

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
		m.stone(p-up*2,6,3,"756e62",i,"85816d")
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

func tint(palette,s):
	var n=road.zone(s)
	return Color(palette[road.route[posmod(n,6)]]).lerp(Color(palette[road.route[posmod(n+1,6)]]),road.blend(s))

func chevron(m,p,dir):
	m.box(p.x,p.y+1.05,p.z,0.06,2.1,0.06,"696b68")
	m.box(p.x,p.y+1.79,p.z,1.66,0.89,0.09,"ede8d6")
	for k in [-1,0,1]:
		for side in [-1,1]:
			var a=p+Vector3(k*0.5-dir*0.24,1.79+side*0.42,0.052)
			var b=a+Vector3(dir*0.31,-side*0.42,0)
			m.face(a,b,b+Vector3.RIGHT*0.22,a+Vector3.RIGHT*0.22,"c23b29")
