extends SceneTree

# Run from the project directory:
# godot --headless --path . --script res://tests/test_dive.gd
var game
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(label: String, passed: bool) -> void:
	checks += 1
	if not passed:
		failures += 1
	print("PASS" if passed else "FAIL", "  ", label)


func key(code: Key, pressed: bool) -> void:
	var event = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(code: Key) -> void:
	key(code, true)
	key(code, false)


func click(button: Button) -> void:
	var point = button.get_global_rect().get_center()
	var motion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for pressed in [true, false]:
		var event = InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		root.push_input(event, true)


func steer_to(target: Vector2) -> void:
	# Follow orthogonal legs with real key events and the game's own movement code.
	for axis in range(2):
		var distance: float = target[axis] - game.sub_pos[axis]
		if absf(distance) < 1.0:
			continue
		var code: Key
		if axis == 0:
			code = KEY_D if distance > 0.0 else KEY_A
		else:
			code = KEY_S if distance > 0.0 else KEY_W
		key(code, true)
		for step in range(roundi(absf(distance) * 60.0 / game.SPEED)):
			game._physics_process(1.0 / 60.0)
		key(code, false)


func visit(point: Vector2) -> void:
	game.sub_pos = point
	game.update_encounters()


func fresh_dive() -> bool:
	return (game.state == "diving" and game.sub_pos == game.START
		and game.hull == 3 and game.oxygen == 100.0 and game.samples == game.SAMPLE_SITES
		and not game.tank_used and not game.log_recovered and not game.at_beacon
		and game.elapsed == 0.0 and game.hit_grace == 0.0
		and game.sonar_left == 0.0 and game.cooldown_left == 0.0
		and game.notice.is_empty() and game.loss_reason.is_empty())


