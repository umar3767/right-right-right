extends SceneTree
const Road=preload("res://road.gd")
const Drive=preload("res://drive.gd")
const World=preload("res://world.gd")
var checks=0
var failures=0
var max_turn=0.0
var max_grade=0.0
var min_room=INF
var kinds={}
var trunks=0
var stones=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		if failures<8: printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	for b in 6:
		for d in 3:
			var r=Road.new(502+b,b,d)
			var other=Drive.new(502+b,b,d).road
			for i in range(-16,33):
				var kind=r.structure(i)
				kinds[kind]=true
				var stone=r.obstacle(i)
				check(stone==other.obstacle(i),"authoritative rock")
				if is_finite(stone.x):
					stones+=1
					check(absf(r.lateral(stone.y,stone.x))-Road.ROCK_RADIUS>3.7 and not kind,"rock clearance")
				for side in [-1,1]:
					var tree=r.trunk(i,side)
					if is_finite(tree.x):
						trunks+=1
						check(tree==other.trunk(i,side) and not r.barrier(i),"shared trunk")
						check(absf(r.lateral(tree.y,tree.x))-0.205*r.trunk_scale(i,side)>Road.WIDTH,"trunk clearance")
				for t in range(0,48,2):
					var s=i*48+t
					var rise=absf(r.height(s+2)-r.height(s))/2
					max_grade=maxf(max_grade,rise)
					check(rise<0.17 and absf(r.bank_angle(s))<=0.026,"grade and camber")
					var turn=absf(atan(r.slope(s+2))-atan(r.slope(s)))
					max_turn=maxf(max_turn,turn)
					check(turn<0.081,["bend",r.key,d,s,r.slope(s),r.slope(s+2),turn])
					if kind:
						check(r.barrier(i) and r.fork(s)==0,"clear structure")
					var split=fposmod(s,384)
					if split in [112.0,272.0]:
						check(is_zero_approx(r.fork(s)) and absf(r.fork(s+2)-r.fork(s-2))<0.025,"fork tangent")
					for branch in [false,true]:
						var x=r.center(s,branch)
						check(absf(r.center(s+1,branch)-(x+r.center(s+2,branch))/2)<0.00001,"linear centre")
						var w=r.stretch(s,branch)
						var side=1 if r.fork(s)>0 else -1
						if not branch: side=-side
						var room=side*(r.edge(s,side,true)-x)/w
						min_room=minf(min_room,room)
						check(room>Road.WIDTH+1.45,"shoulder")
						check(absf(r.lateral(s,x))<0.00001,"branch grip centre")
			traverse(b,d)
	check(kinds.size()==3 and trunks>0 and stones>0,"coverage")
	var world=World.new()
	root.add_child(world)
	world.setup(Road.new(502,0,1),0)
	for i in [24,23,17,16,9,8,7,6,4,3,2,0,-1,-2,-3,-500000,500000]:
		world.stream(48*i,true)
		check(world.chunks.size()+world.spare.size()<=7,"reverse pool")
		var m=world.make_chunk(i)
		var next=world.section(i+1,0)
		for key in ["rails","ends"]:
			for side in 2:
				check((m.rows[24][key][side]+Vector3.BACK*48).is_equal_approx(next[key][side]),"chunk seam")
		var mesh=world.chunks[i].mesh
		var pts=mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
		check(pts.size()==144,"single connected bed")
		for j in range(0,pts.size(),3):
			var p=(pts[j]+pts[j+1]+pts[j+2])/3
			check(absf(world.road.deck(i*48-p.z,p.x)-p.y)<0.00005,"deck vs triangle")
		world.detail=2
		var high=world.make_chunk(i)
		check(m.bed.commit().surface_get_arrays(0)==high.bed.commit().surface_get_arrays(0),"same road all tiers")
		world.detail=0
	print("max_turn=",max_turn," max_grade=",max_grade," minimum_half_clearance=",min_room," trunks=",trunks," rocks=",stones)
	print("landscape checks=",checks," failures=",failures)
	quit(int(failures>0))

func traverse(b,d):
	for alternate in [true,false]:
		var sim=Drive.new(502+b,b,d)
		var a=sim.state
		var r=sim.road
		a.s=102.0
		a.x=r.x(a.s)
		a.yaw=atan(r.slope(a.s))
		for tick in 1800:
			var target=atan((r.center(a.s+6,alternate)-a.x)/6)
			sim.control((target-a.yaw)*3,1 if a.v<9 else 0)
			sim.step(1.0/60)
			if a.s>280 or a.over: break
		check(a.s>280 and a.damage==0 and a.impact==0,"both routes %d %d %s"%[b,d,alternate])
