extends RefCounted

# Data-only codec. Decode into a fresh candidate and discard it on any failure.
const Port := preload("res://ports/simulation_port.gd")
const C := Port.Contract
const Life := preload("res://domain/life.gd")
const Land := preload("res://domain/land.gd")
const ACTIONS := ["Explore","Rest","Feed","Hunt","Scavenge","Flee","Pair"]
const DEATHS := Life.CAUSES

static func pack_state(p: Port) -> Dictionary:
	var k := p._kernel
	var f := k.field
	var l := k.life
	var living := []
	for a: Life.Agent in l.agents.values():
		living.append([a.id,a.pos.x,a.pos.y,a.direction.x,a.direction.y,a.travel.x,a.travel.y,
			a.energy,a.hp,a.age,a.cooldown,a.ready_at,a.rng,a.action,a.target,a.scores])
	var bodies := []
	for id in l.dead:
		var b: Dictionary = l.dead[id]
		bodies.append([id,b.stock,b.pos.x,b.pos.y])
	return {"weather":[f._rng,f._rain,f._wind,f._offset,f.drought],"system":k._system_rng,
		"stock":Array(f.stock.biomass),"seeds":Array(f.stock.seeds),"ledger":[f.stock.renewed,f.stock.consumed],
		"totals":[l.births,l.deaths,l.suppressed,l.candidates,l.grazed,l.scavenged,l.attacks],
		"living":living,"bodies":bodies,"lineage":l.ancestry_rows(),"events":l.events,
		"history":l.history,"commands":k._events,"cursor":k._cursor,"metrics":k.metrics()}

static func bounded(a: Variant,limit: int) -> bool:
	return typeof(a)==TYPE_ARRAY and a.size()<=limit

static func length_is(a: Variant,n: int) -> bool:
	return bounded(a,n) and a.size()==n

static func numeric(v: Variant,low: float,high: float) -> bool:
	return typeof(v) in [TYPE_FLOAT,TYPE_INT] and is_finite(v) and v>=low and v<=high

static func integers(a: Variant,n: int,lo:=0,hi:=9000000000000000) -> bool:
	if not length_is(a,n):
		return false
	for v in a:
		if not C.whole(v,lo,hi):
			return false
	return true

static func named(s: Variant,allowed: Array) -> bool:
	return typeof(s)==TYPE_STRING and s in allowed

static func lineage(l: Life,entries: Variant) -> bool:
	if not bounded(entries,Life.MAX_HISTORY):
		return false
	l.lineage.clear()
	var id := 0
	var losses := 0
	var births := 0
	for e in entries:
		id += 1
		if typeof(e)!=TYPE_DICTIONARY or not integers(e.get("genes"),5,60,140) or not C.whole(e.get("kind"),0,2):
			return false
		if not C.whole(e.get("born"),0,l.tick) or not C.whole(e.get("depth"),0,id-1) or not bounded(e.get("parents"),2) or not bounded(e.get("mutations"),5):
			return false
		var item := {"born":int(e.born),"kind":int(e.kind),"parents":e.parents,"depth":int(e.depth),
			"genes":e.genes.map(func(x): return int(x)),"mutations":[]}
		var depth := 0
		for parent in e.parents:
			if not C.identifier(parent) or parent.to_int()>=id or e.parents.size()!=2 or e.parents[0]==e.parents[1]:
				return false
			var ancestor: Dictionary = l.ancestry(parent.to_int())
			if ancestor.kind!=item.kind or ancestor.born>item.born:
				return false
			depth = maxi(depth,ancestor.depth+1)
		if depth!=item.depth:
			return false
		if depth:
			births += 1
		for change in e.mutations:
			if not length_is(change,3) or not named(change[0],Life.LOCI) or not C.whole(change[1],60,140) or not C.whole(change[2],60,140):
				return false
			item.mutations.append([change[0],int(change[1]),int(change[2])])
		if e.has("death"):
			if not named(e.death,DEATHS) or not C.whole(e.get("died"),item.born,l.tick):
				return false
			item.death = e.death
			item.died = int(e.died)
			losses += 1
		l.lineage[id] = item
		if item.has("death"):
			l.retire(id)
	l.next = id+1
	return losses==l.deaths and births==l.births

