extends RefCounted

const Port := preload("res://ports/simulation_port.gd")
const C := Port.Contract
const LIMIT := 6000
const BYTES := 33554432
const Checkpoint := preload("res://ports/checkpoint.gd")
var path := "user://basin-1.1.3.json"

func slot(suffix: String) -> RefCounted:
	var result = get_script().new()
	result.path = path+suffix
	return result

func build() -> String:
	return "life-1.1.3/"+Engine.get_version_info().hash+"/"+OS.get_name()+"/"+Engine.get_architecture_name()

func write(p: Port) -> String:
	var record := capture(p)
	if record.has("error"):
		return record.error
	return store(record)

func capture(p: Port) -> Dictionary:
	p.synchronize()
	if p._kernel.fault!="":
		return {"error":"Cannot save a failed tick."}
	var f := p.read_frame()
	if not p._kernel._queue.is_empty():
		return {"error":"Step forward to apply queued commands before saving."}
	var events := []
	var cursor := "0"
	while f.event_cursor.to_int()<=256 and cursor!=f.event_cursor:
		var page := p.read_events(cursor,64)
		if page.code!="OK" or page.events.is_empty():
			return {"error":"Incomplete command history."}
		for e in page.events:
			events.append({"version":1,"run_id":f.run_id,"sequence":e.sequence,"target_tick":e.tick,
				"source":e.source,"type":e.type,"payload":e.payload})
		cursor = page.next_cursor
	var record := {"version":2,"build":build(),"config":f.config,"run":f.run_id,
		"tick":f.tick,"hash":p.state_hash(),"commands":events,"observer":p.observing(),
		"checkpoint":Checkpoint.pack_state(p)}
	if not p.provenance.is_empty():
		record.parent = p.provenance
	return record

func store(record: Dictionary) -> String:
	# Exclusive directory creation also covers writers in a second game process.
	var lock := path+".writing"
	if DirAccess.make_dir_absolute(lock)!=OK:
		return "Save locked or unavailable. Check other windows and the recovery guide."
	var result := _store_locked(record)
	if DirAccess.remove_absolute(lock)!=OK:
		result += " Lock cleanup failed."
	return result

func _store_locked(record: Dictionary) -> String:
	var body := JSON.stringify(record,"",true,true)
	if body.to_utf8_buffer().size()+65>BYTES:
		return "Save exceeds the 32 MiB limit."
	var temp := path+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file:
		return "Cannot open temporary file."
	file.store_string(body.sha256_text()+"\n"+body)
	file.flush()
	var written := file.get_error()==OK
	file.close()
	if not written:
		return "Temporary write failed. Check free space."
	var verified := read(temp)
	if verified.is_empty() or not begin(verified):
		return "Temporary file failed validation."
	var previous := read(path)
	if not previous.is_empty() and begin(previous):
		if DirAccess.rename_absolute(path,path+".bak")!=OK:
			return "Backup failed."
	if DirAccess.rename_absolute(temp,path)!=OK:
		return "Replace failed. Check the backup."
	return "Saved tick %d." % record.tick

func read(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {}
	var file := FileAccess.open(file_path,FileAccess.READ)
	if not file or file.get_length()>BYTES or file.get_length()<66:
		return {}
	var raw := file.get_as_text()
	var body := raw.substr(65)
	if raw.left(65)!=body.sha256_text()+"\n":
		return {}
	var d: Variant = JSON.parse_string(body)
	if typeof(d)!=TYPE_DICTIONARY or not C.whole(d.get("version"),1,2):
		return {}
	var keys := ["version","build","config","run","tick","hash","commands","observer"]
	if d.version==2:
		keys.append("checkpoint")
		if d.has("parent"):
			keys.append("parent")
			if not C.exact(d.parent,["hash","run","tick"]) or not C.identifier(d.parent.run) or not C.whole(d.parent.tick,0,C.MAX_TICK) or typeof(d.parent.hash)!=TYPE_STRING or d.parent.hash.length()!=64:
				return {}
	if not C.exact(d,keys):
		return {}
	if typeof(d.build)!=TYPE_STRING or d.build!=build() or typeof(d.observer)!=TYPE_BOOL:
		return {}
	if not C.valid_config(d.config) or d.config.model!="life-1" or not C.identifier(d.run) or d.run.to_int()>1000000:
		return {}
	if not C.whole(d.tick,0,LIMIT if d.version==1 else C.MAX_TICK) or typeof(d.hash)!=TYPE_STRING or d.hash.length()!=64:
		return {}
	if d.version==2 and (typeof(d.checkpoint)!=TYPE_DICTIONARY or not C.whole(d.checkpoint.get("cursor"),0,C.MAX_TICK)):
		return {}
	if typeof(d.commands)!=TYPE_ARRAY or d.commands.size()>256:
		return {}
	if d.version==2 and d.commands.size()!=(int(d.checkpoint.cursor) if d.checkpoint.cursor<=256 else 0):
		return {}
	var previous := 0
	var seq := 0
	for c in d.commands:
		if typeof(c)!=TYPE_DICTIONARY or not C.whole(c.get("target_tick"),1,d.tick) or C.command_error(c,d.run,int(c.target_tick)-1,seq,true)!="" or c.target_tick<previous or c.sequence!=seq+1:
			return {}
		previous = int(c.target_tick)
		seq += 1
	d.tick = int(d.tick)
	return d

func latest() -> Dictionary:
	var data := read(path)
	if data.is_empty():
		data = read(path+".bak")
		if not data.is_empty():
			data.backup = true
	return data

func begin(d: Dictionary,from_start:=false) -> Port:
	var p := Port.new()
	p._generation = d.run.to_int()-1
	if p.create_world(d.config).code!="OK":
		return null
	p.provenance = d.get("parent",{}).duplicate()
	if d.has("checkpoint") and not from_start:
		if not Checkpoint.unpack(p,d.checkpoint,d.tick) or p.state_hash()!=d.hash:
			return null
	return p

func fork(d: Dictionary,position: Port) -> Port:
	var branch := Port.new()
	var tick: int = position.read_frame().tick
	branch._generation = d.run.to_int()
	if branch._generation>=1000000 or branch.create_world(d.config).code!="OK":
		return null
	# Use the same numeric and typed-container conversion as a disk checkpoint.
	var state: Dictionary = JSON.parse_string(JSON.stringify(Checkpoint.pack_state(position),"",true,true))
	state.metrics.run_id = branch.read_frame().run_id
	for e in state.commands:
		e.run_id = branch.read_frame().run_id
	if not Checkpoint.unpack(branch,state,tick):
		return null
	branch.provenance = {"run":d.run,"tick":tick,"hash":d.hash}
	return branch

func advance(p: Port,d: Dictionary,until: int) -> bool:
	var index: int = p.read_frame().event_cursor.to_int()
	while p.read_frame().tick<until:
		while index<d.commands.size() and d.commands[index].target_tick==p.read_frame().tick+1:
			if p.enqueue(d.commands[index]).code!="QUEUED":
				return false
			index += 1
		if p.advance_ticks(1)!="OK":
			return false
	return until<d.tick or p.state_hash()==d.hash
