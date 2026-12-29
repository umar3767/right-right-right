extends RefCounted
# The independent coordinate s increases towards world -Z. All clients sample
# the same curves and subtract the current chunk before converting to Vector3.
const VERSION = 4
const CHUNK = 48
var key: int
var biome: int
var level: int
const ZONE = 768
const BLEND = 192
const SURFACES = [1,0,1,3,2,0]
const GRIP = [1.0,0.87,0.74,0.63]
const WIDTH = 4.1
const LIMIT = 5.6
var route = []

func _init(k: int, b: int, d: int):
	key = k
	biome = b
	level = d
	route = [biome]
	var pool = [0,1,2,3,4,5]
	pool.erase(biome)
	for j in 5:
		route.append(pool.pop_at(int(noise(701+j)*pool.size())))

# Centre each zone on its spawn point, also when reversing into negative chunks.
func zone(s: float) -> int:
	return floori((s+ZONE*0.5)/ZONE)

func blend(s: float) -> float:
	return smoothstep(ZONE-BLEND,ZONE,fposmod(s+ZONE*0.5,ZONE))

func region(s: float, random_sample=0.5) -> int:
	return route[posmod(zone(s)+int(blend(s)>random_sample),6)]

func mix_at(values, s: float) -> float:
	var i = posmod(zone(s),6)
	return lerpf(values[route[i]],values[route[(i+1)%6]],blend(s))

func weather(s: float) -> float:
	var i = zone(s)
	var a = float(noise(4001+i)<0.23+level*0.18)
	var b = float(noise(4002+i)<0.23+level*0.18)
	var wet=lerpf(a,b,blend(s))*mix_at([1,0.95,0.08,0.92,0.85,1],s)
	if wet>0 and structure(floori(s/CHUNK))==2:
		var t=fposmod(s,2*CHUNK)
		wet*=1.0-smoothstep(0.0,14.0,minf(t,2*CHUNK-t))
	return wet

func surface(s: float) -> int:
	return SURFACES[region(s)]

func grip(s: float) -> float:
	return mix_at([GRIP[1],GRIP[0],GRIP[1],GRIP[3],GRIP[2],GRIP[0]],s)*(1.0-0.12*weather(s))*(1-0.06*level)

# Two consecutive chunks clear of forks, with approach space on both ends.
func structure(i: int) -> int:
	if posmod(i,8)>1 or i in [0,1]:
		return 0
	return posmod(floori(i/8.0)+key,3)

func barrier(i: int) -> bool:
	if structure(i)>0 or region(i*48+24) in [1,5]:
		return true
	var s=i*48
	return absf(slope(s+42)-slope(s+6))>0.28 or (region(s+24)!=2 and noise(8103+i)<0.18)

func noise(i: int) -> float:
	var n = (i * 1664525 + key * 1013904223 + 31 * biome) & 0x7fffffff
	n = ((n ^ (n >> 16)) * 1103515245) & 0x7fffffff
	return float((n ^ (n >> 13)) & 65535) / 65536.0

# Piecewise linear stations shared by the mesh, navigator and sim.
func x(s:float)->float:
	var t=floorf(s/2)*2
	if t==s: return bend_at(t)
	return lerpf(bend_at(t),bend_at(t+2),(s-t)/2)

func bend_at(s: float) -> float:
	var scale = [0.62, 1.0, 1.28][level] * mix_at([1,1.1,0.95,1,0.9,1.02],s)
	var i = floori(s / 104.0)
	var u = s / 104.0 - i
	var bend = lerpf(noise(i)*2-1, noise(i+1)*2-1, u*u*(3-2*u))
	# Keep long bends on hard routes, trim the short wave so a hairpin
	# and the random bend cannot stack into a sudden steering spike.
	var ripple=2.2 if level==2 else 3.0
	return scale * (14*bend + 9*sin(s/31 + key%19) + ripple*sin(s/17 + key%41))

func height(s:float)->float:
	var t=floorf(s/2)*2
	if t==s: return elevation(t)
	return lerpf(elevation(t),elevation(t+2),(s-t)/2)

func elevation(s: float) -> float:
	return mix_at([2.4,6.4,2.2,4.1,1.6,1.25],s)*sin(s/65+key%11) + 0.6*sin(s/27)

func fork(s:float)->float:
	var t=floorf(s/2)*2
	if t==s: return split(t)
	return lerpf(split(t),split(t+2),(s-t)/2)

func split(s: float) -> float:
	var t = fposmod(s,384.0)
	if t < 112 or t > 272:
		return 0
	return (1 if noise(floori(s/384)+113) > 0.5 else -1)*13*pow(sin((t-112)*PI/160),2)

func center(s: float, branch=false) -> float:
	return x(s) + (fork(s) if branch else 0.0)

func slope(s: float) -> float:
	return (x(s+2)-x(s-2))/4

# Convert normal widths to horizontal cross sections on oblique inclines.
func stretch(s,branch=false):
	var dx=slope(s)
	if branch:
		dx+=(fork(s+2)-fork(s-2))/4
	return sqrt(1+dx*dx)

func bank_angle(s):
	return clampf((slope(s-10)-slope(s+10))*0.054,-0.026,0.026)

func sample_row(t,cache):
	if cache.has(t):
		return cache[t]
	var row={left=edge(t,-1,false),right=edge(t,1,false),bank=bank_angle(t),x=x(t),y=height(t)}
	cache[t]=row
	return row

func deck(s,px,cache={}):
	# Interpolate on the actual triangle (left front to right rear diagonal
	# in the mesh). Each station has its own transverse slope.
	var t=floorf(s*0.5)*2
	if s==t: return height(t)+(px-x(t))*bank_angle(t)
	var u=(s-t)*0.5
	var a=sample_row(t,cache)
	var b=sample_row(t+2,cache)
	var v=lerpf(a.left,b.right,u)
	var y=lerpf(a.y+(a.left-a.x)*a.bank,b.y+(b.right-b.x)*b.bank,u)
	return y+(px-v)*(a.bank if px>v else b.bank)

func lateral(s: float, px: float) -> float:
	var a = px-x(s)
	var b = a-fork(s)
	if a==b:
		return a/stretch(s)
	a/=stretch(s)
	b/=stretch(s,true)
	return a if absf(a) <= absf(b) else b

func obstacle(i: int) -> Vector2:
	var s = i * CHUNK + 24
	if structure(i) or absf(fork(s)) > 0 or noise(i+200) > [0.18,0.44,0.75][level]:
		return Vector2(INF,INF)
	return Vector2(x(s) + (4.65 if noise(i+400)>0.5 else -4.65)*stretch(s),s)

# Same samples as the rendered 2 m ribbons, including the outside of forks.
const BANK=6.92
const ROCK_RADIUS=0.86
func edge(s:float,side:int,rail:bool)->float:
	var branch=fork(s)*side>0
	return center(s,branch)+side*(LIMIT if rail else BANK)*stretch(s,branch)

# These trunks exist on every quality level. Other scenery lies behind the bank.
func trunk(i:int,side:int)->Vector2:
	var s=i*CHUNK+(10 if side<0 else 36)
	if barrier(i) or region(s) not in [0,3] or noise(i*23+side+660)<0.32:
		return Vector2(INF,INF)
	return Vector2(edge(s,side,true),s)

func trunk_scale(i:int,side:int)->float:
	return 1.05+0.36*noise(i*17+side+177)
