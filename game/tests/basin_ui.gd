extends "res://tests/shell.gd"

const Land := preload("res://domain/land.gd")
const Port := preload("res://ports/simulation_port.gd")
var baseline := ""

func run(boot: Node) -> void:
	app = boot
	graphics = DisplayServer.get_name() != "headless"
	directory = OS.get_environment("GENESIS_QA_DIR")
	if graphics:
		var requested := OS.get_cmdline_user_args()[-1].split("x")
		var expected := Vector2i(int(requested[0]),int(requested[1]))
		get_window().size = expected
		await settle()
		check(get_window().size == expected,"requested resolution")
	press("Skip opening")
	press("New world")
	if "--profile-basin" in OS.get_cmdline_user_args():
		app.wizard.config.counts = ["230","35","35"]
	press("Enter preview")
	await settle(17)
	var p = app.session
	print("NATIVE ",p.use_native)
	var w = app.world
	print("BASIN_LOAD ",JSON.stringify({"generation_us":app.generation_us,"load_us":app.load_us,
		"map_hash":p.read_metrics().map_hash,"quality":w.terrain.quality,"seed":p.read_frame().config.seed,
		"pid":OS.get_process_id()}))
	if "--profile-basin" in OS.get_cmdline_user_args():
		await profile(w,p)
	else:
		await verify(w,p)
	print("BASIN_UI_RESULT checks=",checks," failures=",failures," size=",get_window().size)
	get_tree().quit(1 if failures else 0)

func verify(w: Node3D,p: RefCounted) -> void:
	press("Hold time")
	await capture("basin")
	check(w.terrain.chunks.size()==64,"64 patches")
	check(w.terrain.stands.size()>0,"instanced foliage")
	var original: String = p.state_hash()
	var vertex_error := 0.0
	var seam_error := 0.0
	var seen := {}
	for chunk in w.terrain.chunks:
		var data: Array = chunk.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		for i in vertices.size():
			var point := vertices[i]
			var k := Vector2i(point.x,point.z)
			vertex_error = maxf(vertex_error,absf(w.terrain.height_at(point.x,point.z)-point.y))
			if seen.has(k):
				seam_error = maxf(seam_error,point.distance_to(seen[k][0])+normals[i].distance_to(seen[k][1]))
			else:
				seen[k] = [point,normals[i]]
	check(seen.size()==16641 and vertex_error<.00001,"shared vertex heights")
	check(seam_error<.00001,"seams")
	await get_tree().physics_frame
	var space := w.get_world_3d().direct_space_state
	var proxy_error := 0.0
	for i in 64:
		var x := -226.0+(i%8)*64.0+float(i%3)*.72
		var z := -226.0+(i>>3)*64.0+.52
		var ray := PhysicsRayQueryParameters3D.create(Vector3(x,180,z),Vector3(x,-80,z))
		var hit := space.intersect_ray(ray)
		check(not hit.is_empty(),"ground hit %d" % i)
		if not hit.is_empty():
			proxy_error = maxf(proxy_error,absf(hit.position.y-w.terrain.height_at(x,z)))
	check(proxy_error<.001,"interior ground alignment")
	print("ALIGNMENT ",JSON.stringify({"vertices":seen.size(),"height_m":vertex_error,"seam":seam_error,"proxy_m":proxy_error}))
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = Vector2(736,406)
	# Reproduce loss of focus during window startup, then deliver a foreground click.
	print("PICK_CONTEXT active=",w.running," viewport=",get_viewport().get_visible_rect().size)
	app._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	app._unhandled_input(event)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(app.field_panel.selected == -1 and not w.marker.visible,"ignore background selection")
	app._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(w.running and w.camera.active,"foreground input context")
	app._unhandled_input(event)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await settle()
	check(app.field_panel.selected >= 0 and w.marker.visible,"ray selection")
	app.field_panel.close()
	var known := Vector3(14,w.terrain.height_at(14,6),6)
	event.position = w.camera.unproject_position(known)
	app._unhandled_input(event)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(app.field_panel.selected == Land.cell_at(270,262),"projected cell centre")
	key(KEY_F2)
	check(app.field_panel.mode==1 and not w.terrain.stands[0].visible,"biomass overlay")
	await capture("plants")
	key(KEY_F2)
	app.kit.configure(150)
	await capture("moisture")
	key(KEY_F2)
	await settle()
	var layer: Image = w.terrain.animal_map.get_image()
	var counts := {}
	for a in p.read_frame().animals:
		var cell := Land.cell_at(a.x,a.z)
		counts[cell] = counts.get(cell,0)+1
	var exact := true
	for i in Land.COUNT:
		if roundi(layer.get_pixel(i%128,i>>7).r*255)!=mini(255,counts.get(i,0)*64):
			exact = false
	check(exact,"density agrees with every cell")
	await capture("animals")
	key(KEY_F2)
	key(KEY_F4)
	check(not w.marker.visible and w.terrain.stands[0].visible,"restore view")
	check(p.state_hash()==original,"inspection leaves model untouched")
	app.kit.configure(100)
	press("Start drought")
	check(not p.read_frame().climate.drought and app.field_panel.pending>0,"queued while held")
	press("Step +1")
	await settle()
	check(p.read_frame().climate.drought and p.read_events("0").events.size()==1,"drought event")
	press("End drought")
	press("Step +1")
	await settle()
	check(not p.read_frame().climate.drought and p.read_events("1").events.size()==1,"end drought")
	w.camera.distance = 188
	w.camera.pitch = -1.12
	await capture("overview")
	var same := Port.new()
	same.create_world(p.read_frame().config)
	var target: int = p.read_frame().tick
	for e in p.read_events("0").events:
		same.enqueue({"version":1,"run_id":"1","sequence":e.sequence,"target_tick":e.tick,
			"type":e.type,"source":e.source,"payload":e.payload})
	same.advance_ticks(target)
	check(same.state_hash()==p.state_hash(),"actual UI trace matches headless")
	for tier in [0,2]:
		w.terrain.quality = tier
		for stand in w.terrain.stands:
			stand.visibility_range_end = 76.0 if tier == 0 else 205.0
		w.sun.shadow_enabled = tier>0
		await settle()
		check(same.state_hash()==p.state_hash(),"visual quality invariance")

