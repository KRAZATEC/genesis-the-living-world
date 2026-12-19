extends Node3D

var batches := []
var positions := {}
var visible_counts := [0,0,0]
var cached_tick := -1
class Track:
	var id: int
	var start: Vector3
	var end: Vector3
	var angle: float
	var phase: float
	var stride: float
	var size: float
	var animal: Dictionary
	var level := 1
var tracks: Array[Track] = []
var endpoints := {}
var selected := 0
var anchor := Node3D.new()
var selection: MeshInstance3D
var terrain: Node3D
var camera: Camera3D
var original: Node3D
var rigs := preload("res://world/rig_pool.gd").new()

func setup(scene: Node3D) -> void:
	terrain = scene.terrain
	camera = scene.camera
	original = scene.probe
	add_child(anchor)
	add_child(rigs)
	rigs.limit = [10,30,60][terrain.quality]
	selection = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.32
	ring.outer_radius = 1.42
	selection.mesh = ring
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffeb81")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	selection.material_override = mat
	add_child(selection)
	selection.hide()
	for k in 3:
		var size: Vector3 = [Vector3(1.9,1.05,1.2),Vector3(2.3,.68,.75),Vector3(1.3,.77,1.25)][k]
		var color: Color = [Color("ffdb96"),Color("e24430"),Color("85aaff")][k]
		part(k,Vector3(0,1,0),size,color,0,2)
		part(k,Vector3(size.x*.38,1.03,0),Vector3(.65,.63,.64),color,0,0)
		part(k,Vector3(-size.x*.53,1.03,0),Vector3([.48,1.4,.36][k],.24,.24),color.darkened(.2),0,0,"tail")
		part(k,Vector3(size.x*.56,1.18 if k!=2 else .71,0),Vector3(.82,.68,.66),color.lightened(.23),0,1,"head")
		part(k,Vector3(size.x*.73,1.14 if k!=2 else .73,0),Vector3(.54 if k==2 else .32,.22,.33),Color("33262c"),0,0,"head")
		for j in 4:
			part(k,Vector3((1 if j%2 else -1)*size.x*.31,.49,(1 if j>=2 else -1)*size.z*.3),Vector3(.32,1.15,.31),color.darkened(.34),1 if j in [0,3] else -1)
		for sign_ in [-1,1]:
			part(k,Vector3(size.x*.61,1.26 if k!=2 else .80,sign_*.292),Vector3(.14,.14,.09),Color("102531"),0,0,"head")
			part(k,Vector3(size.x*.50,1.51 if k!=2 else 1.02,sign_*.17),Vector3(.18,[1.03,.44,.22][k],.22),color.darkened(.5),0,0,"head")
			if k==0:
				part(k,Vector3(.8,1.94,sign_*.24),Vector3(.49,.135,.14),Color("fff2bd"),0,0,"head")
			elif k==1:
				for stripe in 3:
					part(k,Vector3(.28-stripe*.34,1.14,sign_*.27),Vector3(.16,.32,.16),Color("572238"),0,0)
			else:
				part(k,Vector3(-.06,1.29,sign_*.21),Vector3(1.26,.46,.63),Color("34477c"),0,0)
		if k==2:
			for ridge in 4:
				part(k,Vector3(.32-ridge*.23,1.47,0),Vector3(.19,.41,.18),Color("f5ae59"),0,0)

func part(kind: int,offset: Vector3,scale3: Vector3,tint: Color,leg:=0,level:=1,joint:="body") -> void:
	var shape: PrimitiveMesh = CapsuleMesh.new() if leg else SphereMesh.new()
	shape.radial_segments = 7
	shape.rings = 3
	if leg:
		shape.radius = .36
	shape.height = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint*.13
	shape.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shape
	batch.instance_count = 1000
	batch.visible_instance_count = 0
	var layer := MultiMeshInstance3D.new()
	layer.multimesh = batch
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level==2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(layer)
	batches.append([kind,batch,offset,scale3,leg,level,joint])

