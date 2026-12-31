extends CharacterBody2D

const MOVE_SPEED := 112.0
const FOOTSTEP_INTERVAL := 0.375
const FOOTSTEP_SOUND = preload("res://assets/audio/sfx/metal_foot_steps.wav")

@onready var sprite: Sprite2D = $Sprite2D
@onready var interaction_ray: RayCast2D = $InteractionRay
var animation_clock := 0.0
var footstep_timer := 0.0
var facing_direction := Vector2.DOWN
var footstep_player: AudioStreamPlayer2D

func _ready() -> void:
	footstep_player = AudioStreamPlayer2D.new()
	footstep_player.name = "FootstepAudio"
	footstep_player.stream = FOOTSTEP_SOUND
	footstep_player.volume_db = -6.0
	footstep_player.max_polyphony = 3
	add_child(footstep_player)
	_update_interaction_ray()
	_update_sprite_frame(false, 0)

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * MOVE_SPEED
	move_and_slide()
	if direction.length_squared() > 0.0:
		facing_direction = direction.normalized()
		_update_interaction_ray()
	if get_real_velocity().length_squared() > 25.0:
		animation_clock += delta
		var walk_frame := 1 + (int(animation_clock * 8.0) % 3)
		_update_sprite_frame(true, walk_frame)
		footstep_timer -= delta
		if footstep_timer <= 0.0:
			footstep_player.play()
			footstep_timer = FOOTSTEP_INTERVAL
	else:
		animation_clock = 0.0
		footstep_timer = 0.0
		_update_sprite_frame(false, 0)
	# Sort the character at the feet so furniture can occlude its upper body naturally.
	z_index = floori(global_position.y + 13.0)

func _update_sprite_frame(is_walking: bool, column: int) -> void:
	var row := 0
	if abs(facing_direction.x) > abs(facing_direction.y):
		row = 2 if facing_direction.x < 0.0 else 3
	else:
		row = 1 if facing_direction.y < 0.0 else 0
	sprite.frame_coords = Vector2i(column if is_walking else 0, row)

func _update_interaction_ray() -> void:
	interaction_ray.target_position = facing_direction * 44.0
	interaction_ray.force_raycast_update()

func get_faced_interactable_id() -> String:
	if not interaction_ray.is_colliding():
		return ""
	var target := interaction_ray.get_collider()
	if target is Area2D and target.has_meta("interactable_id"):
		return str(target.get_meta("interactable_id"))
	return ""
