extends Node

func _ready() -> void:
	var version := Engine.get_version_info()
	if version.string != "4.7.2-stable (official)" or not OS.has_feature("x86_64"):
		push_error("Unexpected build %s" % version.string)
		get_tree().quit(1)
		return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var frame := get_viewport().get_texture().get_image()
		if frame == null or frame.is_empty() or frame.save_png("res://frame.png") != OK:
			get_tree().quit(2)
			return
	print("GENESIS_PROBE ", version.string, " ", DisplayServer.get_name(), " ", RenderingServer.get_current_rendering_method())
	get_tree().quit()
