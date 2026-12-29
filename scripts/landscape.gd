extends RefCounted
# Offline cutout library. All coordinates, branching rules and palettes are local.
const N=384
var rng=RandomNumberGenerator.new()
var atlas=Image.create(N*4,N*2,false,Image.FORMAT_RGBA8)
var origin:Vector2i

func rand(a=0.0,b=1.0):
	return rng.randf_range(a,b)

func stroke(p:Vector2,q:Vector2,width,color):
	var steps=maxi(1,ceili(p.distance_to(q)))
	var size=Vector2i(width,width)
	for j in steps+1:
		var v=Vector2i(p.lerp(q,float(j)/steps))
		if v.x>4 and v.x<N-width-4 and v.y>4 and v.y<N-width-4:
			atlas.fill_rect(Rect2i(origin+v,size),color)

func spruce(tile):
	var snow=tile==2
	var bark=Color("594238")
	stroke(Vector2(191,374),Vector2(191,78),5,bark)
	stroke(Vector2(192,250),Vector2(192,12),2,bark)
	for j in 49:
		var v=1-j/49.0
		var y=12+v*(222 if tile==1 else 288)
		var side=1 if j%2 else -1
		var reach=pow(v,0.72)*rand(90,173)*(1 if j%5 else 0.5)
		var p=Vector2(192,y+rand(-6,5))
		var last=p
		var base=Color("20332b").lerp(Color("6e7d49") if tile==1 else Color("637967"),rand(0.02,0.96)-v*0.12)
		for k in 20:
			var t=(k+1)/20.0
			var q=p+Vector2(side*t*reach,reach*(t*0.43-t*t*0.26)+rand(-2,2))
			stroke(last,q,2,bark if k<6 else base)
			for h in 4:
				var twig=q+Vector2(rand(-8,8)*v,rand(-5,5)*v)
				var tip=twig+Vector2(side*rand(1,15),rand(-10,15))*(0.35+v*0.59)
				var color=base.darkened(rand(-0.24,0.23))
				if snow and tip.y<q.y+3: color=Color("d2dfe0").darkened(rand(0,0.23))
				stroke(twig,tip,rng.randi_range(1,4),color)
				stroke(twig.lerp(tip,0.6),tip+Vector2(side*4,-2),1,color)
			last=q

func limb(p,angle,len,depth,bush):
	var q=p+Vector2(sin(angle),-cos(angle))*len
	stroke(p,q,1+depth*depth/4,Color("4d4136"))
	if depth>0:
		for dir in [-1,1]:
			limb(q,angle*0.71+dir*rand(0.25,0.87),len*rand(0.66,0.9),depth-1,bush)
	else:
		var base=Color("37412b").lerp(Color("b8b567") if bush else Color("94a051"),rand(0,0.92))
		for j in 90:
			var pt=q+Vector2(rand(-20,20),rand(-13,13))
			stroke(pt,pt+Vector2(rand(-6,6),rand(-7,3)),rng.randi_range(2,6),base.darkened(rand(-0.21,0.25)))

func bake(owner):
	rng.seed=628
	for k in 8:
		origin=Vector2i(k%4,k/4)*N
		if k<=2:
			spruce(k)
		elif k in [3,4]:
			for i in range(-2,3):
				limb(Vector2(191,378),i*0.32,82 if k==3 else 52,5,k==4)
		elif k==5:
			for j in 340:
				var p=Vector2(rand(29,354),rand(320,374))
				var tip=p+Vector2(rand(-58,78),-rand(45,295))
				var c=Color("596032").lerp(Color("d9bd7a"),rand())
				stroke(p,tip,rng.randi_range(2,5),c)
				if j%5==0: stroke(tip,tip+Vector2(3,-17),5,c.lightened(0.15))
		elif k==6:
			for j in 430:
				var p=Vector2(rand(75,302),rand(191,278))
				stroke(p,p+Vector2(rand(-66,66),-rand(26,153)),rng.randi_range(3,6),Color("667345").darkened(rand(-0.36,0.4)))
		else:
			for j in 29:
				var p=Vector2(rand(38,340),370)
				var tip=p+Vector2(rand(-18,18),-rand(160,338))
				stroke(p,tip,5,Color("71804e"))
				for h in 55:
					var a=p.lerp(tip,rand())
					stroke(a,a+Vector2(rand(-26,26),-rand(12,47)),4,Color("4a673e").darkened(rand(-0.46,0.28)))
	atlas.fix_alpha_edges()
	atlas.generate_mipmaps()
	owner.save(ImageTexture.create_from_image(atlas),"foliage")
	var noise=FastNoiseLite.new()
	noise.seed=134
	noise.frequency=0.019
	noise.fractal_octaves=6
	var base=noise.get_seamless_image(512,512)
	var stone=Image.create(512,512,false,Image.FORMAT_RGBA8)
	for y in 512:
		for x in 512:
			var v=base.get_pixel(x,y).r
			var grit=rand(0.12,0.88)
			stone.set_pixel(x,y,Color(v,grit,base.get_pixel(x,absi(y-256)/5).r,0.5))
	for j in 8700:
		var p=Vector2i(rng.randi()%508,rng.randi()%508)
		var size=Vector2i(rng.randi_range(1,3),rng.randi_range(1,2))
		var c=stone.get_pixelv(p)
		c.a=rand(0.0,0.25)
		stone.fill_rect(Rect2i(p,size),c)
		c.a=rand(0.63,1)
		stone.fill_rect(Rect2i(p+Vector2i(1,1),size),c)
	stone.generate_mipmaps()
	owner.save(ImageTexture.create_from_image(stone),"aggregate")
	var panorama=Image.create(2048,384,false,Image.FORMAT_RGB8)
	for x in 2048:
		var ridges=[]
		for k in 3:
			var h=0.0
			for n in 7:
				h+=sin(TAU*x*(5+k*2+(1<<n)*4)/2048+51*n+k*17)*pow(0.58,n)
			ridges.append(roundi(224+38*k+h*(38-9*k)+rand(-2,2)))
		for y in 384:
			var cloud=base.get_pixel(x%512,y).r
			var level=0.0
			for k in 3:
				if y>=ridges[k]: level=(k+1)/3.0
			var rock=base.get_pixel((x+y)%512,y).r
			panorama.set_pixel(x,y,Color(cloud,level,rock))
	panorama.generate_mipmaps()
	owner.save(ImageTexture.create_from_image(panorama),"horizon")
