extends Node2D

@onready var dive = get_parent()
var silt: PackedVector2Array = []
var water: GradientTexture2D
var glow: GradientTexture2D


func _ready() -> void:
	water = GradientTexture2D.new()
	water.fill_from = Vector2(0.5, 0)
	water.fill_to = Vector2(0.5, 1)
	water.gradient = Gradient.new()
	water.gradient.colors = PackedColorArray([Color("#133342"), Color("#071321")])
	glow = GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 160
	glow.height = 160
	glow.gradient = Gradient.new()
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var random = RandomNumberGenerator.new()
	random.seed = 7491
	for i in range(145):
		silt.append(Vector2(random.randf_range(0, 960), random.randf_range(85, 505)))


func _draw() -> void:
	draw_water()
	draw_geology()
	draw_echo()
	draw_wreck()
	draw_beacon()
	if not dive.tank_used:
		draw_tank()
	for site in dive.samples:
		draw_sample(site)
	draw_sharp_rock()
	draw_submarine()


func draw_water() -> void:
	draw_texture_rect(water, Rect2(0, 75, 960, 428), false)
	# Far ravine walls and the broken slopes of a submerged shelf.
	var far_ridge := PackedVector2Array([
		Vector2(0, 302), Vector2(67, 279), Vector2(103, 283), Vector2(158, 258),
		Vector2(232, 270), Vector2(285, 237), Vector2(347, 241), Vector2(411, 220),
		Vector2(459, 225), Vector2(517, 199), Vector2(563, 212), Vector2(614, 198),
		Vector2(694, 216), Vector2(764, 190), Vector2(811, 192), Vector2(877, 162),
		Vector2(960, 183), Vector2(960, 503), Vector2(0, 503)])
	draw_colored_polygon(far_ridge, Color("#102631"))
	draw_glow(Vector2(810, 206), Vector2(320, 200), Color(0.14, 0.47, 0.49, 0.09))
	draw_glow(dive.sub_pos, Vector2(288, 190), Color(0.28, 0.74, 0.65, 0.13))
	for i in range(silt.size()):
		var p = silt[i] + Vector2(sin(dive.elapsed * 0.22 + i) * 3.0, cos(dive.elapsed * 0.18 + i) * 1.8)
		var strength = dive.reveal_level(p)
		draw_circle(p, 0.7 + (i % 4) * 0.24, Color(0.38, 0.74, 0.72, 0.13 + 0.52 * strength))
	for i in range(7):
		var x = 65 + i * 155
		var y = 350 + sin(i * 2.2) * 34
		var ridge = [Vector2(x - 85, 492), Vector2(x - 39, y + 9),
			Vector2(x - 9, y - 20), Vector2(x + 14, y), Vector2(x + 43, y + 8),
			Vector2(x + 85, 492)]
		draw_colored_polygon(PackedVector2Array(ridge), Color("#132c36"))
		draw_line(ridge[2], ridge[3], Color("#21414a"), 1.0, true)


func draw_glow(center: Vector2, extent: Vector2, tint: Color) -> void:
	draw_texture_rect(glow, Rect2(center - extent * 0.5, extent), false, tint)


func draw_geology() -> void:
	rock_wall(dive.ROOF, 74.0, true)
	rock_wall(dive.FLOOR, 500.0, false)
	for x in [96.0, 274.0, 523.0, 794.0]:
		var ledge := Vector2(x, dive.wall_height(dive.FLOOR, x))
		draw_anemones(ledge)
	for i in range(30):
		var x = 28.0 + i * 31.0
		var floor_y = dive.wall_height(dive.FLOOR, x)
		var height = 7.0 + fmod(i * 11.7, 21.0)
		var base = Vector2(x, floor_y + 3)
		kelp(base, height, i)


