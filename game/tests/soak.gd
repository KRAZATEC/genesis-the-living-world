extends SceneTree

const Port := preload("res://ports/simulation_port.gd")

func _initialize() -> void:
	var p := Port.new()
	var args := OS.get_cmdline_user_args()
	if "reference" in args:
		p.use_native = false
	print("NATIVE ",p.use_native)
	var cfg := Port.Contract.basin_config(args[0] if args.size() else "101",0)
	var blocks := int(args[1]) if args.size()>1 else 1000
	if blocks<1 or blocks>1000:
		quit(2)
		return
	cfg.model = "life-1"
	cfg.counts = [230,35,35]
	if p.create_world(cfg).code!="OK":
		quit(1)
		return
	var start := Time.get_ticks_msec()
	for i in blocks:
		if p.advance_ticks(100)!="OK":
			quit(1)
			return
		var m := p.read_metrics()
		if 0 in m.counts:
			printerr("EXTINCTION ",m.tick," ",m.counts)
			quit(1)
			return
		if m.sample!=300+m.births-m.deaths or m.sample>1000 or m.consumed_mbu!=m.grazed or m.stock_mbu<0:
			printerr("Accounting error at tick ",m.tick)
			quit(1)
			return
		for a in p.read_frame().animals:
			if not is_finite(a.x) or not is_finite(a.z) or a.hp<=0 or a.energy<0 or a.energy>100000:
				quit(1)
				return
		if i%10==9:
			print("SOAK ",m.tick," population ",m.counts," births ",m.births," deaths ",m.deaths," stock ",m.stock_mbu," memory ",OS.get_static_memory_usage()," ms ",Time.get_ticks_msec()-start)
	print("SOAK_DONE ",p.state_hash())
	quit(0)
