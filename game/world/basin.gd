extends Node3D

const Terrain := preload("res://world/terrain.gd")
const Land := preload("res://domain/land.gd")
var terrain: Terrain
var fauna: Node3D
var sun: DirectionalLight3D
var last_sample := -1
var last_minute := -1
var session: RefCounted
var marker: MeshInstance3D
var pick_at := Vector2.INF
signal selected(cell: int)
var probe: MeshInstance3D
var elapsed := 0.0
var running := false
var prefs: RefCounted
@onready var camera: Camera3D = $Camera

func mesh(shape: PrimitiveMesh, location: Vector3, tint: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = shape
	item.position = location
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = .88
	item.material_override = material
	add_child(item)
	return item

func environment(quality: int) -> void:
	# Keep HUD text at the full display resolution on every tier.
	get_viewport().scaling_3d_scale = [0.56,0.75,1.0][quality]
	get_viewport().msaa_3d = Viewport.MSAA_2X if quality==2 else Viewport.MSAA_DISABLED
	terrain = Terrain.new()
	sun = DirectionalLight3D.new()
	add_child(terrain)
	terrain.setup(session.terrain(),session.read_frame().config.seed,quality,session.read_frame().config.preset)
	camera.terrain = terrain
	camera.distance = 52
	camera.pitch = -.22
	terrain.update_field(session.biomass())
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var air := ProceduralSkyMaterial.new()
	air.sky_top_color = Color("27607b")
	air.sky_horizon_color = Color("ffe5b5")
	air.ground_horizon_color = air.sky_horizon_color
	env.sky.sky_material = air
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b4d6e5")
	env.ambient_light_energy = .54
	env.fog_enabled = true
	env.fog_light_color = Color("b6d3d2")
	env.fog_density = .0026
	camera.environment = env
	var light := sun
	light.rotation_degrees = Vector3(-32, -57, 0)
	light.light_color = Color("ffdda3")
	light.light_energy = 1.45
	light.shadow_enabled = quality > 0
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality==2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance = 150 if quality == 2 else 88
	add_child(light)

func add_probe() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 1.87
	ring.outer_radius = 2.0
	marker = mesh(ring,Vector3.ZERO,Color("96f7d1"))
	marker.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.hide()
	var gem := SphereMesh.new()
	gem.radial_segments = 6
	gem.rings = 1
	gem.radius = .86
	gem.height = 3.0
	probe = mesh(gem,Vector3(5,terrain.height_at(5,0)+2,0),Color("ffae34"))
	probe.material_override.emission_enabled = true
	probe.material_override.emission = Color("bd5810")
	camera.target = probe
	camera.prefs = prefs
	camera.choose("Orbit")
	fauna = preload("res://world/fauna.gd").new()
	add_child(fauna)
	fauna.setup(self)

func _physics_process(_dt: float) -> void:
	if pick_at == Vector2.INF:
		return
	var p: Vector2 = pick_at
	pick_at = Vector2.INF
	if not running:
		return
	var origin: Vector3 = camera.project_ray_origin(p)
	var ray: Vector3 = camera.project_ray_normal(p)
	var query := PhysicsRayQueryParameters3D.create(origin,origin+ray*900)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var pos: Vector3 = hit.position
	if pos.y < 0 and ray.y < 0:
		pos = origin-ray*origin.y/ray.y
	var i := Land.cell_at(pos.x+256,pos.z+256)
	if i >= 0:
		var x := (i%128)*4-254
		var z := (i>>7)*4-254
		marker.position = Vector3(x,maxf(0,terrain.height_at(x,z))+.22,z)
		marker.show()
		selected.emit(i)

func present(phase: float) -> void:
	var frame: Dictionary = session.read_frame()
	terrain.update_animals(frame)
	fauna.present(frame,session.read_frame(true),session.timing().alpha,prefs.data["Reduce motion"])
	var weather: Dictionary = frame.climate
	var state: Dictionary = session.read_metrics()
	if last_sample != state.tick:
		last_sample = state.tick
		terrain.update_field(session.biomass())
	var sky_key: int = weather.minute*2+int(weather.drought)
	if sky_key != last_minute:
		last_minute = sky_key
		var level: float = weather.sun_permille*.001
		sun.light_energy = .12+level*1.65
		sun.rotation_degrees = Vector3(-8-level*56,weather.minute*.25-190,0)
		var env: Environment = camera.environment
		env.ambient_light_energy = .15+level*.36
		env.background_energy_multiplier = .11+level*.94
		env.fog_density = .0008+weather.rain_pct*.000012
		env.fog_light_energy = .09+level*.8
		terrain.cover.set_shader_parameter("wind",weather.wind_dm_s/180.0)
	if running and not prefs.data["Reduce motion"]:
		elapsed = phase
		terrain.water.set_shader_parameter("phase",phase*2.0)
		terrain.cover.set_shader_parameter("phase",phase*3.0)
		var x := 5*cos(elapsed)
		var z := 5*sin(elapsed)
		probe.position = Vector3(x,terrain.height_at(x,z)+2,z)
		probe.rotation.y = elapsed
