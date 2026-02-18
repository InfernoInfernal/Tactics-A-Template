## Manager class for the character state machine.
## Attach as a child of a character Node2D that also has CharacterGameData.
class_name CharacterStateManager
extends Node

## The CharacterGameData sibling node — set via export or found automatically
@export var character_data: CharacterGameData

## Pre-instantiated states
var idle := CharacterIdleState.new()
var walk := CharacterWalkState.new()
var leap := CharacterLeapState.new()

## Current active state
var _current_state: CharacterBaseState

## Reference to the scene's GameTileTracker
var game_tile_tracker: GameTileTracker

## Movement data used by states
var move_origin: Vector3i
var move_destination: Vector3i
var move_destination_position: Vector3  # World position target (x, y stored in .x/.y, z_index in .z)
var destination_z_multiplier: float = 1.0
var remaining_waypoints: Array[GameTile] = []

func _ready() -> void:
	# Find the GameTileTracker
	var trackers := get_tree().get_nodes_in_group(Constants.GROUP_TILEMAP)
	for node in trackers:
		if node is GameTileTracker:
			game_tile_tracker = node
			break
	if game_tile_tracker == null:
		push_error("No GameTileTracker found in the tilemap group!")

	# Find CharacterGameData sibling if not assigned
	if character_data == null:
		character_data = get_parent().get_node_or_null("CharacterGameData") as CharacterGameData
		if character_data == null:
			# Try finding it as a sibling
			for child in get_parent().get_children():
				if child is CharacterGameData:
					character_data = child
					break
	if character_data == null:
		push_error("No paired CharacterGameData found on Character!")

	_current_state = idle
	character_data.animator_state = Constants.ANIM_IDLE
	_current_state.start(self)

func _process(delta: float) -> void:
	_current_state.update(self, delta)

## Change to a new state and call its start method
func change_state(new_state: CharacterBaseState) -> void:
	_current_state = new_state
	_current_state.start(self)

## Initiates a move sequence from the character's current tile to a destination
func start_move_sequence(destination_game_tile: GameTile) -> void:
	# Build waypoint list by walking the pathfinding map backwards
	remaining_waypoints.clear()
	var tile_to_enqueue: GameTile = destination_game_tile
	for i in range(character_data.movement + 1):
		if game_tile_tracker.destination_pathfinding_map[tile_to_enqueue] == null:
			break
		remaining_waypoints.push_front(tile_to_enqueue)
		tile_to_enqueue = game_tile_tracker.destination_pathfinding_map[tile_to_enqueue]

	var first_origin: GameTile = tile_to_enqueue

	# Recouple character from origin to destination
	first_origin.occupying_character = null
	destination_game_tile.occupying_character = get_parent()

	# Seed move_destination so move_to_next_waypoint can shift it into move_origin
	move_destination = Vector3i(first_origin.cell_position_x, first_origin.cell_position_y, first_origin.cell_position_z)
	move_to_next_waypoint()

## Determine the next movement state based on the next waypoint and transition to it
func move_to_next_waypoint() -> void:
	if remaining_waypoints.is_empty():
		change_state(idle)
		return

	var next_dest: GameTile = remaining_waypoints.pop_front()

	move_origin = move_destination
	move_destination = Vector3i(next_dest.cell_position_x, next_dest.cell_position_y, next_dest.cell_position_z)
	move_destination_position = CharacterFunctions.get_character_position_on_game_tile(next_dest)

	var character_node: Node2D = get_parent()
	destination_z_multiplier = 1.0 + absf(character_node.z_index - move_destination_position.z)

	# Choose state based on distance / height difference
	var dx: int = absi(move_destination.x - move_origin.x)
	var dy: int = absi(move_destination.y - move_origin.y)
	var dz: int = move_destination.z - move_origin.z

	if dx > 1 or dy > 1:
		change_state(leap)
	elif dz > 1 or dz < -1:
		change_state(leap)
	else:
		change_state(walk)
