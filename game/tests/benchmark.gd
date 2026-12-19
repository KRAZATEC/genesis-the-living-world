extends Node
const Port := preload("res://ports/simulation_port.gd")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=5 or args[2] not in ["timing","soak"] or not Port.Contract.identifier(args[3],true) or not args[4].is_valid_int() or args[4].to_int() not in range(1,1001):
		get_tree().quit(2)
		return
	var p := Port.new()
	print("NATIVE ",p.use_native)
	var cfg := Port.Contract.basin_config(args[3],0)
	cfg.model = "life-1"
	cfg.counts = [230,35,35]
	if p.create_world(cfg).code!="OK":
		get_tree().quit(1)
		return
	var begin := Time.get_ticks_usec()
	if args[2]=="timing":
		var times := PackedInt64Array()
		for i in 400:
			var start := Time.get_ticks_usec()
			p.advance_ticks(1)
			times.append(Time.get_ticks_usec()-start)
		times.sort()
		print("combined us p50 ",times[200]," p95 ",times[380]," p99 ",times[396]," hash ",p.state_hash())
	else:
		for i in args[4].to_int():
			if p.advance_ticks(100)!="OK":
				get_tree().quit(1)
				return
			var m := p.read_metrics()
			if 0 in m.counts:
				printerr("EXTINCTION ",m.tick," ",m.counts)
				get_tree().quit(1)
				return
			if m.sample!=300+m.births-m.deaths or m.sample>1000 or m.grazed!=m.consumed_mbu or m.stock_mbu<0:
				get_tree().quit(1)
				return
			if i%10==9:
				print("COUNTS ",m.tick," ",m.counts," births ",m.births," deaths ",m.deaths)
		print("SOAK_DONE ",p.state_hash()," us ",Time.get_ticks_usec()-begin)
	get_tree().quit(0)
