extends RefCounted

signal stepped

const Port := preload("res://ports/simulation_port.gd")
var port: Port
var label: Label
var rate: Label
var hold: Button
var step_button: Button
var speed_button: Button
var failure := ""
var _last_us := 0
var _active := false
var _floor_phase := 0.0

func mount(page: Control, kit: RefCounted, session: Port) -> void:
	port = session
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",kit.box(Color("081923f5")))
	page.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -22
	panel.offset_top = 20
	var box: VBoxContainer = kit.column(panel,6)
	var header: HBoxContainer = kit.row(box,18)
	label = kit.label(header,"",kit.MINT)
	rate = kit.label(header,"",kit.SUB)
	rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var actions: HBoxContainer = kit.row(box)
	hold = kit.button(actions,"Hold time",toggle)
	step_button = kit.button(actions,"Step +1",single)
	speed_button = kit.button(actions,"Speed",cycle)
	for b in [hold,step_button,speed_button]:
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hold.tooltip_text = "D-pad down   /   Hold or run the clock"
	step_button.tooltip_text = "D-pad up   /   Advance 0.1 s while held"
	speed_button.tooltip_text = "D-pad right   /   Change speed"
	activate(true)
	refresh()

func activate(on: bool) -> void:
	if not port or on == _active:
		return
	if not on:
		port.synchronize()
	_active = on
	_last_us = Time.get_ticks_usec()

func toggle() -> void:
	if failure.is_empty():
		port.set_paused(not port.timing().paused)
		_last_us = Time.get_ticks_usec()
		refresh()

func single() -> void:
	if port.timing().paused:
		var result := port.step()
		if result != "OK":
			failure = result
		else:
			stepped.emit()
		refresh()

func cycle() -> void:
	var index := Port.SPEEDS.find(port.timing().speed)
	port.set_speed(Port.SPEEDS[(index+1)%Port.SPEEDS.size()])
	refresh()

func handle(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("camera_Step"):
			single()
		elif event.is_action_pressed("camera_Speed"):
			cycle()
		elif event.is_action_pressed("camera_Hold"):
			toggle()
		else:
			return false
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP: single()
			JOY_BUTTON_DPAD_RIGHT: cycle()
			JOY_BUTTON_DPAD_DOWN: toggle()
			_: return false
	else:
		return false
	return true

func update() -> float:
	if _active and failure.is_empty():
		var now := Time.get_ticks_usec()
		var result := port.pump(now - _last_us,true)
		_last_us = now
		if result != "OK":
			failure = result
			port.set_paused(true)
	refresh()
	var current := port.read_frame()
	var previous := port.read_frame(true)
	var phase := lerpf(previous.phase_urad,current.phase_urad,port.timing().alpha)
	# A step or hold presents the committed state. Never interpolate backwards on resume.
	_floor_phase = maxf(phase,_floor_phase)
	return _floor_phase * .000001

func refresh() -> void:
	var timing := port.timing()
	var tick: int = port.read_frame().tick
	label.text = "Tick %d    /    %.1f s" % [tick,tick*.1]
	hold.text = "Resume time" if timing.paused else "Hold time"
	step_button.disabled = not timing.paused or not failure.is_empty()
	speed_button.text = "Speed  %d×" % timing.speed
	if not failure.is_empty():
		rate.text = failure
	elif timing.paused:
		rate.text = "Held"
	elif timing.achieved < 0:
		rate.text = "Measuring…"
	else:
		rate.text = "%.2f× actual" % timing.achieved
	if timing.backlog:
		rate.text += "  +%d due" % timing.backlog
