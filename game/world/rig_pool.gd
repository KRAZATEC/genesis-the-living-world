extends Node3D

const SUBJECTS := [preload("res://creatures/Dawncrest.glb"),preload("res://creatures/Emberstride.glb"),preload("res://creatures/Tideback.glb")]
const CLIPS := ["idle","walk","trot","run","eat","rest","alert","turn","hit","death"]
var active := {}
var spare := [[],[],[]]
var limit := 30
var used := {}
var hide_material := ShaderMaterial.new()

func _ready() -> void:
	hide_material.shader = preload("res://world/hide.gdshader")

func acquire(kind: int) -> Dictionary:
	if not spare[kind].is_empty():
		return spare[kind].pop_back()
	var subject: Node3D = SUBJECTS[kind].instantiate()
	add_child(subject)
	var skin: MeshInstance3D = subject.find_children("*","MeshInstance3D",true,false)[0]
	skin.material_override = hide_material
	var player: AnimationPlayer = subject.find_child("AnimationPlayer",true,false)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in CLIPS:
		if clip!="death" and clip!="hit":
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	return {"model":subject,"skin":skin,"player":player,"kind":kind,"phase":-1.0,"hp":100,"hit_until":-1,"end":-1}

func animate(a: Dictionary,id: int,pose: Transform3D,time: float,travel: float,reduced: bool,selected: bool) -> bool:
	if not active.has(id):
		if active.size()>=limit-int(not selected):
			return false
		var fresh := acquire(a.kind)
		fresh.model.show()
		fresh.skin.set_instance_shader_parameter("warmth",(a.genes[4]-100)*.004)
		fresh.phase = time
		fresh.hp = a.hp
		fresh.hit_until = -1
		fresh.end = -1
		active[id] = fresh
	used[id] = true
	var rig: Dictionary = active[id]
	var player: AnimationPlayer = rig.player
	var dt := maxf(0,time-rig.phase)
	rig.phase = time
	rig.model.transform = pose
	if a.hp<rig.hp:
		rig.hit_until = time+.35
	rig.hp = a.hp
	var clip := "idle"
	var speed := 1.0
	if not reduced:
		if time<rig.hit_until:
			clip = "hit"
		elif a.moving and travel>.0001:
			clip = "run" if travel>.32 else ("trot" if travel>.21 else "walk")
			speed = clampf(travel*10.0/pose.basis.x.length(),.6,3.5)
		elif a.action in ["Scavenge","Feed"]:
			clip = "eat"
		elif a.action=="Rest":
			clip = "rest"
		elif a.action in ["Flee","Hunt","Pair"]:
			clip = "alert"
	if player.current_animation!=clip:
		player.play(clip,.12)
	player.advance(0.0 if reduced else dt*speed)
	return true

func release_unused(positions: Dictionary,time: float,reduced: bool) -> void:
	for id in active.keys():
		if used.has(id):
			continue
		var rig: Dictionary = active[id]
		if not positions.has(id) and not reduced:
			if rig.end<0:
				rig.end = time+1.0
				rig.player.play("death",.05)
			if time<rig.end:
				rig.player.advance(maxf(0,time-rig.phase))
				rig.phase = time
				continue
		rig.model.hide()
		rig.player.stop()
		spare[rig.kind].append(rig)
		active.erase(id)
	used.clear()
