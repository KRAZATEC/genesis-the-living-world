extends RefCounted

const Kernel := preload("res://domain/kernel.gd")
const Contract := preload("res://domain/contract.gd")
const SPEEDS := [1,2,5,10]
const TICK_US := 100000
const FRAME_BUDGET := 16
const MAX_INPUT_US := 86400000000

var _kernel: Kernel
var _generation := 0
var provenance := {}
var _paused := false
var _speed := 1
var _debt_us := 0
var _window_us := 0
var _window_ticks := 0
var _achieved := -1.0
var _task := -1
var _frames := []
var _published_metrics := {}
var worker_us := 0
var use_native := ClassDB.class_exists("GenesisKernel")

# While the kernel has a writer, only previously frozen views may be rendered.
func _worker_tick() -> void:
	var start := Time.get_ticks_usec()
	_kernel.advance()
	worker_us = Time.get_ticks_usec()-start

func synchronize() -> void:
	if _task<0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_frames.clear()
	_published_metrics = {}
	_debt_us -= TICK_US
	_window_ticks += 1

func create_world(config: Variant) -> Dictionary:
	if _kernel != null:
		return {"code": "ALREADY_ACTIVE"}
	return reset(config)

func reset(config: Variant) -> Dictionary:
	synchronize()
	if not Contract.valid_config(config):
		return {"code": "BAD_CONFIG"}
	var next := Kernel.new(config,str(_generation+1))
	if next.creation_error!="OK":
		return {"code":next.creation_error}
	if use_native and next.life:
		if not ClassDB.class_exists("GenesisKernel"):
			return {"code":"NATIVE_UNAVAILABLE"}
		next.native = preload("res://ports/native_tick.gd").new()
		if not next.native.bridge:
			return {"code":"NATIVE_INIT_FAILED"}
	if next.field and next.field.land.connected < 300:
		return {"code":"NO_REACHABLE_LAND"}
	_generation += 1
	provenance = {}
	_kernel = next
	_speed = 1
	_paused = false
	_debt_us = 0
	_clear_window()
	return {"code": "OK", "run_id": _kernel.run_id}

func dispose() -> void:
	synchronize()
	_kernel = null
	_debt_us = 0
	_clear_window()

func enqueue(command: Variant) -> Dictionary:
	synchronize()
	if not _kernel:
		return {"code": "NO_WORLD"}
	return _kernel.enqueue(command)

func observe(value: bool) -> void:
	synchronize()
	_kernel.observer = value

func observing() -> bool:
	synchronize()
	return _kernel.observer

func read_frame(previous := false) -> Dictionary:
	if _task>=0:
		return _frames[int(previous)]
	return _kernel.frame(previous) if _kernel else {"code": "NO_WORLD"}

func read_events(cursor: Variant, limit: Variant = 32) -> Dictionary:
	synchronize()
	return _kernel.events(cursor,limit) if _kernel else {"code": "NO_WORLD"}

func read_metrics() -> Dictionary:
	if _task>=0:
		return _published_metrics
	return _kernel.metrics() if _kernel else {"code": "NO_WORLD"}

func inspect_agent(id: int) -> Dictionary:
	synchronize()
	if not _kernel or not _kernel.life or not _kernel.life.lineage.has(id):
		return {}
	var life := _kernel.life
	var entry: Dictionary = life.ancestry(id).duplicate(true)
	if life.agents.has(id):
		entry.scores = life.agents[id].scores.duplicate()
	return entry

func journal() -> Dictionary:
	synchronize()
	if not _kernel or not _kernel.life:
		return {}
	return {"events":_kernel.life.events.duplicate(true),"history":_kernel.life.history.duplicate(true)}

func terrain() -> Dictionary:
	synchronize()
	return _kernel.field.land.view() if _kernel and _kernel.field else {"code":"NO_BASIN"}

func query_cell(i: Variant) -> Dictionary:
	synchronize()
	return _kernel.field.query(i) if _kernel and _kernel.field else {"code":"NO_BASIN"}

func biomass() -> PackedInt32Array:
	synchronize()
	return _kernel.field.stock.biomass.duplicate() if _kernel and _kernel.field else PackedInt32Array()

func state_hash() -> String:
	synchronize()
	return _kernel.state_hash() if _kernel else ""

func _clear_window() -> void:
	_window_ticks = 0
	_window_us = 0
	_achieved = -1.0

func set_speed(multiplier: Variant) -> String:
	synchronize()
	if not _kernel:
		return "NO_WORLD"
	if typeof(multiplier) != TYPE_INT or multiplier not in SPEEDS:
		return "BAD_SPEED"
	if _speed != multiplier:
		_speed = multiplier
		_clear_window()
	return "OK"

func set_paused(value: bool) -> String:
	synchronize()
	if not _kernel:
		return "NO_WORLD"
	if value != _paused:
		_paused = value
		_clear_window()
	return "OK"

func step() -> String:
	synchronize()
	if not _kernel:
		return "NO_WORLD"
	if not _paused:
		return "NOT_PAUSED"
	return _advance(1)

func advance_ticks(count: Variant) -> String:
	synchronize()
	if not _kernel:
		return "NO_WORLD"
	if _paused:
		return "PAUSED"
	if typeof(count) != TYPE_INT or not Contract.whole(count,1,10000):
		return "BAD_COUNT"
	return _advance(count)

func _advance(count: int) -> String:
	if count > Contract.MAX_TICK - _kernel.tick:
		return "TICK_LIMIT"
	for i in count:
		# Only the final two frames are externally visible in a synchronous batch.
		_kernel.advance(i>=count-2)
		if _kernel.fault!="":
			return _kernel.fault
	return "OK"

# The host supplies active microseconds only. Limit work per frame, retain all debt.
func pump(delta_us: Variant,background:=false) -> String:
	if not _kernel:
		return "NO_WORLD"
	if typeof(delta_us) != TYPE_INT or not Contract.whole(delta_us,0,MAX_INPUT_US):
		return "BAD_DELTA"
	if _paused:
		return "OK"
	_debt_us += delta_us * _speed
	_window_us += delta_us
	var publishing := _task>=0
	if publishing:
		if background and not WorkerThreadPool.is_task_completed(_task):
			return "OK"
		synchronize()
	if _kernel.fault!="":
		return _kernel.fault
	@warning_ignore("integer_division")
	var count := mini(_debt_us / TICK_US, FRAME_BUDGET)
	# During catch-up and fast-forward retain the synchronous bounded batch.
	if background and not publishing and count==1 and _speed==1 and _kernel.life and _kernel.tick<Contract.MAX_TICK:
		_frames = [_kernel.frame(),_kernel.frame(true)]
		_published_metrics = _kernel.metrics()
		_task = WorkerThreadPool.add_task(_worker_tick,true,"GENESIS single tick")
		if _task>=0:
			return "OK"
	if count > 0:
		var result := _advance(count)
		if result != "OK":
			return result
		_debt_us -= count * TICK_US
	_window_ticks += count
	if _window_us >= 1000000:
		_achieved = _window_ticks * float(TICK_US) / _window_us
		_window_us = 0
		_window_ticks = 0
	return "OK"

func timing() -> Dictionary:
	if not _kernel:
		return {"code": "NO_WORLD"}
	@warning_ignore("integer_division")
	var pending := _debt_us / TICK_US
	return {"paused": _paused, "speed": _speed, "achieved": _achieved, "backlog": pending,
		"alpha": 1.0 if _paused else minf(1.0,float(_debt_us) / TICK_US)}
