extends Control

const VIEW_WIDTH := 864
const C_TEXT := Color("edf5f8")
const C_MUTED := Color("adc0cd")
const C_TEAL := Color("7fe2d1")
const C_PANEL := Color("0b1118")

var level: Node
var font: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	if level == null:
		return
	if font == null:
		font = ThemeDB.fallback_font
	draw_rect(Rect2(0, 552, VIEW_WIDTH, 88), C_PANEL)
	draw_line(Vector2(0, 552), Vector2(VIEW_WIDTH, 552), Color("8196a1"), 2.0)
	draw_string(font, Vector2(18, 576), "OBIETTIVO  " + str(level.call("_objective_text")), HORIZONTAL_ALIGNMENT_LEFT, 828, 13, C_TEXT)
	var inventory := "KEYCARD L1: %s     CACCIAVITE: %s     KEYCARD L2: %s" % [
		"SI" if level.get("has_level_1") else "NO",
		"SI" if level.get("has_screwdriver") else "NO",
		"SI" if level.get("has_level_2") else "NO",
	]
	draw_string(font, Vector2(18, 599), inventory, HORIZONTAL_ALIGNMENT_LEFT, 828, 11, C_TEAL)
	var nearest_target: Dictionary = level.get("nearest_target")
	var keypad_active := bool(level.get("keypad_active"))
	var inventory_open := bool(level.get("inventory_open"))
	if not nearest_target.is_empty() and not keypad_active and not inventory_open:
		draw_rect(Rect2(18, 506, 828, 36), Color("13232d"))
		draw_rect(Rect2(18, 506, 828, 36), Color("6f999f"), false, 1.0)
		draw_string(font, Vector2(32, 530), "E  ·  " + str(level.call("_interaction_prompt", str(nearest_target["id"]))), HORIZONTAL_ALIGNMENT_LEFT, 800, 13, C_TEXT)
	draw_string(font, Vector2(18, 624), "MOVIMENTO  WASD / FRECCE     INTERAZIONE  E     INVENTARIO  I / TAB", HORIZONTAL_ALIGNMENT_LEFT, 828, 10, C_MUTED)
	var message_body := str(level.get("message_body"))
	if not message_body.is_empty():
		_draw_message_box(message_body)

func _draw_message_box(message_body: String) -> void:
	draw_rect(Rect2(18, 448, 828, 94), Color("101a22"))
	draw_rect(Rect2(18, 448, 828, 94), Color("8299a5"), false, 1.0)
	draw_string(font, Vector2(32, 470), str(level.get("message_title")), HORIZONTAL_ALIGNMENT_LEFT, 800, 13, C_TEAL)
	var lines := _wrap_text(message_body, 120)
	for i in range(min(lines.size(), 4)):
		draw_string(font, Vector2(32, 490 + i * 13), lines[i], HORIZONTAL_ALIGNMENT_LEFT, 800, 10, C_TEXT)
	draw_string(font, Vector2(760, 532), "E: CHIUDI", HORIZONTAL_ALIGNMENT_LEFT, 70, 9, C_MUTED)

func _wrap_text(text: String, max_chars: int) -> PackedStringArray:
	var output := PackedStringArray()
	for paragraph in text.split("\n"):
		var words := paragraph.split(" ")
		var line := ""
		for word in words:
			if line.is_empty():
				line = word
			elif line.length() + word.length() + 1 <= max_chars:
				line += " " + word
			else:
				output.append(line)
				line = word
		if not line.is_empty():
			output.append(line)
	return output
