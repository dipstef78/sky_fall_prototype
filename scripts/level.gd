extends Node2D

const TILE_SIZE := 16
const TILESET_SOURCE_ID := 2
const FLOOR_TILE := Vector2i(2, 2)
const WALL_HORIZONTAL := Vector2i(3, 0)
const WALL_VERTICAL := Vector2i(2, 0)
const WALL_TOP_CORNER := Vector2i(0, 3)
const WALL_BOTTOM_CORNER := Vector2i(3, 3)
const TILE_FLIP_H := 4096
const CODE_LOCKER_4 := "25012078"
const CONTAINER_SLOT_SCENE = preload("res://ui/container_slot.tscn")
const HUD_SCENE = preload("res://ui/hud.tscn")
const INVENTORY_MODEL_SCRIPT = preload("res://scripts/inventory_model.gd")
const COMPUTER_TEXTURE = preload("res://assets/props/computer_spritesheet.png")
const ROOM_TILE_TEXTURE = preload("res://assets/tilesets/skyfall_tileset.png")
const ITEM_DATA := {
	"keycard_1": preload("res://items/keycard_1.tres"),
	"screwdriver": preload("res://items/screwdriver.tres"),
	"keycard_2": preload("res://items/keycard_2.tres"),
	"note": preload("res://items/note.tres"),
}

const C_TEXT := Color("edf5f8")
const C_MUTED := Color("adc0cd")
const C_TEAL := Color("7fe2d1")

@onready var player: CharacterBody2D = $Player
@onready var world_root: Node2D = $World

var font: Font
var atlas_texture: Texture2D
var inventory_model = INVENTORY_MODEL_SCRIPT.new()
var hud: Control
var inventory_root: Control
var inventory_title: Label
var player_items_column: GridContainer
var container_items_column: GridContainer
var player_items_scroll: ScrollContainer
var container_items_scroll: ScrollContainer
var player_items_heading: Label
var container_heading: Label
var inventory_description: Label
var inventory_use_button: Button
var inventory_open := false
var open_container_id := ""
var container_contents: Dictionary = {}
var selected_item_id := ""
var selected_item_source_id := ""
var keypad_overlay: Control
var keypad_code_label: Label
@onready var floor_layer: TileMapLayer = $World/FloorTiles
@onready var wall_layer: TileMapLayer = $World/WallTiles
var wall_collision: StaticBody2D
var nearest_target: Dictionary = {}
var interactables: Array[Dictionary] = []
var interaction_sensors: Dictionary = {}
var pod_records: Array[Dictionary] = []
var door_shapes: Dictionary = {}
var door_sprites: Dictionary = {}
var lockers: Array[Sprite2D] = []
var grate_sprite: Sprite2D
var keycard_1_sprite: Sprite2D
var keycard_2_sprite: Sprite2D
var locker_4_open := false
var has_level_1 := false
var has_level_2 := false
var has_screwdriver := false
var cryo_door_open := false
var maintenance_door_open := false
var ai_door_open := false
var grate_open := false
var grate_opening := false
var ai_active := false
var keypad_active := false
var keypad_buffer := ""
var message_title := ""
var message_body := ""
var message_timer: Timer
var message_target_id := ""
var message_allows_continue := false
var current_action_target_id := ""

func _ready() -> void:
	_configure_input_actions()
	font = ThemeDB.fallback_font
	_build_hud()
	atlas_texture = load("res://assets/tileset.svg")
	container_contents = {"drawer_left":[], "drawer_right":[], "locker_1":[], "locker_2":[], "locker_3":[], "locker_4":["screwdriver", "note"]}
	_build_inventory_ui()
	inventory_model.changed.connect(_refresh_inventory_ui)
	_build_keypad_ui()
	_build_pod_records()
	_build_tileset()
	_build_map()
	_build_props()
	_build_interactables()
	message_timer = Timer.new()
	message_timer.name = "MessageAutoClose"
	message_timer.one_shot = true
	message_timer.timeout.connect(_clear_message)
	add_child(message_timer)
	_show_message("RISVEGLIO", "Sistema criogenico: procedura di risveglio completata. Trova la keycard nella sala cryo.")

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "HUDCanvas"
	canvas.layer = 10
	add_child(canvas)
	hud = HUD_SCENE.instantiate()
	hud.set("level", self)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(hud)

func _configure_input_actions() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"interact": [KEY_E, KEY_SPACE],
		"inventory": [KEY_I, KEY_TAB],
	}
	for action_name in bindings:
		if InputMap.has_action(action_name):
			continue
		InputMap.add_action(action_name)
		for keycode in bindings[action_name]:
			var key_event := InputEventKey.new()
			key_event.physical_keycode = keycode
			InputMap.action_add_event(action_name, key_event)

func _build_pod_records() -> void:
	pod_records = [
		{"id":"214-01", "name":"Elena Varga", "gender":"Donna", "role":"Comandante", "dob":"14/03/2074"},
		{"id":"214-02", "name":"Samir Nasser", "gender":"Uomo", "role":"Pilota", "dob":"02/11/2081"},
		{"id":"214-03", "name":"Mei Tanaka", "gender":"Donna", "role":"Medico di bordo", "dob":"10/03/2085"},
		{"id":"214-04", "name":"Tomas Silva", "gender":"Uomo", "role":"Biologo", "dob":"19/06/2080"},
		{"id":"214-05", "name":"Leila Haddad", "gender":"Donna", "role":"Ingegnera dei sistemi", "dob":"08/12/2077"},
		{"id":"214-06", "name":"Elias Berg", "gender":"Uomo", "role":"Specialista comunicazioni", "dob":"30/09/2083"},
		{"id":"214-07", "name":"Sofia Conti", "gender":"Donna", "role":"Astrofisica", "dob":"12/02/2088"},
		{"id":"214-08", "name":"Noah Kim", "gender":"Uomo", "role":"Responsabile sicurezza", "dob":"21/07/2082"},
		{"id":"214-09", "name":"Amara Mensah", "gender":"Donna", "role":"Botanica", "dob":"05/05/2086"},
		{"id":"214-10", "name":"Luca Bianchi", "gender":"Uomo", "role":"Geologo", "dob":"14/10/2079"},
		{"id":"214-11", "name":"Ingrid Larsen", "gender":"Donna", "role":"Navigatrice", "dob":"26/08/2076"},
		{"id":"214-12", "name":"Patrick Norman", "gender":"Uomo", "role":"Ingegnere", "dob":"25/01/2078", "broken":true}
	]

