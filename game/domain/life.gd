extends RefCounted

const Stream := preload("res://domain/stream.gd")
const Land := preload("res://domain/land.gd")
const EnvironmentModel := preload("res://domain/environment.gd")
const TYPES := ["Grazer","Hunter","Scavenger"]
const CAP := 1000
const OFFSETS := [0,-1,1,-32,32,-31,31,-33,33]
const DECISION_PERIOD := 5
const MAX_HISTORY := 50000
const LOCI := ["speed","sense","caution","mass","warmth"]
class Agent:
	var id: int
	var label: String
	var kind: int
	var pos: Vector2
	var direction := Vector2.RIGHT
	var travel := Vector2.ZERO
	var energy := 60000
	var hp := 100
	var age := 0
	var cooldown := 0
	var ready_at := 0
	var rng: int
	var action := "Explore"
	var scores := {}
	var target := 0
	var partner := 0
	var genes: Array[int] = []
	var depth := 0

var field: EnvironmentModel
var agents: Dictionary[int,Agent] = {}
var gene_sum := [0.,0.,0.,0.,0.]
var gene_squares := [0.,0.,0.,0.,0.]
var depth_counts: Dictionary[int,int] = {}
var max_depth := 0

# Genes and generation are immutable during life. Account for each membership
# change once, including checkpoint reconstruction. Totals are exact integers.
func register_agent(a: Agent) -> void:
	a.label = str(a.id)
	agents[a.id] = a
	counts[a.kind] += 1
	depth_counts[a.depth] = depth_counts.get(a.depth,0)+1
	max_depth = maxi(max_depth,a.depth)
	for j in 5:
		var g := a.genes[j]
		gene_sum[j] += g
		gene_squares[j] += g*g

func clear_population() -> void:
	agents.clear()
	counts = [0,0,0]
	gene_sum.fill(0.)
	gene_squares.fill(0.)
	depth_counts.clear()
	max_depth = 0
var dead := {}
var lineage := {}
const CAUSES := ["age","predation","starvation"]

# Only internal, validated records are packed. Saves retain the original named fields.
func retire(id: int) -> void:
	var e: Dictionary = lineage[id]
	var values := PackedInt32Array([e.kind,e.depth,e.born,e.died,CAUSES.find(e.death),
		0 if e.parents.is_empty() else e.parents[0].to_int(),
		0 if e.parents.is_empty() else e.parents[1].to_int()])
	for gene in e.genes:
		values.append(gene)
	for change in e.mutations:
		values.append_array(PackedInt32Array([LOCI.find(change[0]),change[1],change[2]]))
	lineage[id] = values

func ancestry(id: int) -> Dictionary:
	if typeof(lineage[id])==TYPE_DICTIONARY:
		return lineage[id]
	var data: PackedInt32Array = lineage[id]
	var changes := []
	for i in range(12,data.size(),3):
		changes.append([LOCI[data[i]],data[i+1],data[i+2]])
	return {"parents":[] if not data[5] else [str(data[5]),str(data[6])],
		"genes":Array(data.slice(7,12)),"depth":data[1],"born":data[2],"kind":data[0],
		"mutations":changes,"death":CAUSES[data[4]],"died":data[3]}

func ancestry_rows() -> Array:
	var rows := []
	for id in lineage:
		rows.append(ancestry(id))
	return rows

var bins: Array[Array] = []
var occupied := PackedInt32Array()
var events := []
var world_seed: int
var next := 1
var tick := 0
var births := 0
var deaths := 0
var suppressed := 0
var candidates := 0
var max_candidates := 0
var grazed := 0
var scavenged := 0
var attacks := 0
var counts := [0,0,0]
var history := []
var breeding_space := [true,true,true]
var meadow_stock := 0

func _init(env: EnvironmentModel, seed_number: int) -> void:
	field = env
	bins.resize(1024)
	for i in bins.size():
		bins[i] = []
	world_seed = seed_number
	for i in Land.COUNT:
		if field.land.reachable[i]:
			meadow_stock += field.stock.capacity[i]

func populate(numbers: Array) -> String:
	var cells := PackedInt32Array()
	for i in Land.COUNT:
		if field.land.spawn_error(i) == "OK":
			cells.append(i)
	var rng := Stream.derive(world_seed,"locations")
	for kind in 3:
		for j in int(numbers[kind]):
			if cells.is_empty():
				return "NO_HABITAT"
			rng = Stream.advance(rng)
			var k := rng%cells.size()
			var i := cells[k]
			cells[k] = cells[-1]
			cells.resize(cells.size()-1)
			add(kind,Vector2((i%128)*4+2,(i>>7)*4+2))
	return "OK"

