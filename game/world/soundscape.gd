extends AudioStreamPlayer

var calls: Array[AudioStreamWAV] = []
var step_sound: AudioStreamWAV
var foot: AudioStreamPlayer3D
var voice: AudioStreamPlayer3D
var last_tick := -1
var last_subject := 0
var last_action := ""
var caption := ""
var until_tick := 0

func cue(kind: int) -> AudioStreamWAV:
	var sample := AudioStreamWAV.new()
	sample.mix_rate = 16000
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var frames := 1440 if kind<0 else 7200
	data.resize(frames*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 219
	var filtered := 0.0
	var phase := 0.0
	for i in frames:
		var t := i/16000.0
		var u := float(i)/frames
		filtered = filtered*.76+rng.randf_range(-.23,.23)
		var value := (filtered+.35*sin(TAU*93*t))*exp(-6*u)*smoothstep(0,.06,u)
		if kind>=0:
			var pitch: float = [332,122,584][kind]
			phase += TAU*pitch*(1.0+.21*sin(u*5)+.03*sin(u*43))/16000
			value = (.29*sin(phase)+.12*sin(phase*2)+.08*filtered)*pow(sin(PI*u),2)
		data.encode_s16(i*2,clampi(roundi(value*32767),-32767,32767))
	sample.data = data
	return sample

func emitter() -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.bus = "SFX"
	player.unit_size = 6
	player.max_distance = 32
	player.volume_db = -12
	add_child(player)
	return player

func follow(scene: Node3D,frame: Dictionary) -> void:
	var id: int = scene.fauna.selected
	if frame.tick==last_tick and id==last_subject:
		return
	if id!=last_subject or frame.tick<last_tick:
		last_action = ""
		caption = ""
	last_subject = id
	last_tick = frame.tick
	if last_tick>=until_tick:
		caption = ""
	if not id or not scene.fauna.positions.has(id):
		caption = ""
		return
	for animal in frame.animals:
		if animal.id.to_int()!=id:
			continue
		var pos: Vector3 = scene.fauna.positions[id]
		if animal.action!=last_action and animal.action in ["Flee","Hunt","Pair"]:
			caption = ["Grazer","Hunter","Scavenger"][animal.kind]+" call"
			until_tick = last_tick+13
			if voice:
				voice.global_position = pos+Vector3.UP
				voice.stream = calls[animal.kind]
				voice.play()
		if animal.moving and last_tick%4==0:
			if caption.is_empty():
				caption = "Footsteps"
				until_tick = last_tick+6
			if foot:
				foot.global_position = pos
				foot.play()
		last_action = animal.action
		return

# A quiet filtered breeze with slow harmonics. No recorded samples.
func _ready() -> void:
	if DisplayServer.get_name()=="headless":
		return
	for kind in 3:
		calls.append(cue(kind))
	step_sound = cue(-1)
	voice = emitter()
	foot = emitter()
	foot.stream = step_sound
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 16000
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = wave.mix_rate*8
	var raw := PackedByteArray()
	raw.resize(wave.loop_end*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 414
	var breeze := 0.0
	for i in wave.loop_end:
		var t := float(i)/wave.mix_rate
		breeze = breeze*.976 + rng.randf_range(-.024,.024)
		var tone := .018*sin(TAU*110*t)+.013*sin(TAU*165*t)+.008*sin(TAU*220.25*t)
		var fade := smoothstep(0,.24,minf(t,8-t))
		var value := (breeze*.36+tone)*fade*(.76+.22*sin(TAU*t*.25))
		raw.encode_s16(2*i,clampi(roundi(value*32767),-32767,32767))
	wave.data = raw
	stream = wave
	bus = "Ambient"
	volume_db = -32
	play()
	create_tween().tween_property(self,"volume_db",-5,2.5)

func _exit_tree() -> void:
	stop()
	stream = null
