extends RefCounted

const Port := preload("res://ports/simulation_port.gd")
var seeds := []
var ticks := 0
var treatment := 2
var rows := []
var session: Port
var done := false
var error := ""
var current := 0
var canceled := false

func cancel() -> void:
	if done or seeds.is_empty():
		return
	canceled = true
	done = true
	error = "CANCELED"
	session = null

func configure(list: Array,duration: int,preset: int) -> bool:
	if not seeds.is_empty() or list.size()<1 or list.size()>12 or duration<10 or duration>10000 or duration%10!=0 or preset not in [1,2,3,4]:
		return false
	var seen := {}
	for seed_text in list:
		if not Port.Contract.identifier(seed_text,true) or seen.has(seed_text):
			return false
		seen[seed_text] = true
	seeds = list.duplicate()
	seeds.make_read_only()
	ticks = duration
	treatment = preset
	return true

func step() -> void:
	if done or seeds.is_empty():
		return
	var seed_text: String = seeds[rows.size()>>1]
	var preset := treatment if rows.size()%2 else 0
	if not session:
		session = Port.new()
		var cfg := Port.Contract.basin_config(seed_text,preset)
		cfg.model = "life-1"
		cfg.counts = [230,35,35]
		error = session.create_world(cfg).code
		if error!="OK":
			done = true
			return
		session.observe(true)
		current = 0
	var count := mini(5,ticks-current)
	error = session.advance_ticks(count)
	if error!="OK":
		done = true
		return
	current += count
	if current==ticks:
		var row := {"config":session.read_frame().config,"metrics":session.read_metrics(),"hash":session.state_hash()}
		Port.Contract.freeze(row)
		rows.append(row)
		session = null
		current = 0
		done = rows.size()==seeds.size()*2

func report() -> Dictionary:
	var snapshot := {"version":1,"build":preload("res://ports/archive.gd").new().build(),"seeds":seeds,
		"ticks":ticks,"treatment":treatment,"complete":done and error=="OK","rows":rows.duplicate(),
		"canceled":canceled,"unfinished_ticks":current,"completed_runs":rows.size(),
		"units":{"sample":"living individuals","stock_mbu":"milli-biomass","tick":"100 ms"},"cap":1000}
	Port.Contract.freeze(snapshot)
	return snapshot
