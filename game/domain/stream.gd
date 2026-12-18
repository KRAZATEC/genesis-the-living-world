extends RefCounted

# Park-Miller with multiplier 48271. The largest product fits signed int64.
static func derive(world_seed: int, system: String, entity_id: int = 0) -> int:
	var key := "clock-1/%d/%s/%d" % [world_seed,system,entity_id]
	return 1 + key.sha256_text().left(8).hex_to_int() % 2147483646

static func advance(state: int) -> int:
	return (48271 * state) % 2147483647
