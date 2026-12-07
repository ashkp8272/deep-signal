extends Control

const INK = Color("#0b1c25")
const PANEL = Color("#102731")
const WHITE = Color("#edf4e9")
const MUTED = Color("#b2c7c7")
const AQUA = Color("#8ae8d3")
const GOLD = Color("#f0be6c")
@onready var dive = get_parent()
var card: Panel
var section: Label
var title: Label
var summary: Label
var notes: Label
var primary: Button
var restart: Button
var sound: Button
var quit_button: Button
var pause_button: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	card = Panel.new()
	card.name = "Card"
	add_child(card)
	card.position = Vector2(38, 94)
	card.size = Vector2(494, 364)
	var surface = box(PANEL, Color("#507376"), 1, 10)
	surface.shadow_color = Color(0.01, 0.05, 0.07, 0.48)
	surface.shadow_size = 10
	surface.shadow_offset = Vector2(0, 4)
	card.add_theme_stylebox_override("panel", surface)

	section = add_label("Section", Rect2(27, 23, 442, 21), 13, AQUA)
	title = add_label("Title", Rect2(24, 45, 445, 65), 46, WHITE)
	summary = add_label("Summary", Rect2(27, 120, 439, 68), 17, WHITE)
	notes = add_label("Notes", Rect2(27, 189, 438, 55), 15, MUTED)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var actions = Control.new()
	actions.name = "Actions"
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(actions)
	actions.position = Vector2(27, 253)
	actions.size = Vector2(440, 90)
	primary = add_button(actions, "Primary", Rect2(0, 0, 440, 42), true)
	restart = add_button(actions, "Restart", Rect2(229, 0, 211, 42))
	sound = add_button(actions, "Sound", Rect2(0, 52, 217, 37))
	quit_button = add_button(actions, "Quit", Rect2(229, 52, 211, 37))
	restart.text = "Restart dive"
	quit_button.text = "Quit game"
	primary.pressed.connect(activate_primary)
	restart.pressed.connect(dive.reset_dive)
	sound.pressed.connect(dive.toggle_sound)
	quit_button.pressed.connect(quit_game)

	pause_button = add_button(self, "Pause", Rect2(873, 19, 65, 38))
	pause_button.text = "Pause"
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.pressed.connect(dive.pause_dive)
	pause_button.tooltip_text = "Pause the dive (Esc)"


func show_state() -> void:
	var mode: String = dive.state
	card.visible = mode != "diving"
	pause_button.visible = mode == "diving"
	queue_redraw()
	if mode == "diving":
		return
	restart.visible = mode == "paused"
	primary.size.x = 217 if restart.visible else 440
	refresh_sound()
	match mode:
		"menu":
			section.text = "MISSION BRIEF"
			title.text = "Deep Signal"
			summary.text = "Collect three samples and reach the exit beacon. Use sonar to spot samples and sharp rocks."
			notes.text = "WASD  Steer     Space  Sonar     Esc  Pause\nA green oxygen tank can refill your supply once."
			primary.text = "Start dive"
		"paused":
			section.text = "INSTRUMENTS ON HOLD"
			title.text = "Dive paused"
			summary.text = "The dive clock and oxygen supply are on hold. Resume when you’re ready."
			notes.text = dive_stats()
			primary.text = "Resume dive"
		"won":
			section.text = "DIVE DEBRIEF"
			title.text = "Samples delivered"
			summary.text = "All three research samples made it back to the exit beacon."
			notes.text = dive_stats()
			primary.text = "Dive again"
		"lost":
			section.text = "DIVE DEBRIEF"
			title.text = "Dive lost"
			summary.text = dive.loss_reason
			notes.text = dive_stats()
			primary.text = "Restart dive"
	primary.grab_focus()


func dive_stats() -> String:
	var stats = "%d s   •   %d%% oxygen   •   Hull %d/3   •   Samples %d/3" % [
		roundi(dive.elapsed), ceili(dive.oxygen), dive.hull, 3 - dive.samples.size()]
	if dive.log_recovered:
		stats += "\nCrew log: " + dive.CREW_MESSAGE
	return stats


func refresh_sound() -> void:
	sound.text = "Sound on" if dive.sound_enabled else "Sound off"
	sound.tooltip_text = "Mute audio" if dive.sound_enabled else "Enable audio"


func activate_primary() -> void:
	if dive.state == "paused":
		dive.resume_dive()
	else:
		dive.reset_dive()


func quit_game() -> void:
	get_tree().quit()


func _draw() -> void:
	if dive.state == "menu":
		draw_rect(Rect2(0, 0, 960, 540), Color(0.01, 0.05, 0.07, 0.09))
	elif dive.state != "diving":
		draw_rect(Rect2(0, 0, 960, 540), Color(0.01, 0.05, 0.07, 0.52))


func add_label(label_name: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.name = label_name
	card.add_child(label)
	label.position = rect.position
	label.size = rect.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func add_button(parent: Node, button_name: String, rect: Rect2, prominent := false) -> Button:
	var button = Button.new()
	button.name = button_name
	parent.add_child(button)
	button.position = rect.position
	button.size = rect.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 17 if prominent else 15)
	var normal = GOLD if prominent else Color("#213d46")
	button.add_theme_stylebox_override("normal", box(normal, normal if prominent else Color("#4c686e"), 1))
	button.add_theme_stylebox_override("hover", box(normal.lightened(0.13), AQUA, 1))
	button.add_theme_stylebox_override("pressed", box(normal.darkened(0.07), AQUA, 2))
	var ring = box(Color.TRANSPARENT, WHITE, 2)
	ring.draw_center = false
	ring.set_expand_margin_all(3)
	button.add_theme_stylebox_override("focus", ring)
	var lettering = INK if prominent else WHITE
	for property in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(property, lettering)
	return button


func box(fill: Color, border: Color, width: int, radius := 6) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	return style
