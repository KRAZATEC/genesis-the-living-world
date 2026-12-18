extends Node

const Basin := preload("res://world/basin.tscn")
const Port := preload("res://ports/simulation_port.gd")
const ClockBar := preload("res://ui/clock_bar.gd")
var session := Port.new()
var archive := preload("res://ports/archive.gd").new()
var replay = preload("res://ui/replay.gd").new()
var next_auto := 3000
var clock: ClockBar
var field_panel: RefCounted
var journal = preload("res://ui/journal.gd").new()
var lab = preload("res://ui/lab.gd").new()
var generation_us := 0
var load_us := 0
var kit = preload("res://ui/kit.gd").new()
var prefs = preload("res://preferences.gd").new()
var options = preload("res://ui/options.gd").new()
var wizard = preload("res://ui/wizard.gd").new()
var stack: Array[Control] = []
var focus: Array[Control] = []
var world
var hud: Label
var loading := 0
var intro_time := 0.0
var reel
var foreground := true
var save_thread: Thread
var auto_slot: RefCounted
const Soundscape := preload("res://world/soundscape.gd")
var sound: Soundscape
var profile_frames := false
var clock_us := 0
var present_us := 0
var ui_us := 0
@onready var layer := $Interface
@onready var art := $Interface/Landscape

func _ready() -> void:
	var testing := (OS.has_feature("editor") or OS.has_feature("genesis_qa")) and "--verify" in OS.get_cmdline_user_args() and OS.has_environment("GENESIS_QA_DIR")
	if testing:
		prefs.path = "user://qa-%s-%s.json" % [OS.get_process_id(),Time.get_ticks_usec()]
		archive.path = prefs.path+".save"
		if "--benchmark" in OS.get_cmdline_user_args():
			var test = preload("res://tests/benchmark.gd").new()
			add_child(test)
			test.call_deferred("run")
			return
	prefs.restore()
	sound = Soundscape.new()
	add_child(sound)
	kit.configure(int(prefs.data["Text size"]))
	startup()
	if testing:
		var suite := "clock_ui" if "--clock-ui" in OS.get_cmdline_user_args() else "shell"
		if "--basin-ui" in OS.get_cmdline_user_args():
			suite = "basin_ui"
		if "--life-ui" in OS.get_cmdline_user_args():
			suite = "life_ui"
		var tests = load("res://tests/%s.gd" % suite).new()
		add_child(tests)
		tests.call_deferred("run",self)

func startup() -> void:
	if prefs.data["Skip opening"] or prefs.data["Reduce motion"]:
		menu()
	else:
		opening()

func route() -> String:
	return stack.back().name if not stack.is_empty() else ""

func push(id: String, shade := false) -> Control:
	if not stack.is_empty():
		focus.append(get_viewport().gui_get_focus_owner())
		stack.back().hide()
	var page := Control.new()
	page.name = id
	page.theme = kit.theme
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(page)
	stack.append(page)
	if shade:
		var backdrop := ColorRect.new()
		backdrop.color = Color("04131bc0")
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.add_child(backdrop)
	sync_world()
	return page

func dialog(id: String, w := 590, h := 640) -> VBoxContainer:
	var page := push(id,true)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(center)
	return kit.panel(center,w,h)

func discard() -> void:
	var page: Control = stack.pop_back()
	layer.remove_child(page)
	page.queue_free()

func pop() -> void:
	if stack.size() < 2:
		return
	discard()
	stack.back().show()
	var old: Control = focus.pop_back()
	if is_instance_valid(old):
		old.grab_focus()
	sync_world()

func clear() -> void:
	while stack:
		discard()
	focus.clear()

func opening() -> void:
	var page := push("Opening")
	intro_time = 0
	reel = preload("res://world/opening.gd").new()
	add_child(reel)
	var col: VBoxContainer = kit.column(page,16)
	reel.title = col
	col.position = Vector2(86,240)
	kit.label(col,"G E N E S I S",kit.WHITE,62)
	kit.label(col,"T H E   L I V I N G   W O R L D",kit.MINT,18)
	var actions = kit.row(page)
	actions.position = Vector2(86,596)
	kit.button(actions,"Skip opening",menu,true).grab_focus()
	kit.button(actions,"Settings",settings)

