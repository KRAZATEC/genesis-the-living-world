extends RefCounted

var app: Node
var kit
var port
var field
var series := 1
var species := 0
var genes := [100,100,100,100,100]
var chart: Control
var caption: Label
var feedback: Label
var samples := []
var event_list: VBoxContainer
var events := []
var overview: Control
var map_texture: ImageTexture
var filter_kind := 0
const NAMES := ["Population","Births","Deaths","Plant stock (BU)","Highest living generation"]

func open(host: Node) -> void:
	app = host
	kit = host.kit
	port = host.session
	field = host.field_panel
	field.progress(1)
	var panel = host.dialog("Journal",860,620)
	var header = kit.row(panel)
	kit.label(header,"Field journal    /    Seed "+port.read_frame().config.seed,kit.MINT,24)
	kit.button(header,"Back to basin",host.pop,true).grab_focus()
	var body = kit.scroll(panel)
	var guide_row = kit.row(body)
	kit.button(guide_row,"Restart field guide",func():
		field.start_guide()
		app.pop())
	if field.guide_step>=0:
		kit.button(guide_row,"Skip field guide",func():
			field.finish_guide()
			app.pop())
	var data: Dictionary = port.journal()
	samples = data.history
	kit.cycle(body,"Time series",NAMES,series-1,func(i):
		series = i+1
		chart.queue_redraw())
	chart = Control.new()
	chart.custom_minimum_size.y = 112
	body.add_child(chart)
	caption = kit.label(body,"",kit.GOLD,16)
	chart.draw.connect(plot)
	var row = kit.row(body)
	kit.label(row,"Creature ID",kit.SUB)
	var input = kit.field(row,"",func(_v): pass)
	kit.button(row,"Locate",func(): locate(input.text))
	var entry: Dictionary = port.inspect_agent(field.world.fauna.selected)
	if not entry.is_empty():
		for id in entry.parents:
			kit.button(row,"Parent #"+id,locate.bind(id))
	feedback = kit.label(body,"",kit.GOLD)
	var pins = kit.column(body)
	draw_pins(pins)
	var mode = kit.row(body)
	kit.label(mode,"World access",kit.SUB)
	kit.button(mode,"Enable Creator" if port.observing() else "Enable Observer",switch_mode)
	if not port.observing():
		if field.selected<0:
			kit.label(body,"Select a land cell in the basin to introduce an animal.",kit.SUB)
		else:
			var transfer = kit.row(body)
			kit.button(transfer,"Mark plant donor",mark_donor)
			if field.donor>=0 and field.donor!=field.selected:
				kit.button(transfer,"Confirm 1 BU from %d to %d" % [field.donor,field.selected],transplant)
			else:
				kit.label(transfer,"Then select a second cell to move 1 BU.",kit.SUB)
			kit.cycle(body,"Founder at cell %d" % field.selected,field.TYPES,species,func(i): species=i)
			for i in 5:
				add_gene(body,i)
			kit.button(body,"Confirm introduction",introduce)
	kit.label(body,"Distribution    /    512 × 512 m    /    Select a dot to follow",kit.MINT)
	kit.cycle(body,"Species",["All","Grazer","Hunter","Scavenger"],filter_kind,func(i):
		filter_kind = i
		overview.queue_redraw())
	var terrain: Dictionary = port.terrain()
	var image := Image.create_empty(128,128,false,Image.FORMAT_RGB8)
	var palette := [Color("276983"),Color("a38f6b"),Color("275444"),Color("303942")]
	for i in 16384:
		image.set_pixel(i%128,i>>7,palette[terrain.habitat[i]])
	map_texture = ImageTexture.create_from_image(image)
	overview = Control.new()
	overview.custom_minimum_size = Vector2(320,320)
	overview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(overview)
	overview.draw.connect(draw_map)
	overview.gui_input.connect(select_dot)
	kit.label(body,"Recent events    /    30 shown per filter    /    256 retained",kit.MINT)
	events = data.events
	events.reverse()
	kit.cycle(body,"Filter",["All","Births","Deaths","Attacks","Introductions"],0,show_events)
	event_list = kit.column(body)
	show_events(0)

