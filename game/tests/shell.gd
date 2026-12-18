extends Node

var app
var failures := 0
var checks := 0
var graphics := false
var directory := ""

func check(result: bool, context: String) -> void:
	checks += 1
	if not result:
		push_error("FAIL " + context)
		failures += 1

func find_button(text: String) -> Button:
	for b in app.stack.back().find_children("*","Button",true,false):
		if b.text == text:
			return b
	return null

func press(text: String) -> void:
	var b := find_button(text)
	check(b != null and b.is_visible_in_tree() and not b.disabled,"action: " + text)
	if b:
		if b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus()
		b.pressed.emit()

func key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func settle(n := 3) -> void:
	for i in n:
		await get_tree().process_frame

func capture(id: String) -> void:
	await settle()
	if not graphics:
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	check(image.get_size() == get_window().size,"frame size "+id)
	check(image.save_png(directory+"/"+id+".png") == OK,"capture "+id)

func run(boot: Node) -> void:
	app = boot
	graphics = DisplayServer.get_name() != "headless"
	directory = OS.get_environment("GENESIS_QA_DIR")
	if graphics:
		var requested := OS.get_cmdline_user_args()[-1].split("x")
		var expected := Vector2i(int(requested[0]),int(requested[1]))
		get_window().size = expected
		await settle()
		check(get_window().size == expected,"requested resolution %s" % expected)
	check(app.route() == "Opening","first run")
	press("Skip opening")
	await capture("menu")
	check(app.route() == "Menu","menu")
	app.prefs.data["Reduce motion"] = true
	app.startup()
	check(app.route() == "Menu","reduced motion skips opening")
	app.prefs.data["Reduce motion"] = false
	app.prefs.data["Skip opening"] = true
	app.startup()
	check(app.route() == "Menu","skip preference")
	app.prefs.data["Skip opening"] = false
	await settle()
	key(KEY_ENTER)
	check(app.route() == "Wizard","keyboard activates focused menu item")
	key(KEY_ESCAPE)
	check(find_button("Continue   ·   No saves yet").disabled and not find_button("Experiments").disabled,"available actions")
	press("Experiments")
	app.lab.seeds.text = "101"
	app.lab.duration.text = "10"
	press("Run pairs")
	await settle(8)
	check(app.lab.job.report().complete and app.lab.job.rows.size()==2,"paired runs")
	press("Export locally")
	check(app.lab.status.text.begins_with("CSV and JSON saved"),"local experiment output")
	await capture("experiment")
	var previous: Dictionary = app.lab.last_report
	check(previous.is_read_only() and previous.rows.is_read_only() and previous.rows[0].metrics.is_read_only(),"immutable result")
	app.lab.duration.text = "bad"
	press("Run pairs")
	check(app.lab.last_report==previous and not app.lab.export_button.disabled,"invalid retry retains results")
	app.lab.duration.text = "100"
	press("Run pairs")
	await settle(4)
	press("Stop run")
	await settle(2)
	var partial: Dictionary = app.lab.last_report
	check(partial.canceled and not partial.complete and partial.unfinished_ticks>0 and partial.rows.is_empty(),"cancel within replicate")
	press("Export locally")
	check(app.lab.status.text.ends_with("-partial"),"labeled partial export")
	press("Cancel and return")
	press("Credits")
	key(KEY_ESCAPE)
	check(app.route() == "Menu" and get_viewport().gui_get_focus_owner() == find_button("Credits"),"focus restored")
	press("Exit")
	press("Cancel")
	press("Settings")
	await capture("settings")
	var prefs = app.prefs
	var old: Dictionary = prefs.data.duplicate(true)
	press("Off")
	check(prefs.data["Reduce motion"],"motion switch")
	key(KEY_ESCAPE)
	check(prefs.data == old,"cancel restores preferences")
	press("Settings")
	press("W")
	key(KEY_S)
	check(app.options.pending == "Forward","reject conflicting key")
	key(KEY_Z)
	check(prefs.data.keys.Forward == KEY_Z,"rebind")
	press("F6")
	key(KEY_J)
	check(prefs.data.keys.Journal==KEY_J,"journal rebind")
	var legacy: Dictionary = old.duplicate(true)
	legacy.version = 1
	for action in ["Layers","Drought","Close","Track","Journal","Hold","Step","Speed"]:
		legacy.keys.erase(action)
	check(prefs.upgrade(legacy) and legacy==old,"legacy preferences preserved")
	var sliders = app.stack.back().find_children("*","HSlider",true,false)
	sliders[0].value = 150
	sliders[3].value = 0
	check(AudioServer.is_bus_mute(0),"audio applied")
	await capture("large")
	press("Save settings")
	var readback = preload("res://preferences.gd").new()
	readback.path = prefs.path
	readback.restore()
	check(readback.data == prefs.data and readback.data.keys.Forward == KEY_Z,"read saved preferences")
	check(not prefs.valid({"version":99}),"incomplete settings rejected")
	prefs.data = old
	prefs.apply()
	app.kit.configure(100)
	check(prefs.save(),"replace settings")
	press("New world")
	await capture("wizard")
	var wizard = app.wizard
	var config = wizard.config
	press("Balanced Basin   ›")
	check(config.preset == 1,"preset cycle")
	press("Resource Scarcity   ›")
	press("Climate Shift   ›")
	check(config.preset==3,"arid preset")
	press("Arid Plateau   ›")
	check(config.preset==4,"cold preset")
	press("Cold Forest   ›")
	check(config.preset == 0,"preset wrap")
	var edit: LineEdit = wizard.seed_field
	edit.grab_focus()
	key(KEY_SPACE)
	check(app.route() == "Wizard" and app.world == null,"no pause while typing")
	for invalid in ["","-1","+1","1.2"," 1","9223372036854775808","00","a"]:
		config.seed_text = invalid
		check(not config.validate().is_empty(),"seed "+invalid)
	press("Enter preview")
	check(app.route() == "Wizard" and wizard.feedback.text != "","invalid form stays open")
	config.seed_text = "9223372036854775807"
	check(config.validate() == "","max seed")
	press("Randomize")
	check(config.validate() == "" and edit.text == config.seed_text,"random seed")
	for value in ["-1","301","3.5","0","300"]:
		config.counts[0] = value
		check(not config.validate().is_empty(),"counts "+value)
	config.counts[0] = "160"
	config.speed = 4
	check(config.validate() != "","speed bounds")
	config.speed = 0
	config.quality = -1
	check(config.validate() != "","quality bounds")
	config.quality = 1
	press("+   Advanced settings")
	await capture("advanced")
	check(wizard.extra.get_parent().get_parent().scroll_vertical > 0,"advanced reveal")
	config.seed_text = "101"
	edit.text = "101"
	press("Enter preview")
	await settle(2)
	await capture("loading")
	press("Cancel")
	await settle(14)
	check(app.route() == "Wizard" and app.world == null,"cancel load")
	press("Enter preview")
	await settle(17)
	check(app.route() == "World","world opened")
	await capture("basin")
	var camera = app.world.camera
	check(camera.mode == "Orbit","orbit")
	var original_yaw: float = camera.yaw
	camera.look(Vector2(0.2,0))
	check(camera.yaw < original_yaw,"camera look")
	key(KEY_R)
	check(camera.mode == "Free","free")
	var start: Vector3 = camera.position
	Input.action_press("camera_Forward")
	await settle(2)
	Input.action_release("camera_Forward")
	check(camera.position != start,"flight")
	key(KEY_F)
	check(camera.mode == "Follow","follow")
	await settle(2)
	check(camera.orbit_center.distance_to(app.world.probe.position)<.01,"tracks probe")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_X
	pad.pressed = true
	Input.parse_input_event(pad)
	Input.flush_buffered_events()
	check(camera.mode == "Orbit","controller orbit")
	pad = pad.duplicate()
	pad.pressed = false
	Input.parse_input_event(pad)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_RIGHT
	mouse.pressed = true
	camera.handle(mouse)
	check(camera.dragging,"right drag")
	app._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not camera.dragging and not camera.active and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,"focus loss")
	app._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(camera.active,"focus recovered")
	camera.handle(mouse)
	key(KEY_ESCAPE)
	check(not camera.dragging and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,"cursor released")
	await capture("pause")
	var t: float = app.world.elapsed
	await settle()
	check(app.route() == "Pause" and app.world.elapsed == t,"paused")
	press("Settings")
	key(KEY_ESCAPE)
	check(app.route() == "Pause","modal stack")
	press("Resume")
	prefs.data["Reduce motion"] = true
	t = app.world.elapsed
	await settle()
	check(app.world.elapsed == t,"reduced motion stops automatic probe movement")
	prefs.data["Reduce motion"] = false
	key(KEY_SPACE)
	check(app.route() == "Pause","pause shortcut")
	press("Return to menu")
	key(KEY_ESCAPE)
	check(app.route() == "Pause","cancel return")
	press("Return to menu")
	press("Return to menu")
	check(app.route() == "Menu" and app.world == null,"return")
	press("New world")
	key(KEY_ESCAPE)
	check(app.route() == "Menu","wizard back")
	var file := FileAccess.open(prefs.path,FileAccess.WRITE)
	if file:
		file.store_string("{bad")
		file.close()
		readback = preload("res://preferences.gd").new()
		readback.path = prefs.path
		readback.restore()
		check(readback.warning != "" and readback.data == old,"corrupt preferences")
		DirAccess.remove_absolute(prefs.path)
	else:
		check(false,"test directory writable")
	print("SHELL_RESULT checks=",checks," failures=",failures," size=",get_window().size)
	get_tree().quit(1 if failures else 0)