func rock_wall(points: Array, outer: float, ceiling: bool) -> void:
	var fill = PackedVector2Array(points)
	fill.append(Vector2(960, outer))
	fill.append(Vector2(0, outer))
	draw_colored_polygon(fill, Color("#0b1926"))
	var inside = -1.0 if ceiling else 1.0
	for i in range(1, points.size()):
		var a: Vector2 = points[i - 1]
		var b: Vector2 = points[i]
		var mid = a.lerp(b, 0.54)
		var inner = mid + Vector2(8, inside * (12 + (i % 3) * 7))
		var echo = dive.reveal_level(mid)
		var facet = Color("#1e333e").lerp(Color("#295c5e"), echo * 0.6)
		draw_colored_polygon(PackedVector2Array([a, b, inner]), facet)
		draw_line(a, b, Color("#37545e").lerp(Color("#53c2ad"), echo * 0.85), 1.5, true)
		var joint = b + Vector2(-10, inside * (22 + (i % 4) * 4))
		draw_line(inner, joint, Color("#22343e"), 1.5, true)
		draw_line(joint, joint + Vector2(19, inside * 7), Color("#22343e"), 1.2, true)
		var depth := Vector2(0, inside * 8)
		var seam := PackedVector2Array([a.lerp(b, 0.12) + depth * 2.2,
			a.lerp(b, 0.42) + depth * 2.8, a.lerp(b, 0.68) + depth * 2.5])
		draw_polyline(seam, Color("#1a2e39").lerp(Color("#305053"), echo * 0.65), 1.0, true)


func draw_anemones(ledge: Vector2) -> void:
	var light: float = dive.reveal_level(ledge)
	var tips := Color("#37626d").lerp(Color("#76dbbd"), light)
	for i in range(5):
		var base := ledge + Vector2(i * 4 - 9, 2.0 - sin(i * 1.6) * 2)
		var bulb := base + Vector2(sin(i * 1.7 + dive.elapsed * 0.50) * 3.0, -8.0 - fmod(i * 6.4, 17.0))
		draw_line(base, bulb, Color("#31565c").lerp(tips, light * 0.28), 2.0, true)
		draw_circle(bulb, 1.7, tips)
		draw_glow(bulb, Vector2(14, 14), Color(tips, 0.19 + 0.15 * light))


func kelp(base: Vector2, height: float, index: int) -> void:
	var strength = dive.reveal_level(base)
	var shade = Color("#25434b").lerp(Color("#4b9686"), strength * 0.7)
	var tilt = sin(index * 2.1 + dive.elapsed * 0.4) * 3
	var joint = base + Vector2(tilt, -height * 0.53)
	draw_line(base, joint, shade, 2.0, true)
	draw_line(joint, base + Vector2(tilt + 4, -height), shade, 1.5, true)
	draw_line(joint, joint + Vector2(-7, -5), shade, 1.5, true)
	draw_line(joint, joint + Vector2(7, -3), shade, 1.5, true)


func draw_echo() -> void:
	if dive.sonar_left <= 0.0:
		return
	var radius: float = dive.sonar_radius()
	var energy = minf(1.0, dive.sonar_left * 2.0)
	if radius > 1:
		draw_circle(dive.ping_origin, radius, Color(0.12, 0.82, 0.72, 0.055 * energy))
		draw_arc(dive.ping_origin, radius, 0, TAU, 160, Color(0.20, 0.90, 0.79, 0.10 * energy), 7.0, true)
		draw_arc(dive.ping_origin, radius, 0, TAU, 160, Color(0.42, 0.97, 0.83, 0.75 * energy), 2.0, true)
	if radius > 13:
		draw_arc(dive.ping_origin, radius - 11, 0, TAU, 160, Color(0.32, 0.84, 0.75, 0.22 * energy), 1.0, true)


func draw_wreck() -> void:
	var p: Vector2 = dive.WRECK
	var level: float = dive.reveal_level(p)
	var frame := Color("#283c46").lerp(Color("#92afad"), level)
	# Bent survey sled, torn mast, and a detachable amber recorder.
	var foot := Vector2(p.x - 19, dive.wall_height(dive.FLOOR, p.x - 19) + 1)
	draw_polyline(PackedVector2Array([p + Vector2(-16, 12), p + Vector2(-7, 27), foot]), Color("#36505a"), 1.2, true)
	draw_set_transform(p, -0.16)
	var hull := PackedVector2Array([Vector2(-26, -4), Vector2(-18, -9), Vector2(8, -9),
		Vector2(22, 2), Vector2(17, 10), Vector2(-19, 10)])
	draw_colored_polygon(hull, Color("#1a303a").lerp(Color("#365357"), level))
	draw_polyline(hull, frame, 1.7, true)
	draw_line(hull[-1], hull[0], frame, 1.7, true)
	for x in [-12.0, -5.0, 2.0]:
		draw_line(Vector2(x, -5), Vector2(x + 3, 6), frame.darkened(0.3), 1.5)
	draw_line(Vector2(-18, -7), Vector2(-25, -22), frame, 1.9, true)
	draw_line(Vector2(-25, -22), Vector2(-31, -24), frame, 1.4, true)
	if not dive.log_recovered:
		var amber := Color("#4c4b43").lerp(Color("#f5c681"), level)
		draw_rect(Rect2(8, -15, 9, 13), Color("#453e36"))
		draw_rect(Rect2(8, -15, 9, 13), amber, false, 1.4)
		draw_line(Vector2(10, -11), Vector2(15, -11), amber, 1.0)
		draw_glow(Vector2(13, -12), Vector2(23, 23), Color(amber, 0.13 + level * 0.17))
	draw_set_transform(Vector2.ZERO)
	if level > 0.45 and not dive.log_recovered:
		caption(p + Vector2(-81, -22), "WRECK LOG", Color("#f1c98c"))


