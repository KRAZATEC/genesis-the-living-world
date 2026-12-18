extends RefCounted

var app: Node
var job
var seeds: LineEdit
var duration: LineEdit
var treatment := 2
var result: Label
var submit: Button
var token := 0
var inputs: VBoxContainer
var export_button: Button
var comparison: Control
var status: Label
var stop_button: Button
var last_report := {}

func open(host: Node) -> void:
	app = host
	token += 1
	var kit = host.kit
	var panel = host.dialog("Experiments",780,630)
	kit.label(panel,"Paired experiments",kit.MINT,28)
	kit.label(panel,"Artificial model   /   230 grazers, 35 hunters, 35 scavengers. Compare each seed against Balanced Basin. No real-world predictions.",kit.SUB,17,true)
	var body = kit.scroll(panel)
	inputs = kit.column(body)
	seeds = kit.field(kit.pair(inputs,"Seeds   /   up to 12"),"101,202,303",func(_v): pass)
	duration = kit.field(kit.pair(inputs,"Ticks   /   multiples of 10"),"400",func(_v): pass)
	treatment = 2
	kit.cycle(inputs,"Treatment",["Drought","Scarcity","Arid plateau","Cold forest"],0,func(n): treatment=[2,1,3,4][n])
	result = kit.label(body,"Living individuals at final tick    •    Cap 1,000",kit.GOLD,17,true)
	comparison = Control.new()
	body.add_child(comparison)
	comparison.draw.connect(draw_pairs)
	comparison.hide()
	status = kit.label(body,"",kit.SUB,16,true)
	var row = kit.row(panel)
	kit.button(row,"Cancel and return",app.back)
	stop_button = kit.button(row,"Stop run",stop_run)
	stop_button.hide()
	submit = kit.button(row,"Run pairs",run,true)
	export_button = kit.button(row,"Export locally",export_report)
	export_button.disabled = true
	submit.grab_focus()

func run() -> void:
	if submit.disabled:
		return
	var candidate := preload("res://ports/experiment.gd").new()
	if not duration.text.is_valid_int() or duration.text.length()>5 or not candidate.configure(Array(seeds.text.split(",")),duration.text.to_int(),treatment):
		status.text = "Use 1–12 distinct decimal seeds without spaces and 10–10,000 ticks in tens."
		return
	job = candidate
	last_report = {}
	var id := token
	submit.disabled = true
	submit.hide()
	stop_button.show()
	stop_button.grab_focus()
	export_button.disabled = true
	comparison.hide()
	status.text = ""
	inputs.hide()
	while not job.done:
		await app.get_tree().process_frame
		if token!=id or app.route()!="Experiments":
			return
		if job.done:
			break
		job.step()
		result.text = "Completed %d / %d runs    •    Tick %d / %d" % [job.rows.size(),job.seeds.size()*2,job.current,job.ticks]
	result.text = "Living individuals   /   n=%d pairs   /   cap 1,000\nSeed       Baseline → Treatment       Change" % job.seeds.size()
	last_report = job.report()
	if job.canceled:
		result.text = "Canceled after %d of %d runs. The unfinished run is excluded." % [job.rows.size(),job.seeds.size()*2]
		export_button.disabled = false
	elif job.error!="OK":
		result.text = job.error
	else:
		export_button.disabled = false
		comparison.custom_minimum_size.y = 48+job.seeds.size()*30
		comparison.show()
		comparison.queue_redraw()
		for i in job.seeds.size():
			var a: int = job.rows[i*2].metrics.sample
			var b: int = job.rows[i*2+1].metrics.sample
			result.text += "\n%s             %d → %d                   %+d" % [job.seeds[i],a,b,b-a]
	inputs.show()
	stop_button.hide()
	submit.show()
	submit.disabled = false
	submit.grab_focus()

func stop_run() -> void:
	if job and not job.done:
		job.cancel()

func draw_pairs() -> void:
	if not job or not job.done:
		return
	var font := comparison.get_theme_default_font()
	var span := comparison.size.x-210.0
	comparison.draw_string(font,Vector2(0,19),"Living individuals    /    0–1,000    /    Baseline above treatment",HORIZONTAL_ALIGNMENT_LEFT,-1,16)
	for i in job.seeds.size():
		var y: int = 32+i*30
		comparison.draw_string(font,Vector2(0,y+14),job.seeds[i],HORIZONTAL_ALIGNMENT_LEFT,-1,15)
		for side in 2:
			var n: int = job.rows[i*2+side].metrics.sample
			comparison.draw_rect(Rect2(200,y+side*10,span*n*.001,8),app.kit.MINT if side==0 else app.kit.GOLD)

func export_report() -> void:
	if last_report.is_empty() or not (last_report.complete or last_report.canceled):
		return
	var root := "user://experiment-%d-%d-%d" % [int(Time.get_unix_time_from_system()),OS.get_process_id(),Time.get_ticks_usec()]
	if last_report.canceled:
		root += "-partial"
	if FileAccess.file_exists(root+".json") or FileAccess.file_exists(root+".csv"):
		status.text = "File exists. Try again."
		return
	var manifest := FileAccess.open(root+".json",FileAccess.WRITE)
	var csv := FileAccess.open(root+".csv",FileAccess.WRITE)
	if not manifest or not csv:
		status.text = "Export failed. Check available space."
		return
	manifest.store_string(JSON.stringify(last_report,"  ",true,true))
	csv.store_csv_line(["seed","preset","tick","living","births","deaths","suppressed","stock_mbu"])
	# All exported fields are validated unsigned decimal text or integer counters.
	for row in last_report.rows:
		var m: Dictionary = row.metrics
		csv.store_csv_line([row.config.seed,str(row.config.preset),str(m.tick),str(m.sample),str(m.births),str(m.deaths),str(m.suppressed),str(m.stock_mbu)])
	manifest.flush()
	csv.flush()
	if csv.get_error()!=OK or manifest.get_error()!=OK:
		status.text = "Export incomplete. Check available space."
		return
	status.text = "CSV and JSON saved under "+ProjectSettings.globalize_path(root)