func _build_tileset() -> void:
	var shared_tile_set := TileSet.new()
	shared_tile_set.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = ROOM_TILE_TEXTURE
	atlas.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	for y in range(5):
		for x in range(4):
			atlas.create_tile(Vector2i(x, y))
	shared_tile_set.add_source(atlas, TILESET_SOURCE_ID)
	floor_layer.tile_set = shared_tile_set
	wall_layer.tile_set = shared_tile_set

	wall_collision = StaticBody2D.new()
	wall_collision.name = "WallCollision"
	wall_collision.collision_layer = 1
	wall_collision.collision_mask = 0
	world_root.add_child(wall_collision)

func _build_map() -> void:
	# Compact cryo chamber, maintenance, corridor, AI Core and sealed elevator landing.
	_fill_floor(Rect2i(1, 1, 19, 21))
	_fill_floor(Rect2i(22, 1, 14, 12))
	_fill_floor(Rect2i(20, 14, 12, 8))
	_fill_floor(Rect2i(33, 14, 19, 17))
	_fill_floor(Rect2i(23, 23, 6, 5))
	# Thresholds are tiled as floor beneath the closed door sprites.
	_fill_floor(Rect2i(26, 13, 2, 1))
	_fill_floor(Rect2i(32, 16, 1, 3))
	_fill_floor(Rect2i(25, 22, 2, 1))

	# Cryo-214 perimeter; the east opening is the card door.
	_wall_h(0, 0, 20); _wall_h(22, 0, 20)
	_wall_v(0, 1, 21); _wall_v(20, 1, 13); _wall_v(20, 17, 21)
	# Maintenance room perimeter; opening at x=26..27.
	_wall_h(0, 21, 36); _wall_v(21, 1, 12); _wall_v(36, 1, 12)
	_wall_h(13, 21, 25); _wall_h(13, 28, 36)
	# Corridor bottom edge; the lift is a sealed continuation.
	_wall_h(22, 20, 24); _wall_h(22, 27, 31)
	# AI Core perimeter, with a west-side card door.
	_wall_h(13, 32, 52); _wall_v(52, 14, 30)
	_wall_h(31, 32, 52); _wall_v(32, 14, 15); _wall_v(32, 19, 30)
	# Elevator vestibule visible beyond the closed south door.
	_wall_v(22, 23, 27); _wall_v(29, 23, 27); _wall_h(28, 22, 29)

	# Directional corner tiles follow the same atlas layout as Sky Fall's room.
	_set_wall_corner(Vector2i(0, 0), WALL_TOP_CORNER, TILE_FLIP_H)
	_set_wall_corner(Vector2i(20, 0), WALL_TOP_CORNER)
	_set_wall_corner(Vector2i(0, 22), WALL_BOTTOM_CORNER, TILE_FLIP_H)
	_set_wall_corner(Vector2i(20, 22), WALL_BOTTOM_CORNER)
	_set_wall_corner(Vector2i(21, 0), WALL_TOP_CORNER, TILE_FLIP_H)
	_set_wall_corner(Vector2i(36, 0), WALL_TOP_CORNER)
	_set_wall_corner(Vector2i(21, 13), WALL_BOTTOM_CORNER, TILE_FLIP_H)
	_set_wall_corner(Vector2i(36, 13), WALL_BOTTOM_CORNER)
	_set_wall_corner(Vector2i(32, 13), WALL_TOP_CORNER, TILE_FLIP_H)
	_set_wall_corner(Vector2i(52, 13), WALL_TOP_CORNER)
	_set_wall_corner(Vector2i(32, 31), WALL_BOTTOM_CORNER, TILE_FLIP_H)
	_set_wall_corner(Vector2i(52, 31), WALL_BOTTOM_CORNER)
	_set_wall_corner(Vector2i(22, 28), WALL_BOTTOM_CORNER, TILE_FLIP_H)
	_set_wall_corner(Vector2i(29, 28), WALL_BOTTOM_CORNER)

	_add_door("cryo", Rect2(20 * TILE_SIZE, 14 * TILE_SIZE, TILE_SIZE, 48), Rect2(32, 112, 16, 48), true)
	_add_door("maintenance", Rect2(26 * TILE_SIZE, 13 * TILE_SIZE, 32, TILE_SIZE), Rect2(48, 112, 32, 16), false)
	_add_door("ai", Rect2(32 * TILE_SIZE, 16 * TILE_SIZE, TILE_SIZE, 48), Rect2(32, 112, 16, 48), true)
	_add_door("elevator", Rect2(25 * TILE_SIZE, 22 * TILE_SIZE, 32, TILE_SIZE), Rect2(48, 112, 32, 16), false, true)

func _fill_floor(area: Rect2i) -> void:
	for y in range(area.position.y, area.position.y + area.size.y):
		for x in range(area.position.x, area.position.x + area.size.x):
			floor_layer.set_cell(Vector2i(x, y), TILESET_SOURCE_ID, FLOOR_TILE)

func _wall_h(y: int, x_start: int, x_end: int) -> void:
	for x in range(x_start, x_end + 1):
		_paint_wall_cell(Vector2i(x, y), WALL_HORIZONTAL)

func _wall_v(x: int, y_start: int, y_end: int) -> void:
	for y in range(y_start, y_end + 1):
		_paint_wall_cell(Vector2i(x, y), WALL_VERTICAL)

func _set_wall_corner(cell: Vector2i, atlas_cell: Vector2i, alternative_tile := 0) -> void:
	wall_layer.set_cell(cell, TILESET_SOURCE_ID, atlas_cell, alternative_tile)

