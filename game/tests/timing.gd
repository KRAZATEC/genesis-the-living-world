extends SceneTree
const Port := preload("res://ports/simulation_port.gd")

func _initialize() -> void:
	var p := Port.new()
	var c := Port.Contract.basin_config("101",0)
	c.model = "life-1"
	c.counts = [230,35,35]
	if p.create_world(c).code!="OK":
		quit(1)
		return
	var k := p._kernel
	var phases := [[],[],[],[]]
	for i in 400:
		var start := Time.get_ticks_usec()
		k.tick += 1
		k.field.advance(k.tick)
		var env := Time.get_ticks_usec()
		k.life.advance(k.tick)
		var life := Time.get_ticks_usec()
		k._publish()
		var end := Time.get_ticks_usec()
		phases[0].append(env-start)
		phases[1].append(life-env)
		phases[2].append(end-life)
		phases[3].append(end-start)
	for j in 4:
		var times: Array = phases[j]
		times.sort()
		print(["field","life","publish","combined"][j]," us p50 ",times[200]," p95 ",times[380]," p99 ",times[396])
	print("COUNTS ",k.life.counts)
	quit()