func draw(a: Agent) -> int:
	a.rng = Stream.advance(a.rng)
	return a.rng

func add(kind: int,pos: Vector2,mother: Agent=null,father: Agent=null,template:=[]) -> Agent:
	if agents.size()>=CAP or next>MAX_HISTORY or kind not in range(3) or field.land.spawn_error(Land.cell_at(pos.x,pos.y))!="OK":
		return null
	var a := Agent.new()
	a.id = next
	next += 1
	a.pos = pos
	a.kind = kind
	a.rng = Stream.derive(world_seed,"agent",a.id)
	a.direction = Vector2.from_angle(draw(a)%6283*.001)
	var parents := []
	var mutations := []
	if mother:
		a.energy = 30000
		a.depth = maxi(mother.depth,father.depth)+1
		parents = [str(mother.id),str(father.id)]
	for j in LOCI.size():
		var allele := 80+draw(a)%41
		if mother:
			allele = mother.genes[j] if draw(a)%2 else father.genes[j]
			if draw(a)%10 == 0:
				var value := clampi(allele+(5 if draw(a)%2 else -5),60,140)
				if allele != value:
					mutations.append([LOCI[j],allele,value])
				allele = value
		a.genes.append(allele if template.is_empty() else int(template[j]))
	a.genes.make_read_only()
	lineage[a.id] = {"parents":parents,"genes":a.genes,"depth":a.depth,"born":tick,"kind":kind,"mutations":mutations}
	register_agent(a)
	return a

func record(reason: String,id: int,other:=0,amount:=0) -> void:
	events.append({"tick":tick,"reason":reason,"id":str(id),"other":str(other),"amount":amount})
	if events.size()>256:
		events.pop_front()

func bin_id(p: Vector2) -> int:
	return floori(p.x/16)+floori(p.y/16)*32

func insert(p: Vector2,id: int) -> void:
	var key := bin_id(p)
	var bin: Array = bins[key]
	if bin.is_empty():
		occupied.append(key)
	if bin.size()<32:
		bin.append(id)

func fertile(a: Agent) -> bool:
	return a.age>=150 and tick>=a.ready_at and a.energy>=53000 and a.hp>50

func sense(a: Agent) -> void:
	var bucket := bin_id(a.pos)
	var radius := 15.0*a.genes[1]*.01
	radius = minf(radius,16)
	var nearest := radius*radius
	var seeking: bool = breeding_space[a.kind] and fertile(a)
	var mate_d := 256.0 if a.kind else 100.0
	var avoid := Vector2.ZERO
	var seen := 0
	a.partner = 0
	a.target = 0
	var goal := a.pos
	for offset in OFFSETS:
		var key: int = bucket+offset
		if key<0 or key>=1024 or absi(key%32-bucket%32)>1:
			continue
		for id: int in bins[key]:
			if id == a.id:
				continue
			if seen>=64:
				break
			seen += 1
			var b: Agent = agents.get(id)
			var point: Vector2 = b.pos if b else dead[-id].pos
			var delta := point-a.pos
			var d := delta.length_squared()
			if b and d<2.25:
				avoid -= delta/(d+.05)
			if seeking and b and b.kind==a.kind and (d<mate_d or (d==mate_d and id<a.partner)) and fertile(b):
				a.partner = id
				mate_d = d
			var valid := (not b and a.kind==2) or (b!=null and ((a.kind==0 and b.kind==1) or (a.kind==1 and b.kind==0)))
			if valid and (d<nearest or (d==nearest and absi(id)<absi(a.target))):
				a.target = id
				nearest = d
				goal = point
	candidates += seen
	max_candidates = maxi(seen,max_candidates)
	# Local scent search for sparse carnivores. The wider search only finds
	# potential mates. It confers no food, births, teleportation or protection.
	if seeking and a.kind!=0 and not a.partner and seen<64:
		var closest := 64.0*64.0
		var extra := 0
		for dz in range(-4,5):
			if extra+seen>=64:
				break
			var z := (bucket>>5)+dz
			if z<0 or z>=32:
				continue
			for dx in range(-4,5):
				var x := (bucket%32)+dx
				if x<0 or x>=32 or (absi(dx)<=1 and absi(dz)<=1):
					continue
				for id: int in bins[z*32+x]:
					if extra+seen>=64:
						break
					extra += 1
					var mate: Agent = agents.get(id)
					if not mate or mate.kind!=a.kind or not fertile(mate):
						continue
					var dist := a.pos.distance_squared_to(mate.pos)
					if dist<closest or (dist==closest and mate.id<a.partner):
						closest = dist
						a.partner = mate.id
		candidates += extra
		max_candidates = maxi(max_candidates,seen+extra)
	var cell := Land.cell_at(a.pos.x,a.pos.y)
	var hunger := 1.0-a.energy*.00001
	var food: bool = field.stock.biomass[cell]>600
	var hunting := a.kind==1 and a.target!=0 and a.energy<=60000
	a.scores = {"Explore":.19,"Rest":.36 if a.energy>85000 and not seeking else .04,
		"Feed":hunger if food and (a.kind==0 or (a.kind==2 and not a.target and a.energy<69000)) else 0.0,
		"Hunt":.48+hunger*.45 if hunting else 0.0,
		"Scavenge":.55+hunger*.4 if a.kind==2 and a.target else 0.0,
		"Flee":clampf((1-sqrt(nearest)/radius)*a.genes[2]*.015,0,1) if a.kind==0 and a.target else 0.0,
		"Pair":.87 if a.partner and seeking else 0.0}
	var best := -1.0
	var intent := a.action
	for option in a.scores:
		var score: float = a.scores[option]+(.04 if option==a.action else 0)
		if score>best:
			best = score
			intent = option
	a.action = "Flee" if a.kind==0 and a.target and nearest<49 else intent
	var v := a.direction
	match a.action:
		"Pair":
			a.target = a.partner
			v = agents[a.partner].pos-a.pos
		"Flee": v = a.pos-goal
		"Hunt","Scavenge": v = goal-a.pos
		"Feed","Rest":
			a.target = 0
			v = Vector2.ZERO
		_:
			a.target = 0
			if a.age%16==0:
				v = v.rotated((draw(a)%201-100)*.009)
	if not v.is_zero_approx():
		a.direction = (v.normalized()+avoid*.18).normalized()
	var pace := .46 if a.kind==1 else .31
	if a.action=="Explore":
		pace *= .65
	a.travel = Vector2.ZERO if v.is_zero_approx() else a.direction*pace*a.genes[0]*.01

