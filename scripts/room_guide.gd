@tool
extends Node2D

@export var room_name := "ROOM"
@export var room_size := Vector2(128.0, 128.0):
	set(value):
		room_size = value
		queue_redraw()

func _draw() -> void:
	if not Engine.is_editor_hint():
		return

	var rect := Rect2(Vector2.ZERO, room_size)
	draw_rect(rect, Color(0.35, 0.78, 0.72, 0.08), true)
	draw_rect(rect, Color(0.35, 0.78, 0.72, 0.8), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(8.0, 18.0), room_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(0.8, 0.95, 0.9))
