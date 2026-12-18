extends Camera3D

var prefs: RefCounted
var terrain: Node3D
var target: Node3D
var mode := "Orbit"
var yaw := 0.42
var pitch := -0.33
var distance := 19.0
var orbit_center := Vector3.ZERO
var active := false
var dragging := false

func enable(on: bool) -> void:
	active = on
	if not on:
		release_mouse()

func release_mouse() -> void:
	dragging = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func choose(next: String) -> void:
	mode = next
	if is_instance_valid(target):
		orbit_center = target.position
	update_pose()

func update_pose() -> void:
	if not is_instance_valid(target):
		mode = "Free"
	if mode == "Follow":
		orbit_center = target.position
	rotation = Vector3(pitch,yaw,0)
	if mode != "Free":
		position = orbit_center + basis.z * distance
	position = position.clamp(Vector3(-255,1.1,-255),Vector3(255,170,255))
	if terrain:
		position.y = maxf(position.y,terrain.height_at(position.x,position.z)+1.1)

func look(delta: Vector2) -> void:
	var factor: float = prefs.data["Sensitivity"] / 100.0
	yaw -= delta.x * factor
	pitch = clampf(pitch + delta.y * factor * (1 if prefs.data["Invert Y"] else -1),-1.48,1.48)
	update_pose()

func handle(event: InputEvent) -> void:
	if not active:
		return
	for name_ in ["Orbit","Follow","Free"]:
		if event.is_action_pressed("camera_" + name_):
			choose(name_)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			dragging = event.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if dragging else Input.MOUSE_MODE_VISIBLE
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var step := -1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
			if mode == "Free":
				position += basis.z * step * 2.0
			else:
				distance = clampf(distance * pow(1.18,step),4,120)
			update_pose()
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT and is_instance_valid(target):
			if not is_position_behind(target.position) and unproject_position(target.position).distance_to(event.position) < 50:
				choose("Follow")
	if event is InputEventMouseMotion and dragging:
		look(event.relative * .0035)

func stick(axis: int) -> Vector2:
	var v := Vector2.ZERO
	for device in Input.get_connected_joypads():
		v += Vector2(Input.get_joy_axis(device,axis),Input.get_joy_axis(device,axis+1))
	return v.limit_length() if v.length() > .2 else Vector2.ZERO

func _process(dt: float) -> void:
	if not active:
		return
	fov = prefs.data["Field of view"]
	var move := Input.get_vector("camera_Left","camera_Right","camera_Forward","camera_Back") + stick(JOY_AXIS_LEFT_X)
	var vertical := Input.get_axis("camera_Lower","camera_Rise")
	if move or vertical:
		mode = "Free"
		position += (basis.x * move.x + basis.z * move.y + Vector3.UP * vertical).limit_length() * 18.0 * dt
	look(stick(JOY_AXIS_RIGHT_X) * dt * 2.1)
