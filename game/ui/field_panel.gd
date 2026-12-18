extends RefCounted

var session: RefCounted
var world: Node3D
var weather: Label
var totals: Label
var legend: Label
var details: Label
var sheet: PanelContainer
var treatment: Button
var layers: Button
var mode := 0
var selected := -1
var donor := -1
var bookmarks := []
var guide: Label
var audio_caption: Label
var guide_step := -1
var guide_path := ""
const TASKS := ["Select Track to follow a creature.","Open Journal to see ancestry.","Cycle Map layers to view plant stock.","Select a terrain cell to inspect it.","Hold time, then choose Step +1."]

func start_guide() -> void:
	guide_step = 0
	guide.show()
	guide.text = "1/5   "+TASKS[0]

func finish_guide() -> void:
	guide_step = -1
	guide.hide()
	var file := FileAccess.open(guide_path,FileAccess.WRITE)
	if file:
		file.store_8(1)
		file.close()
	else:
		receipt = "Could not store guide preference."
	last_tick = -1

func progress(step: int) -> void:
	if guide_step!=step:
		return
	guide_step += 1
	if guide_step==TASKS.size():
		receipt = "Field guide complete."
		finish_guide()
	else:
		guide.text = "%d/5   %s" % [guide_step+1,TASKS[guide_step]]
var seq := 0
var pending := 0
var receipt := ""
var last_tick := -1
var population: Label
const TYPES := ["Grazer","Hunter","Scavenger"]

func mount(page: Control, kit: RefCounted, active: RefCounted, scene: Node3D) -> void:
	session = active
	world = scene
	world.selected.connect(inspect)
	var panel := PanelContainer.new()
	page.add_child(panel)
	panel.add_theme_stylebox_override("panel",kit.box(Color("081923ed")))
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 22
	panel.offset_bottom = -22
	var box: VBoxContainer = kit.column(panel,5)
	weather = kit.label(box,"",kit.MINT)
	totals = kit.label(box,"",kit.WHITE)
	population = kit.label(box,"",kit.GOLD,16)
	var actions: HBoxContainer = kit.row(box)
	layers = kit.button(actions,"",cycle_layer)
	treatment = kit.button(actions,"",toggle_drought)
	kit.button(actions,"Track",cycle_animal).focus_mode = Control.FOCUS_NONE
	for b in [layers,treatment]:
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend = kit.label(box,"",kit.SUB,16)
	guide = kit.label(box,"",kit.MINT,16)
	guide_path = scene.prefs.path+".guide"
	if FileAccess.file_exists(guide_path):
		guide.hide()
	else:
		start_guide()
	sheet = PanelContainer.new()
	page.add_child(sheet)
	sheet.add_theme_stylebox_override("panel",kit.box(Color("081923ed")))
	sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sheet.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	sheet.offset_right = -22
	sheet.offset_bottom = -22
	var right: VBoxContainer = kit.column(sheet,6)
	details = kit.label(right,"",kit.WHITE)
	audio_caption = kit.label(right,"",kit.MINT,16)
	audio_caption.hide()
	kit.button(right,"Close",close).focus_mode = Control.FOCUS_NONE
	sheet.hide()
	refresh()

func inspect(i: int) -> void:
	progress(3)
	world.fauna.clear_selection()
	selected = i
	sheet.show()
	last_tick = -1
	refresh()

func close() -> void:
	world.fauna.clear_selection()
	sheet.hide()
	world.marker.hide()
	selected = -1

func watch(id: int) -> void:
	if world.fauna.positions.has(id):
		progress(0)
	world.marker.hide()
	selected = -1
	world.fauna.watch(id)
	sheet.show()
	last_tick = -1
	refresh()

func cycle_animal() -> void:
	var live: Array = session.read_frame().animals
	if live.is_empty():
		receipt = "No living creatures."
		last_tick = -1
		return
	var current: int = world.fauna.selected
	var best: int = live[0].id.to_int()
	var score := INF
	for a in live:
		var id: int = a.id.to_int()
		if current>0:
			if id>current:
				best = id
				break
		else:
			var dist := Vector2(a.x,a.z).distance_squared_to(Vector2(256,256))
			if dist<score:
				best = id
				score = dist
	watch(best)

