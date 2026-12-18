extends SceneTree
const Resources := preload("res://domain/resources.gd")
const Stream := preload("res://domain/stream.gd")

func _initialize() -> void:
	var r := Resources.new()
	r.capacity.resize(1)
	r.biomass.resize(1)
	r.seeds.resize(1)
	var state := 101
	for i in 4096:
		state = Stream.advance(state)
		var cap := (i%101)*1000
		var biomass := 0 if i%9==0 else (cap if i%11==0 else state%(cap+1))
		var seeds := state%301
		var sun := state%1001
		var rain := state%101
		var temp := state%750-180
		var req := 1+state%900
		r.capacity[0] = cap
		r.biomass[0] = biomass
		r.total = biomass
		r.seeds[0] = seeds
		r.grow(sun,rain,temp,i%2==1)
		var amount: int = r.take(0,req).taken
		print("TRACE ", " ".join([state,cap,biomass,seeds,sun,rain,temp,i%2,req,r.biomass[0],r.seeds[0],amount]))
	quit(0)
