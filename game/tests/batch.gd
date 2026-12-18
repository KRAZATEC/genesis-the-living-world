extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var job := preload("res://ports/experiment.gd").new()
	if args.size() not in [3,4] or not args[1].is_valid_int() or args[1].length()>5 or args[2] not in ["1","2","3","4"] or not job.configure(Array(args[0].split(",")),args[1].to_int(),args[2].to_int()):
		printerr("Use comma-separated unique seeds, ticks (10–10000 in tens), preset (1 to 4), optional cancel token.")
		quit(2)
		return
	var cancel_path := ""
	if args.size()==4:
		if args[3].length()!=32 or not args[3].is_valid_hex_number(false):
			quit(2)
			return
		cancel_path = "user://cancel-"+args[3]
		print("CANCEL_FILE ",ProjectSettings.globalize_path(cancel_path))
	while not job.done:
		if cancel_path!="" and FileAccess.file_exists(cancel_path):
			job.cancel()
			break
		var before := job.rows.size()
		job.step()
		if job.rows.size()!=before:
			print("REPLICATE ",JSON.stringify(job.rows[-1]))
	print("EXPERIMENT ",JSON.stringify(job.report()))
	quit(0 if job.report().complete else 1)
