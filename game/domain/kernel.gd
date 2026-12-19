extends RefCounted

const Contract := preload("res://domain/contract.gd")
const Stream := preload("res://domain/stream.gd")
const WorldField := preload("res://domain/environment.gd")
var field: WorldField
const Life := preload("res://domain/life.gd")
var life: Life
var creation_error := "OK"
const EVENT_LIMIT := 256

class Marker:
	var id: int
	var x_mm: int
	var z_mm: int
	var rng: int

	func _init(p: Dictionary, world_seed: int) -> void:
		id = p.id.to_int()
		x_mm = p.x_mm
		z_mm = p.z_mm
		rng = Stream.derive(world_seed,"marker",id)

	func record() -> Dictionary:
		return {"id": str(id), "x_mm": x_mm, "z_mm": z_mm, "rng": rng}

var run_id: String
var tick := 0
var _seed: int
var _config: Dictionary
var _system_rng: int
var _phase := 0
var _phase_step := 38000
var _queue: Array[Dictionary] = []
var _entities: Dictionary[int, Marker] = {}
var _sequence := 0
var _events: Array[Dictionary] = []
var _cursor := 0
var _previous: Dictionary
var _current: Dictionary
var _metrics: Dictionary
var observer := false
var native: RefCounted
var fault := ""

func _init(c: Dictionary, run: String) -> void:
	run_id = run
	_seed = c.seed.to_int()
	_config = Contract.config(str(_seed))
	_config.day_seconds = int(c.day_seconds)
	if c.model in [Contract.BASIN,"life-1"]:
		_config = Contract.basin_config(c.seed,int(c.preset))
		field = WorldField.new(_config)
		if c.model=="life-1":
			_config.model = c.model
			_config.counts = [int(c.counts[0]),int(c.counts[1]),int(c.counts[2])]
			life = Life.new(field,_seed)
			creation_error = life.populate(_config.counts)
	_system_rng = Stream.derive(_seed,"probe")
	_publish()
	_previous = _current

func enqueue(raw: Variant) -> Dictionary:
	if observer:
		return {"code":"READ_ONLY"}
	var error := Contract.command_error(raw,run_id,tick,_sequence,field != null)
	if error != "":
		return {"code": error}
	if _queue.size() >= Contract.MAX_QUEUE:
		return {"code": "QUEUE_FULL"}
	var command := Contract.normalized(raw)
	if command.type=="transplant" and not life:
		return {"code":"UNKNOWN_COMMAND"}
	if command.type=="introduce":
		if not life:
			return {"code":"UNKNOWN_COMMAND"}
		if field.land.spawn_error(command.payload.cell)!="OK":
			return {"code":"UNSUITABLE_HABITAT"}
	if command.type == "spawn":
		if _entities.has(command.payload.id.to_int()):
			return {"code": "DUPLICATE_ID"}
		var count := _entities.size()
		for pending in _queue:
			if pending.type == "spawn":
				count += 1
				if pending.payload.id == command.payload.id:
					return {"code": "DUPLICATE_ID"}
		if count >= Contract.MAX_ENTITIES:
			return {"code": "ENTITY_LIMIT"}
	_sequence = command.sequence
	_queue.append(command)
	_queue.sort_custom(_before)
	return {"code": "QUEUED", "sequence": _sequence, "target_tick": command.target_tick}

static func _before(a: Dictionary, b: Dictionary) -> bool:
	if a.target_tick == b.target_tick:
		return a.sequence < b.sequence
	return a.target_tick < b.target_tick

func _apply(command: Dictionary) -> void:
	var p: Dictionary = command.payload
	var outcome := "APPLIED"
	if command.type=="transplant":
		if not field.stock.transplant(p.origin,p.destination,p.amount_mbu):
			outcome = "STOCK_OR_SPACE_LIMIT"
	elif command.type == "introduce":
		var pos := Vector2((p.cell%128)*4+2,(p.cell>>7)*4+2)
		var animal := life.add(p.kind,pos,null,null,p.genes)
		if animal:
			life.record("introduced",animal.id)
		else:
			outcome = "CAPACITY_LIMIT"
	elif command.type == "set_drought":
		field.drought = p.enabled
	elif command.type == "spawn":
		var marker := Marker.new(p,_seed)
		_entities[marker.id] = marker
	else:
		_phase_step = p.phase_step
	_cursor += 1
	var event := {"version": 1, "run_id": run_id, "event_id": str(_cursor), "tick": tick,
		"type": command.type, "sequence": command.sequence, "code": outcome, "payload": p}
	if field:
		event.source = command.source
	Contract.freeze(event)
	_events.append(event)
	if _events.size() > EVENT_LIMIT:
		_events.pop_front()

func advance(present:=true) -> void:
	if fault!="":
		return
	tick += 1
	while not _queue.is_empty() and _queue.front().target_tick == tick:
		_apply(_queue.pop_front())
	if field and not field.advance(tick,native):
		fault = "NATIVE_GROWTH_FAILED"
		return
	if native:
		if not native.advance(life,tick):
			fault = "NATIVE_STEP_FAILED"
			return
	elif life:
		life.advance(tick)
	_system_rng = Stream.advance(_system_rng)
	_phase += _phase_step
	for id in _ids():
		_entities[id].rng = Stream.advance(_entities[id].rng)
	if present:
		_publish()
	elif tick%10==0:
		_sample_metrics()

func _ids() -> Array:
	var ids := _entities.keys()
	ids.sort()
	return ids

func _publish() -> void:
	_previous = _current
	var entities: Array[Dictionary] = []
	for id in _ids():
		entities.append(_entities[id].record())
	_current = {"version": 1, "model": _config.model, "run_id": run_id, "tick": tick,
		"phase_urad": _phase, "entities": entities, "event_cursor": str(_cursor)}
	if field:
		_current.climate = field.climate
		_current.config = _config
	if life:
		# Each nested item is frozen at its source. No recursive traversal of scalar fields.
		if not _config.is_read_only():
			Contract.freeze(_config)
		entities.make_read_only()
		_current.animals = life.snapshot()
		_current.make_read_only()
	else:
		Contract.freeze(_current)
	_sample_metrics()

func _sample_metrics() -> void:
	if tick % 10 == 0:
		_metrics = {"version": 1, "run_id": run_id, "tick": tick, "applied": _cursor,
			"markers": _entities.size(), "evicted_events": _cursor - _events.size()}
		if field:
			_metrics.merge(field.summary())
		if life:
			_metrics.merge(life.metrics())
		Contract.freeze(_metrics)

func frame(previous := false) -> Dictionary:
	return _previous if previous else _current

func metrics() -> Dictionary:
	return _metrics

func events(cursor: Variant, limit: Variant) -> Dictionary:
	if not Contract.identifier(cursor,true) or not Contract.whole(limit,1,64) or cursor.to_int() > _cursor:
		return {"code": "BAD_PAGE"}
	var base := _cursor - _events.size()
	var start: int = cursor.to_int() - base
	if start < 0:
		return {"code": "STALE_CURSOR", "oldest_cursor": str(base)}
	var page := _events.slice(start,start+int(limit))
	page.make_read_only()
	return {"code": "OK", "events": page, "next_cursor": str(base+start+page.size())}

func state_hash() -> String:
	# Only primitives, integer values, ASCII names and explicitly ordered arrays.
	var state := {"config": _config, "frame": _current, "system_rng": _system_rng,
		"phase_step": _phase_step, "sequence": _sequence, "pending": _queue}
	if field:
		state.environment = field.digest()
	if life:
		state.life = life.digest()
	return JSON.stringify(state,"",true).sha256_text()