static func load_animals(l: Life,s: Dictionary) -> bool:
	if not bounded(s.living,Life.CAP) or not bounded(s.bodies,Life.MAX_HISTORY) or not lineage(l,s.lineage):
		return false
	l.agents.clear()
	l.counts = [0,0,0]
	var last := 0
	for v in s.living:
		if not length_is(v,16) or not C.whole(v[0],last+1,l.next-1) or not numeric(v[1],0,512) or not numeric(v[2],0,512):
			return false
		last = int(v[0])
		var record: Dictionary = l.ancestry(last)
		if record.has("death") or l.field.land.spawn_error(Land.cell_at(v[1],v[2]))!="OK":
			return false
		for j in range(3,7):
			if not numeric(v[j],-1,1):
				return false
		if not C.whole(v[7],0,100000) or not C.whole(v[8],1,100) or not C.whole(v[9],0,6000):
			return false
		if not C.whole(v[10],0,l.tick+6) or not C.whole(v[11],0,l.tick+750) or not C.whole(v[12],1,2147483646):
			return false
		if not named(v[13],ACTIONS) or not C.whole(v[14],1-l.next,l.next-1) or typeof(v[15])!=TYPE_DICTIONARY:
			return false
		var a := Life.Agent.new()
		a.id = last
		a.depth = record.depth
		a.kind = record.kind
		a.genes.assign(record.genes)
		a.genes.make_read_only()
		a.pos = Vector2(v[1],v[2])
		a.direction = Vector2(v[3],v[4])
		a.travel = Vector2(v[5],v[6])
		a.energy = int(v[7])
		a.hp = int(v[8])
		a.age = int(v[9])
		a.cooldown = int(v[10])
		a.ready_at = int(v[11])
		a.rng = int(v[12])
		a.action = v[13]
		a.target = int(v[14])
		for key in v[15]:
			if not named(key,ACTIONS) or not numeric(v[15][key],0,1):
				return false
			a.scores[key] = v[15][key]
		l.agents[last] = a
		l.counts[a.kind] += 1
	for b in s.bodies:
		if not length_is(b,4) or not C.whole(b[0],1,l.next-1) or not C.whole(b[1],1,106000) or not numeric(b[2],0,512) or not numeric(b[3],0,512):
			return false
		var id := int(b[0])
		if l.dead.has(id) or not l.ancestry(id).has("death"):
			return false
		l.dead[id] = {"stock":int(b[1]),"pos":Vector2(b[2],b[3])}
	for a: Life.Agent in l.agents.values():
		if (a.target>0 and not l.agents.has(a.target)) or (a.target<0 and not l.dead.has(-a.target)):
			return false
	return l.agents.size()+l.deaths==l.next-1