func _paint_wall_cell(cell: Vector2i, atlas_cell: Vector2i) -> void:
	wall_layer.set_cell(cell, TILESET_SOURCE_ID, atlas_cell)
	var shape_node := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(TILE_SIZE, TILE_SIZE)
	shape_node.shape = box
	shape_node.position = Vector2(cell.x * TILE_SIZE + TILE_SIZE / 2.0, cell.y * TILE_SIZE + TILE_SIZE / 2.0)
	wall_collision.add_child(shape_node)

func _add_door(door_id: String, rect: Rect2, texture_region: Rect2, vertical: bool, is_elevator := false) -> void:
	var body := StaticBody2D.new()
	body.name = "DoorCollision_" + door_id
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.position + rect.size / 2.0
	var shape_node := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape_node.shape = box
	body.add_child(shape_node)
	world_root.add_child(body)
	door_shapes[door_id] = shape_node
	var sprite := _make_atlas_sprite(texture_region, rect.position, false)
	sprite.name = "DoorSprite_" + door_id
	sprite.z_index = floori(rect.end.y)
	if is_elevator:
		sprite.modulate = Color("c4cbd0")
	else:
		sprite.modulate = Color("ffaaaa")
	world_root.add_child(sprite)
	door_sprites[door_id] = sprite

func _build_props() -> void:
	# Cryo beds: two banks of six, with wide paths between and around them.
	for i in range(pod_records.size()):
		var col := i % 2
		var row := int(i / 2)
		var x := 3 if col == 0 else 13
		var y := 2.25 + row * 3.25
		var bed_rect := Rect2(x * TILE_SIZE, y * TILE_SIZE, 48, 32)
		var broken: bool = pod_records[i].has("broken")
		var bed_sprite := _make_atlas_sprite(Rect2(48, 64, 48, 32) if broken else Rect2(0, 64, 48, 32), bed_rect.position, false)
		bed_sprite.name = "CryoBed_" + str(pod_records[i]["id"])
		bed_sprite.z_index = floori(bed_rect.end.y)
		world_root.add_child(bed_sprite)
		_add_solid_rect(bed_rect, "Collision_" + str(pod_records[i]["id"]))
		var tab_position := bed_rect.position + Vector2(44, 16)
		_register_interactable({"id":"pod_%02d" % (i + 1), "position":tab_position, "sensor_position":tab_position, "sensor_size":Vector2(12, 28), "interaction_side":"right", "interaction_tolerance":Vector2(12, 14), "bed_right_edge":bed_rect.end.x, "label":"Tab cryo-bed %s" % pod_records[i]["id"], "record_index":i})
		if broken:
			_draw_name_tag(bed_rect.position + Vector2(3, 33), "P. NORMAN", Color("ffc0a7"))

	# Level-1 keycard on the deck beside the damaged pod.
	keycard_1_sprite = _make_atlas_sprite(Rect2(16, 112, 16, 16), Vector2(192, 320), false)
	keycard_1_sprite.z_index = 336
	world_root.add_child(keycard_1_sprite)

	# Maintenance desk, empty drawers and four separate closed lockers.
	var desk_pos := Vector2(33 * TILE_SIZE, 4 * TILE_SIZE)
	var desk_sprite := _make_atlas_sprite(Rect2(96, 64, 48, 32), desk_pos, false)
	desk_sprite.z_index = floori(desk_pos.y + 32.0)
	world_root.add_child(desk_sprite)
	_add_solid_rect(Rect2(desk_pos, Vector2(48, 32)), "Collision_Desk")
	_register_interactable({"id":"drawer_left", "position":desk_pos + Vector2(12, 38), "label":"Cassetto sinistro"})
	_register_interactable({"id":"drawer_right", "position":desk_pos + Vector2(36, 38), "label":"Cassetto destro"})
	var locker_xs := [22, 25, 28, 31]
	for i in range(locker_xs.size()):
		var locker_pos := Vector2(locker_xs[i] * TILE_SIZE, 9 * TILE_SIZE)
		var texture_rect := Rect2(144, 64, 32, 32)
		var locker_sprite := _make_atlas_sprite(texture_rect, locker_pos, false)
		locker_sprite.z_index = floori(locker_pos.y + 32.0)
		world_root.add_child(locker_sprite)
		lockers.append(locker_sprite)
		_add_solid_rect(Rect2(locker_pos, Vector2(32, 32)), "Collision_Locker_%d" % (i + 1))
		_register_interactable({"id":"locker_%d" % (i + 1), "position":locker_pos + Vector2(16, 16), "label":"Armadietto %02d" % (i + 1)})
		_draw_name_tag(locker_pos + Vector2(10, 34), "%02d" % (i + 1), C_TEXT)

	# Large spherical core and a reachable, powered terminal.
	var core_pos := Vector2(38 * TILE_SIZE, 19 * TILE_SIZE)
	var core_sprite := _make_atlas_sprite(Rect2(208, 64, 48, 48), core_pos, false)
	core_sprite.z_index = floori(core_pos.y + 48.0)
	world_root.add_child(core_sprite)
	_add_solid_rect(Rect2(core_pos + Vector2(4, 4), Vector2(40, 40)), "Collision_AICore")
	var terminal_pos := Vector2(46 * TILE_SIZE, 19 * TILE_SIZE)
	var computer_frame := AtlasTexture.new()
	computer_frame.atlas = COMPUTER_TEXTURE
	computer_frame.region = Rect2(0, 0, 16, 16)
	var terminal_sprite := Sprite2D.new()
	terminal_sprite.texture = computer_frame
	terminal_sprite.centered = false
	terminal_sprite.position = terminal_pos
	terminal_sprite.scale = Vector2(2.0, 2.0)
	terminal_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	terminal_sprite.z_index = floori(terminal_pos.y + 32.0)
	world_root.add_child(terminal_sprite)
	_add_solid_rect(Rect2(terminal_pos, Vector2(32, 32)), "Collision_Terminal")

	# Grille in the corridor wall to the left of the inactive elevator.
	grate_sprite = _make_atlas_sprite(Rect2(224, 112, 32, 16), Vector2(22 * TILE_SIZE, 22 * TILE_SIZE), false)
	grate_sprite.z_index = 368
	world_root.add_child(grate_sprite)
	keycard_2_sprite = _make_atlas_sprite(Rect2(16, 112, 16, 16), Vector2(22 * TILE_SIZE + 8, 22 * TILE_SIZE), false)
	keycard_2_sprite.z_index = 368
	keycard_2_sprite.visible = false
	world_root.add_child(keycard_2_sprite)

	# Six wall readers: one on each face of each room door.
	_add_card_reader(Vector2(19 * TILE_SIZE + 8, 15 * TILE_SIZE))
	_add_card_reader(Vector2(21 * TILE_SIZE, 15 * TILE_SIZE))
	_add_card_reader(Vector2(28 * TILE_SIZE, 12 * TILE_SIZE))
	_add_card_reader(Vector2(28 * TILE_SIZE, 14 * TILE_SIZE))
	_add_card_reader(Vector2(31 * TILE_SIZE, 17 * TILE_SIZE))
	_add_card_reader(Vector2(33 * TILE_SIZE, 17 * TILE_SIZE))