func run() -> void:
	var main_scene = load(ProjectSettings.get_setting("application/run/main_scene"))
	if main_scene == null:
		push_error("The configured main scene could not be loaded.")
		quit(1)
		return
	game = main_scene.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	var menus = game.get_node("Menus")
	var primary: Button = menus.get_node("Card/Actions/Primary")
	var sound: Button = menus.get_node("Card/Actions/Sound")
	check("Title opens with keyboard focus on Start", game.state == "menu" and primary.has_focus())
	check("Sound begins enabled", game.sound_enabled and game.get_node("DiveAudio").enabled)
	click(sound)
	check("Mouse toggles sound off", not game.sound_enabled and not game.get_node("DiveAudio").enabled)
	click(primary)
	check("Mouse Start launches a fresh dive", fresh_dive())

	key(KEY_D, true)
	game._physics_process(0.5)
	key(KEY_D, false)
	check("D swims right while oxygen drains", game.sub_pos.x > game.START.x and game.oxygen < 100.0)
	tap(KEY_SPACE)
	check("Space starts the reveal and cooldown", game.sonar_left == game.SONAR_DURATION and game.cooldown_left == game.SONAR_COOLDOWN)
	game._physics_process(0.75)
	var oxygen: float = game.oxygen
	var sonar: float = game.sonar_left
	var cooldown: float = game.cooldown_left
	var position: Vector2 = game.sub_pos
	var elapsed: float = game.elapsed
	tap(KEY_SPACE)
	check("A second ping cannot reset the active timers", game.sonar_left == sonar and game.cooldown_left == cooldown)
	click(menus.get_node("Pause"))
	key(KEY_D, true)
	game._physics_process(3.0)
	key(KEY_D, false)
	check("Mouse Pause freezes position, oxygen and both sonar clocks", game.state == "paused" and game.sub_pos == position and game.elapsed == elapsed and game.oxygen == oxygen and game.sonar_left == sonar and game.cooldown_left == cooldown)
	tap(KEY_ESCAPE)
	check("Esc resumes the same dive", game.state == "diving" and game.sub_pos == position and game.oxygen == oxygen)
	tap(KEY_ESCAPE)
	check("Esc opens the pause menu", game.state == "paused" and primary.text == "Resume dive")
	click(primary)
	check("Mouse Resume returns to gameplay", game.state == "diving")
	game._physics_process(cooldown)
	tap(KEY_SPACE)
	check("Sonar recharges after its cooldown", game.sonar_left == game.SONAR_DURATION)
	game._physics_process(1.5)
	check("Sonar reveals nearby objects but has a finite range", game.reveal_level(game.ping_origin + Vector2(240, 0)) > 0.0 and game.reveal_level(game.ping_origin + Vector2(550, 0)) == 0.0)

	visit(game.BEACON)
	check("Extraction requires all samples and reports how many remain", game.state == "diving" and game.notice.contains("3 more samples"))
	visit(game.SAMPLE_SITES[0])
	game.update_encounters()
	check("Each sample is collected once", game.samples.size() == 2 and game.notice.contains("1 of 3"))
	visit(game.WRECK)
	check("The optional wreck yields the missing crew's message", game.log_recovered and game.notice.contains(game.CREW_MESSAGE) and game.samples.size() == 2)
	game.notice_left = 0.0
	game.update_encounters()
	check("The same log cannot be collected twice", game.notice_left == 0.0)
	game.oxygen = 10.0
	visit(game.TANK)
	var refilled: float = game.oxygen
	game.update_encounters()
	check("An oxygen tank restores its configured amount once", game.tank_used and refilled == 10.0 + game.TANK_REFILL and game.oxygen == refilled)
	visit(game.HAZARD)
	game.update_encounters()
	check("Sharp rock costs one hull point during the grace period", game.hull == 2 and game.hit_grace > 0.0)
	tap(KEY_ESCAPE)
	check("Pause record keeps the recovered crew message", menus.get_node("Card/Notes").text.contains(game.CREW_MESSAGE))
	click(menus.get_node("Card/Actions/Restart"))
	check("Pause-menu restart clears dive state and retains sound preference", fresh_dive() and not game.sound_enabled)

	game.oxygen = 98.0
	visit(game.TANK)
	check("The refill cannot overfill the tank", game.oxygen == 100.0)
	game.reset_dive()
	visit(game.HAZARD)
	game._physics_process(game.hit_grace + 0.01)
	game._physics_process(game.hit_grace + 0.01)
	check("Three impacts end the dive with a hull loss reason", game.state == "lost" and game.hull == 0 and game.loss_reason.to_lower().contains("hull"))
	click(primary)
	check("A mouse replay after hull loss restores the full dive", fresh_dive())
	game.oxygen = 0.05
	game.sub_pos = game.TANK
	game._physics_process(0.1)
	check("Empty oxygen loses before a same-frame pickup", game.state == "lost" and not game.tank_used and game.oxygen == 0.0 and game.loss_reason.to_lower().contains("oxygen"))
	tap(KEY_R)
	check("R restarts after an oxygen loss", fresh_dive())

	var route = [game.SAMPLE_SITES[0], game.TANK, game.SAMPLE_SITES[1], game.SAMPLE_SITES[2], game.BEACON]
	for point: Vector2 in route:
		steer_to(point)
	check("An entire WASD-driven dive returns all three samples", game.state == "won" and game.samples.is_empty() and game.tank_used and game.hull == 3 and game.oxygen > 0.0)
	check("The recorder is optional for a win", not game.log_recovered and game.state == "won")
	print("Route result: ", roundi(game.oxygen), "% oxygen, hull ", game.hull, "/3.")
	tap(KEY_ENTER)
	check("The focused replay button accepts Enter after a win", fresh_dive())

	print(checks, " checks; ", failures, " failed.")
	if failures:
		quit(1)
		return
	tap(KEY_ESCAPE)
	print("Testing mouse Quit; the process must now exit successfully.")
	create_timer(1.0).timeout.connect(quit_timed_out)
	click(menus.get_node("Card/Actions/Quit"))


func quit_timed_out() -> void:
	push_error("Quit button failed to close the game.")
	quit(1)
