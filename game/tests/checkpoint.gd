extends SceneTree
const Port := preload("res://ports/simulation_port.gd")
const Archive := preload("res://ports/archive.gd")
var failures := []
var checks := 0

func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func _initialize() -> void:
	var archive := Archive.new()
	archive.path = "user://qa-checkpoint-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	var cfg := Port.Contract.basin_config("101",0)
	cfg.model = "life-1"
	cfg.counts = [230,35,35]
	var p := Port.new()
	check(p.create_world(cfg).code=="OK","create")
	var cmd := {"version":1,"run_id":"1","target_tick":12,"sequence":1,"type":"set_drought","source":"creator","payload":{"enabled":true}}
	check(p.enqueue(cmd).code=="QUEUED","treatment")
	cmd.sequence = 2
	cmd.type = "transplant"
	cmd.payload = {"origin":8256,"destination":8256,"amount_mbu":1000}
	check(p.enqueue(cmd).code=="BAD_PAYLOAD","same cell")
	cmd.payload.destination = 8257
	cmd.payload.amount_mbu = -1
	check(p.enqueue(cmd).code=="BAD_PAYLOAD","negative transfer")
	cmd.payload.amount_mbu = 1000
	p.observe(true)
	check(p.enqueue(cmd).code=="READ_ONLY","observer transplant")
	p.observe(false)
	check(p.enqueue(cmd).code=="QUEUED","plant transfer")
	cmd.sequence = 3
	cmd.payload.amount_mbu = 100000
	check(p.enqueue(cmd).code=="QUEUED","capacity evaluated on tick")
	check(archive.write(p).begins_with("Step"),"pending guard")
	p.advance_ticks(257)
	check(p.read_events("1",2).events.map(func(e): return e.code)==["APPLIED","STOCK_OR_SPACE_LIMIT"],"transfer outcomes")
	p.set_paused(true)
	var start := Time.get_ticks_usec()
	var message := archive.write(p)
	var elapsed := Time.get_ticks_usec()-start
	check(message.begins_with("Saved"),message)
	start = Time.get_ticks_usec()
	var data := archive.latest()
	if data.is_empty():
		print("FAILED ",failures)
		quit(1)
		return
	var restored := archive.begin(data)
	print("CHECKPOINT tick=257 bytes=",FileAccess.open(archive.path,FileAccess.READ).get_length()," write_us=",elapsed," read_us=",Time.get_ticks_usec()-start)
	check(restored!=null and restored.state_hash()==p.state_hash(),"boundary hash")
	var lock := archive.path+".writing"
	var acquired := DirAccess.make_dir_absolute(lock)==OK
	check(acquired,"reserve slot")
	if acquired:
		check(archive.write(p).begins_with("Save locked") and archive.latest().hash==data.hash,"competing save cannot overwrite")
		check(DirAccess.remove_absolute(lock)==OK,"release test reservation")
	var replay := archive.begin(data,true)
	check(archive.advance(replay,data,data.tick) and replay.state_hash()==p.state_hash(),"replay")
	var branch := archive.fork(data,replay)
	check(branch!=null and branch.read_frame().run_id!=p.read_frame().run_id and branch.provenance.hash==p.state_hash(),"fork provenance")
	if branch:
		branch.advance_ticks(2)
		check(branch.read_frame().tick==259 and p.read_frame().tick==257,"fork isolation")
		check(archive.slot(".branch").write(branch).begins_with("Saved"),"save branch")
	check(restored.journal()==p.journal(),"events and history")
	for key in p.read_metrics():
		var value: Variant = p.read_metrics()[key]
		var back: Variant = restored.read_metrics()[key]
		if key=="diversity":
			check(absf(value-back)<1e-14,"diversity")
		else:
			check(value==back,"metric "+key)
	p.set_paused(false)
	p.advance_ticks(100)
	restored.advance_ticks(100)
	check(p.state_hash()==restored.state_hash(),"continuation")
	var broken: Dictionary = data.duplicate(true)
	broken.checkpoint.living[0][1] = -5
	check(archive.begin(broken)==null,"bounds")
	broken = data.duplicate(true)
	broken.checkpoint.lineage[0].parents = ["1","2"]
	check(archive.begin(broken)==null,"cycle")
	broken = data.duplicate(true)
	broken.checkpoint.stock[0] = 200000
	check(archive.begin(broken)==null,"stock")
	var file := FileAccess.open(archive.path,FileAccess.WRITE)
	file.store_string("0".repeat(64)+"\n"+JSON.stringify(data))
	file.close()
	check(archive.latest().is_empty(),"checksum")
	data.version = 44
	var body := JSON.stringify(data)
	file = FileAccess.open(archive.path,FileAccess.WRITE)
	file.store_string(body.sha256_text()+"\n"+body)
	file.close()
	check(archive.latest().is_empty(),"version")
	print("CHECKPOINT_RESULT checks=",checks," failures=",failures.size()," ",failures)
	quit(1 if failures else 0)
