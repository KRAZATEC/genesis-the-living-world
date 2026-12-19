extends RefCounted

const Land := preload("res://domain/land.gd")
const Resources := preload("res://domain/resources.gd")
const Stream := preload("res://domain/stream.gd")
const Contract := preload("res://domain/contract.gd")
const SEASONS := ["Spring","Summer","Autumn","Winter"]
var land := Land.new()
var stock := Resources.new()
var drought := false
var climate: Dictionary
var _rng: int
var _day_ticks: int
var _rain := 35
var _wind := 30
var _offset := 0
var _base_dc: int

func _init(c: Dictionary) -> void:
	land.generate(c.seed.to_int(),c.preset)
	stock.initialize(land,c.initial_percent)
	_day_ticks = c.day_seconds*10
	_base_dc = c.base_dc
	drought = c.drought
	_rng = Stream.derive(c.seed.to_int(),"weather-v1")
	_sample(0)

func advance(tick: int,native: RefCounted=null) -> bool:
	if tick%100 == 0:
		_rng = Stream.advance(_rng)
		_rain = clampi(_rain+_rng%31-15,0,100)
		_rng = Stream.advance(_rng)
		_wind = clampi(_wind+_rng%25-12,0,180)
		_rng = Stream.advance(_rng)
		_offset = clampi(_offset+_rng%17-8,-40,40)
	_sample(tick)
	if tick%10 == 0:
		if native:
			var growth: Array = native.bridge.grow(stock.capacity,stock.biomass,stock.seeds,
				climate.sun_permille,climate.rain_pct,climate.temp_dc,drought)
			if growth.size()!=3:
				return false
			stock.biomass = growth[0]
			stock.seeds = growth[1]
			stock.renewed += growth[2]
			stock.total += growth[2]
		else:
			stock.grow(climate.sun_permille,climate.rain_pct,climate.temp_dc,drought)
	return true

func _sample(tick: int) -> void:
	# Local solar time starts at 09:00. Four days per season.
	var day_time := tick+roundi(.375*_day_ticks)
	var day := floori(float(day_time)/_day_ticks)
	var season := floori(day/4.0)%4
	var minute := floori((day_time%_day_ticks)*1440.0/_day_ticks)
	var rain := 0 if drought else _rain
	var sun := roundi(maxf(0.0,sin((minute-360)*PI/720.0))*1000*(1.0-.003*rain))
	var temperature := _base_dc+int([0,60,-15,-95][season])+_offset+roundi(sun*.09)-45
	if drought:
		temperature += 55
	climate = {"day":day+1,"minute":minute,"season":SEASONS[season],"rain_pct":rain,
		"wind_dm_s":_wind,"temp_dc":temperature,"sun_permille":sun,"drought":drought}
	climate.make_read_only()

func query(i: Variant) -> Dictionary:
	if not Contract.whole(i,0,Land.COUNT-1):
		return {"code":"OUT_OF_BOUNDS"}
	var id := int(i)
	var x := id%128
	var z := id>>7
	var h := Land.sample(land.heights,x*4+2,z*4+2)
	return {"code":"OK","id":id,"x":x,"z":z,"height_m":h,"slope_deg":land.slope[id]*.01,
		"water_access":bool(land.access[id]),"moisture_pct":land.moisture[id],
		"habitat":Land.NAMES[land.habitat[id]],"fertility_pct":land.fertility[id],
		"spawn":land.spawn_error(id),"stock_mbu":stock.biomass[id],"capacity_mbu":stock.capacity[id]}

func summary() -> Dictionary:
	return {"map_hash":land.digest,"connected_cells":land.connected,"stock_mbu":stock.total,
		"renewed_mbu":stock.renewed,"consumed_mbu":stock.consumed}

func digest() -> Dictionary:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(stock.biomass.to_byte_array())
	ctx.update(stock.seeds.to_byte_array())
	return {"map":land.digest,"weather_rng":_rng,"rain":_rain,"offset":_offset,
		"wind":_wind,"stock_hash":ctx.finish().hex_encode(),
		"summary":summary()}