func _build_interactables() -> void:
	_register_interactable({"id":"keycard_1", "position":Vector2(200, 328), "interaction_mode":"proximity", "interaction_radius":28.0, "label":"Raccogli keycard livello 1"})
	_register_interactable({"id":"door_cryo", "position":Vector2(20 * TILE_SIZE + 8, 15 * TILE_SIZE), "sensor_size":Vector2(16, 48), "label":"Porta Sala Cryo-214"})
	_register_interactable({"id":"door_maintenance", "position":Vector2(27 * TILE_SIZE, 13 * TILE_SIZE + 8), "sensor_size":Vector2(32, 16), "label":"Porta Sala Manutenzione"})
	_register_interactable({"id":"door_ai", "position":Vector2(32 * TILE_SIZE + 8, 17 * TILE_SIZE), "sensor_size":Vector2(16, 48), "label":"Porta Sala AI Core"})
	_register_interactable({"id":"door_elevator", "position":Vector2(26 * TILE_SIZE, 22 * TILE_SIZE + 8), "sensor_size":Vector2(32, 16), "label":"Porta ascensore"})
	_register_interactable({"id":"grate", "position":Vector2(23 * TILE_SIZE, 22 * TILE_SIZE + 8), "sensor_position":Vector2(23 * TILE_SIZE, 23 * TILE_SIZE), "sensor_size":Vector2(32, 8), "label":"Grata di manutenzione"})
	_register_interactable({"id":"keycard_2", "position":Vector2(22 * TILE_SIZE + 16, 22 * TILE_SIZE + 8), "sensor_size":Vector2(16, 8), "interaction_mode":"proximity", "interaction_radius":28.0, "label":"Raccogli keycard livello 2"})
	_register_interactable({"id":"ai_terminal", "position":Vector2(46 * TILE_SIZE + 16, 19 * TILE_SIZE + 38), "sensor_position":Vector2(46 * TILE_SIZE + 16, 19 * TILE_SIZE + 28), "sensor_size":Vector2(32, 8), "label":"Terminale IA di bordo"})

func _register_interactable(target: Dictionary) -> void:
	interactables.append(target)
	var target_id := str(target["id"])
	var sensor := Area2D.new()
	sensor.name = "InteractionSensor_" + target_id
	sensor.position = target.get("sensor_position", target["position"])
	sensor.collision_layer = 4 if _target_is_available(target_id) else 0
	sensor.collision_mask = 0
	sensor.set_meta("interactable_id", target_id)
	var sensor_shape := CollisionShape2D.new()
	if target.has("sensor_size"):
		var rectangle := RectangleShape2D.new()
		rectangle.size = target["sensor_size"]
		sensor_shape.shape = rectangle
	else:
		var circle := CircleShape2D.new()
		circle.radius = 10.0
		sensor_shape.shape = circle
	sensor.add_child(sensor_shape)
	world_root.add_child(sensor)
	var target_sensors: Array = interaction_sensors.get(target_id, [])
	target_sensors.append(sensor)
	interaction_sensors[target_id] = target_sensors

func _refresh_interaction_sensors() -> void:
	for target_id in interaction_sensors:
		var layer := 4 if _target_is_available(str(target_id)) else 0
		for sensor in interaction_sensors[target_id]:
			if sensor.collision_layer != layer:
				sensor.collision_layer = layer

func _add_card_reader(position: Vector2) -> void:
	var reader := _make_atlas_sprite(Rect2(0, 112, 8, 16), position, false)
	reader.z_index = floori(position.y + 16.0)
	world_root.add_child(reader)

func _make_atlas_sprite(region: Rect2, position: Vector2, centered: bool) -> Sprite2D:
	var texture := AtlasTexture.new()
	texture.atlas = atlas_texture
	texture.region = region
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = centered
	sprite.position = position
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite

func _add_solid_rect(rect: Rect2, node_name: String) -> void:
	var body := StaticBody2D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	var shape_node := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape_node.shape = box
	shape_node.position = rect.position + rect.size / 2.0
	body.add_child(shape_node)
	world_root.add_child(body)

func _process(_delta: float) -> void:
	_refresh_interaction_sensors()
	var previous_target_id := str(nearest_target.get("id", ""))
	nearest_target = _find_nearest_target()
	var new_target_id := str(nearest_target.get("id", ""))
	if new_target_id != previous_target_id and not new_target_id.is_empty() and not message_body.is_empty() and message_target_id != new_target_id:
		_clear_message()
	queue_redraw()
	if hud != null:
		hud.queue_redraw()