func present(frame: Dictionary,prev: Dictionary,alpha: float,reduced: bool) -> void:
	if frame.tick!=cached_tick:
		var sequential: bool = cached_tick>=0 and cached_tick+1==frame.tick and prev.tick==cached_tick
		var last := endpoints if sequential else {}
		var previous := {}
		if not sequential:
			for a: Dictionary in prev.animals:
				previous[a.id] = a
		cached_tick = frame.tick
		endpoints = {}
		tracks.clear()
		positions.clear()
		for a: Dictionary in frame.animals:
			var track: Track = last.get(a.id)
			if track:
				track.start = track.end
				track.angle = track.animal.angle
				track.phase = fmod(track.phase+track.stride,TAU)
			else:
				track = Track.new()
				track.id = a.id.to_int()
				track.phase = float(track.id)
				var prior: Dictionary = previous.get(a.id,a)
				track.start = Vector3(prior.x-256,0,prior.z-256)
				track.start.y = terrain.height_at(track.start.x,track.start.z)
				track.angle = prior.angle
			track.end = Vector3(a.x-256,0,a.z-256)
			track.end.y = terrain.height_at(track.end.x,track.end.z) if a.moving else track.start.y
			track.stride = track.start.distance_to(track.end)*TAU/1.55
			track.size = a.genes[3]*.005+.5
			if a.depth>0:
				track.size *= minf(1,.55+a.age*.003)
			track.animal = a
			endpoints[a.id] = track
			tracks.append(track)
	var time: float = (frame.tick+alpha)*.1
	var groups := [[[],[],[]],[[],[],[]],[[],[],[]]]
	visible_counts = [0,0,0]
	var eye := camera.position
	var forward := -camera.global_basis.z
	var right := camera.global_basis.x
	var up := camera.global_basis.y
	var view := camera.get_viewport().get_visible_rect().size
	var slope := tan(deg_to_rad(camera.fov*.5))
	var horizontal := slope*view.x/maxf(1,view.y)
	for track: Track in tracks:
		var p := track.start.lerp(track.end,alpha)
		var id := track.id
		positions[id] = p
		var delta := p-eye
		if selected!=id:
			var depth := delta.dot(forward)
			if depth < -4 or absf(delta.dot(right))>horizontal*(depth+4)+4 or absf(delta.dot(up))>slope*(depth+4)+4:
				continue
		var distance := delta.length_squared()
		var previous := track.level
		var lod := 0 if distance<(1600 if previous==0 else 1156) else (1 if distance<(15376 if previous==1 else 12544) else 2)
		if selected==id:
			lod = 0
		track.level = lod
		visible_counts[lod] += 1
		var a := track.animal
		var size := track.size
		var basis3 := Basis(Vector3.UP,-lerp_angle(track.angle,a.angle,alpha)).scaled(Vector3.ONE*size)
		if lod==0:
			var dx: float = terrain.height_at(clampf(p.x+1,-256,256),p.z)-terrain.height_at(clampf(p.x-1,-256,256),p.z)
			var dz: float = terrain.height_at(p.x,clampf(p.z+1,-256,256))-terrain.height_at(p.x,clampf(p.z-1,-256,256))
			basis3 = Basis(Quaternion(Vector3.UP,Vector3(-dx,2,-dz).normalized()))*basis3
			var step: float = track.stride*1.55/TAU
			if rigs.animate(a,id,Transform3D(basis3,p),time,step,reduced,selected==id):
				continue
		var gait := 0.0
		var lift := 0.0
		var breathe := 0.0
		if lod<2 and not reduced:
			breathe = .036*sin((frame.tick+alpha)*.31+id)
			if a.moving:
				var cycle: float = track.phase+track.stride*alpha
				gait = sin(cycle)*.27
				lift = cos(cycle)*.16
		var nod := 0.0
		if lod<2:
			nod = -.38 if a.action in ["Feed","Scavenge"] else (.13 if a.action in ["Hunt","Flee"] else 0.0)
		var crouch := .29 if a.action=="Rest" else 0.0
		var item := [Transform3D(basis3,p),gait,nod+breathe,size,lift,crouch]
		for level in range(lod,3):
			groups[a.kind][level].append(item)
	rigs.release_unused(positions,time,reduced)
	for spec in batches:
		var mm: MultiMesh = spec[1]
		var group: Array = groups[spec[0]][spec[5]]
		if mm.visible_instance_count!=group.size():
			mm.visible_instance_count = group.size()
		for i in group.size():
			var item: Array = group[i]
			var local: Vector3 = spec[2]
			local.x += item[1]*spec[4]
			local.y -= item[5]
			if spec[6]=="head":
				local.y += item[2]
			elif spec[6]=="tail":
				local.z += item[1]*.7
			var scale3: Vector3 = spec[3]
			if spec[4] and camera.position.distance_squared_to(item[0].origin)<1600:
				var foot: Vector3 = item[0]*local
				var ground: float = (terrain.height_at(clampf(foot.x,-256,256),clampf(foot.z,-256,256))-item[0].origin.y)/item[3]
				ground += maxf(0,item[4]*spec[4])
				scale3.y = clampf(1.04-item[5]-ground,.38,1.6)
				local.y = 1.04-item[5]-scale3.y*.5
			elif spec[4]:
				scale3.y -= item[5]
				local.y += item[5]*.5
			mm.set_instance_transform(i,item[0]*Transform3D(Basis.from_scale(scale3),local))
	selection.visible = positions.has(selected)
	original.visible = selected==0
	if selection.visible:
		var center: Vector3 = positions[selected]
		var dx: float = terrain.height_at(clampf(center.x+1,-256,256),center.z)-terrain.height_at(clampf(center.x-1,-256,256),center.z)
		var dz: float = terrain.height_at(center.x,clampf(center.z+1,-256,256))-terrain.height_at(center.x,clampf(center.z-1,-256,256))
		selection.basis = Basis(Quaternion(Vector3.UP,Vector3(-dx,2,-dz).normalized()))
		selection.position = center+Vector3.UP*.19
		anchor.position = positions[selected]+Vector3.UP
	elif camera.target==anchor:
		camera.target = original
		camera.choose("Free")

func pick(screen: Vector2) -> int:
	var best := 0
	var distance := 19.0
	for id in positions:
		var pos: Vector3 = positions[id]+Vector3.UP
		if camera.is_position_behind(pos):
			continue
		var d := camera.unproject_position(pos).distance_to(screen)
		if d<distance:
			distance = d
			best = id
	return best

func watch(id: int) -> void:
	selected = id
	if positions.has(id):
		anchor.position = positions[id]+Vector3.UP
		camera.target = anchor
		camera.distance = 6
		camera.pitch = -.32
		if endpoints.has(str(id)):
			camera.yaw = -endpoints[str(id)].angle+.38
		camera.choose("Follow")

func clear_selection() -> void:
	if camera.target==anchor:
		camera.target = original
		camera.choose("Free")
	selected = 0
