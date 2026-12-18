extends RefCounted

const Stream := preload("res://domain/stream.gd")
const N := 128
const WIDTH := N + 1
const COUNT := N*N
const CELL := 4
const SIZE := N*CELL
const WATER := 0
const SHORE := 1
const MEADOW := 2
const ROCK := 3
const NAMES := ["Water","Shore","Meadow","Rock"]
var heights := PackedInt32Array()
var slope := PackedInt32Array()
var moisture := PackedByteArray()
var fertility := PackedByteArray()
var habitat := PackedByteArray()
var reachable := PackedByteArray()
var access := PackedByteArray()
var digest: String
var connected := 0
var _noise := PackedFloat32Array()

static func index(x: int, z: int) -> int:
	return z*N+x if x >= 0 and x < N and z >= 0 and z < N else -1

static func cell_at(x_m: float, z_m: float) -> int:
	if not is_finite(x_m) or not is_finite(z_m) or minf(x_m,z_m) < 0 or maxf(x_m,z_m) >= SIZE:
		return -1
	return index(floori(x_m/CELL),floori(z_m/CELL))

# Both visual and collision meshes use the NE to SW diagonal.
static func sample(h: PackedInt32Array, x_m: float, z_m: float) -> float:
	if not is_finite(x_m) or not is_finite(z_m) or minf(x_m,z_m) < 0 or maxf(x_m,z_m) > SIZE:
		return NAN
	var x := mini(N-1,floori(x_m/CELL))
	var z := mini(N-1,floori(z_m/CELL))
	var i := x+z*WIDTH
	var u := x_m/CELL - x
	var v := z_m/CELL - z
	if u+v <= 1.0:
		return (h[i]*(1.0-u-v)+h[i+1]*u+h[i+WIDTH]*v)*.001
	return (h[i+WIDTH+1]*(u+v-1.0)+h[i+1]*(1.0-v)+h[i+WIDTH]*(1.0-u))*.001

func _layer(x: float, z: float, span: float, offset: int) -> float:
	var u := x/span
	var v := z/span
	var i := floori(u)+floori(v)*64+offset
	u = smoothstep(0.0,1.0,u-floorf(u))
	v = smoothstep(0.0,1.0,v-floorf(v))
	return lerpf(lerpf(_noise[i],_noise[i+1],u),lerpf(_noise[i+64],_noise[i+65],u),v)

func generate(world_seed: int,preset:=0) -> void:
	var state := Stream.derive(world_seed,"basin-v1")
	_noise.resize(8192)
	for i in _noise.size():
		state = Stream.advance(state)
		_noise[i] = state/1073741824.0 - 1.0
	heights.resize(WIDTH*WIDTH)
	for z in WIDTH:
		for x in WIDTH:
			var a := x-64.0
			var b := z-64.0
			var r := sqrt(a*a+b*b)
			var broad := _layer(x,z,24,0)
			var hills := _layer(x,z,10,1324)
			var detail := _layer(x,z,3,4096)
			var lake := sqrt(pow((a+9.0)/22.0,2)+pow((b+23.0)/18.0,2))
			var shore := 1.0-smoothstep(.45,1.32,lake+.17*hills)
			var rim := smoothstep(29.0,69.0,r)
			var y := 6.5+rim*(56.0+31.0*broad+20.0*hills+6.0*detail)
			y += (9.0*broad+4.0*hills+detail)*smoothstep(3.0,28.0,r)
			y -= 18.0*shore
			if preset==3:
				y = 4.0+y*.70+7.0*smoothstep(8,12,y)
			elif preset==4:
				y += 4.0*hills*smoothstep(6,28,r)
			y += 18.0*smoothstep(58.0,64.0,maxf(absf(a),absf(b)))
			heights[x+z*WIDTH] = roundi(y*1000.0)
	slope.resize(COUNT)
	moisture.resize(COUNT)
	fertility.resize(COUNT)
	habitat.resize(COUNT)
	reachable.resize(COUNT)
	reachable.fill(0)
	access.resize(COUNT)
	access.fill(0)
	for z in N:
		for x in N:
			_classify(x,z)
			var i := z*N+x
			if preset==3 and habitat[i]!=WATER:
				moisture[i] = maxi(2,moisture[i]-35)
				fertility[i] = roundi(fertility[i]*.52)
	_noise.clear()
	_flood()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for bytes in [heights.to_byte_array(),slope.to_byte_array(),moisture,fertility,habitat,reachable,access]:
		ctx.update(bytes)
	digest = ctx.finish().hex_encode()

func _classify(x: int, z: int) -> void:
	var i := z*N+x
	var k := z*WIDTH+x
	var nw := heights[k]
	var ne := heights[k+1]
	var sw := heights[k+WIDTH]
	var se := heights[k+WIDTH+1]
	var h := (ne+sw)*.0005
	var grade := maxf(sqrt(pow(ne-nw,2)+pow(sw-nw,2)),sqrt(pow(ne-se,2)+pow(sw-se,2)))/4000.0
	slope[i] = roundi(rad_to_deg(atan(grade))*100)
	var wet := clampi(roundi(70.0-1.25*h+24.0*_layer(x,z,13,720)+25.0*(1.0-smoothstep(0,6,h))),4,100)
	moisture[i] = 100 if h <= 0 else wet
	if h <= 0:
		habitat[i] = WATER
	elif slope[i] > 3600 or h > 48:
		habitat[i] = ROCK
	elif h < 1.6 or mini(mini(nw,ne),mini(sw,se)) <= 0:
		habitat[i] = SHORE
	else:
		habitat[i] = MEADOW
	fertility[i] = clampi(roundi(wet*.85 + 20.0-grade*55.0),5,100) if habitat[i] == MEADOW else 0

func _flood() -> void:
	var queue := PackedInt32Array()
	var start := index(64,64)
	connected = 0
	if habitat[start] != MEADOW:
		return
	reachable[start] = 1
	queue.append(start)
	while connected < queue.size():
		var i := queue[connected]
		connected += 1
		for j in [i-1,i+1,i-N,i+N]:
			if j < 0 or j >= COUNT or absi(j%N-i%N)>1:
				continue
			if habitat[j] == WATER:
				access[i] = 1
			elif habitat[j] != ROCK and not reachable[j]:
				reachable[j] = 1
				queue.append(j)

func spawn_error(i: int) -> String:
	if i < 0 or i >= COUNT:
		return "OUT_OF_BOUNDS"
	if habitat[i] != MEADOW:
		return "UNSUITABLE_HABITAT"
	return "OK" if reachable[i] else "ISOLATED"

func view() -> Dictionary:
	# Detached packed arrays keep the renderer outside the model's write boundary.
	return {"heights": heights.duplicate(),"moisture": moisture.duplicate(),
		"habitat": habitat.duplicate(),"fertility": fertility.duplicate(),"hash":digest}