func menu() -> void:
	finish_autosave()
	if is_instance_valid(reel):
		reel.queue_free()
		reel = null
	clock = null
	field_panel = null
	session.dispose()
	clear()
	if world != null:
		world.camera.enable(false)
		world.queue_free()
		world = null
	art.show()
	var page := push("Menu")
	var col: VBoxContainer = kit.column(page,9)
	col.position = Vector2(84,92)
	col.custom_minimum_size.x = 362
	kit.label(col,"G E N E S I S",kit.WHITE,66)
	kit.label(col,"T H E   L I V I N G   W O R L D",kit.MINT,18)
	var gap := Control.new()
	gap.custom_minimum_size.y = 30
	col.add_child(gap)
	menu_item(col,"New world",new_world,true).grab_focus()
	var saved := archive.latest()
	if saved.is_empty():
		menu_item(col,"Continue   ·   No saves yet",Callable())
	else:
		menu_item(col,("Backup" if saved.has("backup") else "Continue")+"   ·   Tick "+str(saved.tick),restore.bind(saved))
	var research = kit.row(col)
	kit.button(research,"Experiments",func(): lab.open(self)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kit.button(research,"Archives",func(): replay.open(self,saved)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_item(col,"Settings",settings)
	menu_item(col,"Credits",credits)
	menu_item(col,"Exit",confirm_exit)
	var footer: Label = kit.label(page,"DEVELOPMENT BUILD     /     LIVING BASIN",kit.SUB,14)
	footer.position = Vector2(86,655)
	if not prefs.warning.is_empty():
		footer.text = prefs.warning
		footer.add_theme_color_override("font_color",kit.GOLD)

func menu_item(col: Control, title: String, action: Callable, primary := false) -> Button:
	var b: Button = kit.button(col,title,action,primary)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 50
	if action.is_valid():
		var arrow: Label = kit.label(b,"›",kit.INK if primary else kit.MINT,26)
		arrow.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		arrow.position.x -= 22
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func new_world() -> void:
	wizard = preload("res://ui/wizard.gd").new()
	wizard.open(self,dialog("Wizard",680))

func credits() -> void:
	var col := dialog("Credits",590,310)
	kit.label(col,"Credits",kit.WHITE,32)
	kit.label(col,"GENESIS   /   The Living World",kit.MINT)
	kit.label(col,"Original title illustration, interface and 3D test environment created for GENESIS. Built with Godot 4.7.2 and its bundled typeface.",kit.SUB,0,true)
	kit.label(col,"Godot Engine   ·   MIT   ·   godotengine.org/license",kit.SUB,0,true)
	kit.button(col,"Back",pop,true).grab_focus()

func settings() -> void:
	options.open(self,dialog("Settings",660))

func confirm_exit() -> void:
	var leaving := world != null
	var col := dialog("Confirm",540,210)
	kit.label(col,"Leave preview?" if leaving else "Exit GENESIS?",kit.WHITE,32)
	kit.label(col,"The camera position will be discarded." if leaving else "Close the application and return to desktop.",kit.SUB,0,true)
	var h: HBoxContainer = kit.row(col)
	kit.button(h,"Cancel",pop,true).grab_focus()
	if leaving:
		kit.button(h,"Return to menu",menu)
	else:
		kit.button(h,"Exit",func(): get_tree().quit())

func back() -> void:
	match route():
		"Experiments":
			lab.stop_run()
			pop()
		"Opening": menu()
		"Menu": confirm_exit()
		"World": pause_world()
		"Settings":
			options.cancel()
		"Loading":
			loading += 1
			session.dispose()
			if world:
				world.queue_free()
				world = null
			pop()
		_: pop()

func restore(data: Dictionary) -> void:
	var panel := dialog("Loading",540,210)
	var info = kit.label(panel,"Checking saved trace…",kit.MINT)
	var cancel = kit.button(panel,"Cancel",back)
	cancel.grab_focus()
	loading += 1
	var token := loading
	var candidate = archive.begin(data)
	var target: int = candidate.read_frame().tick if candidate else 0
	while candidate:
		await get_tree().process_frame
		if token!=loading:
			return
		target = mini(target+4,data.tick)
		info.text = "Replaying tick %d / %d" % [target,data.tick]
		if not archive.advance(candidate,data,target):
			break
		if target==data.tick:
			session = candidate
			session.set_paused(true)
			session.observe(data.observer)
			pop()
			load_world(preload("res://config.gd").new(),true)
			return
	info.text = "Replay failed validation. Your save was preserved."
	cancel.text = "Back"

func load_world(config: RefCounted,resumed:=false) -> void:
	var started := Time.get_ticks_usec()
	var panel := dialog("Loading",500,200)
	kit.label(panel,"Preparing basin",kit.WHITE,28)
	var progress := ProgressBar.new()
	panel.add_child(progress)
	kit.button(panel,"Cancel",back).grab_focus()
	loading += 1
	var token := loading
	world = Basin.instantiate()
	world.prefs = prefs
	world.visible = false
	add_child(world)
	for i in 12:
		await get_tree().process_frame
		if token != loading:
			return
		if i == 0:
			if resumed:
				world.session = session
				continue
			var begin := Time.get_ticks_usec()
			var settings_data := Port.Contract.basin_config(config.seed_text,config.preset)
			settings_data.model = "life-1"
			settings_data.counts = config.counts.map(func(s): return int(s))
			var result := session.create_world(settings_data)
			generation_us = Time.get_ticks_usec()-begin
			if result.code != "OK":
				back()
				wizard.feedback.text = "Basin generation failed (%s). Try another seed." % result.code
				return
			world.session = session
		elif i == 1:
			world.environment(config.quality)
		elif i < 10:
			for x in 8:
				world.terrain.chunk(x,i-2)
		elif i == 10:
			world.add_probe()
		else:
			session.set_speed(Port.SPEEDS[config.speed])
		progress.value = (i+1)*100.0/12.0
	await get_tree().process_frame
	if token != loading:
		return
	load_us = Time.get_ticks_usec()-started
	clear()
	art.hide()
	world.show()
	var page := push("World")
	clock = ClockBar.new()
	clock.mount(page,kit,session)
	clock.activate(foreground)
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel",kit.box(Color("081923ee")))
	strip.position = Vector2(22,20)
	page.add_child(strip)
	var h: HBoxContainer = kit.row(strip,18)
	hud = kit.label(h,"",kit.MINT)
	var b: Button = kit.button(h,"Pause",pause_world)
	b.focus_mode = Control.FOCUS_NONE
	kit.button(h,"Journal",func(): journal.open(self)).focus_mode = Control.FOCUS_NONE
	field_panel = preload("res://ui/field_panel.gd").new()
	field_panel.mount(page,kit,session,world)
	clock.stepped.connect(field_panel.progress.bind(4))
	field_panel.seq = session.read_frame().event_cursor.to_int()
	next_auto = session.read_frame().tick+3000

func pause_world() -> void:
	var panel := dialog("Pause",740,510)
	kit.label(panel,"Paused",kit.WHITE,36)
	var k: Dictionary = prefs.data.keys
	var key := func(a): return OS.get_keycode_string(int(k[a]))
	kit.label(panel,"%s %s %s %s   Fly     %s / %s   Vertical     %s   Orbit     %s   Follow     %s   Free" % [key.call("Forward"),key.call("Left"),key.call("Back"),key.call("Right"),key.call("Lower"),key.call("Rise"),key.call("Orbit"),key.call("Follow"),key.call("Free")],kit.SUB,0,true)
	kit.label(panel,"Sticks   Fly / look     LB / RB   Height     X / Y / A   Orbit / follow / free     Start   Pause",kit.SUB,0,true)
	kit.label(panel,"Clock     %s  Hold / run     %s  Step     %s  Speed\nD-pad    Down  Hold / run     Up  Step     Right  Speed" % [key.call("Hold"),key.call("Step"),key.call("Speed")],kit.MINT,0,true)
	kit.button(panel,"Resume",pop,true).grab_focus()
	var save_row = kit.row(panel)
	kit.button(save_row,"Settings",settings)
	var feedback = kit.label(panel,"",kit.GOLD,16,true)
	if session.provenance.is_empty():
		kit.button(save_row,"Save locally",func(): feedback.text = archive.write(session))
	else:
		kit.button(save_row,"Save branch",func(): feedback.text = archive.slot(".branch").write(session))
	kit.button(panel,"Return to menu",confirm_exit)

func sync_world() -> void:
	if clock:
		clock.activate(foreground and route() == "World")
	if is_instance_valid(world):
		world.running = foreground and route() == "World"
		world.camera.enable(world.running)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		foreground = what == NOTIFICATION_APPLICATION_FOCUS_IN
		sync_world()
		AudioServer.set_bus_mute(0,prefs.data.Master == 0 or (not foreground and prefs.data["Mute when unfocused"]))

func start_autosave() -> String:
	auto_slot = archive.slot(".auto")
	var record: Dictionary = auto_slot.capture(session)
	if record.has("error"):
		return record.error
	# Transfer ownership of a detached tick image. No scene or live model on the writer.
	save_thread = Thread.new()
	if save_thread.start(auto_slot.store.bind(record.duplicate(true)))!=OK:
		save_thread = null
		return auto_slot.store(record)
	return "Writing tick %d…" % record.tick

func finish_autosave() -> void:
	if not save_thread:
		return
	var message: Variant = save_thread.wait_to_finish()
	save_thread = null
	auto_slot = null
	if field_panel:
		field_panel.receipt = "Autosave   /   "+(message if typeof(message)==TYPE_STRING else "Writer failed.")
		field_panel.last_tick = -1

func _exit_tree() -> void:
	if session:
		session.synchronize()
	finish_autosave()

func _process(dt: float) -> void:
	if save_thread and not save_thread.is_alive():
		finish_autosave()
	if route() == "Opening":
		intro_time += dt
		if intro_time > 28 or prefs.data["Reduce motion"] or prefs.data["Skip opening"]:
			menu()
		elif intro_time>.75 and foreground:
			reel.show_frame(self,intro_time,dt)
	elif route() == "World":
		var start := Time.get_ticks_usec() if profile_frames else 0
		var phase: float = clock.update()
		if profile_frames:
			clock_us = Time.get_ticks_usec()-start
		world.present(phase)
		if profile_frames:
			present_us = Time.get_ticks_usec()-start-clock_us
		sound.follow(world,session.read_frame())
		field_panel.audio_caption.text = sound.caption
		field_panel.audio_caption.visible = not sound.caption.is_empty()
		var tick: int = session.read_frame().tick
		if tick>=next_auto and not field_panel.pending and not save_thread:
			next_auto = tick+3000
			field_panel.receipt = "Autosave   /   "+start_autosave()
			field_panel.last_tick = -1
		field_panel.refresh()
		hud.text = "BASIN   /   "+world.camera.mode+"   •   "+("Probe" if world.fauna.selected==0 else "#"+str(world.fauna.selected))
		if profile_frames:
			ui_us = Time.get_ticks_usec()-start-clock_us-present_us

func _input(event: InputEvent) -> void:
	if route()=="World" and event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		session.synchronize()
	if route() == "World" and foreground and clock and clock.handle(event):
		get_viewport().set_input_as_handled()
	elif route() == "Settings" and options.capture(event):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") or (route() in ["World","Pause"] and event.is_action_pressed("camera_Pause")):
		back()
		get_viewport().set_input_as_handled()
	elif route() == "World" and event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		world.camera.release_mouse()

func _unhandled_input(event: InputEvent) -> void:
	if route() == "World":
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE:
			var id: int = world.fauna.pick(event.position)
			if id:
				field_panel.watch(id)
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			world.pick_at = event.position
		if event is InputEventKey and event.pressed and not event.echo:
			if event.is_action_pressed("camera_Layers"):
				field_panel.cycle_layer()
			elif event.is_action_pressed("camera_Drought"):
				field_panel.toggle_drought()
			elif event.is_action_pressed("camera_Close"):
				field_panel.close()
			elif event.is_action_pressed("camera_Track"):
				field_panel.cycle_animal()
			elif event.is_action_pressed("camera_Journal"):
				journal.open(self)
		world.camera.handle(event)
