extends Node

const Port := preload("res://ports/simulation_port.gd")
var session := Port.new()
var scene
var stage := -1
var subject := 0
var title: Control

func show_frame(host: Node,t: float,dt: float) -> void:
	if stage<0:
		var c := Port.Contract.basin_config("101",0)
		c.model = "life-1"
		c.counts = [160,15,25]
		if session.create_world(c).code!="OK":
			host.menu()
			return
		scene = preload("res://world/basin.tscn").instantiate()
		scene.session = session
		scene.prefs = host.prefs
		add_child(scene)
		scene.environment(1)
		stage = 0
	if stage<8:
		for x in 8:
			scene.terrain.chunk(x,stage)
		stage += 1
		return
	if stage==8:
		scene.add_probe()
		scene.running = true
		scene.camera.enable(false)
		stage += 1
		host.art.hide()
	session.pump(roundi(dt*1000000))
	scene.present(t)
	scene.probe.hide()
	var camera = scene.camera
	var fauna = scene.fauna
	if not fauna.positions.has(subject):
		subject = 0
		for a in session.read_frame().animals:
			if a.kind==1:
				subject = a.id.to_int()
				break
	if subject==0:
		host.menu()
		return
	var focus: Vector3 = fauna.positions[subject]+Vector3.UP
	var rise := smoothstep(5,12,t)
	var follow := smoothstep(14,20,t)
	var finish := smoothstep(23,28,t)
	camera.mode = "Orbit"
	camera.orbit_center = focus.lerp(Vector3(0,7,0),rise*(1-follow)+finish)
	camera.yaw = -.7+t*.11
	camera.pitch = lerpf(-.14,-.72,rise)+follow*.35
	camera.distance = 4.8+rise*165-follow*160+finish*62
	camera.update_pose()
	title.modulate.a = 1-smoothstep(2,4,t)+smoothstep(23,26,t)