func _build_inventory_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "InventoryCanvas"
	canvas.layer = 20
	add_child(canvas)
	inventory_root = Control.new()
	inventory_root.name = "InventoryOverlay"
	inventory_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inventory_root.mouse_filter = Control.MOUSE_FILTER_STOP
	inventory_root.visible = false
	canvas.add_child(inventory_root)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.06, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	inventory_root.add_child(shade)

	var panel := PanelContainer.new()
	panel.position = Vector2(142, 58)
	panel.size = Vector2(580, 524)
	panel.custom_minimum_size = Vector2(580, 524)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("15242e")
	panel_style.border_color = Color("86a5ad")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", panel_style)
	inventory_root.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)

	inventory_title = Label.new()
	inventory_title.text = "INVENTARIO"
	inventory_title.add_theme_font_size_override("font_size", 24)
	inventory_title.add_theme_color_override("font_color", C_TEXT)
	layout.add_child(inventory_title)
	var help := Label.new()
	help.text = "Clicca per selezionare. Trascina un oggetto da una colonna all'altra."
	help.add_theme_font_size_override("font_size", 11)
	help.add_theme_color_override("font_color", C_MUTED)
	layout.add_child(help)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(columns)
	var player_pane := VBoxContainer.new()
	player_pane.custom_minimum_size = Vector2(250, 0)
	player_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(player_pane)
	player_items_heading = Label.new()
	player_items_heading.text = "CON TE"
	player_items_heading.add_theme_font_size_override("font_size", 14)
	player_items_heading.add_theme_color_override("font_color", C_TEAL)
	player_pane.add_child(player_items_heading)
	player_items_scroll = ScrollContainer.new()
	player_items_scroll.custom_minimum_size = Vector2(250, 310)
	player_items_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	player_pane.add_child(player_items_scroll)
	player_items_column = GridContainer.new()
	player_items_column.columns = 5
	player_items_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_items_column.add_theme_constant_override("h_separation", 4)
	player_items_column.add_theme_constant_override("v_separation", 4)
	player_items_scroll.add_child(player_items_column)

	var container_pane := VBoxContainer.new()
	container_pane.custom_minimum_size = Vector2(250, 0)
	container_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(container_pane)
	container_heading = Label.new()
	container_heading.text = "DETTAGLI"
	container_heading.add_theme_font_size_override("font_size", 14)
	container_heading.add_theme_color_override("font_color", C_TEAL)
	container_pane.add_child(container_heading)
	container_items_scroll = ScrollContainer.new()
	container_items_scroll.custom_minimum_size = Vector2(250, 310)
	container_items_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container_pane.add_child(container_items_scroll)
	container_items_column = GridContainer.new()
	container_items_column.columns = 5
	container_items_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container_items_column.add_theme_constant_override("h_separation", 4)
	container_items_column.add_theme_constant_override("v_separation", 4)
	container_items_scroll.add_child(container_items_column)
	inventory_description = Label.new()
	inventory_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_description.custom_minimum_size = Vector2(510, 42)
	inventory_description.add_theme_font_size_override("font_size", 11)
	inventory_description.add_theme_color_override("font_color", C_TEXT)
	layout.add_child(inventory_description)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 10)
	layout.add_child(footer)
	inventory_use_button = Button.new()
	inventory_use_button.text = "Usa vicino"
	inventory_use_button.custom_minimum_size = Vector2(150, 38)
	inventory_use_button.pressed.connect(_use_selected_inventory_item)
	footer.add_child(inventory_use_button)
	var close_button := Button.new()
	close_button.text = "Chiudi  (I / Tab / Esc)"
	close_button.custom_minimum_size = Vector2(210, 38)
	close_button.pressed.connect(_close_inventory)
	footer.add_child(close_button)
	_refresh_inventory_ui()

func _item_data(item_id: String) -> Dictionary:
	var data: ItemData = ITEM_DATA.get(item_id)
	if data == null:
		return {"name":item_id, "description":"", "icon":Rect2(0, 0, 32, 32), "icon_atlas":null}
	return {
		"name": data.display_name,
		"description": data.description,
		"icon": data.icon_region,
		"icon_atlas": data.icon_atlas,
	}

func _container_label(container_id: String) -> String:
	match container_id:
		"drawer_left": return "Cassetto sinistro"
		"drawer_right": return "Cassetto destro"
		"locker_1": return "Armadietto 01"
		"locker_2": return "Armadietto 02"
		"locker_3": return "Armadietto 03"
		"locker_4": return "Armadietto 04"
	return "Contenitore"

func _items_in_container(container_id: String) -> Array:
	if container_id == "player":
		return inventory_model.get_item_ids()
	if container_contents.has(container_id):
		return container_contents[container_id]
	return []

func _clear_slot_column(column: GridContainer) -> void:
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()

func _add_container_slot(column: GridContainer, item_id: String, container_id: String, empty_zone := false, slot_number := 0) -> void:
	var data := _item_data(item_id) if not empty_zone else {}
	var slot = CONTAINER_SLOT_SCENE.instantiate()
	slot.transfer_check = Callable(self, "can_transfer_container_item")
	slot.item_selected.connect(select_container_item)
	slot.item_drop_requested.connect(transfer_container_item)
	slot.target_container_id = container_id
	slot.item_id = item_id
	slot.item_name = str(data.get("name", ""))
	slot.is_empty_drop_zone = empty_zone
	slot.slot_number = slot_number
	if not empty_zone:
		var icon := AtlasTexture.new()
		icon.atlas = data["icon_atlas"]
		icon.region = data["icon"]
		slot.item_icon = icon
	slot.selected = item_id == selected_item_id and container_id == selected_item_source_id
	column.add_child(slot)

func _refresh_inventory_ui() -> void:
	if player_items_column == null:
		return
	_clear_slot_column(player_items_column)
	_clear_slot_column(container_items_column)
	var player_items := inventory_model.get_item_ids()
	player_items_heading.text = "INVENTARIO · %d / %d" % [player_items.size(), inventory_model.capacity]
	for slot_index in range(inventory_model.capacity):
		if slot_index < player_items.size():
			_add_container_slot(player_items_column, player_items[slot_index], "player", false, slot_index + 1)
		else:
			_add_container_slot(player_items_column, "", "player", true, slot_index + 1)
	if not open_container_id.is_empty():
		var capacity := _container_capacity(open_container_id)
		var contents: Array = _items_in_container(open_container_id)
		inventory_title.text = "CONTENITORE · " + _container_label(open_container_id).to_upper()
		container_heading.text = "OGGETTI · %d / %d" % [contents.size(), capacity]
		container_items_scroll.visible = true
		inventory_use_button.visible = false
		for slot_index in range(capacity):
			if slot_index < contents.size():
				_add_container_slot(container_items_column, contents[slot_index], open_container_id, false, slot_index + 1)
			else:
				_add_container_slot(container_items_column, "", open_container_id, true, slot_index + 1)
		if selected_item_id.is_empty():
			inventory_description.text = "Clicca per esaminare. Trascina tra le griglie per spostare gli oggetti."
		else:
			inventory_description.text = str(_item_data(selected_item_id)["description"])
	else:
		inventory_title.text = "INVENTARIO"
		container_heading.text = "DETTAGLI"
		container_items_scroll.visible = false
		inventory_use_button.visible = true
		if selected_item_id.is_empty() or not inventory_model.has_item(selected_item_id):
			inventory_description.text = "Seleziona uno slot occupato per vedere i dettagli."
		else:
			inventory_description.text = str(_item_data(selected_item_id)["description"])
			selected_item_source_id = "player"
		inventory_use_button.disabled = selected_item_id.is_empty() or not inventory_model.has_item(selected_item_id)