func move(a: Agent) -> void:
	if a.travel==Vector2.ZERO:
		return
	var dest := a.pos+a.travel
	var i := Land.cell_at(dest.x,dest.y)
	if i>=0 and field.land.reachable[i] and field.land.habitat[i]==Land.MEADOW:
		a.pos = dest
	else:
		a.travel = Vector2.ZERO
		a.direction = a.direction.rotated(2.25)

func claim(a: Agent) -> void:
	if a.hp<=0:
		return
	if a.action=="Feed":
		var cell := Land.cell_at(a.pos.x,a.pos.y)
		# Keep a rooted stock for regrowth. Carcass specialists can supplement with plants.
		var available: int = field.stock.biomass[cell]-300
		if available<=0:
			return
		var intake := field.stock.withdraw(cell,mini(available,350 if a.kind==0 else 120))
		grazed += intake
		a.energy += int(intake*.8)
	elif a.action=="Hunt" and tick>=a.cooldown and agents.has(a.target):
		var victim: Agent = agents[a.target]
		if victim.hp>0 and victim.pos.distance_squared_to(a.pos)<=4:
			victim.hp = maxi(0,victim.hp-35)
			a.cooldown = tick+6
			attacks += 1
			record("attack",a.id,victim.id)
			if victim.hp==0:
				var meal := mini(victim.energy,40000)
				victim.energy -= meal
				a.energy += int(meal*.8)
	elif a.action=="Scavenge" and dead.has(-a.target):
		var body: Dictionary = dead[-a.target]
		if a.pos.distance_squared_to(body.pos)<=4:
			var meal := mini(1800,body.stock)
			body.stock -= meal
			scavenged += meal
			a.energy += int(meal*.8)
			if body.stock==0:
				dead.erase(-a.target)
	a.energy = mini(100000,a.energy)

func costs(a: Agent) -> void:
	a.age += 1
	var stress := maxi(0,absi(field.climate.temp_dc-(a.genes[4]*3-100))-90)
	var upkeep := 4+int(a.genes[3]*.03+a.genes[1]*.015+a.travel.length()*26+stress*.075)
	a.energy = maxi(0,a.energy-upkeep)
	var cause := ""
	if a.hp==0:
		cause = "predation"
	elif a.age>=4200+((a.id*7919+world_seed%1801)%1801):
		cause = "age"
	elif a.energy==0:
		a.hp = maxi(0,a.hp-2)
		if a.hp==0:
			cause = "starvation"
	if cause!="":
		die(a,cause)

