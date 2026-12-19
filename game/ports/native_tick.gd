extends RefCounted

const Life := preload("res://domain/life.gd")
const ACTIONS := ["Explore","Rest","Feed","Hunt","Scavenge","Flee","Pair"]
const CAUSES := ["","predation","age","starvation"]
var bridge: RefCounted

func _init() -> void:
	bridge = ClassDB.instantiate("GenesisKernel")
	# Use the host's single-precision trigonometry once, outside the agent loop.
	var angles := PackedVector2Array()
	for i in 6283:
		angles.append(Vector2.from_angle(i*.001))
	for i in 201:
		angles.append(Vector2.RIGHT.rotated((i-100)*.009))
	angles.append(Vector2.RIGHT.rotated(2.25))
	if not bridge.configure(angles):
		bridge = null

func advance(l: Life,n: int) -> bool:
	var f := l.field
	var stock := f.stock
	var order := l.agents.values()
	var rows := []
	for a: Life.Agent in order:
		rows.append([a.id,a.kind,a.pos,a.direction,a.travel,a.energy,a.hp,a.age,a.cooldown,
			a.ready_at,a.rng,ACTIONS.find(a.action),a.target,a.depth,a.genes])
	var bodies := []
	for id in l.dead:
		var b: Dictionary = l.dead[id]
		bodies.append([id,b.stock,b.pos])
	var c := l.counts
	var state := [n,l.world_seed,f.climate.temp_dc,l.next,c[0]*850000<mini(l.meadow_stock,stock.total),
		c[1]*8<c[0],c[2]*7<c[0]]
	var result: Array = bridge.step(state,rows,bodies,stock.biomass,f.land.habitat,f.land.reachable)
	if result.size()!=10 or result[0].size()!=order.size():
		return false
	l.tick = n
	stock.biomass = result[4]
	stock.total -= result[5]
	stock.consumed += result[5]
	l.grazed += result[5]
	l.scavenged += result[6]
	l.candidates = result[7]
	l.max_candidates = maxi(l.max_candidates,result[8])
	l.suppressed += result[9]
	for i in bodies.size():
		var id: int = bodies[i][0]
		if result[1][i]<=0:
			l.dead.erase(id)
		else:
			l.dead[id].stock = result[1][i]
	for e in result[2]:
		l.attacks += 1
		l.record("attack",e[0],e[1])
	for i in order.size():
		var a: Life.Agent = order[i]
		var r: Array = result[0][i]
		a.pos = r[0]
		a.direction = r[1]
		a.travel = r[2]
		a.energy = r[3]
		a.hp = r[4]
		a.age = r[5]
		a.cooldown = r[6]
		a.ready_at = r[7]
		a.rng = r[8]
		a.action = ACTIONS[r[9]]
		a.target = r[10]
		if not r[12].is_empty():
			a.scores = r[12]
		if r[11]:
			l.die(a,CAUSES[r[11]])
	for child in result[3]:
		var mother: Life.Agent = l.agents[child[0]]
		var father: Life.Agent = l.agents[child[1]]
		var a := Life.Agent.new()
		a.id = child[2]
		a.kind = mother.kind
		a.pos = mother.pos
		a.depth = maxi(mother.depth,father.depth)+1
		a.energy = 30000
		a.rng = child[3]
		a.direction = child[4]
		a.genes.assign(child[5])
		a.genes.make_read_only()
		var changes := []
		for j in 5:
			if a.genes[j]!=child[6][j]:
				changes.append([Life.LOCI[j],child[6][j],a.genes[j]])
		l.lineage[a.id] = {"parents":[str(mother.id),str(father.id)],"genes":a.genes,"depth":a.depth,
			"born":n,"kind":a.kind,"mutations":changes}
		l.register_agent(a)
		l.next += 1
		l.births += 1
		l.record("birth",a.id,mother.id,a.depth)
	l.sample_history()
	return true