func _container_capacity(container_id: String) -> int:
	if container_id.begins_with("locker_"):
		return 15
	return 5

func select_container_item(item_id: String, source_container_id: String) -> void:
	selected_item_id = item_id
	selected_item_source_id = source_container_id
	inventory_description.text = str(_item_data(item_id)["description"])
	for column in [player_items_column, container_items_column]:
		for slot in column.get_children():
			if slot.has_method("set_selected_state"):
				slot.set_selected_state(str(slot.get("item_id")) == item_id and str(slot.get("target_container_id")) == source_container_id)

func can_transfer_container_item(item_id: String, source_id: String, target_id: String) -> bool:
	if source_id == target_id or not _items_in_container(source_id).has(item_id):
		return false
	if target_id == "player":
		return inventory_model.can_accept_item(item_id)
	if not container_contents.has(target_id):
		return false
	return container_contents[target_id].size() < _container_capacity(target_id)

func transfer_container_item(item_id: String, source_id: String, target_id: String) -> void:
	if not can_transfer_container_item(item_id, source_id, target_id):
		return
	if source_id == "player":
		inventory_model.remove_item(item_id)
	else:
		var source_items: Array = container_contents[source_id]
		source_items.erase(item_id)
		container_contents[source_id] = source_items
	if target_id == "player":
		inventory_model.add_item(item_id)
	else:
		var target_items: Array = container_contents[target_id]
		if not target_items.has(item_id):
			target_items.append(item_id)
		container_contents[target_id] = target_items
	_sync_item_flags()
	selected_item_id = item_id
	selected_item_source_id = target_id
	_refresh_inventory_ui()

func _sync_item_flags() -> void:
	has_level_1 = inventory_model.has_item("keycard_1")
	has_screwdriver = inventory_model.has_item("screwdriver")
	has_level_2 = inventory_model.has_item("keycard_2")

func _open_container(container_id: String) -> void:
	current_action_target_id = ""
	open_container_id = container_id
	inventory_open = true
	inventory_root.visible = true
	player.set_physics_process(false)
	selected_item_id = ""
	selected_item_source_id = ""
	_refresh_inventory_ui()

func _toggle_inventory() -> void:
	if inventory_open:
		_close_inventory()
		return
	open_container_id = ""
	inventory_open = true
	inventory_root.visible = true
	player.set_physics_process(false)
	_refresh_inventory_ui()

func _close_inventory() -> void:
	inventory_open = false
	open_container_id = ""
	if inventory_root != null:
		inventory_root.visible = false
	if is_instance_valid(player):
		player.set_physics_process(true)
	queue_redraw()

func _use_selected_inventory_item() -> void:
	if selected_item_id.is_empty() or not open_container_id.is_empty():
		return
	if selected_item_id == "note":
		current_action_target_id = ""
		_close_inventory()
		_show_message("BIGLIETTO", str(_item_data("note")["description"]))
		return
	var nearby_id := ""
	if not nearest_target.is_empty():
		nearby_id = str(nearest_target["id"])
	var compatible := false
	match selected_item_id:
		"keycard_1": compatible = nearby_id == "door_cryo" or nearby_id == "door_maintenance"
		"screwdriver": compatible = nearby_id == "grate"
		"keycard_2": compatible = nearby_id == "door_ai"
	if not compatible:
		inventory_description.text = "Avvicinati alla porta o all'oggetto compatibile per usare questo oggetto."
		return
	_close_inventory()
	_interact_with_target(nearby_id)

func _build_keypad_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "KeypadCanvas"
	canvas.layer = 30
	add_child(canvas)
	keypad_overlay = Control.new()
	keypad_overlay.name = "KeypadOverlay"
	keypad_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	keypad_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	keypad_overlay.visible = false
	canvas.add_child(keypad_overlay)

	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.02, 0.03, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	keypad_overlay.add_child(shade)

	var panel := PanelContainer.new()
	panel.position = Vector2(240, 212)
	panel.size = Vector2(384, 180)
	panel.custom_minimum_size = Vector2(384, 180)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("15242e")
	panel_style.border_color = Color("9ab7bf")
	panel_style.set_border_width_all(3)
	panel.add_theme_stylebox_override("panel", panel_style)
	keypad_overlay.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	margin.add_child(layout)
	var title := Label.new()
	title.text = "ARMADIETTO 04 · INSERISCI CODICE"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", C_TEXT)
	layout.add_child(title)
	keypad_code_label = Label.new()
	keypad_code_label.text = "________"
	keypad_code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keypad_code_label.add_theme_font_size_override("font_size", 26)
	keypad_code_label.add_theme_color_override("font_color", C_TEAL)
	layout.add_child(keypad_code_label)
	var instructions := Label.new()
	instructions.text = "Digita il codice · Invio conferma · Esc annulla"
	instructions.add_theme_font_size_override("font_size", 11)
	instructions.add_theme_color_override("font_color", C_MUTED)
	layout.add_child(instructions)

func _open_keypad() -> void:
	keypad_active = true
	keypad_buffer = ""
	keypad_overlay.visible = true
	player.set_physics_process(false)
	_update_keypad_display()

