extends RefCounted

const Land := preload("res://domain/land.gd")
const Contract := preload("res://domain/contract.gd")
# Stocks are integer milli-biomass units (mBU). A cell can hold at most 100 BU.
var capacity := PackedInt32Array()
var biomass := PackedInt32Array()
var seeds := PackedInt32Array()
var total := 0
var renewed := 0
var consumed := 0

func initialize(map: Land, proportion: int) -> void:
	total = 0
	renewed = 0
	consumed = 0
	capacity.resize(Land.COUNT)
	biomass.resize(Land.COUNT)
	seeds.resize(Land.COUNT)
	for i in Land.COUNT:
		capacity[i] = map.fertility[i]*1000
		biomass[i] = roundi(capacity[i]*proportion*.01)
		seeds[i] = 300 if capacity[i] > 0 else 0
		total += biomass[i]

func take(cell: Variant, amount: Variant) -> Dictionary:
	if not Contract.whole(cell,0,biomass.size()-1) or not Contract.whole(amount,1,100000):
		return {"code":"BAD_UPTAKE","taken":0}
	return {"code":"OK","taken":withdraw(int(cell),int(amount))}

func withdraw(i: int,amount: int) -> int:
	if i<0 or i>=biomass.size() or amount<1 or amount>100000:
		return 0
	var received := mini(amount,biomass[i])
	biomass[i] -= received
	total -= received
	consumed += received
	return received

func transplant(origin: int,destination: int,amount: int) -> bool:
	if origin==destination or origin<0 or destination<0 or origin>=biomass.size() or destination>=biomass.size():
		return false
	if amount<=0 or biomass[origin]<amount or capacity[destination]-biomass[destination]<amount:
		return false
	# A relocation is neither photosynthesis nor grazing. Leave both ledgers intact.
	biomass[origin] -= amount
	biomass[destination] += amount
	return true

func grow(sun: int, rain: int, temp_dc: int, drought: bool) -> void:
	var thermal := clampf(1.0-absf(temp_dc-220)/350.0,0.0,1.0)
	var factor := clampf(sun*.001,0,1)*thermal*(.12 if drought else .55+clampi(rain,0,100)*.0045)
	if factor <= 0:
		return
	var added := 0
	for i in capacity.size():
		var cap := capacity[i]
		var b := biomass[i]
		if b >= cap:
			continue
		var sprout := mini(seeds[i],ceili(15*factor)) if b == 0 else 0
		var gain := mini(cap-b,sprout+roundi(.035*b*(1.0-float(b)/cap)*factor))
		seeds[i] -= sprout
		biomass[i] += gain
		added += gain
	renewed += added
	total += added
