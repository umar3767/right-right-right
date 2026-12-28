extends RefCounted
# The independent coordinate s increases towards world -Z. All clients sample
# the same curves and subtract the current chunk before converting to Vector3.
const VERSION = 1
const CHUNK = 48
var key: int
var biome: int
var level: int
var rain: bool

func _init(k: int, b: int, d: int):
	key = k
	biome = b
	level = d
	rain = noise(7) < 0.34

func noise(i: int) -> float:
	var n = (i * 1664525 + key * 1013904223 + 31 * biome) & 0x7fffffff
	n = ((n ^ (n >> 16)) * 1103515245) & 0x7fffffff
	return float((n ^ (n >> 13)) & 65535) / 65536.0

func x(s: float) -> float:
	var scale = [0.62, 1.0, 1.28][level] * (1.14 if biome == 1 else 1.0)
	var i = floori(s / 104.0)
	var u = s / 104.0 - i
	var bend = lerpf(noise(i)*2-1, noise(i+1)*2-1, u*u*(3-2*u))
	return scale * (14*bend + 9*sin(s/31 + key%19) + 3*sin(s/17 + key%41))

func height(s: float) -> float:
	return (3.6 if biome == 1 else 1.6)*sin(s/65+key%11) + 0.6*sin(s/27)

func fork(s: float) -> float:
	var t = fposmod(s,384.0)
	if t < 112 or t > 272:
		return 0
	return (1 if noise(floori(s/384)+113) > 0.5 else -1)*13*pow(sin((t-112)*PI/160),2)

func center(s: float, branch=false) -> float:
	return x(s) + (fork(s) if branch else 0.0)

func slope(s: float) -> float:
	return (x(s+0.5)-x(s-0.5))

func lateral(s: float, px: float) -> float:
	var a = px-x(s)
	var b = a-fork(s)
	return a if absf(a) <= absf(b) else b

func obstacle(i: int) -> Vector2:
	var s = i * CHUNK + 24
	if absf(fork(s)) > 0 or noise(i+200) > [0.18,0.44,0.75][level]:
		return Vector2(INF,INF)
	return Vector2(x(s) + (4.65 if noise(i+400)>0.5 else -4.65),s)