func _close_keypad() -> void:
	keypad_active = false
	keypad_buffer = ""
	if keypad_overlay != null:
		keypad_overlay.visible = false
	if is_instance_valid(player):
		player.set_physics_process(true)

func _update_keypad_display() -> void:
	if keypad_code_label == null:
		return
	keypad_code_label.text = "•".repeat(keypad_buffer.length()) + "_".repeat(8 - keypad_buffer.length())

func _unhandled_input(event: InputEvent) -> void:
	if keypad_active:
		if event is InputEventKey and event.pressed and not event.echo:
			_handle_keypad_key(event)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("inventory"):
		_toggle_inventory()
		get_viewport().set_input_as_handled()
		return
	if inventory_open:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
			_close_inventory()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact"):
		if message_body != "":
			var previous_target := message_target_id
			var continue_to_next_action := message_allows_continue
			_clear_message()
			if continue_to_next_action and not nearest_target.is_empty() and str(nearest_target["id"]) != previous_target:
				_interact_with_nearest()
		else:
			_interact_with_nearest()
		get_viewport().set_input_as_handled()

func _handle_keypad_key(event: InputEventKey) -> void:
	if event.keycode == KEY_ESCAPE:
		_close_keypad()
		return
	if event.keycode == KEY_BACKSPACE:
		if keypad_buffer.length() > 0:
			keypad_buffer = keypad_buffer.substr(0, keypad_buffer.length() - 1)
			_update_keypad_display()
		return
	if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		if keypad_buffer == CODE_LOCKER_4:
			locker_4_open = true
			_close_keypad()
			var open_texture := AtlasTexture.new()
			open_texture.atlas = atlas_texture
			open_texture.region = Rect2(176, 64, 32, 32)
			lockers[3].texture = open_texture
			_open_container("locker_4")
		else:
			_close_keypad()
			_show_message("TASTIERINO", "Codice errato.")
		return
	if event.unicode >= 48 and event.unicode <= 57 and keypad_buffer.length() < 8:
		keypad_buffer += str(event.unicode - 48)
		_update_keypad_display()

func _find_nearest_target() -> Dictionary:
	for target in interactables:
		if target.get("interaction_mode", "facing") != "proximity":
			continue
		var target_id := str(target["id"])
		if not _target_is_available(target_id):
			continue
		var radius := float(target.get("interaction_radius", 28.0))
		if player.global_position.distance_to(target["position"]) <= radius:
			return target

	var faced_id := str(player.call("get_faced_interactable_id"))
	if faced_id.is_empty() or not _target_is_available(faced_id):
		return {}
	for target in interactables:
		var target_id := str(target["id"])
		if target_id == faced_id:
			if target.get("interaction_mode", "facing") == "proximity":
				return {}
			if target.get("interaction_side", "") == "right":
				var facing: Vector2 = player.get("facing_direction")
				if player.global_position.x <= float(target["bed_right_edge"]):
					return {}
				var offset: Vector2 = player.global_position - target["position"]
				var tolerance: Vector2 = target.get("interaction_tolerance", Vector2(12.0, 14.0))
				if absf(offset.x) > tolerance.x or absf(offset.y) > tolerance.y:
					return {}
				if facing.x > -0.7 or absf(facing.y) > 0.3:
					return {}
			return target
	return {}

func _target_is_available(target_id: String) -> bool:
	if target_id == "door_cryo" and cryo_door_open:
		return false
	if target_id == "door_maintenance" and maintenance_door_open:
		return false
	if target_id == "door_ai" and ai_door_open:
		return false
	if target_id == "keycard_1" and has_level_1:
		return false
	if target_id == "keycard_2" and (not grate_open or has_level_2):
		return false
	if target_id == "grate" and (grate_open or grate_opening):
		return false
	if target_id == "ai_terminal" and ai_active:
		return false
	return true

func _interact_with_nearest() -> void:
	if nearest_target.is_empty():
		return
	_interact_with_target(str(nearest_target["id"]))

func _interact_with_target(target_id: String) -> void:
	current_action_target_id = target_id
	if target_id.begins_with("pod_"):
		_show_pod_record(int(target_id.substr(4, 2)) - 1)
		return
	match target_id:
		"keycard_1":
			if not inventory_model.add_item("keycard_1"):
				_show_message("INVENTARIO PIENO", "Non c'è spazio per la keycard.")
				return
			_sync_item_flags()
			keycard_1_sprite.visible = false
			_refresh_inventory_ui()
			_show_message("KEYCARD LIVELLO 1", "Keycard raccolta. Apre la porta della sala cryo e quella della sala manutenzione.")
		"door_cryo":
			if has_level_1:
				cryo_door_open = true
				_open_door("cryo")
				_show_message("PORTA CRYO-214", "Keycard livello 1 riconosciuta. Porta sbloccata.")
			else:
				_show_message("PORTA CRYO-214", "Accesso negato. Richiesta keycard livello 1.")
		"door_maintenance":
			if has_level_1:
				maintenance_door_open = true
				_open_door("maintenance")
				_show_message("PORTA MANUTENZIONE", "Keycard livello 1 riconosciuta. Porta sbloccata.")
			else:
				_show_message("PORTA MANUTENZIONE", "Accesso negato. Richiesta keycard livello 1.")
		"door_ai":
			if has_level_2:
				ai_door_open = true
				_open_door("ai")
				_show_message("PORTA AI CORE", "Keycard livello 2 riconosciuta. Porta sbloccata.")
			else:
				_show_message("PORTA AI CORE", "Accesso negato. Richiesta keycard livello 2.")
		"door_elevator":
			_show_message("ASCENSORE", "La porta è chiusa. L'ascensore non risponde.")
		"drawer_left", "drawer_right":
			_open_container(target_id)
		"locker_1", "locker_2", "locker_3":
			_show_message("ARMADIETTO", "Chiuso. Il tastierino numerico non accetta questo codice.")
		"locker_4":
			if locker_4_open:
				_open_container("locker_4")
			else:
				_open_keypad()
		"grate":
			if has_screwdriver:
				_open_grate()
			else:
				_show_message("GRATA DI MANUTENZIONE", "La grata è fissata con viti. Ti serve un cacciavite.")
		"keycard_2":
			if not inventory_model.add_item("keycard_2"):
				_show_message("INVENTARIO PIENO", "Non c'è spazio per la keycard.")
				return
			_sync_item_flags()
			keycard_2_sprite.visible = false
			_refresh_inventory_ui()
			_show_message("KEYCARD LIVELLO 2", "Keycard raccolta. Ora puoi aprire la porta della sala AI Core.")
		"ai_terminal":
			ai_active = true
			_show_message("IA DI BORDO", "Terminale attivato.\nIA: Ti sento. Sono online.")

