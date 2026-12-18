extends SceneTree

const Port := preload("res://ports/simulation_port.gd")
const C := preload("res://domain/contract.gd")
const Land := preload("res://domain/land.gd")
const Stock := preload("res://domain/resources.gd")
const Field := preload("res://domain/environment.gd")
const MAP_101 := "a0b2fdd2fce1f004281e822514cc17ff5b783e4dd29f976af7b35fd39c553548"
var failures: Array[String] = []
var checks := 0

func check(passed: bool, label: String) -> void:
	checks += 1
	if not passed:
		failures.append(label)

func grid() -> void:
	check(Land.cell_at(0,0)==0 and Land.cell_at(511.999,511.999)==16383,"extents")
	check(Land.cell_at(4,4)==129 and Land.cell_at(3.99,3.99)==0,"boundaries")
	for x in [-.01,512,INF,-INF,NAN]:
		check(Land.cell_at(x,0)==-1 and Land.cell_at(0,x)==-1,"invalid coordinate")
	var hashes := []
	for s in [101,202,303,404,505,0,9223372036854775807]:
		var land := Land.new()
		land.generate(s)
		check(land.connected>=300 and land.spawn_error(8256)=="OK","reachable center")
		check(land.spawn_error(-1)=="OUT_OF_BOUNDS" and land.spawn_error(16384)=="OUT_OF_BOUNDS","spawn bounds")
		check(land.heights.size()==16641 and land.habitat.size()==16384,"dimensions")
		check(not hashes.has(land.digest),"distinct seeds")
		hashes.append(land.digest)
		check(is_nan(Land.sample(land.heights,512.1,0)) and is_nan(Land.sample(land.heights,0,NAN)),"sample bounds")
		check(is_equal_approx(Land.sample(land.heights,512,512),land.heights[-1]*.001),"edge vertex")
		var water := 0
		var accessible := 0
		var invalid := 0
		var reached := 0
		for i in Land.COUNT:
			var x := i%128
			var z := i>>7
			var h := Land.sample(land.heights,x*4+2,z*4+2)
			if land.habitat[i] == Land.WATER:
				water += 1
				if land.spawn_error(i)=="OK" or land.fertility[i]!=0 or land.reachable[i]:
					invalid += 1
			if (h<=0) != (land.habitat[i]==Land.WATER):
				invalid += 1
			if land.slope[i] > 9000 or land.slope[i]<0 or land.fertility[i]>100 or land.moisture[i]>100:
				invalid += 1
			if land.spawn_error(i)=="OK" and (land.slope[i]>3600 or not land.reachable[i] or h<1.6):
				invalid += 1
			if land.access[i]:
				accessible += 1
				if not land.reachable[i]:
					invalid += 1
			reached += land.reachable[i]
		check(water>0 and accessible>0 and reached==land.connected and invalid==0,"habitat checks %s" % s)
		print("BASIN_MAP ",JSON.stringify({"seed":str(s),"hash":land.digest,"water":water,"reachable":reached,"access":accessible}))
	check(hashes[0]==MAP_101,"map v1 golden")

func resources() -> void:
	var stock := Stock.new()
	stock.capacity = PackedInt32Array([0,100,100,100,100000])
	stock.seeds = PackedInt32Array([10,0,12,0,0])
	stock.biomass = PackedInt32Array([0,0,0,100,40000])
	stock.total = 40100
	stock.grow(0,90,210,false)
	check(stock.total==40100 and stock.seeds[2]==12,"night")
	stock.grow(1000,100,220,false)
	check(stock.biomass[0]==0 and stock.biomass[1]==0 and stock.biomass[3]==100,"zero capacity, empty and saturated")
	check(stock.biomass[2]==12 and stock.seeds[2]==0,"limited seed stock")
	check(stock.biomass[4]==40840,"logistic increment")
	for bad in [0,-1,1.1,100001,INF,NAN,"1",true]:
		check(stock.take(4,bad).code=="BAD_UPTAKE","bad uptake")
	for i in [-1,5,INF,NAN]:
		check(stock.take(i,3).code=="BAD_UPTAKE","bad cell")
	check(stock.take(4,20000).taken==20000 and stock.take(4,50000).taken==20840,"contested allocation")
	check(stock.take(4,1).taken==0 and stock.consumed==40840,"no double spend")
	for i in 2000:
		stock.grow(1000,100,220,false)
	check(stock.total==40100+stock.renewed-stock.consumed and stock.biomass[4]==0,"stock accounting")
	check(stock.biomass[2]<=100 and stock.total==stock.biomass[2]+100,"upper bound")

