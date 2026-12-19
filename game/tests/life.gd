extends SceneTree

const Port := preload("res://ports/simulation_port.gd")
const Life := preload("res://domain/life.gd")
const Field := preload("res://domain/environment.gd")
const Contract := preload("res://domain/contract.gd")
var checks := 0
var failures := []

func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func fixtures() -> void:
	var env := Field.new(Contract.basin_config("101",0))
	var f := Life.new(env,101)
	var pos := Vector2(258,258)
	var a := f.add(0,pos)
	var b := f.add(0,pos)
	var cell := 8256
	var plants := env.stock
	var initial := [plants.total,plants.consumed,plants.renewed]
	var origin := plants.biomass[cell]
	var destination := plants.biomass[cell+1]
	check(plants.transplant(cell,cell+1,1000),"move plant stock")
	check(not plants.transplant(cell,cell+1,100000),"atomic capacity failure")
	check(plants.biomass[cell]==origin-1000 and plants.biomass[cell+1]==destination+1000 and initial==[plants.total,plants.consumed,plants.renewed],"transfer conservation")
	env.stock.biomass[cell] = 700
	f.advance(1)
	check(f.grazed==400 and env.stock.biomass[cell]==300,"food contest with root reserve")
	var hunter := f.add(1,pos)
	a.hp = 1
	f.advance(2)
	check(f.deaths==1 and not f.agents.has(1) and hunter.target==0 and f.ancestry(1).death=="predation","kill once")
	check(b.action=="Flee","urgent flee")
	var c := f.add(2,pos)
	var d := f.add(2,pos)
	f.dead[1].stock = 2100
	f.advance(3)
	check(f.scavenged==2075 and f.dead.is_empty() and c.target==0 and d.target==0,"shared carcass")
	f = Life.new(env,101)
	hunter = f.add(1,pos)
	f.advance(1)
	check(hunter.target==0 and hunter.action!="Hunt" and f.attacks==0,"no prey")
	hunter.energy=0
	hunter.hp=1
	f.advance(2)
	f.advance(3)
	check(f.agents.is_empty() and f.deaths==1 and f.ancestry(1).death=="starvation" and hunter.target==0,"starvation and extinction")
	check(f.add(0,Vector2(-1,0))==null,"bad habitat")
	f = Life.new(env,101)
	a = f.add(0,pos)
	b = f.add(0,pos)
	a.age=150
	b.age=150
	a.partner=b.id
	a.action="Pair"
	f.pair(a)
	f.pair(a)
	check(a.energy==42000 and b.energy==42000 and f.births==1 and f.agents[3].energy==30000,"parent debit")
	check(f.agents[3].depth==1 and f.lineage[3].parents==["1","2"],"parents")
	var fixture := {"parents":["1","2"],"depth":1,"born":9,"kind":2,"genes":[60,140,85,75,110],
		"mutations":[["sense",135,140],["mass",80,75]],"death":"age","died":6009}
	var archive := Life.new(env,101)
	archive.lineage[3] = fixture
	archive.retire(3)
	check(archive.ancestry(3)==fixture and archive.ancestry_rows()==[fixture],"lossless retired pedigree")
	a.energy=90000
	b.energy=90000
	f.pair(a)
	check(f.births==1,"cooldown")
	var senescent := Life.new(env,101)
	var elder := senescent.add(0,pos)
	var mate := senescent.add(0,pos)
	elder.age = 6000
	mate.age = 200
	elder.action = "Pair"
	elder.partner = mate.id
	senescent.costs(elder)
	senescent.pair(elder)
	check(senescent.deaths==1 and senescent.births==0 and mate.energy==60000,"retired initiator cannot reproduce")
	for i in Life.CAP-3:
		f.add(0,pos)
	f.tick=800
	f.pair(a)
	check(f.suppressed==1 and a.energy==90000 and f.agents.size()==Life.CAP,"cap")
	f.advance(801)
	check(f.max_candidates<=64,"bounded candidates")
	var absent := Field.new(Contract.basin_config("101",0))
	absent.land.reachable.fill(0)
	check(Life.new(absent,101).populate([1,0,0])=="NO_HABITAT","no spawn cells")
	var config := Contract.basin_config("101",0)
	config.model = "life-1"
	config.counts = [230,35,35]
	var port := Port.new()
	port.create_world(config)
	var cmd := {"version":1,"run_id":"1","sequence":1,"target_tick":1,"source":"creator","type":"introduce",
		"payload":{"kind":0,"cell":8256,"genes":[100,100,100,100,141]}}
	check(port.enqueue(cmd).code=="BAD_GENES","invalid template")
	cmd.payload.genes[4]=100
	cmd.payload.cell = 0
	check(port.enqueue(cmd).code=="UNSUITABLE_HABITAT","invalid habitat")
	cmd.payload.cell = 8256
	port.observe(true)
	check(port.enqueue(cmd).code=="READ_ONLY","observer command")
	port.observe(false)
	check(port.enqueue(cmd).code=="QUEUED","creator command")
	cmd.payload.genes[0]=85
	port.advance_ticks(1)
	check(port.inspect_agent(301).genes[0]==100,"template isolation")
	var solo := Port.new()
	solo.use_native = false
	var batch := Port.new()
	solo.create_world(config)
	batch.create_world(config)
	for i in 37:
		solo.advance_ticks(1)
	batch.advance_ticks(37)
	check(solo.state_hash()==batch.state_hash() and solo.read_frame(true)==batch.read_frame(true),"batched frame pair")
	check(solo.read_metrics()==batch.read_metrics() and solo.journal()==batch.journal(),"batched metrics")
	var worker := Port.new()
	worker.create_world(config)
	var isolated := true
	for i in 37:
		var frozen := worker.read_frame()
		var metrics := worker.read_metrics()
		worker.pump(100000,true)
		isolated = isolated and worker._task>=0 and worker.read_frame()==frozen and worker.read_metrics()==metrics
		worker.synchronize()
	check(isolated and worker.state_hash()==solo.state_hash() and worker.timing().backlog==0,"worker publication and digest")
	worker.pump(100000,true)
	worker.pump(350000)
	solo.advance_ticks(4)
	check(worker.state_hash()==solo.state_hash() and worker.timing().alpha==.5,"worker debt retained")
	worker.pump(50000,true)
	worker.set_paused(true)
	check(worker.read_frame().tick==42 and worker._task<0,"pause drains writer")
	worker.set_paused(false)
	worker.pump(100000,true)
	worker.dispose()
	check(worker._task<0 and worker.read_frame().code=="NO_WORLD","dispose drains writer")
	var frame := solo.read_frame()
	check(frame.is_read_only() and frame.animals.is_read_only() and frame.animals[0].is_read_only() and frame.animals[0].genes.is_read_only() and frame.config.counts.is_read_only(),"deep immutable frame")
	f = Life.new(env,101)
	hunter = f.add(1,pos)
	hunter.energy = 95000
	b = f.add(0,pos)
	f.advance(1)
	check(f.attacks==0 and hunter.action!="Hunt","satiated predator")
	f = Life.new(env,101)
	c = f.add(2,pos)
	c.energy = 40000
	env.stock.biomass[cell] = 1000
	f.advance(1)
	check(c.action=="Feed" and f.grazed==120 and env.stock.biomass[cell]==880,"fallback draws real plants")
	var stock: int = env.stock.total
	check(env.stock.withdraw(cell,-5)==0 and env.stock.total==stock,"negative withdrawal")
	f = Life.new(env,101)
	c = f.add(2,pos)
	var distant := f.add(2,Vector2(298,258))
	c.age = 160
	distant.age = 160
	f.insert(c.pos,c.id)
	f.insert(distant.pos,distant.id)
	f.sense(c)
	check(c.partner==distant.id and c.action=="Pair" and f.max_candidates<=64,"bounded scent search")
	f.pair(c)
	check(f.births==0 and c.energy==60000,"no reproduction at a distance")
	distant.ready_at = 1
	f.sense(c)
	check(c.partner==0,"ignore unavailable mate")
	f = Life.new(env,101)
	hunter = f.add(1,pos)
	distant = f.add(1,Vector2(298,258))
	hunter.age = 170
	distant.age = 170
	f.insert(hunter.pos,hunter.id)
	f.insert(distant.pos,distant.id)
	f.sense(hunter)
	check(hunter.partner==distant.id and hunter.action=="Pair","hunter scent search")
	var target := f.add(0,Vector2(302,258))
	f.insert(target.pos,target.id)
	f.sense(hunter)
	check(hunter.action!="Hunt" and hunter.scores.Hunt==0,"scent cannot extend predation")

