extends "res://tests/shell.gd"

func run(boot: Node) -> void:
	app = boot
	graphics = DisplayServer.get_name() != "headless"
	directory = OS.get_environment("GENESIS_QA_DIR")
	if graphics:
		var requested := OS.get_cmdline_user_args()[-1].split("x")
		var expected := Vector2i(int(requested[0]),int(requested[1]))
		get_window().size = expected
		await settle()
		check(get_window().size == expected,"requested dimensions")
	press("Skip opening")
	press("New world")
	press("+   Advanced settings")
	await settle()
	press("1×   ›")
	press("2×   ›")
	press("Enter preview")
	await settle(18)
	var session = app.session
	check(session.timing().speed == 5,"wizard speed")
	print("CLOCK_FOCUS initial=",app.foreground)
	app._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	var stopped: int = session.read_frame().tick
	await settle(2)
	check(session.read_frame().tick==stopped and not app.world.camera.active,"startup background hold")
	app._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(app.world.camera.active and app.foreground,"startup focus restored")
	var start: int = session.read_frame().tick
	for i in 180:
		if session.timing().achieved >= 0:
			break
		await settle(1)
	check(session.timing().achieved > 0 and session.read_frame().tick > start,"measured speed")
	await capture("running")
	press("Hold time")
	var tick: int = session.read_frame().tick
	await settle()
	check(session.read_frame().tick == tick and app.world.camera.active,"held clock with camera")
	check(app.clock.label.text.begins_with("Tick %d " % tick),"live label")
	var previous: float = app.world.elapsed
	press("Step +1")
	await settle()
	check(session.read_frame().tick == tick+1 and app.world.elapsed > previous,"one step presented")
	key(KEY_PERIOD)
	await settle()
	check(session.read_frame().tick == tick+2,"step hotkey")
	press("Speed  5×")
	check(session.timing().speed == 10,"speed button")
	key(KEY_BRACKETRIGHT)
	check(session.timing().speed == 1,"speed wrap")
	app.kit.configure(150)
	await capture("held")
	key(KEY_SPACE)
	check(app.route() == "Pause","pause route")
	await capture("pause-large")
	press("Resume")
	check(session.timing().paused and session.read_frame().tick == tick+2,"hold survives menu")
	key(KEY_COMMA)
	check(not session.timing().paused and app.clock.step_button.disabled,"resume")
	app._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	var before: String = session.state_hash()
	await settle()
	check(session.state_hash() == before,"blur stops clock")
	app._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	press("Pause")
	press("Return to menu")
	press("Return to menu")
	check(session.read_frame().code == "NO_WORLD","world disposed")
	print("CLOCK_UI_RESULT checks=",checks," failures=",failures," size=",get_window().size)
	get_tree().quit(1 if failures else 0)