func draw_beacon() -> void:
	var p: Vector2 = dive.BEACON
	var level: float = dive.reveal_level(p)
	var clear_for_return: bool = dive.samples.is_empty()
	var base_light := Color("#60bdbd") if clear_for_return else Color("#254352")
	var light = base_light.lerp(Color("#9ceee0"), level)
	draw_line(p + Vector2(0, 14), Vector2(p.x, dive.wall_height(dive.FLOOR, p.x)), Color("#29404b"), 1.5)
	draw_circle(p, 18, Color(light, 0.06 + level * 0.10))
	draw_rect(Rect2(p - Vector2(6, 12), Vector2(12, 24)), Color("#253842"))
	draw_rect(Rect2(p - Vector2(6, 12), Vector2(12, 24)), light, false, 1.5)
	draw_line(p + Vector2(-9, 9), p + Vector2(9, 9), light, 2.0)
	draw_circle(p - Vector2(0, 5), 3.0, light)
	if clear_for_return:
		var phase: float = fposmod(dive.elapsed, 1.5) / 1.5
		draw_glow(p, Vector2(88, 80), Color(light, 0.17))
		draw_arc(p, 12 + 16 * phase, 0, TAU, 36, Color(light, 0.6 * (1.0 - phase)), 1.3, true)
	for r in [10.0, 15.0]:
		draw_arc(p - Vector2(0, 5), r, -PI * 0.8, -PI * 0.2, 14, light, 1.2, true)
	if level > 0.25 or clear_for_return:
		caption(p + Vector2(-35, -29), "EXIT BEACON", light)


func draw_tank() -> void:
	var p: Vector2 = dive.TANK
	var level: float = dive.reveal_level(p)
	if level <= 0.02:
		return
	var green = Color("#244044").lerp(Color("#99e9ae"), level)
	draw_circle(p, 18, Color(green, 0.14))
	draw_rect(Rect2(p - Vector2(7, 11), Vector2(14, 22)), Color("#1b3d40"))
	draw_rect(Rect2(p - Vector2(7, 11), Vector2(14, 22)), green, false, 2)
	draw_rect(Rect2(p - Vector2(4, 15), Vector2(8, 4)), green)
	draw_line(p - Vector2(4, 0), p + Vector2(4, 0), green, 2)
	draw_line(p - Vector2(0, 4), p + Vector2(0, 4), green, 2)
	if level > 0.4:
		caption(p + Vector2(14, 6), "OXYGEN", green)


func draw_sample(site: Vector2) -> void:
	var level: float = dive.reveal_level(site)
	if level < 0.02:
		return
	var p = site + Vector2(0, 2 * sin(dive.elapsed * 1.8 + site.x))
	var tint = Color("#25404b").lerp(Color("#77f3cf"), level)
	draw_circle(p, 21, Color(tint, 0.08 * level))
	draw_circle(p, 14, Color(tint, 0.13 * level))
	var crystal = PackedVector2Array([p + Vector2(0, -12), p + Vector2(8, -3),
		p + Vector2(6, 6), p + Vector2(0, 12), p + Vector2(-7, 4), p + Vector2(-6, -4)])
	draw_colored_polygon(crystal, Color("#2b5863").lerp(tint, level * 0.57))
	draw_line(crystal[0], crystal[3], tint, 1.7, true)
	draw_line(crystal[5], crystal[0], tint, 1.8, true)
	if level > 0.40:
		caption(p + Vector2(15, 5), "SAMPLE", tint)


