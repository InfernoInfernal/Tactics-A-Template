## Cursor controller that follows the mouse over GameTiles.
## Handles cursor sprite changes for flat/inclined tiles,
## pathfinding highlight display, and click-to-select / right-click-to-move.
class_name GameTileCursorController
extends Sprite2D

@export_group("Cursor Sprites")
@export var flat_cursor_texture: Texture2D
@export var single_incline_cursor_texture: Texture2D
@export var single_orientation_is_down_to_left: bool = true
@export var double_incline_cursor_texture: Texture2D
@export var double_orientation_is_down_to_left: bool = true

var _current_game_tile: GameTile = null
var _current_incline_orientation: GameTileType.SurfaceOrientation = GameTileType.SurfaceOrientation.FLAT
var _current_incline_rise: GameTileType.InclineRise = GameTileType.InclineRise.ZERO

func _ready() -> void:
	if texture == null and flat_cursor_texture:
		texture = flat_cursor_texture

func _unhandled_input(event: InputEvent) -> void:
	# --- Mouse Motion ---
	if event is InputEventMouseMotion:
		var world_pos: Vector2 = get_global_mouse_position()
		var visible_tile := GameTileFunctions.get_game_tile_from_positional_raycast(world_pos)

		if visible_tile != null and visible_tile != _current_game_tile:
			_update_cursor(visible_tile)
			_update_path_highlight()

	# --- Left Click ---
	if event.is_action_pressed("mouse_left"):
		_on_left_click()

	# --- Right Click ---
	if event.is_action_pressed("mouse_right"):
		_on_right_click()


## Updates the cursor position and sprite to match the given tile
func _update_cursor(new_tile: GameTile) -> void:
	_current_game_tile = new_tile

	# Position cursor on the tile (slight z offset to draw on top)
	global_position = _current_game_tile.global_position
	z_index = _current_game_tile.z_index + 1

	# Update incline rise sprite
	if _current_incline_rise != _current_game_tile.incline_rise:
		match _current_game_tile.incline_rise:
			GameTileType.InclineRise.ZERO:
				texture = flat_cursor_texture
			GameTileType.InclineRise.SINGLE:
				texture = single_incline_cursor_texture
			GameTileType.InclineRise.DOUBLE:
				texture = double_incline_cursor_texture
		_current_incline_rise = _current_game_tile.incline_rise

	# Update orientation flip
	if _current_incline_orientation != _current_game_tile.surface_orientation:
		match _current_game_tile.surface_orientation:
			GameTileType.SurfaceOrientation.FLAT:
				pass
			GameTileType.SurfaceOrientation.INCLINED_DOWN_TO_LEFT:
				flip_h = not single_orientation_is_down_to_left
			GameTileType.SurfaceOrientation.INCLINED_DOWN_TO_RIGHT:
				flip_h = single_orientation_is_down_to_left
		_current_incline_orientation = _current_game_tile.surface_orientation


## When hovering over a reachable tile while pathfinding is active,
## trace back the path and highlight it in yellow.
func _update_path_highlight() -> void:
	var tracker := _get_tracker()
	if tracker == null:
		return

	if tracker.highlighted_path.size() > 0 \
		and tracker.destination_pathfinding_map.has(_current_game_tile) \
		and _current_game_tile.occupying_character == null:

		# Reset previously highlighted tiles to the base cyan
		for ht: GameTile in tracker.highlighted_path:
			if ht.occupying_character == null:
				GameTileFunctions.highlight_game_tile(ht, Color.CYAN)
			else:
				GameTileFunctions.unhighlight_game_tile(ht)
		tracker.highlighted_path.clear()

		# Trace path back to origin and highlight in yellow
		var recursive_tile: GameTile = _current_game_tile
		for i in range(tracker.destination_pathfinding_map.size()):
			GameTileFunctions.highlight_game_tile(recursive_tile, Color.YELLOW)
			tracker.highlighted_path.append(recursive_tile)
			if tracker.destination_pathfinding_map[recursive_tile] == null:
				break
			recursive_tile = tracker.destination_pathfinding_map[recursive_tile]

		# Orient character toward destination
		if recursive_tile.occupying_character:
			var destination_gt := _current_game_tile
			var origin_gt := recursive_tile
			var data: CharacterGameData = null
			for child in origin_gt.occupying_character.get_children():
				if child is CharacterGameData:
					data = child
					break
			if data:
				CharacterFunctions.change_orientation(
					CharacterFunctions.determine_orientation(
						Vector2i(origin_gt.cell_position_x, origin_gt.cell_position_y),
						Vector2i(destination_gt.cell_position_x, destination_gt.cell_position_y)),
					data)


## Left click: toggle pathfinding highlight for the character on the clicked tile
func _on_left_click() -> void:
	if _current_game_tile == null:
		return

	var tracker := _get_tracker()
	if tracker == null:
		return

	if _current_game_tile.occupying_character != null:
		var data: CharacterGameData = null
		for child in _current_game_tile.occupying_character.get_children():
			if child is CharacterGameData:
				data = child
				break
		if data == null or not data.character_active:
			return

		if tracker.destination_pathfinding_map.is_empty():
			# Generate pathfinding map and highlight reachable tiles
			tracker.destination_pathfinding_map = GameTileFunctions.get_destination_game_tiles(
				tracker.game_tile_dictionary,
				Vector2i(_current_game_tile.cell_position_x, _current_game_tile.cell_position_y),
				data.movement,
				data.vertical_jump,
				data.horizontal_leap,
				false,
				false)

			for key_tile: GameTile in tracker.destination_pathfinding_map:
				if key_tile.occupying_character == null:
					GameTileFunctions.highlight_game_tile(key_tile, Color.CYAN)
			GameTileFunctions.highlight_game_tile(_current_game_tile, Color.YELLOW)
			tracker.highlighted_path.append(_current_game_tile)
		else:
			# Clear pathfinding
			for mapped_tile: GameTile in tracker.destination_pathfinding_map:
				GameTileFunctions.unhighlight_game_tile(mapped_tile)
			tracker.destination_pathfinding_map.clear()
			tracker.highlighted_path.clear()


## Right click: execute move to the hovered tile if it's in the highlighted path
func _on_right_click() -> void:
	if _current_game_tile == null:
		return

	var tracker := _get_tracker()
	if tracker == null:
		return

	if tracker.highlighted_path.has(_current_game_tile) \
		and tracker.destination_pathfinding_map.has(_current_game_tile) \
		and tracker.destination_pathfinding_map[_current_game_tile] != null:

		# Trace back to find origin character
		var recursive_tile: GameTile = _current_game_tile
		for i in range(tracker.destination_pathfinding_map.size()):
			GameTileFunctions.highlight_game_tile(recursive_tile, Color.YELLOW)
			tracker.highlighted_path.append(recursive_tile)
			if tracker.destination_pathfinding_map[recursive_tile] == null:
				break
			recursive_tile = tracker.destination_pathfinding_map[recursive_tile]

		# Trigger the move on the character's state manager
		var state_manager: CharacterStateManager = null
		for child in recursive_tile.occupying_character.get_children():
			if child is CharacterStateManager:
				state_manager = child
				break
		if state_manager:
			state_manager.start_move_sequence(_current_game_tile)


func _get_tracker() -> GameTileTracker:
	var trackers := get_tree().get_nodes_in_group(Constants.GROUP_TILEMAP)
	for node in trackers:
		if node is GameTileTracker:
			return node
	return null