func draw_pins(box: VBoxContainer) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	var row = kit.row(box)
	kit.label(row,"Session bookmarks   /   %d of 12" % field.bookmarks.size(),kit.MINT)
	var id: int = field.world.fauna.selected
	if id and field.bookmarks.size()<12:
		var pin := [port.read_frame().tick,id]
		if pin not in field.bookmarks:
			kit.button(row,"Bookmark #%d" % id,func():
				field.bookmarks.append(pin)
				draw_pins(box))
	for bookmark in field.bookmarks:
		var item = kit.row(box)
		kit.button(item,"Inspect #%d   /   marked at tick %d" % [bookmark[1],bookmark[0]],locate.bind(str(bookmark[1])))
		kit.button(item,"Remove #%d at %d" % [bookmark[1],bookmark[0]],remove_pin.bind(box,bookmark))

func remove_pin(box: VBoxContainer,bookmark: Array) -> void:
	field.bookmarks.erase(bookmark)
	draw_pins(box)

func draw_map() -> void:
	overview.draw_texture_rect(map_texture,Rect2(Vector2.ZERO,overview.size),false)
	for a in port.read_frame().animals:
		if filter_kind==0 or a.kind==filter_kind-1:
			overview.draw_circle(Vector2(a.x,a.z)*.625,2.5,[kit.GOLD,Color("ff715c"),Color("b7b2ff")][a.kind])

func select_dot(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var best := 10.0
		var id := ""
		for a in port.read_frame().animals:
			if filter_kind!=0 and a.kind!=filter_kind-1:
				continue
			var d: float = event.position.distance_to(Vector2(a.x,a.z)*.625)
			if d<best:
				best = d
				id = a.id
		if not id.is_empty():
			locate(id)

func show_events(filter: int) -> void:
	for item in event_list.get_children():
		event_list.remove_child(item)
		item.queue_free()
	var categories := [[],["birth"],["age","starvation","predation"],["attack"],["introduced"]]
	for e in events:
		if filter and e.reason not in categories[filter]:
			continue
		kit.button(event_list,"Tick %d      #%s    %s   %s" % [e.tick,e.id,e.reason,"" if e.other=="0" else "·    #"+e.other],locate.bind(e.id))
		if event_list.get_child_count()==30:
			break
	if not event_list.get_child_count():
		kit.label(event_list,"No matching events.")

func switch_mode() -> void:
	port.observe(not port.observing())
	field.last_tick = -1
	app.pop()

func add_gene(body: Node,i: int) -> void:
	var line = kit.row(body)
	kit.label(line,["Speed","Sense","Caution","Mass","Thermal ideal"][i],kit.SUB)
	var slider := HSlider.new()
	slider.min_value = 60
	slider.max_value = 140
	slider.step = 1
	slider.value = genes[i]
	slider.custom_minimum_size = Vector2(300,32)
	line.add_child(slider)
	var value = kit.label(line,"")
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var update := func(n):
		genes[i] = int(n)
		value.text = "%.1f °C" % (n*.3-10) if i==4 else "%d%%" % n
	slider.value_changed.connect(update)
	update.call(slider.value)

func introduce() -> void:
	field.request("introduce",{"kind":species,"cell":field.selected,"genes":genes.duplicate()})
	if field.pending:
		app.pop()
	else:
		feedback.text = field.receipt

func mark_donor() -> void:
	field.donor = field.selected
	field.receipt = "Donor %d selected. Pick another cell and open Journal." % field.donor
	field.last_tick = -1
	app.pop()

func transplant() -> void:
	field.request("transplant",{"origin":field.donor,"destination":field.selected,"amount_mbu":1000})
	if field.pending:
		field.donor = -1
		app.pop()
	else:
		feedback.text = field.receipt

func locate(id: String) -> void:
	if not id.is_valid_int() or port.inspect_agent(id.to_int()).is_empty():
		feedback.text = "No record for that ID."
		return
	app.pop()
	field.watch(id.to_int())

func plot() -> void:
	if samples.is_empty():
		caption.text = "First sample at tick 10."
		return
	var high := 1.0
	var scale := .001 if series==4 else 1.0
	for item in samples:
		high = maxf(high,item[series]*scale)
	var points := PackedVector2Array()
	var extent := chart.size-Vector2(8,8)
	for i in samples.size():
		points.append(Vector2(4+extent.x*i/maxi(1,samples.size()-1),4+extent.y*(1-samples[i][series]*scale/high)))
	chart.draw_rect(Rect2(Vector2.ZERO,chart.size),Color("102f39"))
	if points.size()>1:
		chart.draw_polyline(points,kit.MINT,2,true)
	chart.draw_circle(points[-1],4,kit.GOLD)
	caption.text = "Ticks %d–%d    •    n=%d    •    Range 0–%.1f    •    Latest %.1f" % [samples[0][0],samples[-1][0],samples.size(),high,samples[-1][series]*scale]
