extends Node3D

const Land := preload("res://domain/land.gd")
const Stream := preload("res://domain/stream.gd")
var h: PackedInt32Array
var field: Dictionary
var ground := ShaderMaterial.new()
var water := ShaderMaterial.new()
var cover := ShaderMaterial.new()
var density: ImageTexture
var field_bytes := PackedByteArray()
var animal_map: ImageTexture
var animal_tick := -1
var layer_index := 0
var chunks: Array[MeshInstance3D] = []
var stands: Array[MultiMeshInstance3D] = []
var normals := PackedVector3Array()
var colors := PackedColorArray()
var frond: ArrayMesh
var quality: int
var decoration_seed: int
var biome := 0

func setup(data: Dictionary, seed_text: String, tier: int,preset:=0) -> void:
	biome = preset
	field = data
	h = data.heights
	quality = tier
	decoration_seed = seed_text.to_int()
	ground.shader = preload("res://world/soil.gdshader")
	water.shader = preload("res://world/lake.gdshader")
	cover.shader = preload("res://world/foliage.gdshader")
	ground.set_shader_parameter("biome",biome)
	cover.set_shader_parameter("biome",biome)
	var sheet := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(512,512)
	sheet.mesh = plane
	sheet.material_override = water
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	frond = _plant()
	for z in 129:
		for x in 129:
			var i := z*129+x
			var dx := h[i+int(x<128)]-h[i-int(x>0)]
			var dz := h[i+129*int(z<128)]-h[i-129*int(z>0)]
			var n := Vector3(-dx,8000,-dz).normalized()
			normals.append(n)
			var humidity: float = field.moisture[mini(127,z)*128+mini(127,x)]*.01
			var rock := maxf(1.0-smoothstep(.73,.96,n.y),smoothstep(33000,52000,h[i]))
			colors.append(Color(rock,humidity,smoothstep(400,2800,h[i])))

func height_at(x: float,z: float) -> float:
	return Land.sample(h,x+256,z+256)

