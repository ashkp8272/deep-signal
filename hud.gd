extends Node2D

const WHITE = Color("#e9efdf")
const MUTED = Color("#93aeb4")
const AQUA = Color("#79e2cc")
const GOLD = Color("#f0bb60")
@onready var dive = get_parent()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 83), Color("#0c1b26"))
	draw_line(Vector2(0, 82), Vector2(960, 82), Color("#37535b"), 1.0)
	draw_rect(Rect2(0, 497, 960, 43), Color("#0c1b26"))
	draw_line(Vector2(0, 497), Vector2(960, 497), Color("#37535b"), 1.0)
	draw_sub_mark(Vector2(31, 29))
	if dive.state == "menu":
		text("Research dive", 78, 49, 25, WHITE)
		text("Cave cross section", 787, 48, 16, MUTED)
		draw_legend()
		return
	text("DEEP SIGNAL", 77, 45, 28, WHITE)
	text("Shipwreck log aboard" if dive.log_recovered else "Research dive", 79, 65, 14, MUTED)

	text("OXYGEN", 278, 28, 13, MUTED)
	var o2 = ceili(dive.oxygen)
	text(str(o2) + "%", 277, 56, 23, WHITE if o2 > 20 else GOLD)
	draw_rect(Rect2(345, 44, 66, 7), Color("#2a4248"))
	draw_rect(Rect2(345, 44, 66 * dive.oxygen / 100.0, 7), AQUA if o2 > 20 else GOLD)

	text("HULL", 454, 28, 13, MUTED)
	for i in range(3):
		draw_rect(Rect2(454 + i * 16, 42, 12, 10), GOLD if i < dive.hull else Color("#344249"))
	text("SAMPLES", 557, 28, 13, MUTED)
	text("%d / 3" % (3 - dive.samples.size()), 556, 56, 23, WHITE)
	text("SONAR", 680, 28, 13, MUTED)
	var status = "Ready"
	if dive.sonar_left > 0.0:
		status = "Pulse active"
	elif dive.cooldown_left > 0.0:
		status = "Charging %ds" % ceili(dive.cooldown_left)
	text(status, 679, 55, 21, AQUA)

	var objective = "Gather three samples and reach the exit beacon."
	if dive.samples.is_empty():
		objective = "All samples aboard. Reach the exit beacon."
	if dive.notice_left > 0.0:
		objective = dive.notice
	text(objective, 24, 524, 16, GOLD if dive.notice_left > 0.0 else WHITE)
	text("WASD  Steer       SPACE  Sonar       ESC  Pause", 610, 524, 15, MUTED)


func draw_sub_mark(p: Vector2) -> void:
	for i in range(3):
		draw_arc(p + Vector2(10, 13), 5 + i * 6, -PI * 0.62, PI * 0.58, 20, AQUA, 2.0, true)
	draw_circle(p + Vector2(7, 13), 2.7, GOLD)


func draw_legend() -> void:
	text("Sonar guide", 30, 524, 16, WHITE)
	var p = Vector2(230, 519)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -8), p + Vector2(5, 0), p + Vector2(0, 8), p + Vector2(-5, 0)]), AQUA)
	text("Research sample", 245, 524, 15, MUTED)
	draw_rect(Rect2(460, 512, 10, 14), Color("#99e9ae"), false, 2)
	text("Oxygen tank", 483, 524, 15, MUTED)
	draw_colored_polygon(PackedVector2Array([Vector2(676, 526), Vector2(685, 510), Vector2(689, 526)]), Color("#f29b7f"))
	text("Sharp rock", 703, 524, 15, MUTED)


func text(value: String, x: float, y: float, size: int, shade: Color) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, shade)
