extends Node2D

const SPEED = 112.0
const SONAR_DURATION = 2.0
const SONAR_COOLDOWN = 5.0
const SONAR_RANGE = 330.0
const OXYGEN_DRAIN = 3.4
const TANK_REFILL = 24.0
const START = Vector2(125, 280)
const SAMPLE_SITES = [Vector2(298, 308), Vector2(565, 200), Vector2(735, 337)]
const HAZARD = Vector2(650, 295)
const TANK = Vector2(466, 357)
const WRECK = Vector2(393, 366)
const CREW_MESSAGE = "Hull breached. We took the lifepod east."
const BEACON = Vector2(866, 242)
const ROOF = [
	Vector2(0, 207), Vector2(110, 158), Vector2(214, 175), Vector2(323, 125),
	Vector2(410, 140), Vector2(500, 108), Vector2(580, 133), Vector2(692, 117),
	Vector2(749, 145), Vector2(826, 122), Vector2(902, 140), Vector2(960, 121)]
const FLOOR = [
	Vector2(0, 417), Vector2(98, 433), Vector2(180, 398), Vector2(275, 423),
	Vector2(362, 407), Vector2(453, 448), Vector2(552, 422), Vector2(624, 397),
	Vector2(695, 425), Vector2(796, 416), Vector2(861, 391), Vector2(960, 403)]

var sub_pos: Vector2
var facing: float
var oxygen: float
var hull: int
var samples: Array
var tank_used: bool
var sonar_left: float
var cooldown_left: float
var hit_grace: float
var ping_origin: Vector2
var state: String
var elapsed: float
var log_recovered: bool
var sound_enabled := true
var loss_reason := ""
var notice := ""
var notice_left := 0.0
var at_beacon := false


func _ready() -> void:
	reset_dive()
	show_title()


func show_title() -> void:
	state = "menu"
	sub_pos = Vector2(675, 217)
	ping_origin = sub_pos
	facing = -1.0
	elapsed = 0.0
	$Menus.show_state()


func reset_dive() -> void:
	sub_pos = START
	facing = 1.0
	oxygen = 100.0
	hull = 3
	samples = SAMPLE_SITES.duplicate()
	tank_used = false
	sonar_left = 0.0
	cooldown_left = 0.0
	hit_grace = 0.0
	ping_origin = START
	state = "diving"
	elapsed = 0.0
	log_recovered = false
	loss_reason = ""
	notice = ""
	notice_left = 0.0
	at_beacon = false
	$Menus.show_state()


func pause_dive() -> void:
	if state == "diving":
		state = "paused"
		$Menus.show_state()


func resume_dive() -> void:
	if state == "paused":
		state = "diving"
		$Menus.show_state()


func toggle_sound() -> void:
	sound_enabled = not sound_enabled
	$DiveAudio.set_enabled(sound_enabled)
	$Menus.refresh_sound()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and state in ["diving", "paused"]:
			if state == "diving":
				pause_dive()
			else:
				resume_dive()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_SPACE and state == "diving":
			ping_sonar()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_R and state != "menu":
			reset_dive()
			get_viewport().set_input_as_handled()


func ping_sonar() -> void:
	# Both clocks start on a ping. The echo fades before the instrument recharges.
	if state == "diving" and cooldown_left <= 0.0:
		ping_origin = sub_pos
		sonar_left = SONAR_DURATION
		cooldown_left = SONAR_COOLDOWN
		$DiveAudio.play_cue("sonar")


func _physics_process(delta: float) -> void:
	if state == "diving":
		elapsed += delta
		sonar_left = maxf(0.0, sonar_left - delta)
		cooldown_left = maxf(0.0, cooldown_left - delta)
		hit_grace = maxf(0.0, hit_grace - delta)
		notice_left = maxf(0.0, notice_left - delta)
		oxygen = maxf(0.0, oxygen - OXYGEN_DRAIN * delta)
		swim(delta)
		update_encounters()
	elif state == "menu":
		# The title's sonar is a preview; time and resources only count during a dive.
		elapsed += delta
		sonar_left = maxf(0.0, SONAR_DURATION - fmod(elapsed + 0.85, SONAR_COOLDOWN))
	$Cavern.queue_redraw()
	$DiveInstruments.queue_redraw()


