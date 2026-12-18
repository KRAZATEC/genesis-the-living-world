extends RefCounted

const DEFAULT_KEYS := {"Forward": KEY_W, "Back": KEY_S, "Left": KEY_A, "Right": KEY_D,
	"Rise": KEY_E, "Lower": KEY_Q, "Orbit": KEY_O, "Follow": KEY_F, "Free": KEY_R, "Pause": KEY_SPACE,
	"Layers":KEY_F2,"Drought":KEY_F3,"Close":KEY_F4,"Track":KEY_F5,"Journal":KEY_F6,
	"Hold":KEY_COMMA,"Step":KEY_PERIOD,"Speed":KEY_BRACKETRIGHT}
const PAD := {"Rise": JOY_BUTTON_RIGHT_SHOULDER, "Lower": JOY_BUTTON_LEFT_SHOULDER,
	"Orbit": JOY_BUTTON_X, "Follow": JOY_BUTTON_Y, "Free": JOY_BUTTON_A, "Pause": JOY_BUTTON_START}
const BUSES := ["Master", "Music", "Ambient", "SFX"]
const LIMITS := {"Sensitivity": [25, 250], "Text size": [100, 150], "Field of view": [45, 95],
	"Master": [0, 100], "Music": [0, 100], "Ambient": [0, 100], "SFX": [0, 100]}
var data := {"version": 2, "Sensitivity": 100, "Text size": 100, "Field of view": 65,
	"Reduce motion": false, "Invert Y": false, "Skip opening": false, "Mute when unfocused": true,
	"Master": 70, "Music": 60, "Ambient": 75, "SFX": 80, "keys": DEFAULT_KEYS.duplicate()}
var path := "user://preferences-v2.json"
var warning := ""

static func allowed(key: int) -> bool:
	return key in range(KEY_A, KEY_Z + 1) or key in range(KEY_0, KEY_9 + 1) or key in range(KEY_F2,KEY_F7) or key in [KEY_SPACE,KEY_COMMA,KEY_PERIOD,KEY_BRACKETRIGHT]

func valid(obj: Variant) -> bool:
	if typeof(obj) != TYPE_DICTIONARY or obj.size() != data.size() or obj.get("version") != 2:
		return false
	for key in data:
		if not obj.has(key):
			return false
		if key in LIMITS:
			var n: Variant = obj[key]
			if typeof(n) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(n) or int(n) != n or n < LIMITS[key][0] or n > LIMITS[key][1]:
				return false
		elif typeof(data[key]) == TYPE_BOOL and typeof(obj[key]) != TYPE_BOOL:
			return false
	if typeof(obj.keys) != TYPE_DICTIONARY or obj.keys.size() != DEFAULT_KEYS.size():
		return false
	var used := []
	for action in DEFAULT_KEYS:
		var k: Variant = obj.keys.get(action)
		if typeof(k) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(k) or k != int(k) or not allowed(int(k)) or int(k) in used:
			return false
		used.append(int(k))
	return true

func upgrade(obj: Variant) -> bool:
	if typeof(obj)!=TYPE_DICTIONARY or obj.get("version")!=1 or typeof(obj.get("keys"))!=TYPE_DICTIONARY or obj.keys.size()!=10:
		return false
	for action in ["Layers","Drought","Close","Track","Journal","Hold","Step","Speed"]:
		if obj.keys.has(action):
			return false
		obj.keys[action] = DEFAULT_KEYS[action]
	obj.version = 2
	return valid(obj)

func restore() -> void:
	var legacy := path=="user://preferences-v2.json" and not FileAccess.file_exists(path)
	var source := "user://preferences-v1.json" if legacy else path
	if FileAccess.file_exists(source):
		var file := FileAccess.open(source, FileAccess.READ)
		var obj: Variant = null
		if file and file.get_length() <= 8192:
			var parser := JSON.new()
			if parser.parse(file.get_as_text()) == OK:
				obj = parser.data
		if (upgrade(obj) if legacy else valid(obj)):
			# JSON numbers load as floats. Restore the validated integer contract.
			obj.version = int(obj.version)
			for name in LIMITS:
				obj[name] = int(obj[name])
			for name in DEFAULT_KEYS:
				obj.keys[name] = int(obj.keys[name])
			data = obj
		else:
			warning = "Unreadable settings. Using defaults until you save."
	apply()

func save() -> bool:
	if not valid(data):
		return false
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok or DirAccess.rename_absolute(path + ".tmp", path) != OK:
		return false
	warning = ""
	return true

func apply() -> void:
	for bus in BUSES:
		var index := AudioServer.get_bus_index(bus)
		if index == -1:
			index = AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, "Master")
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.0001, data[bus] / 100.0)))
		AudioServer.set_bus_mute(index, data[bus] == 0)
	for key in DEFAULT_KEYS:
		var action: String = "camera_" + key
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var event := InputEventKey.new()
		event.keycode = int(data.keys[key])
		InputMap.action_add_event(action, event)
		if PAD.has(key):
			var button := InputEventJoypadButton.new()
			button.button_index = PAD[key]
			InputMap.action_add_event(action, button)