func profile(seed_text: String,preset: int,duration: int) -> String:
	var p := Port.new()
	var cfg := Contract.basin_config(seed_text,preset)
	cfg.model="life-1"
	cfg.counts=[230,35,35]
	check(p.create_world(cfg).code=="OK","start")
	check(p.read_metrics().has("candidates"),"metrics present")
	var times := []
	var high := 0
	var valid := true
	for i in duration:
		var start := Time.get_ticks_usec()
		p.advance_ticks(1)
		times.append(Time.get_ticks_usec()-start)
		if i%50==0:
			high = maxi(high,p.read_metrics().candidates)
			var last := 0
			for a in p.read_frame().animals:
				valid = valid and is_finite(a.x) and is_finite(a.z) and a.x>=0 and a.x<512 and a.z>=0 and a.z<512 and a.energy>=0 and a.hp>0 and a.id.to_int()>last
				last=a.id.to_int()
	for id in p._kernel.life.lineage:
		var record: Dictionary = p.inspect_agent(id)
		for parent in record.parents:
			valid = valid and parent.to_int()<id
		for gene in record.genes:
			valid = valid and gene>=60 and gene<=140
	var life: Life = p._kernel.life
	var sums := [0,0,0,0,0]
	var squares := [0,0,0,0,0]
	var depth := 0
	for a: Life.Agent in life.agents.values():
		depth = maxi(depth,a.depth)
		for j in 5:
			sums[j] += a.genes[j]
			squares[j] += a.genes[j]*a.genes[j]
	var exact := life.max_depth==depth
	for j in 5:
		if life.gene_sum[j]!=sums[j] or life.gene_squares[j]!=squares[j]:
			print("Trait mismatch ",j," ",life.gene_sum[j]," vs ",sums[j]," ",life.gene_squares[j]," vs ",squares[j])
			exact = false
	check(exact,"independent trait recount")
	check(valid,"bounds and ancestry")
	var m := p.read_metrics()
	check(m.sample==300+m.births-m.deaths and m.grazed==m.consumed_mbu,"accounting")
	times.sort()
	var digest := p.state_hash()
	print("LIFE_RUN ",JSON.stringify({"seed":seed_text,"preset":preset,"ticks":duration,"hash":digest,"sampled_candidates_max":high,"p95_us":times[floori(duration*.95)],"metrics":m}))
	return digest

func _initialize() -> void:
	fixtures()
	var first := profile("101",0,400)
	check(profile("101",0,400)==first,"repeat")
	for s in ["101","202","303"]:
		if s!="101":
			profile(s,0,400)
		profile(s,2,400)
	print("LIFE_RESULT checks=",checks," failures=",failures.size()," ",failures)
	quit(1 if failures else 0)