static func unpack(p: Port,s: Variant,tick: int) -> bool:
	if not C.exact(s,["weather","system","stock","seeds","ledger","totals","living","bodies","lineage","events","history","commands","cursor","metrics"]):
		return false
	var k := p._kernel
	var f := k.field
	var l := k.life
	if not integers(s.stock,Land.COUNT,0,100000) or not integers(s.seeds,Land.COUNT,0,300) or not integers(s.ledger,2) or not integers(s.totals,7):
		return false
	var w: Variant = s.weather
	if not length_is(w,5) or not C.whole(w[0],1,2147483646) or not C.whole(w[1],0,100) or not C.whole(w[2],0,180) or not C.whole(w[3],-40,40) or typeof(w[4])!=TYPE_BOOL or not C.whole(s.system,1,2147483646):
		return false
	k.tick = tick
	l.tick = tick
	k._phase = tick*k._phase_step
	k._system_rng = int(s.system)
	f._rng = int(w[0])
	f._rain = int(w[1])
	f._wind = int(w[2])
	f._offset = int(w[3])
	f.drought = w[4]
	f._sample(tick)
	var expected := f.stock.total+int(s.ledger[0])-int(s.ledger[1])
	f.stock.total = 0
	for i in Land.COUNT:
		if s.stock[i]>f.stock.capacity[i]:
			return false
		f.stock.biomass[i] = int(s.stock[i])
		f.stock.seeds[i] = int(s.seeds[i])
		f.stock.total += f.stock.biomass[i]
	if f.stock.total!=expected:
		return false
	f.stock.renewed = int(s.ledger[0])
	f.stock.consumed = int(s.ledger[1])
	l.births = int(s.totals[0])
	l.deaths = int(s.totals[1])
	l.suppressed = int(s.totals[2])
	l.candidates = int(s.totals[3])
	l.grazed = int(s.totals[4])
	l.scavenged = int(s.totals[5])
	l.attacks = int(s.totals[6])
	if l.grazed!=f.stock.consumed or not load_animals(l,s):
		return false
	if not bounded(s.events,256) or not bounded(s.history,600) or not bounded(s.commands,256) or not C.whole(s.cursor,0,C.MAX_TICK):
		return false
	for e in s.events.duplicate(true):
		if not C.exact(e,["tick","reason","id","other","amount"]) or not C.whole(e.tick,0,tick) or not named(e.reason,DEATHS+["introduced","birth","attack"]):
			return false
		if not C.identifier(e.id) or not C.identifier(e.other,true) or e.id.to_int()>=l.next or e.other.to_int()>=l.next or not C.whole(e.amount,0,l.next):
			return false
		e.tick = int(e.tick)
		e.amount = int(e.amount)
		l.events.append(e)
	for row in s.history:
		if not integers(row,6) or row[0]>tick or row[1]>Life.CAP:
			return false
		l.history.append(row.map(func(n): return int(n)))
	k._cursor = int(s.cursor)
	k._sequence = k._cursor
	if s.commands.size()!=mini(256,k._cursor):
		return false
	var seq: int = k._cursor-s.commands.size()
	for e in s.commands.duplicate(true):
		seq += 1
		if not C.exact(e,["version","run_id","event_id","tick","type","sequence","code","payload","source"]) or not C.whole(e.tick,1,tick) or not C.whole(e.sequence,seq,seq):
			return false
		var cmd := {"version":e.version,"run_id":e.run_id,"sequence":seq,"target_tick":e.tick,"type":e.type,"source":e.source,"payload":e.payload}
		var outcomes := ["APPLIED"]
		if e.type=="transplant":
			outcomes.append("STOCK_OR_SPACE_LIMIT")
		elif e.type=="introduce":
			outcomes.append("CAPACITY_LIMIT")
		if C.command_error(cmd,k.run_id,int(e.tick)-1,seq-1,true)!="" or not named(e.code,outcomes) or not C.identifier(e.event_id) or e.event_id!=str(seq):
			return false
		e.tick = int(e.tick)
		e.sequence = seq
		e.version = 1
		e.payload = C.normalized(cmd).payload
		C.freeze(e)
		k._events.append(e)
	if not C.exact(s.metrics,k._metrics.keys()) or not integers(s.metrics.counts,3,0,1000):
		return false
	var m := {}
	for key in k._metrics:
		if typeof(k._metrics[key])==TYPE_INT:
			if not C.whole(s.metrics[key],0,9000000000000000):
				return false
			m[key] = int(s.metrics[key])
		elif key=="counts":
			m.counts = s.metrics.counts.map(func(n): return int(n))
		elif key=="diversity":
			if not numeric(s.metrics[key],-.000001,1):
				return false
			m.diversity = s.metrics[key]
		else:
			if typeof(s.metrics[key])!=TYPE_STRING or s.metrics[key]!=k._metrics[key]:
				return false
			m[key] = s.metrics[key]
	if m.tick!=tick-tick%10:
		return false
	C.freeze(m)
	k._metrics = m
	k._publish()
	k._previous = k._current
	return true