func _open_door(door_id: String) -> void:
	var shape_node: CollisionShape2D = door_shapes[door_id]
	var sprite: Sprite2D = door_sprites[door_id]
	var box_shape := shape_node.shape as RectangleShape2D
	var shape_size := box_shape.size
	var vertical := shape_size.y > shape_size.x
	var travel := Vector2.UP * shape_size.y if vertical else Vector2.LEFT * shape_size.x
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_parallel(true)
	tween.tween_property(sprite, "position", sprite.position + travel, 0.4)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.4)
	tween.finished.connect(_finish_opening_door.bind(door_id))

func _finish_opening_door(door_id: String) -> void:
	var shape_node: CollisionShape2D = door_shapes[door_id]
	shape_node.set_deferred("disabled", true)
	var sprite: Sprite2D = door_sprites[door_id]
	sprite.visible = false

func _open_grate() -> void:
	if grate_open or grate_opening:
		return
	grate_opening = true
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(grate_sprite, "position", grate_sprite.position + Vector2(32, 0), 0.4)
	tween.finished.connect(_finish_grate_open)

func _finish_grate_open() -> void:
	grate_opening = false
	grate_open = true
	keycard_2_sprite.visible = true
	_show_message("GRATA", "La grata si è spostata. Nello spazio lasciato libero c'è una keycard di livello 2.")

func _show_pod_record(index: int) -> void:
	if index < 0 or index >= pod_records.size():
		return
	var record: Dictionary = pod_records[index]
	var suffix := " · OCCUPATO" if not record.has("broken") else " · GUASTO"
	_show_message("CRYO-BED %s%s" % [record["id"], suffix], "%s\nGenere: %s · Ruolo: %s · Nascita: %s" % [record["name"], record["gender"], record["role"], record["dob"]])

func _show_message(title: String, body: String) -> void:
	message_title = title
	message_body = body
	message_target_id = current_action_target_id
	message_allows_continue = not current_action_target_id.is_empty()
	current_action_target_id = ""
	if message_timer != null:
		message_timer.start(5.0)
	queue_redraw()

func _clear_message() -> void:
	message_title = ""
	message_body = ""
	message_target_id = ""
	message_allows_continue = false
	if message_timer != null and not message_timer.is_stopped():
		message_timer.stop()
	queue_redraw()

func _objective_text() -> String:
	if ai_active:
		return "IA DI BORDO ONLINE — FINE PROTOTIPO"
	if not has_level_1:
		return "Raccogli la keycard sul pavimento della sala cryo"
	if not cryo_door_open:
		return "Apri la porta della sala cryo"
	if not maintenance_door_open:
		return "Raggiungi la sala manutenzione"
	if not locker_4_open:
		return "Apri l'armadietto 04"
	if not grate_open:
		return "Usa il cacciavite sulla grata in corridoio"
	if not has_level_2:
		return "Raccogli la keycard livello 2 dalla grata"
	if not ai_door_open:
		return "Apri la porta della sala AI Core"
	return "Attiva il terminale accanto al core"

func _draw_name_tag(position: Vector2, text: String, color: Color) -> void:
	call_deferred("_add_name_tag", position, text, color)

func _add_name_tag(position: Vector2, text: String, color: Color) -> void:
	# Names are collected for drawing after the level nodes have entered the tree.
	name_tags.append({"position":position, "text":text, "color":color})
	queue_redraw()

var name_tags: Array[Dictionary] = []

func _draw() -> void:
	if font == null:
		return
	for tag in name_tags:
		draw_string(font, tag["position"], tag["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, tag["color"])
	draw_string(font, Vector2(26, 28), "SALA CRYO-214", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_TEXT)
	draw_string(font, Vector2(22 * TILE_SIZE + 12, 28), "SALA MANUTENZIONE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_TEXT)
	draw_string(font, Vector2(20 * TILE_SIZE + 20, 14 * TILE_SIZE + 22), "CORRIDOIO", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, C_MUTED)
	draw_string(font, Vector2(33 * TILE_SIZE + 12, 14 * TILE_SIZE + 22), "SALA AI CORE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_TEXT)
	draw_string(font, Vector2(23 * TILE_SIZE + 6, 28 * TILE_SIZE + 20), "ASCENSORE · INATTIVO", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, C_MUTED)


func _interaction_prompt(target_id: String) -> String:
	match target_id:
		"keycard_1": return "RACCOGLI KEYCARD LIVELLO 1"
		"keycard_2": return "RACCOGLI KEYCARD LIVELLO 2"
		"door_cryo": return "PORTA · SALA CRYO-214"
		"door_maintenance": return "PORTA · SALA MANUTENZIONE"
		"door_ai": return "PORTA · SALA AI CORE"
		"door_elevator": return "ASCENSORE · INATTIVO"
		"drawer_left": return "APRI CONTENITORE · CASSETTO SINISTRO"
		"drawer_right": return "APRI CONTENITORE · CASSETTO DESTRO"
		"locker_1", "locker_2", "locker_3": return "TASTIERINO · " + _container_label(target_id)
		"locker_4": return "APRI CONTENITORE · ARMADIETTO 04" if locker_4_open else "INSERISCI CODICE · ARMADIETTO 04"
		"grate": return "SVITA GRATA" if has_screwdriver else "GRATA DI MANUTENZIONE"
		"ai_terminal": return "ATTIVA TERMINALE IA"
	if target_id.begins_with("pod_"):
		return "LEGGI SCHEDA CRYO-BED"
	return str(nearest_target.get("label", "INTERAGISCI"))