func swim(delta: float) -> void:
	var right = int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
	var down = int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	var movement = Vector2(right, down).normalized() * SPEED * delta
	var next_x = clampf(sub_pos.x + movement.x, 24.0, 936.0)
	var roof_y = wall_height(ROOF, next_x) + 18.0
	var floor_y = wall_height(FLOOR, next_x) - 18.0
	sub_pos = Vector2(next_x, clampf(sub_pos.y + movement.y, roof_y, floor_y))
	if right != 0:
		facing = signf(right)


func wall_height(points: Array, x: float) -> float:
	for i in range(1, points.size()):
		var a: Vector2 = points[i - 1]
		var b: Vector2 = points[i]
		if x <= b.x:
			return lerpf(a.y, b.y, inverse_lerp(a.x, b.x, x))
	return points.back().y


func update_encounters() -> void:
	if state != "diving":
		return
	# Resolve an empty tank before a pickup can revive a finished dive.
	if oxygen <= 0.0:
		finish_dive("lost", "The oxygen tank ran dry.")
		return
	if hull <= 0:
		finish_dive("lost", "The hull took its third hit.")
		return
	for i in range(samples.size() - 1, -1, -1):
		if sub_pos.distance_to(samples[i]) < 28.0:
			samples.remove_at(i)
			$DiveAudio.play_cue("sample")
			if samples.is_empty():
				notify("All samples secured. Reach the exit beacon.")
			else:
				notify("Sample secured. %d of 3 aboard." % (3 - samples.size()))
	if not log_recovered and sub_pos.distance_to(WRECK) < 29.0:
		log_recovered = true
		$DiveAudio.play_cue("log")
		notify("Crew log: " + CREW_MESSAGE, 4.0)
	if not tank_used and sub_pos.distance_to(TANK) < 28.0:
		var before = ceili(oxygen)
		oxygen = minf(100.0, oxygen + TANK_REFILL)
		tank_used = true
		$DiveAudio.play_cue("refill")
		notify("Oxygen tank used. Recovered %d%% oxygen." % (ceili(oxygen) - before))
	if hit_grace <= 0.0 and touches_sharp_rock():
		hull -= 1
		hit_grace = 1.5
		if hull <= 0:
			finish_dive("lost", "The hull took its third hit on sharp rock.")
			return
		$DiveAudio.play_cue("damage")
		notify("Hull struck! Move clear of the sharp rock.")
	var touching_beacon = sub_pos.distance_to(BEACON) < 38.0
	if touching_beacon and samples.is_empty():
		finish_dive("won")
	elif touching_beacon and not at_beacon:
		var cargo_word = "sample" if samples.size() == 1 else "samples"
		notify("Beacon locked. Collect %d more %s." % [samples.size(), cargo_word])
	at_beacon = touching_beacon


func notify(message: String, seconds := 2.8) -> void:
	notice = message
	notice_left = seconds


func finish_dive(outcome: String, reason := "") -> void:
	state = outcome
	loss_reason = reason
	$DiveAudio.play_cue("win" if state == "won" else "loss")
	$Menus.show_state()


func sonar_radius() -> float:
	var fraction = sonar_left / SONAR_DURATION
	return SONAR_RANGE * (1.0 - fraction * fraction)


func reveal_level(point: Vector2) -> float:
	var near_sub = 1.0 - smoothstep(66.0, 163.0, sub_pos.distance_to(point))
	if sonar_left <= 0.0:
		return near_sub
	var radius = sonar_radius()
	var reached = 1.0 - smoothstep(radius - 28.0, radius + 5.0, ping_origin.distance_to(point))
	return maxf(near_sub, reached * minf(1.0, sonar_left * 3.0))


func rock_outline() -> PackedVector2Array:
	return PackedVector2Array([
		HAZARD + Vector2(-41, 123), HAZARD + Vector2(-25, 62),
		HAZARD + Vector2(-18, 75), HAZARD + Vector2(0, -19),
		HAZARD + Vector2(11, 38), HAZARD + Vector2(20, 23),
		HAZARD + Vector2(15, 70), HAZARD + Vector2(39, 121)])


func touches_sharp_rock() -> bool:
	var outline = rock_outline()
	if Geometry2D.is_point_in_polygon(sub_pos, outline):
		return true
	for i in range(outline.size()):
		var nearest = Geometry2D.get_closest_point_to_segment(sub_pos, outline[i - 1], outline[i])
		if sub_pos.distance_to(nearest) < 11.0:
			return true
	return false