func draw_sharp_rock() -> void:
	var outline: PackedVector2Array = dive.rock_outline()
	var tip = outline[3]
	var level: float = maxf(dive.reveal_level(tip), dive.reveal_level(outline[2]))
	var edge = Color("#253b44").lerp(Color("#f29b7f"), level)
	draw_colored_polygon(outline, Color("#14252f").lerp(Color("#574042"), level * 0.80))
	var seam = tip + Vector2(-4, 95)
	draw_colored_polygon(PackedVector2Array([tip, seam, outline[2]]), Color("#21333b").lerp(Color("#945c50"), level * 0.68))
	for i in range(1, outline.size()):
		draw_line(outline[i - 1], outline[i], edge, 1.8, true)
	draw_line(tip, seam, edge, 1.0, true)
	if level > 0.4:
		caption(tip + Vector2(13, 1), "SHARP ROCK", edge)


func draw_submarine() -> void:
	draw_set_transform(dive.sub_pos, 0.0, Vector2(dive.facing, 1))
	var beam = [Vector2(23, -1), Vector2(114, -26), Vector2(138, 4), Vector2(110, 29), Vector2(23, 5)]
	draw_colored_polygon(PackedVector2Array(beam), Color(0.95, 0.87, 0.49, 0.085))
	draw_glow(Vector2(72, 0), Vector2(108, 37), Color(0.88, 0.88, 0.55, 0.10))
	for i in range(5):
		var phase := fposmod(dive.elapsed * 0.41 + 0.21 * i, 1.0)
		var bubble := Vector2(-29.0 - phase * (20 + i * 3), -2 - phase * (15 + i * 2))
		draw_arc(bubble, 0.7 + phase * 1.9, 0.2, TAU - 0.7, 10, Color(0.57, 0.85, 0.84, 0.47 * (1.0 - phase)), 0.8, true)
	var brass = Color("#edb34e")
	if dive.hit_grace > 0.0 and int(dive.hit_grace * 8) % 2 == 1:
		brass = Color("#ff8c77")
	var hull_points = [Vector2(-24, -5), Vector2(-16, -11), Vector2(11, -11),
		Vector2(21, -7), Vector2(26, 1), Vector2(23, 8), Vector2(14, 12),
		Vector2(-15, 12), Vector2(-23, 6)]
	draw_colored_polygon(PackedVector2Array(hull_points), brass)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, 7), Vector2(23, 6),
		Vector2(14, 12), Vector2(-15, 12)]), Color("#ae703c"))
	draw_rect(Rect2(-11, -15, 16, 5), Color("#db9641"))
	draw_line(Vector2(-17, 5), Vector2(17, 5), Color("#f4cc7a"), 1.0)
	for x in [-19.0, -5.0, 8.0, 20.0]:
		draw_circle(Vector2(x, 8), 0.8, Color("#805b3e"))
	draw_line(Vector2(-4, -15), Vector2(-4, -20), brass, 3.0)
	draw_line(Vector2(-5, -20), Vector2(2, -20), brass, 2.5)
	draw_line(Vector2(-23, 1), Vector2(-31, 1), Color("#ce9564"), 3.0)
	var blade = 6.0 + sin(dive.elapsed * 13.0) * 2.0
	draw_line(Vector2(-31, -blade), Vector2(-31, blade), Color("#deb076"), 3.0)
	for x in [-12, 0, 12]:
		draw_circle(Vector2(x, 0), 4.7, Color("#29404a"))
		draw_circle(Vector2(x + 0.5, -0.4), 2.65, Color("#9cdccc"))
	draw_circle(Vector2(24, 1), 2.5, Color("#fff3ae"))
	draw_set_transform(Vector2.ZERO)


func caption(pos: Vector2, label: String, shade: Color) -> void:
	var font := ThemeDB.fallback_font
	var size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	pos.x = clampf(pos.x, 8.0, 952.0 - size.x)
	var caption_bounds := Rect2(pos - Vector2(0, size.y), size)
	var vessel_bounds := Rect2(dive.sub_pos - Vector2(34, 22), Vector2(68, 42))
	if vessel_bounds.intersects(caption_bounds):
		pos.y = dive.sub_pos.y - 28
	draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, shade)
