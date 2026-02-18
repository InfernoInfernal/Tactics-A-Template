## Character state used to leap or jump between two points.
class_name CharacterLeapState
extends CharacterBaseState

## Start position for arc sampling
var start_position: Vector3
## Flag — movement begins after the pre-leap crouch animation
var currently_leaping: bool = false
## Reference kept for the coroutine-equivalent timer callbacks
var _state_manager_ref = null

func start(state_manager) -> void:
	_state_manager_ref = state_manager
	currently_leaping = false

	var character_node: Node2D = state_manager.get_parent()
	start_position = Vector3(character_node.position.x, character_node.position.y, character_node.z_index)

	# Orient toward destination
	var orientation := CharacterFunctions.determine_orientation(
		Vector2i(state_manager.move_origin.x, state_manager.move_origin.y),
		Vector2i(state_manager.move_destination.x, state_manager.move_destination.y))
	CharacterFunctions.change_orientation(orientation, state_manager.character_data)

	# Play crouch animation before leap
	if state_manager.character_data.animator_state != Constants.ANIM_CROUCH:
		CharacterFunctions.change_animation_state(Constants.ANIM_CROUCH, state_manager.character_data)
		state_manager.character_data.animator_state = Constants.ANIM_CROUCH

	# Delay before starting the actual leap (replaces Unity coroutine)
	var timer := state_manager.get_tree().create_timer(0.25)
	timer.timeout.connect(_on_first_crouch_finished.bind(state_manager))

func update(state_manager, delta: float) -> void:
	if not currently_leaping:
		return

	var character_node: Node2D = state_manager.get_parent()
	var dest: Vector3 = state_manager.move_destination_position
	var current_x: float = character_node.position.x

	# Sample leaping curve for Y/Z arc
	var t: float = inverse_lerp(start_position.x, dest.x, current_x) if abs(dest.x - start_position.x) > 0.01 else 1.0
	var curve_value: float = 0.0
	if state_manager.character_data.leaping_curve:
		curve_value = state_manager.character_data.leaping_curve.sample(t)

	# Distance accelerator for wider leaps
	var distance_accel: float = sqrt(absf(dest.x - start_position.x))

	# Move X toward destination
	var next_x: float = move_toward(current_x, dest.x,
		Constants.ANIMATION_TRAVEL_SPEED * delta * distance_accel * 3.0)
	var dist_to_next_x: float = inverse_lerp(start_position.x, dest.x, next_x) if abs(dest.x - start_position.x) > 0.01 else 1.0

	# Modify Y and Z with 1:2 isometric ratio from curve
	var next_y: float = lerpf(start_position.y, dest.y, dist_to_next_x) + curve_value
	var next_z: float = lerpf(start_position.z, dest.z, dist_to_next_x) + (curve_value * 2.0)

	character_node.position = Vector2(next_x, next_y)
	character_node.z_index = roundi(next_z)

	# Check if leap is complete
	if character_node.position.distance_to(Vector2(dest.x, dest.y)) < 0.5:
		character_node.position = Vector2(dest.x, dest.y)
		character_node.z_index = roundi(dest.z)
		currently_leaping = false
		# Landing crouch delay
		CharacterFunctions.change_animation_state(Constants.ANIM_CROUCH, state_manager.character_data)
		state_manager.character_data.animator_state = Constants.ANIM_CROUCH
		var timer := state_manager.get_tree().create_timer(0.15)
		timer.timeout.connect(_on_second_crouch_finished.bind(state_manager))

func _on_first_crouch_finished(state_manager) -> void:
	CharacterFunctions.change_animation_state(Constants.ANIM_JUMP, state_manager.character_data)
	state_manager.character_data.animator_state = Constants.ANIM_JUMP
	currently_leaping = true

func _on_second_crouch_finished(state_manager) -> void:
	state_manager.move_to_next_waypoint()
