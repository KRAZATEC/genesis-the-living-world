extends RefCounted

var app: Node
var kit: RefCounted
var config = preload("res://config.gd").new()
var seed_field: LineEdit
var feedback: Label
var extra: VBoxContainer
var advanced: Button

func open(router: Node, panel: VBoxContainer) -> void:
	app = router
	kit = app.kit
	kit.label(panel,"New world",kit.WHITE,34)
	var body: VBoxContainer = kit.scroll(panel)
	kit.label(body,"Seeded basin   /   512 × 512 m",kit.MINT)
	kit.label(body,"Scarcity starts with fewer plants. Climate Shift starts in drought. Set the starting populations under Advanced settings.",kit.SUB,0,true)
	kit.cycle(body,"Preset",config.PRESETS,config.preset,func(i): config.preset = i)
	kit.label(body,"World seed",kit.SUB)
	var h: HBoxContainer = kit.row(body)
	seed_field = kit.field(h,config.seed_text,func(s): config.seed_text = s)
	kit.button(h,"Randomize",random_seed)
	kit.button(h,"Copy",copy_seed)
	kit.cycle(body,"Shadow quality",config.QUALITY,config.quality,func(i): config.quality = i)
	advanced = kit.button(body,"+   Advanced settings",expand)
	extra = kit.column(body)
	extra.hide()
	kit.label(extra,"Starting population   /   150–300 total",kit.MINT)
	for i in 3:
		add_count(i)
	kit.cycle(extra,"Starting speed",config.SPEEDS,config.speed,func(i): config.speed = i)
	feedback = kit.label(panel,"",kit.GOLD,0,true)
	var footer: HBoxContainer = kit.row(panel)
	kit.button(footer,"Back",app.back)
	kit.button(footer,"Enter preview",enter,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_field.grab_focus()

func add_count(i: int) -> void:
	var pair: HBoxContainer = kit.pair(extra,config.COUNTS[i])
	kit.field(pair,config.counts[i],func(s): config.counts[i] = s)

func expand() -> void:
	extra.visible = not extra.visible
	advanced.text = "−   Advanced settings" if extra.visible else "+   Advanced settings"
	if extra.visible:
		await app.get_tree().process_frame
		await app.get_tree().process_frame
		if is_instance_valid(extra) and extra.is_visible_in_tree():
			extra.get_parent().get_parent().scroll_vertical = 10000

func random_seed() -> void:
	config.seed_text = str(randi())
	seed_field.text = config.seed_text
	feedback.text = ""

func copy_seed() -> void:
	if not config.decimal(config.seed_text):
		feedback.text = "Enter a valid decimal seed first."
	elif DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(config.seed_text)
		feedback.text = "Seed copied." if DisplayServer.clipboard_get() == config.seed_text else "Clipboard unavailable."
	else:
		feedback.text = "Clipboard unavailable. Select the seed manually."

func enter() -> void:
	feedback.text = config.validate()
	if feedback.text == "":
		app.load_world(config)
	elif not config.decimal(config.seed_text):
		seed_field.grab_focus()
	elif not extra.visible:
		expand()
