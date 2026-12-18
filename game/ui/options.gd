extends RefCounted

var pending := ""
var pending_button: Button
var notice: Label
var previous: Dictionary
var app: Node
var prefs: RefCounted
var kit: RefCounted

func open(router: Node, panel: VBoxContainer) -> void:
	app = router
	prefs = app.prefs
	kit = app.kit
	previous = prefs.data.duplicate(true)
	kit.label(panel,"Settings",kit.WHITE,34)
	var body: VBoxContainer = kit.scroll(panel)
	kit.label(body,"DISPLAY & CAMERA",kit.MINT,15)
	var first := toggle(body,"Reduce motion")
	toggle(body,"Skip opening")
	slider(body,"Text size",10)
	slider(body,"Field of view",5)
	slider(body,"Sensitivity",5)
	toggle(body,"Invert Y")
	kit.label(body,"AUDIO   /   No soundtrack in this build",kit.MINT,15)
	for bus in prefs.BUSES:
		slider(body,bus,5)
	toggle(body,"Mute when unfocused")
	kit.label(body,"KEYBOARD   /   Select an action, then press a key",kit.MINT,15)
	for action in prefs.DEFAULT_KEYS:
		bind_key(body,action)
	notice = kit.label(panel,prefs.warning,kit.GOLD,0,true)
	var footer: HBoxContainer = kit.row(panel)
	kit.button(footer,"Cancel",cancel)
	kit.button(footer,"Save settings",save,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	first.grab_focus()

func toggle(parent: Node, title: String) -> Button:
	var b: Button = kit.make_button(kit.pair(parent,title),"On" if prefs.data[title] else "Off")
	b.custom_minimum_size.x = 122
	b.pressed.connect(func():
		prefs.data[title] = not prefs.data[title]
		b.text = "On" if prefs.data[title] else "Off"
		prefs.apply())
	return b

func slider(parent: Node, title: String, step: int) -> void:
	var h: HBoxContainer = kit.pair(parent,title)
	var control := HSlider.new()
	control.min_value = prefs.LIMITS[title][0]
	control.max_value = prefs.LIMITS[title][1]
	control.step = step
	control.value = prefs.data[title]
	control.custom_minimum_size = Vector2(206,40)
	control.scrollable = false
	h.add_child(control)
	var suffix := "°" if title == "Field of view" else "%"
	var value: Label = kit.label(h,str(int(control.value))+suffix)
	value.size_flags_horizontal = Control.SIZE_SHRINK_END
	value.custom_minimum_size.x = 82
	control.value_changed.connect(func(n: float):
		prefs.data[title] = int(n)
		value.text = str(int(n))+suffix
		if title == "Text size":
			kit.configure(int(n))
		if title in prefs.BUSES:
			prefs.apply())

func bind_key(parent: Node, action: String) -> void:
	var b: Button = kit.make_button(kit.pair(parent,action),OS.get_keycode_string(int(prefs.data.keys[action])))
	b.custom_minimum_size.x = 122
	b.pressed.connect(func():
		clear_pending()
		pending = action
		pending_button = b
		b.text = "…"
		notice.text = "Use letters, digits, F2–F6, Space, comma, period or ]. Esc cancels.")

func clear_pending() -> void:
	if pending != "":
		pending_button.text = OS.get_keycode_string(int(prefs.data.keys[pending]))
		pending = ""
		notice.text = ""

func capture(event: InputEvent) -> bool:
	if pending == "":
		return false
	if event.is_action_pressed("ui_cancel"):
		clear_pending()
	elif event is InputEventKey and event.pressed and not event.echo:
		if not prefs.allowed(event.keycode):
			notice.text = "Use letters, digits, F2–F6, Space, comma, period or ]. Esc cancels."
		elif event.keycode in prefs.data.keys.values() and prefs.data.keys[pending] != event.keycode:
			notice.text = "Key already assigned. Try a different key."
		else:
			prefs.data.keys[pending] = event.keycode
			clear_pending()
	return event is InputEventKey or event is InputEventJoypadButton

func cancel() -> void:
	prefs.data = previous
	kit.configure(int(previous["Text size"]))
	prefs.apply()
	app.pop()

func save() -> void:
	clear_pending()
	if prefs.save():
		prefs.apply()
		app.pop()
	else:
		notice.text = "Settings could not be saved. Check free space and permissions."