func die(a: Agent,cause: String) -> void:
	record(cause,a.id)
	deaths += 1
	counts[a.kind] -= 1
	for j in 5:
		var g := a.genes[j]
		gene_sum[j] -= g
		gene_squares[j] -= g*g
	depth_counts[a.depth] -= 1
	if depth_counts[a.depth]==0:
		depth_counts.erase(a.depth)
		if a.depth==max_depth:
			max_depth = 0 if depth_counts.is_empty() else depth_counts.keys().max()
	lineage[a.id].death = cause
	lineage[a.id].died = tick
	retire(a.id)
	# A newborn's structural reserve is funded by the remaining parental debit.
	dead[a.id] = {"stock":a.energy+6000,"pos":a.pos}
	agents.erase(a.id)

func pair(a: Agent) -> void:
	if a.action!="Pair" or not agents.has(a.id) or not fertile(a) or not agents.has(a.partner):
		return
	var b: Agent = agents[a.partner]
	if b==a or b.kind!=a.kind or not fertile(b) or a.pos.distance_squared_to(b.pos)>5:
		return
	var child := add(a.kind,a.pos,a,b)
	if not child:
		suppressed += 1
		return
	a.energy -= 18000
	b.energy -= 18000
	a.ready_at = tick+750
	b.ready_at = tick+750
	births += 1
	record("birth",child.id,a.id,child.depth)

func advance(n: int) -> void:
	tick = n
	for key in occupied:
		bins[key].clear()
	occupied.clear()
	candidates = 0
	# Resource-dependent room for new broods. No minimum population or resurrection.
	var forage := mini(meadow_stock,field.stock.total)
	breeding_space[0] = counts[0]*850000<forage
	breeding_space[1] = counts[1]*8<counts[0]
	breeding_space[2] = counts[2]*7<counts[0]
	var order := agents.values()
	for a: Agent in order:
		insert(a.pos,a.id)
	for id in dead.keys():
		var body: Dictionary = dead[id]
		body.stock -= 25
		if body.stock<=0:
			dead.erase(id)
		else:
			insert(body.pos,-id)
	for a: Agent in order:
		if a.age==0 or tick<=3 or (tick+a.id)%DECISION_PERIOD==0 or (a.target==0 and a.action!="Feed" and a.action!="Rest" and a.action!="Explore"):
			sense(a)
	for a: Agent in order:
		move(a)
	for a: Agent in order:
		if a.action=="Feed" or a.action=="Hunt" or a.action=="Scavenge":
			claim(a)
	for a: Agent in order:
		costs(a)
	for a: Agent in order:
		if a.action=="Pair" and a.hp>0 and breeding_space[a.kind]:
			a.partner = a.target
			pair(a)
		if (a.target>0 and not agents.has(a.target)) or (a.target<0 and not dead.has(-a.target)):
			a.target = 0
	sample_history()

func sample_history() -> void:
	if tick%10==0:
		history.append([tick,agents.size(),births,deaths,field.stock.total,max_depth])
		if history.size()>600:
			history.pop_front()

func snapshot() -> Array:
	var result := []
	for a: Agent in agents.values():
		var row := {"id":a.label,"kind":a.kind,"x":a.pos.x,"z":a.pos.y,"angle":a.direction.angle(),
			"moving":not a.travel.is_zero_approx(),"action":a.action,"energy":a.energy,"hp":a.hp,
			"age":a.age,"target":"0" if not a.target else str(absi(a.target)),"depth":a.depth,"genes":a.genes}
		row.make_read_only()
		result.append(row)
	result.make_read_only()
	return result

func metrics() -> Dictionary:
	var variance := 0.0
	var size := agents.size()
	for j in 5:
		if size:
			var avg: float = gene_sum[j]/size
			var mean_square: float = gene_squares[j]/size
			variance += (mean_square-avg*avg)/32000.0
	return {"counts":counts.duplicate(),"births":births,"deaths":deaths,"suppressed":suppressed,
		"diversity":variance,"sample":size,"depth":max_depth,"candidates":candidates,"attacks":attacks,
		"grazed":grazed,"scavenged":scavenged}

func digest() -> String:
	var state := [next,tick,metrics()]
	for a: Agent in agents.values():
		state.append([a.id,a.rng,a.cooldown,a.ready_at,a.direction.x,a.direction.y])
	for id in dead:
		state.append([id,dead[id].stock,dead[id].pos.x,dead[id].pos.y])
	return JSON.stringify(state,"",true,true).sha256_text()
