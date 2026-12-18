extends RefCounted

const VERSION := 1
const MODEL := "clock-1"
const BASIN := "basin-1"
const MAX_TICK := 2147483647
const MAX_ENTITIES := 64
const MAX_QUEUE := 128
const HORIZON := 6000

static func config(seed_text: String) -> Dictionary:
	return {"version": VERSION, "model": MODEL, "seed": seed_text, "day_seconds": 600, "dt_ms": 100}

static func basin_config(seed_text: String, preset: int) -> Dictionary:
	var c := config(seed_text)
	c.merge({"generator":1,"map_m":512,"grid_m":4,"preset":preset,
		"base_dc":190,"initial_percent":20 if preset == 1 else 64,"drought":preset == 2})
	c.model = BASIN
	if preset==3:
		c.base_dc = 285
		c.initial_percent = 35
		c.drought = true
	elif preset==4:
		c.base_dc = 35
		c.initial_percent = 50
	return c

static func exact(value: Variant, names: Array) -> bool:
	if typeof(value) != TYPE_DICTIONARY or value.size() != names.size():
		return false
	for name in value:
		if typeof(name) != TYPE_STRING or name not in names:
			return false
	return true

# Godot's JSON parser emits floats. Only accept exact integers within small bounds.
static func whole(n: Variant, low: int, high: int) -> bool:
	return typeof(n) in [TYPE_INT, TYPE_FLOAT] and is_finite(n) and n >= low and n <= high and n == int(n)

static func identifier(s: Variant, zero := false) -> bool:
	return typeof(s) == TYPE_STRING and s.length() in range(1,20) and s.is_valid_int() and s.to_int() >= (0 if zero else 1) and str(s.to_int()) == s

static func valid_config(c: Variant) -> bool:
	if typeof(c)==TYPE_DICTIONARY and typeof(c.get("model"))==TYPE_STRING and c.model=="life-1":
		if typeof(c.get("counts"))!=TYPE_ARRAY or c.counts.size()!=3:
			return false
		var total := 0
		for n in c.counts:
			if not whole(n,0,300):
				return false
			total += int(n)
		var base: Dictionary = c.duplicate()
		base.erase("counts")
		base.model = BASIN
		if not identifier(base.get("seed"),true) or not whole(base.get("preset"),0,4):
			return false
		return total in range(150,301) and matches_basin(base)
	if typeof(c) == TYPE_DICTIONARY and typeof(c.get("model")) == TYPE_STRING and c.model == BASIN:
		if not identifier(c.get("seed"),true) or not whole(c.get("preset"),0,2):
			return false
		return matches_basin(c)
	return exact(c, ["version","model","seed","day_seconds","dt_ms"]) and whole(c.version,1,1) \
		and typeof(c.model) == TYPE_STRING and c.model == MODEL and identifier(c.seed,true) \
		and whole(c.day_seconds,1,86400) and whole(c.dt_ms,100,100)

static func matches_basin(c: Dictionary) -> bool:
	var expected := basin_config(c.seed,int(c.preset))
	if not exact(c,expected.keys()):
		return false
	for k in expected:
		if typeof(expected[k]) == TYPE_INT:
			if not whole(c[k],expected[k],expected[k]):
				return false
		elif typeof(c[k]) != typeof(expected[k]) or c[k] != expected[k]:
			return false
	return true

static func command_error(c: Variant, run: String, tick: int, last_sequence: int, basin := false) -> String:
	if not exact(c,["version","run_id","sequence","target_tick","type","source","payload"]) or not whole(c.version,1,1):
		return "BAD_ENVELOPE"
	if not identifier(c.run_id) or c.run_id != run:
		return "WRONG_RUN"
	if not whole(c.sequence,1,MAX_TICK) or c.sequence <= last_sequence:
		return "BAD_SEQUENCE"
	if not whole(c.target_tick,tick+1,mini(tick+HORIZON,MAX_TICK)):
		return "BAD_TICK"
	if typeof(c.source) != TYPE_STRING or c.source != ("creator" if basin else "fixture"):
		return "BAD_SOURCE"
	if typeof(c.type) != TYPE_STRING:
		return "UNKNOWN_COMMAND"
	var p: Variant = c.payload
	if basin:
		if c.type=="transplant":
			if not exact(p,["origin","destination","amount_mbu"]) or not whole(p.origin,0,16383) or not whole(p.destination,0,16383):
				return "BAD_PAYLOAD"
			return "" if p.origin!=p.destination and whole(p.amount_mbu,1,100000) else "BAD_PAYLOAD"
		if c.type == "introduce":
			if not exact(p,["kind","cell","genes"]) or not whole(p.kind,0,2) or not whole(p.cell,0,16383):
				return "BAD_PAYLOAD"
			if typeof(p.genes)!=TYPE_ARRAY or p.genes.size()!=5:
				return "BAD_GENES"
			for value in p.genes:
				if not whole(value,60,140):
					return "BAD_GENES"
			return ""
		if c.type != "set_drought":
			return "UNKNOWN_COMMAND"
		return "" if exact(p,["enabled"]) and typeof(p.enabled) == TYPE_BOOL else "BAD_PAYLOAD"
	match c.type:
		"configure":
			if not exact(p,["phase_step"]) or not whole(p.phase_step,1,100000):
				return "BAD_PAYLOAD"
		"spawn":
			if not exact(p,["id","x_mm","z_mm"]) or not identifier(p.id) or not whole(p.x_mm,0,511999) or not whole(p.z_mm,0,511999):
				return "BAD_PAYLOAD"
		_:
			return "UNKNOWN_COMMAND"
	return ""

static func normalized(c: Dictionary) -> Dictionary:
	var payload: Dictionary
	if c.type=="transplant":
		payload = {"origin":int(c.payload.origin),"destination":int(c.payload.destination),"amount_mbu":int(c.payload.amount_mbu)}
	elif c.type == "introduce":
		payload = {"kind":int(c.payload.kind),"cell":int(c.payload.cell),"genes":c.payload.genes.map(func(g): return int(g))}
	elif c.type == "set_drought":
		payload = {"enabled":c.payload.enabled}
	elif c.type == "spawn":
		payload = {"id": c.payload.id, "x_mm": int(c.payload.x_mm), "z_mm": int(c.payload.z_mm)}
	else:
		payload = {"phase_step": int(c.payload.phase_step)}
	return {"version": VERSION, "run_id": c.run_id, "source": c.source, "type": c.type,
		"sequence": int(c.sequence), "target_tick": int(c.target_tick), "payload": payload}

static func freeze(value: Variant) -> void:
	if typeof(value) == TYPE_DICTIONARY:
		for key in value:
			freeze(value[key])
		value.make_read_only()
	elif typeof(value) == TYPE_ARRAY:
		for item in value:
			freeze(item)
		value.make_read_only()
