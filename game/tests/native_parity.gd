extends SceneTree
const Port := preload("res://ports/simulation_port.gd")
const Codec := preload("res://ports/checkpoint.gd")

func compare(seed_text: String,preset: int,duration: int) -> bool:
	var ref := Port.new()
	ref.use_native = false
	var fast := Port.new()
	fast.use_native = true
	var cfg := Port.Contract.basin_config(seed_text,preset)
	cfg.model = "life-1"
	cfg.counts = [230,35,35]
	if ref.create_world(cfg).code!="OK" or fast.create_world(cfg).code!="OK":
		return false
	var times := []
	for i in duration:
		if i==25:
			for p in [ref,fast]:
				if p.enqueue({"version":1,"source":"creator","run_id":"1","sequence":1,"target_tick":26,
						"type":"set_drought","payload":{"enabled":true}}).code!="QUEUED":
					return false
		ref.advance_ticks(1)
		var start := Time.get_ticks_usec()
		if fast.advance_ticks(1)!="OK":
			return false
		times.append(Time.get_ticks_usec()-start)
		if ref.read_frame()!=fast.read_frame() or ref.read_metrics()!=fast.read_metrics():
			print("MISMATCH ",i+1)
			for a in ref._kernel.life.agents.values():
				var b = fast._kernel.life.agents.get(a.id)
				if not b or [a.pos,a.direction,a.travel,a.action,a.hp,a.energy,a.target,a.rng]!=[b.pos,b.direction,b.travel,b.action,b.hp,b.energy,b.target,b.rng]:
					for x in [a,b]:
						if x:
							print(x.id," ",JSON.stringify([x.pos.x,x.pos.y,x.direction.x,x.direction.y,x.travel.x,x.travel.y,x.action,x.energy,x.target,x.rng,x.scores],"",true,true))
					break
			return false
		if i%50==49 or i==duration-1:
			var first := Codec.pack_state(ref)
			var second := Codec.pack_state(fast)
			for key in first:
				if first[key]!=second[key]:
					print("STATE_MISMATCH ",key," tick ",i+1)
					return false
			if ref.state_hash()!=fast.state_hash():
				return false
		if i==99:
			var resumed := Port.new()
			resumed.use_native = true
			resumed.create_world(cfg)
			var state: Dictionary = JSON.parse_string(JSON.stringify(Codec.pack_state(fast),"",true,true))
			if not Codec.unpack(resumed,state,100) or resumed.state_hash()!=ref.state_hash():
				return false
			fast = resumed
	times.sort()
	print("MATCH ",seed_text," preset ",preset," ticks ",duration," p95_us ",times[floori(.95*duration)]," hash ",fast.state_hash())
	return true

func _initialize() -> void:
	if not ClassDB.class_exists("GenesisKernel"):
		printerr("Native extension missing")
		quit(2)
		return
	var adapter = ClassDB.instantiate("GenesisKernel")
	if not adapter.step([],[],[],PackedInt32Array(),PackedByteArray(),PackedByteArray()).is_empty():
		quit(1)
		return
	for scenario in [["101",0,400],["202",3,200],["303",4,200],["101",1,200],["303",2,200]]:
		if not compare(scenario[0],scenario[1],scenario[2]):
			quit(1)
			return
	print("NATIVE_PARITY_OK")
	quit(0)
