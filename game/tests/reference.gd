extends SceneTree

const Port := preload("res://ports/simulation_port.gd")
const C := preload("res://domain/contract.gd")
const Stream := preload("res://domain/stream.gd")
const GOLD := {
	"101": ["a050c8227f25aad2c0f25396b80d2c419b69f871f9cd213902770d58b1a2c0ef","264538422e09e4bae2b7d9f67cf68d5f906cbef0b5584b528183a7b2aa9a6d38"],
	"202": ["9939c9ac8220af1171a6a13c3ca0f7b8c8a2d642d8f4963f2b876412805db974","838ebb9669c248958fd1cdd719639294289a26d3d5abc4996e07b732011022fd"]
}
var checks := 0
var failures: Array[String] = []
var traces: Array[Dictionary] = []
var examples: Array[Dictionary] = []

func check(ok: bool, name: String) -> void:
	checks += 1
	if not ok:
		failures.append(name)

func command(seq: int, tick: int, id := "") -> Dictionary:
	var payload := {"phase_step":20000} if id == "" else {"id":id,"x_mm":id.to_int(),"z_mm":100}
	return {"version":1,"run_id":"1","sequence":seq,"target_tick":tick,"source":"fixture",
		"type":"configure" if id == "" else "spawn","payload":payload}

func trace(seed_text: String, speed: int) -> String:
	var port := Port.new()
	var cfg := C.config(seed_text)
	check(port.create_world(cfg).code == "OK","create")
	cfg.seed = "0"
	var initial := port.state_hash()
	check(initial == GOLD[seed_text][0],"initial hash")
	var input := command(1,3)
	check(port.enqueue(input).code == "QUEUED","configure")
	input.payload.phase_step = 30000
	check(port.enqueue(JSON.parse_string(JSON.stringify(command(2,2,"10")))).code == "QUEUED","JSON command")
	check(port.enqueue(command(3,2,"2")).code == "QUEUED","spawn")
	check(port.set_speed(speed) == "OK","set speed")
	var old := port.read_frame()
	for i in range(0,100,speed):
		port.pump(100000)
	var frame := port.read_frame()
	check(old.tick == 0 and old.entities.is_empty(),"stable old frame")
	check(frame.is_read_only() and frame.entities.is_read_only() and frame.entities[0].is_read_only(),"immutable")
	check(frame.tick == 100 and port.read_frame(true).tick == 99,"frame pair")
	check(frame.entities[0].id == "2" and frame.entities[1].id == "10","numeric order")
	check(frame.phase_urad == 2036000,"start of tick commands")
	var page := port.read_events("0",2)
	check(page.events[0].sequence == 2 and page.events[1].sequence == 3,"sorted commands")
	var rest := port.read_events(page.next_cursor)
	check(rest.events.size() == 1 and rest.events[0].sequence == 1 and rest.events[0].code == "APPLIED","cursor")
	check(port.read_events("3").events.is_empty() and rest.events[0].payload.is_read_only(),"no duplicate events")
	check(port.read_metrics().applied == 3 and port.read_metrics().markers == 2,"metrics")
	if examples.is_empty():
		examples.assign([C.config(seed_text),command(1,3),command(2,2,"10"),
			page.events[0],rest.events[0],frame,port.read_metrics()])
	check(port.timing().achieved == speed,"achieved speed")
	var digest := port.state_hash()
	check(digest == GOLD[seed_text][1],"tick 100 hash")
	traces.append({"seed":seed_text,"speed":speed,"initial":initial,"tick":frame.tick,"hash":digest})
	return digest

func validation() -> void:
	var port := Port.new()
	for value in ["-1","01","9223372036854775808","1.5"," 3",""]:
		check(port.create_world(C.config(value)).code == "BAD_CONFIG","bad seed")
	for value in [NAN,INF,-INF,0,1.5,86401,true,"2",null]:
		var cfg := C.config("0")
		cfg.day_seconds = value
		check(port.create_world(cfg).code == "BAD_CONFIG","bad day")
	check(port.create_world(C.config("9223372036854775807")).code == "OK","max seed")
	check(port.create_world(C.config("0")).code == "ALREADY_ACTIVE","no implicit replace")
	var before := port.state_hash()
	for field in ["type","source","version","sequence","run_id","target_tick","payload"]:
		var bad := command(1,1)
		bad[field] = "unknown"
		check(port.enqueue(bad).code != "QUEUED","invalid "+field)
	for t in [0,-1,6001,INF,NAN,1.5]:
		var bad := command(1,1)
		bad.target_tick = t
		check(port.enqueue(bad).code == "BAD_TICK","tick bounds")
	for value in [NAN,INF,-INF,-1,512000,1.25,"1",false,null]:
		var bad := command(1,1,"1")
		bad.payload.x_mm = value
		check(port.enqueue(bad).code == "BAD_PAYLOAD","invalid position")
	var malformed := command(1,1)
	malformed.payload.extra = 2
	check(port.enqueue(malformed).code == "BAD_PAYLOAD","unknown payload field")
	check(port.enqueue(command(1,1,"01")).code == "BAD_PAYLOAD","invalid id")
	check(port.state_hash() == before,"rejection does not mutate")
	var max_id := command(1,1,"1")
	max_id.payload.id = "9223372036854775807"
	check(port.enqueue(max_id).code == "QUEUED","64 bit ID")
	check(port.enqueue(max_id).code == "BAD_SEQUENCE","duplicate sequence")
	max_id.sequence = 2
	check(port.enqueue(max_id).code == "DUPLICATE_ID","pending duplicate")
	port.advance_ticks(1)
	max_id.target_tick = 2
	check(port.enqueue(max_id).code == "DUPLICATE_ID","live duplicate")
	check(port.read_frame().entities[0].id == max_id.payload.id,"ID precision")
	check(port.read_events("2").code == "BAD_PAGE" and port.read_events("0",65).code == "BAD_PAGE","bad pages")
	check(port.reset({}).code == "BAD_CONFIG" and port.read_frame().tick == 1,"failed reset atomic")
	check(port.reset(C.config("0")).run_id == "2" and port.read_frame().entities.is_empty(),"reset")
	check(port.enqueue(command(1,1)).code == "WRONG_RUN","stale run")
	port.dispose()
	check(port.pump(1) == "NO_WORLD" and port.read_frame().code == "NO_WORLD","disposed")

