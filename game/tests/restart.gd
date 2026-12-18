extends SceneTree

const Port := preload("res://ports/simulation_port.gd")
const Archive := preload("res://ports/archive.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not OS.has_feature("editor") or args.size()!=2 or args[1].length()!=32 or not args[1].is_valid_hex_number(false) or args[0] not in ["write","read"]:
		quit(2)
		return
	var slot := Archive.new()
	slot.path = "user://qa-restart-"+args[1]+".json"
	var reference := Port.new()
	var cfg := Port.Contract.basin_config("101",0)
	cfg.model = "life-1"
	cfg.counts = [160,15,25]
	if reference.create_world(cfg).code!="OK":
		quit(1)
		return
	reference.advance_ticks(30)
	if args[0]=="write":
		if FileAccess.file_exists(slot.path) or not slot.write(reference).begins_with("Saved"):
			quit(1)
			return
		print("RESTART_WRITE ",reference.state_hash())
	else:
		var data := slot.latest()
		if data.is_empty():
			quit(1)
			return
		var resumed := slot.begin(data)
		if not resumed or resumed.state_hash()!=reference.state_hash():
			quit(1)
			return
		reference.advance_ticks(30)
		resumed.advance_ticks(30)
		if resumed.state_hash()!=reference.state_hash():
			quit(1)
			return
		print("RESTART_READ ",data.hash," continued ",resumed.state_hash())
	quit(0)
