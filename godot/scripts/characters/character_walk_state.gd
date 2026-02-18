## Character state used to walk between two adjacent tiles.
class_name CharacterWalkState
extends CharacterBaseState

func start(state_manager) -> void:
	# Set orientation toward the destination
	var orientation := CharacterFunctions.determine_orientation(
		Vector2i(state_manager.move_origin.x, state_manager.move_origin.y),
		Vector2i(state_manager.move_destination.x, state_manager.move_destination.y))
	CharacterFunctions.change_orientation(orientation, state_manager.character_data)

	# Play idle (walk) animation if not already playing
	if state_manager.character_data.animator_state != Constants.ANIM_IDLE:
		CharacterFunctions.change_animation_state(Constants.ANIM_IDLE, state_manager.character_data)
		state_manager.character_data.animator_state = Constants.ANIM_IDLE

func update(state_manager, delta: float) -> void:
	var character_node: Node2D = state_manager.get_parent()
	var dest: Vector3 = state_manager.move_destination_position
	var current_pos := Vector3(character_node.position.x, character_node.position.y, character_node.z_index)
	var speed: float = Constants.ANIMATION_TRAVEL_SPEED * delta * state_manager.destination_z_multiplier

	# Move towards destination
	var new_pos := current_pos.move_toward(dest, speed)
	character_node.position = Vector2(new_pos.x, new_pos.y)
	character_node.z_index = roundi(new_pos.z)

	# Check if destination reached
	if character_node.position.distance_to(Vector2(dest.x, dest.y)) < 0.5:
		character_node.position = Vector2(dest.x, dest.y)
		character_node.z_index = roundi(dest.z)
		state_manager.move_to_next_waypoint()