func chunk(cx: int, cz: int) -> void:
	var vertices := PackedVector3Array()
	var local_normals := PackedVector3Array()
	var paint := PackedColorArray()
	var indices := PackedInt32Array()
	for v in 17:
		for u in 17:
			var x := cx*16+u
			var z := cz*16+v
			var k := x+129*z
			vertices.append(Vector3(x*4-256,h[k]*.001,z*4-256))
			local_normals.append(normals[k])
			paint.append(colors[k])
			if u<16 and v<16:
				var i := v*17+u
				indices.append_array(PackedInt32Array([i,i+1,i+17,i+1,i+18,i+17]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = local_normals
	arrays[Mesh.ARRAY_COLOR] = paint
	arrays[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var patch := MeshInstance3D.new()
	patch.mesh = surface
	patch.material_override = ground
	add_child(patch)
	chunks.append(patch)
	patch.create_trimesh_collision()
	_stand(cx,cz)

# Three staggered crowns with pointed, folded leaves. One mesh shared by all patches.
func _plant() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if biome==4:
		for tier in 4:
			var radius := .4 if tier==0 else 1.7-.32*tier
			for side in 7:
				var a := TAU*side/7.0
				var b := TAU*(side+1)/7.0
				tool.add_vertex(Vector3(cos(a)*radius,tier*.85,sin(a)*radius))
				tool.add_vertex(Vector3(0,tier*.85+2.2,0))
				tool.add_vertex(Vector3(cos(b)*radius,tier*.85,sin(b)*radius))
		tool.generate_normals()
		return tool.commit()
	# One folded crown at lower tiers. Retain the upper tips and wind silhouette.
	if quality<2:
		for side in 6:
			var a := side*TAU/6.0
			var axis := Vector3(cos(a),0,sin(a))
			var width := Vector3(-axis.z,0,axis.x)*.16
			var tip := axis*(.51 if side%2 else .23)+Vector3.UP*(.63 if side%2 else 1.08)
			if biome==3:
				tip.y *= .46
			var ridge := tip*.48+Vector3.UP*.12
			for p in [Vector3.ZERO,ridge-width,tip,Vector3.ZERO,tip,ridge+width]:
				tool.add_vertex(p)
		tool.generate_normals()
		tool.index()
		return tool.commit()
	for layer in 3:
		for side in 5:
			var a := side*TAU/5.0+layer*2.1
			var tip := Vector3(cos(a)*(.47-.12*layer),.56+layer*.26,sin(a)*(.47-.12*layer))
			if biome==3:
				tip.y *= .46
			var base := Vector3(0,layer*.22,0)
			var extent := Vector3(-sin(a),0,cos(a))*.135
			var mid := base.lerp(tip,.55)
			var keel := mid+Vector3.UP*.09
			for p in [base,mid-extent,keel,keel,mid-extent,tip,base,keel,mid+extent,mid+extent,keel,tip]:
				tool.add_vertex(p)
	tool.generate_normals()
	return tool.commit()

func _stand(cx: int, cz: int) -> void:
	var rng := Stream.derive(decoration_seed,"foliage",cx+cz*8)
	var poses: Array[Transform3D] = []
	var extra := PackedColorArray()
	for v in 16:
		for u in 16:
			var x := cx*16+u
			var z := cz*16+v
			if field.habitat[z*128+x] != Land.MEADOW:
				continue
			for j in 3:
				rng = Stream.advance(rng)
				var px := x*4-255.8+(rng%360)*.01
				rng = Stream.advance(rng)
				var pz := z*4-255.8+(rng%360)*.01
				rng = Stream.advance(rng)
				var s := .36+(rng%100)*.009
				if biome==4:
					if j>0 or rng%3==0:
						continue
					s *= 1.6
				elif j == 0 and rng%11 == 0:
					s *= 4.8
				var p := Vector3(px,height_at(px,pz)-.04,pz)
				poses.append(Transform3D(Basis(Vector3.UP,rng%628*.01).scaled(Vector3.ONE*s),p))
				extra.append(Color((x+.5)/128,(z+.5)/128,(rng%650)*.001,(rng%251)*.004))
	if poses.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = frond
	mm.instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])
		mm.set_instance_custom_data(i,extra[i])
	var plants := MultiMeshInstance3D.new()
	plants.multimesh = mm
	plants.material_override = cover
	plants.visibility_range_end = [76.0,134.0,205.0][quality]
	plants.visibility_range_end_margin = 8
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plants)
	stands.append(plants)

func update_field(stock: PackedInt32Array) -> void:
	if field_bytes.is_empty():
		field_bytes.resize(Land.COUNT*2)
		var moisture: PackedByteArray = field.moisture
		for i in Land.COUNT:
			field_bytes[2*i+1] = roundi(moisture[i]*2.55)
	for i in stock.size():
		field_bytes[2*i] = roundi(stock[i]*.00255)
	var image := Image.create_from_data(128,128,false,Image.FORMAT_RG8,field_bytes)
	if not density:
		density = ImageTexture.create_from_image(image)
		ground.set_shader_parameter("field",density)
		cover.set_shader_parameter("field",density)
	else:
		density.update(image)

func update_animals(frame: Dictionary) -> void:
	if layer_index!=3 or animal_tick==frame.tick:
		return
	animal_tick = frame.tick
	var cells := PackedByteArray()
	cells.resize(Land.COUNT)
	for a: Dictionary in frame.animals:
		var i := Land.cell_at(a.x,a.z)
		cells[i] = mini(255,cells[i]+64)
	var pixels := Image.create_from_data(128,128,false,Image.FORMAT_R8,cells)
	if not animal_map:
		animal_map = ImageTexture.create_from_image(pixels)
		ground.set_shader_parameter("animals",animal_map)
	else:
		animal_map.update(pixels)

func heatmap(mode: int) -> void:
	layer_index = mode
	ground.set_shader_parameter("overlay",mode)
	water.set_shader_parameter("overlay",mode)
	for stand in stands:
		stand.visible = mode == 0
