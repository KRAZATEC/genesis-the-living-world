extends SceneTree
const Port := preload("res://ports/simulation_port.gd")
const Codec := preload("res://ports/checkpoint.gd")
var checks := 0
var failed := 0

func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		push_error(label)
		failed += 1

func _initialize() -> void:
	for seed_text in ["101","202","303"]:
		var hashes := {}
		for preset in [0,3,4]:
			var cfg := Port.Contract.basin_config(seed_text,preset)
			cfg.model = "life-1"
			cfg.counts = [230,35,35]
			var p := Port.new()
			check(p.create_world(cfg).code=="OK","start")
			var map: String = p.read_metrics().map_hash
			check(not hashes.has(map),"distinct map")
			hashes[map] = true
			var valid := true
			for a in p.read_frame().animals:
				if p.query_cell(floori(a.x/4)+floori(a.z/4)*128).spawn!="OK":
					valid = false
			check(valid,"suitable founders")
			p.advance_ticks(40)
			var clone := Port.new()
			clone.create_world(cfg)
			var state: Variant = JSON.parse_string(JSON.stringify(Codec.pack_state(p),"",true,true))
			check(Codec.unpack(clone,state,40),"load")
			clone.advance_ticks(10)
			p.advance_ticks(10)
			check(clone.state_hash()==p.state_hash(),"continuation")
			var m := p.read_metrics()
			check(m.sample==300+m.births-m.deaths and m.grazed==m.consumed_mbu,"ledger")
			print("BIOME ",seed_text," preset ",preset," living ",m.sample," stock ",m.stock_mbu," hash ",p.state_hash())
	print("BIOME_RESULT checks=",checks," failures=",failed)
	quit(1 if failed else 0)
