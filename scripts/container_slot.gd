extends PanelContainer

signal item_selected(item_id: String, container_id: String)
signal item_drop_requested(item_id: String, source_id: String, target_id: String)

var transfer_check: Callable
var target_container_id := "player"
var item_id := ""
var item_name := ""
var item_icon: Texture2D
var is_empty_drop_zone := false
var slot_number := 0
var selected := false

func _ready() -> void:
	custom_minimum_size = Vector2(44, 52)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Slot vuoto · trascina qui un oggetto" if is_empty_drop_zone else item_name
	_refresh_style()
	if is_empty_drop_zone:
		var number := Label.new()
		number.text = "%02d" % slot_number
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.add_theme_font_size_override("font_size", 11)
		number.add_theme_color_override("font_color", Color("647b86"))
		number.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(number)
		return
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 1)
	stack.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(stack)
	if item_icon != null:
		var icon := TextureRect.new()
		icon.texture = item_icon
		icon.custom_minimum_size = Vector2(30, 30)
		icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_PASS
		stack.add_child(icon)
	var label := Label.new()
	label.text = _short_name()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color("edf5f8"))
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	stack.add_child(label)

func _short_name() -> String:
	match item_id:
		"keycard_1": return "CARD 1"
		"keycard_2": return "CARD 2"
		"screwdriver": return "CACCIAV."
		"note": return "BIGLIETTO"
	return item_name.left(8)

func set_selected_state(value: bool) -> void:
	selected = value
	_refresh_style()

func _refresh_style() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1b2c37") if not is_empty_drop_zone else Color("12212a")
	style.border_color = Color("7fe2d1") if selected else Color("506674")
	style.set_border_width_all(2 if selected else 1)
	style.set_corner_radius_all(2)
	add_theme_stylebox_override("panel", style)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not is_empty_drop_zone:
			item_selected.emit(item_id, target_container_id)

func _get_drag_data(_at_position: Vector2) -> Variant:
	if is_empty_drop_zone or item_id.is_empty():
		return null
	var preview := Label.new()
	preview.text = item_name
	preview.add_theme_color_override("font_color", Color("edf5f8"))
	preview.add_theme_font_size_override("font_size", 13)
	set_drag_preview(preview)
	return {"item_id":item_id, "source_container_id":target_container_id}

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	if not data.has("item_id") or not data.has("source_container_id"):
		return false
	if not transfer_check.is_valid():
		return false
	return transfer_check.call(str(data["item_id"]), str(data["source_container_id"]), target_container_id)

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	item_drop_requested.emit(str(data["item_id"]), str(data["source_container_id"]), target_container_id)
