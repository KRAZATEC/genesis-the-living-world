extends RefCounted

var app: Node
var data := {}
var result: Label
var destination: LineEdit
var fork_button: Button
var seek_button: Button
var candidate: RefCounted
var generation := 0

func open(host: Node,saved: Dictionary) -> void:
	generation += 1
	app = host
	data = saved
	candidate = null
	var kit = host.kit
	var panel = host.dialog("Archives",710,570)
	kit.label(panel,"Local archives",kit.MINT,30)
	var body = kit.scroll(panel)
	for slot in [[".branch","Branch"],[".auto","Autosave"],[".bak","Previous manual save"]]:
		var record: Dictionary = host.archive.read(host.archive.path+slot[0])
		if not record.is_empty():
			kit.button(body,"%s   /   Seed %s   /   Tick %d" % [slot[1],record.config.seed,record.tick],host.restore.bind(record))
	if data.is_empty():
		kit.label(body,"Save a world from Pause to enable replay.",kit.SUB)
	elif data.has("checkpoint") and data.checkpoint.cursor>256:
		kit.label(body,"This checkpoint has more than 256 commands. Full replay history is unavailable.",kit.SUB,0,true)
	else:
		kit.label(body,"Read-only replay    /    Seed %s" % data.config.seed,kit.MINT)
		destination = kit.field(kit.pair(body,"Tick 0–%d" % data.tick),str(data.tick),func(_v):
			if is_instance_valid(fork_button):
				fork_button.disabled = true)
		seek_button = kit.button(body,"Replay to tick",seek)
		result = kit.label(body,"Rebuild from seed and recorded commands.",kit.SUB,17,true)
		fork_button = kit.button(body,"Open as new branch",branch)
		fork_button.disabled = true
		kit.label(body,"Saving a branch updates a separate branch slot and preserves the manual save.",kit.GOLD,16,true)
	kit.button(panel,"Back",host.pop,true).grab_focus()

func seek() -> void:
	var text := destination.text
	fork_button.disabled = true
	if not text.is_valid_int() or text.length()>10 or text.to_int()<0 or text.to_int()>data.tick:
		result.text = "Enter a tick within the recorded run."
		return
	var end := text.to_int()
	var id := generation
	seek_button.disabled = true
	destination.editable = false
	candidate = app.archive.begin(data,true)
	var step := 0
	while candidate:
		await app.get_tree().process_frame
		if id!=generation or app.route()!="Archives":
			return
		step = mini(end,step+5)
		result.text = "Rebuilding   %d / %d" % [step,end]
		if not app.archive.advance(candidate,data,step):
			candidate = null
			break
		if step==end:
			var m: Dictionary = candidate.read_metrics()
			result.text = "Tick %d   /   Living %d\nSample at tick %d   •   Born %d   •   Died %d" % [end,candidate.read_frame().animals.size(),m.tick,m.births,m.deaths]
			if end==data.tick:
				result.text += "\nFinal state hash verified."
			fork_button.disabled = false
			break
	if not candidate:
		result.text = "Replay could not be verified."
	seek_button.disabled = false
	destination.editable = true

func branch() -> void:
	var child = app.archive.fork(data,candidate)
	if not child:
		result.text = "Branch creation failed. The original is unchanged."
		return
	app.session = child
	app.session.set_paused(true)
	app.load_world(preload("res://config.gd").new(),true)