func profile(w: Node3D,p: RefCounted) -> void:
	# This dedicated benchmark owns the camera path. Avoid interactive navigation
	# changing worlds while a timed sample is in progress.
	get_viewport().set_disable_input(true)
	w.camera.set_process(false)
	app.profile_frames = true
	var viewport := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport,true)
	DisplayServer.window_set_title("GENESIS • Automated graphics benchmark")
	app._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	print("INITIAL_POPULATION ",p.read_frame().config.counts)
	print("PROFILE_VIEWPORT ",get_window().size," scale ",get_viewport().scaling_3d_scale," focus ",app.foreground)
	var start := Time.get_ticks_usec()
	while Time.get_ticks_usec()-start < 30000000:
		await get_tree().process_frame
		if not is_instance_valid(w) or app.route()!="World":
			check(false,"world closed during warmup")
			return
	for trial in 3:
		var samples := PackedFloat64Array()
		var stages := {"clock_tick":[],"worker":[],"present":[],"ui_audio_save":[],"viewport_cpu":[],"viewport_gpu":[]}
		var prior_tick: int = p.read_frame().tick
		var static_max := 0
		var video_max := 0
		var calls := 0
		var active := 0
		var detail := 0
		var start_tick: int = p.read_frame().tick
		var last := Time.get_ticks_usec()
		start = last
		while last-start < 120000000:
			var t := (last-start)*.000001
			w.camera.yaw = .42+t*TAU/120
			w.camera.distance = 104-38*cos(t*TAU/120)
			w.camera.pitch = -.58+.15*cos(t*TAU/120)
			w.camera.update_pose()
			await get_tree().process_frame
			if not is_instance_valid(w) or app.route()!="World" or not p.read_frame().has("animals"):
				check(false,"world closed during profile")
				return
			var now := Time.get_ticks_usec()
			samples.append((now-last)*.001)
			if prior_tick!=p.read_frame().tick:
				stages.clock_tick.append(app.clock_us*.001)
				if p._task<0 and p.worker_us>0:
					stages.worker.append(p.worker_us*.001)
					p.worker_us = 0
				prior_tick = p.read_frame().tick
			stages.present.append(app.present_us*.001)
			stages.ui_audio_save.append(app.ui_us*.001)
			stages.viewport_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
			stages.viewport_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
			active = maxi(active,p.read_frame().animals.size())
			detail = maxi(detail,w.fauna.visible_counts[0])
			last = now
			static_max = maxi(static_max,OS.get_static_memory_usage())
			video_max = maxi(video_max,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
			calls = maxi(calls,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		samples.sort()
		var n := samples.size()
		var ticks: int = p.read_frame().tick-start_tick
		for key in stages:
			var values: Array = stages[key]
			if values.is_empty():
				continue
			values.sort()
			print("STAGE_MS ",trial+1," ",key," samples ",values.size()," p50 ",values[values.size()>>1],
				" p95 ",values[floori(values.size()*.95)]," max ",values[-1])
		print("BASIN_PROFILE ",JSON.stringify({"trial":trial+1,"frames":n,"duration_s":(last-start)*.000001,
			"p50_ms":samples[floori(n*.5)],"p95_ms":samples[floori(n*.95)],"p99_ms":samples[floori(n*.99)],
			"ticks":ticks,"peak_active":active,"peak_near":detail,"peak_engine_bytes":static_max,"peak_video_bytes":video_max,"peak_calls":calls}))
		check(ticks>=1190 and n>0,"continuous rendering and ticks")