func animal_text(f: Dictionary,id: int) -> void:
	var entry: Dictionary = session.inspect_agent(id)
	if entry.is_empty():
		return
	details.add_theme_font_size_override("font_size",17)
	details.text = "%s #%d    •    Generation %d" % [TYPES[entry.kind],id,entry.depth]
	if entry.has("death"):
		details.text += "\nDied at tick %d   /   %s" % [entry.died,entry.death]
	else:
		for a in f.animals:
			if a.id == str(id):
				details.text += "\n%s    •    Age %.1f s    •    Target %s" % [a.action,a.age*.1,"—" if a.target=="0" else "#"+a.target]
				details.text += "\nEnergy %.1f / 100    Health %d" % [a.energy*.001,a.hp]
				var scores: Dictionary = entry.scores
				var ranked := scores.keys()
				ranked.sort_custom(func(x,y): return scores[x]>scores[y])
				details.text += "\nAwaiting first decision" if ranked.is_empty() else "\nLast decision scores"
				for i in mini(3,ranked.size()):
					details.text += "\n%s   %.2f" % [ranked[i],scores[ranked[i]]]
				break
	var g: Array = entry.genes
	details.text += "\nSpeed %d%%   Sense %d%%   Mass %d%%\nCaution %d%%   Thermal ideal %.1f °C" % [g[0],g[1],g[3],g[2],g[4]*.3-10]
	details.text += "\nParents   "+("Founder" if entry.parents.is_empty() else " + ".join(entry.parents))
	for change in entry.mutations:
		details.text += "\n%s   %d → %d" % change

func cycle_layer() -> void:
	mode = (mode+1)%4
	if mode==1:
		progress(2)
	world.terrain.heatmap(mode)
	last_tick = -1
	refresh()

func toggle_drought() -> void:
	session.synchronize()
	if pending:
		return
	var frame: Dictionary = session.read_frame()
	request("set_drought",{"enabled":not frame.climate.drought})

func request(action: String,payload: Dictionary) -> void:
	session.synchronize()
	if pending:
		return
	var frame: Dictionary = session.read_frame()
	var result: Dictionary = session.enqueue({"version":1,"type":action,"source":"creator",
		"run_id":frame.run_id,"sequence":seq+1,"target_tick":frame.tick+1,
		"payload":payload})
	if result.code == "QUEUED":
		seq += 1
		pending = result.target_tick
		receipt = "Queued for tick %d" % pending
	else:
		receipt = result.code
	last_tick = -1
	refresh()

func refresh() -> void:
	var f: Dictionary = session.read_frame()
	if f.tick == last_tick:
		return
	last_tick = f.tick
	var c: Dictionary = f.climate
	var m: Dictionary = session.read_metrics()
	if pending and last_tick >= pending:
		var page: Dictionary = session.read_events(str(seq-1),1)
		if page.code == "OK" and not page.events.is_empty():
			receipt = "%s at tick %d" % [page.events[0].code,page.events[0].tick]
			pending = 0
	weather.text = "Day %d   %02d:%02d   /   %s   •   %.1f °C" % [c.day,c.minute/60,c.minute%60,c.season,c.temp_dc*.1]
	weather.text += "   •   " + ("Drought" if c.drought else "Rain %d%%" % c.rain_pct)
	totals.text = "Wind %.1f m/s    Sun %d%%    Plants %.1f BU" % [c.wind_dm_s*.1,roundi(c.sun_permille*.1),m.stock_mbu*.001]
	population.text = "Grazers %d    Hunters %d    Scavengers %d" % m.counts
	population.text += "\nBorn %d    Died %d    Diversity %.4f (n=%d)" % [m.births,m.deaths,m.diversity,m.sample]
	if m.suppressed:
		population.text += "\nSuppressed births %d" % m.suppressed
	treatment.disabled = pending != 0 or session.observing()
	treatment.text = "Queued" if pending else ("End drought" if c.drought else "Start drought")
	if session.observing():
		treatment.text = "Observer"
	layers.text = ["Map layers","Biomass","Moisture","Animals"][mode]+"   ›"
	legend.text = ["Click terrain to inspect a 4 m cell","Plants   •   Navy 0   /   Teal 50   /   Gold 100 BU per cell",
		"Soil moisture   •   Navy 0   /   Teal 50   /   Gold 100%",
		"Animals per 4 m cell   •   Navy 0   /   Teal 2   /   Gold 4+"][mode]
	if receipt != "":
		legend.text += "\n"+receipt
	if world.fauna.selected:
		animal_text(f,world.fauna.selected)
	elif selected >= 0:
		details.remove_theme_font_size_override("font_size")
		var d: Dictionary = session.query_cell(selected)
		details.text = "%s    /    Cell %d, %d\n%.2f m elevation    %.1f° slope\nMoisture %d%%    Fertility %d%%\nPlants %.2f / %.2f BU\nWater access   %s\nSpawn   %s" % [
			d.habitat,d.x,d.z,d.height_m,d.slope_deg,d.moisture_pct,d.fertility_pct,
			d.stock_mbu*.001,d.capacity_mbu*.001,"Yes" if d.water_access else "No",
			{"OK":"Suitable","UNSUITABLE_HABITAT":"Unsuitable","ISOLATED":"Isolated"}[d.spawn]]