func drought() -> Dictionary:
	return {"version":1,"sequence":1,"target_tick":10,"run_id":"1","source":"creator",
		"type":"set_drought","payload":{"enabled":true}}

func weather() -> void:
	var normal := Port.new()
	var dry := Port.new()
	var repeat := Port.new()
	var scarce := Port.new()
	var shift := Port.new()
	for p in [normal,dry,repeat]:
		check(p.create_world(C.basin_config("101",0)).code=="OK","create")
	scarce.create_world(C.basin_config("101",1))
	shift.create_world(C.basin_config("101",2))
	check(shift.read_frame().climate.drought and shift.read_frame().climate.rain_pct==0,"climate shift")
	check(scarce.read_metrics().stock_mbu < normal.read_metrics().stock_mbu,"resource scarcity")
	check(scarce.read_metrics().map_hash==normal.read_metrics().map_hash and dry.read_metrics().map_hash==MAP_101,"paired geography")
	var before := normal.state_hash()
	var view := normal.terrain()
	view.heights.fill(0)
	var stocks := normal.biomass()
	stocks.fill(0)
	check(normal.state_hash()==before and normal.query_cell(8256).height_m>0,"no visual writeback")
	for i in [-1,16384,NAN,INF,"2",null]:
		check(normal.query_cell(i).code=="OUT_OF_BOUNDS","invalid query")
	for key in ["map_m","grid_m","generator","preset","day_seconds","initial_percent","base_dc","drought"]:
		var invalid := C.basin_config("101",0)
		invalid[key] = -1
		check(normal.reset(invalid).code=="BAD_CONFIG","config lock "+key)
	for bad in [1,"yes",NAN,{},null]:
		var cmd := drought()
		cmd.payload.enabled = bad
		check(normal.enqueue(cmd).code=="BAD_PAYLOAD","invalid edit")
	var structural := drought()
	structural.type = "resize"
	check(normal.enqueue(structural).code=="UNKNOWN_COMMAND" and normal.state_hash()==before,"no live resize")
	for p in [dry,repeat]:
		check(p.enqueue(drought()).code=="QUEUED","drought queued")
		p.advance_ticks(9)
		check(not p.read_frame().climate.drought and p.read_events("0").events.is_empty(),"no early mutation")
		p.advance_ticks(1)
		check(p.read_frame().climate.drought and p.read_events("0").events[0].tick==10,"tick ordering")
	normal.advance_ticks(10)
	check(normal.read_metrics().renewed_mbu>dry.read_metrics().renewed_mbu and dry.read_metrics().renewed_mbu>0,"treatment effect")
	var start_weather: Dictionary = normal.read_frame().climate
	normal.advance_ticks(200)
	dry.advance_ticks(200)
	repeat.set_speed(5)
	for i in 40:
		repeat.pump(100000)
	check(dry.state_hash()==repeat.state_hash(),"climate and resources deterministic")
	check(start_weather.wind_dm_s!=normal.read_frame().climate.wind_dm_s or start_weather.rain_pct!=normal.read_frame().climate.rain_pct,"weather transition")
	check(dry.read_frame().climate.rain_pct==0 and dry.read_metrics().stock_mbu<normal.read_metrics().stock_mbu,"sustained drought")
	print("BASIN_EXAMPLES ",JSON.stringify([dry.read_frame().config,drought(),dry.read_events("0").events[0],dry.read_frame(),dry.read_metrics()]))
	print("BASIN_PAIR ",JSON.stringify({"tick":210,"dry_hash":dry.state_hash(),"normal_hash":normal.state_hash(),"dry_mbu":dry.read_metrics().stock_mbu,"normal_mbu":normal.read_metrics().stock_mbu}))
	var field := Field.new(C.basin_config("202",0))
	# Sample day/season boundaries directly, avoiding thousands of grid updates.
	for t in [1,2251,3751,6001,24001,48001,72001,96001]:
		field.advance(t)
		var c := field.climate
		check(c.day>=1 and c.minute in range(1440) and c.temp_dc in range(-100,401) and c.wind_dm_s in range(181) and c.sun_permille in range(1001),"weather bounds")
		if t==2251:
			check(c.sun_permille==0,"sunset")
		if t==24001:
			check(c.season=="Summer" and c.day==5,"season change")

func _initialize() -> void:
	grid()
	resources()
	weather()
	print("BASIN_DOMAIN_RESULT checks=",checks," failures=",failures.size()," ",failures)
	quit(1 if failures else 0)