func scheduling() -> void:
	var p := Port.new()
	p.create_world(C.config("101"))
	check(p.step() == "NOT_PAUSED" and p.set_speed(3) == "BAD_SPEED","bad clock controls")
	check(p.pump(-1) == "BAD_DELTA" and p.pump(NAN) == "BAD_DELTA","bad time")
	check(p.advance_ticks(10001) == "BAD_COUNT","batch bound")
	p.pump(50000)
	check(p.timing().alpha == .5 and p.read_frame().tick == 0,"fraction")
	p.set_paused(true)
	p.pump(1000000)
	check(p.advance_ticks(1) == "PAUSED" and p.read_frame().tick == 0,"pause")
	check(p.step() == "OK" and p.read_frame().tick == 1,"single tick")
	p.set_paused(false)
	p.pump(50000)
	check(p.read_frame().tick == 2,"remainder conserved")
	p.set_speed(10)
	p.pump(1000000)
	check(p.read_frame().tick == 18 and p.timing().backlog == 84 and p.timing().achieved == 1.6,"overload")
	for i in 6:
		p.pump(0)
	check(p.read_frame().tick == 102 and p.timing().backlog == 0,"drain debt")
	var direct := Port.new()
	direct.create_world(C.config("101"))
	direct.advance_ticks(102)
	check(p.state_hash() == direct.state_hash(),"batch equivalence")

func retention() -> void:
	var port := Port.new()
	port.create_world(C.config("0"))
	for i in 3:
		for j in 128:
			port.enqueue(command(i*128+j+1,i+1))
		check(port.enqueue(command((i+1)*128+1,i+1)).code == "QUEUE_FULL","queue limit")
		port.advance_ticks(1)
	check(port.read_events("0").code == "STALE_CURSOR","expired cursor")
	check(port.read_events("128",1).events[0].event_id == "129","oldest retained")
	port.advance_ticks(7)
	check(port.read_metrics().evicted_events == 128,"eviction count")

func boundaries() -> void:
	var port := Port.new()
	check(port.create_world(JSON.parse_string(JSON.stringify(C.config("0")))).code == "OK","JSON config")
	var before := port.state_hash()
	for i in 64:
		var cmd := command(i+1,1,str(i+1))
		check(port.enqueue(cmd).code == "QUEUED","reservation")
	check(port.state_hash() != before,"pending work affects hash")
	check(port.enqueue(command(65,1,"65")).code == "ENTITY_LIMIT","reserved entity limit")
	port.advance_ticks(1)
	check(port.read_frame().entities.size() == 64 and port.read_metrics().tick == 0,"sample cadence")
	check(port.enqueue(command(65,2,"65")).code == "ENTITY_LIMIT","live entity limit")
	check(port.enqueue(command(65,1)).code == "BAD_TICK","past tick")
	var cmd := command(65,2)
	cmd.payload.phase_step = 1
	check(port.enqueue(cmd).code == "QUEUED","lower phase bound")
	cmd = command(66,2)
	cmd.payload.phase_step = 100000
	check(port.enqueue(cmd).code == "QUEUED","upper phase bound")
	port.advance_ticks(1)
	check(port.read_frame().phase_urad == 138000,"same-tick last assignment")
	check(port.read_events("0",64).events.size() == 64,"maximum event page")
	check(port.read_events("64",64).events.size() == 2,"partial event page")

func _initialize() -> void:
	var state := Stream.derive(101,"probe")
	for expected in [281679796,1246463559,1993118490,407761543]:
		check(state == expected,"RNG vector")
		state = Stream.advance(state)
	check(Stream.derive(101,"marker",2) == 949705285 and Stream.derive(101,"marker",10) == 1562126124,"keyed streams")
	validation()
	scheduling()
	retention()
	boundaries()
	var baseline := trace("101",1)
	check(trace("101",1) == baseline,"repeat")
	for speed in [2,5,10]:
		check(trace("101",speed) == baseline,"speed equivalence")
	check(trace("202",1) != baseline,"seed divergence")
	print("PROTOCOL_EXAMPLES ",JSON.stringify(examples))
	print("REFERENCE_RESULT ",JSON.stringify({"checks":checks,"failures":failures,"traces":traces}))
	quit(0 if failures.is_empty() else 1)
