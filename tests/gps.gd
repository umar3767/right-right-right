extends SceneTree
const GPS=preload("res://gps.gd")
const Road=preload("res://road.gd")
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		if failures<8: printerr("FAIL ",label)

func _initialize():
	var g=GPS.new()
	var pose={s=0.0,x=0.0,yaw=0.0}
	var lcd=Rect2(25,43,320,200)
	g.configure(lcd,pose,1,1.0,Vector2.ZERO)
	check(g.anchor.is_equal_approx(Vector2(185,190)),"known pivot")
	check(g.project(5.8,11.6).is_equal_approx(Vector2(195,170)),"known world axes")
	pose.yaw=PI/2
	g.configure(lcd,pose,1,1.0,Vector2.ZERO)
	check(g.project(11.6,-5.8).is_equal_approx(Vector2(195,170)),"eastward yaw")
	var clipped=g.clip(Vector2(0,64),Vector2(500,64),lcd)
	check(clipped==[Vector2(25,64),Vector2(345,64)],"both endpoints outside")
	check(g.clip(Vector2.ZERO,Vector2(0,300),lcd).is_empty(),"parallel outside")
	var road=Road.new(502,0,1)
	var poses=0
	for box in [Rect2(10,20,169,99),lcd,Rect2(117,88,628,401)]:
		for level in 3:
			for zoom in [0.63,1.0,2.7]:
				for s in [-24000000.125,-48.1,-0.001,0.0,47.999,48.001,112.0,151.25,192.0,231.5,272.0,384.0,1152.0,24000000.35]:
					for branch in [false,true]:
						poses+=1
						pose.s=s
						pose.x=road.center(s,branch)+(-4.83 if branch else 0.0)
						pose.yaw=atan(road.slope(s))+0.42
						var pan=Vector2(12,-10) if branch else Vector2.ZERO
						g.configure(box,pose,level,zoom,pan)
						var direction=Vector2(sin(pose.yaw),cos(pose.yaw))
						var p=g.project(pose.x,s)
						check(p.distance_to(g.anchor)<0.0001 and box.has_point(p),"car pivot")
						for reverse in [-1,1]:
							var target=g.project(pose.x+direction.x*reverse*5,s+direction.y*reverse*5)
							check((target-p).distance_to(Vector2.UP*reverse*5*g.scale)<0.0003,"body heading and reverse")
						var strips=g.paths(road)
						check(g.samples.size()<=505 and strips.size()>0,"bounded path cache")
						var t=floori(s/2)*2
						for alt in [false,true]:
							var dx=road.center(t,alt)-pose.x
							var delta=Vector2(dx,s-t)
							var expected=p+Vector2(delta.dot(Vector2(direction.y,direction.x)),delta.dot(Vector2(-direction.x,direction.y)))*g.scale
							var found=false
							for strip in strips:
								for vertex in strip:
									if vertex.distance_to(expected)<0.001: found=true
							if box.grow(-6).has_point(expected): check(found,"actual station in line")
						var remaining=g.configure(box,pose,level,zoom,Vector2(3000,-1200))
						check(box.grow(-22).has_point(g.anchor),"pan keeps position visible")
						check(remaining.distance_to(g.configure(box,pose,level,zoom,remaining))<0.001,"no pan creep")
	print("gps checks=",checks," failures=",failures," poses=",poses)
	quit(int(failures>0))
