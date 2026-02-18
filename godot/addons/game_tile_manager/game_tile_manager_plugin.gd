## EditorPlugin equivalent of the Unity GameTileManager ScriptableWizard.
## Adds a "Game Tile Manager" dock with Regenerate / Destroy buttons.
## Generates GameTile nodes from a TileMapLayer's painted tiles,
## matching each atlas tile to a GameTileType resource.
@tool
extends EditorPlugin

var _dock: Control
var _regenerate_btn: Button
var _destroy_btn: Button

func _enter_tree() -> void:
	_dock = VBoxContainer.new()
	_dock.name = "GameTileManager"

	var label := Label.new()
	label.text = "Game Tile Manager"
	_dock.add_child(label)

	_regenerate_btn = Button.new()
	_regenerate_btn.text = "Regenerate Game Tiles"
	_regenerate_btn.pressed.connect(_on_regenerate_pressed)
	_dock.add_child(_regenerate_btn)

	_destroy_btn = Button.new()
	_destroy_btn.text = "Destroy Game Tiles"
	_destroy_btn.pressed.connect(_on_destroy_pressed)
	_dock.add_child(_destroy_btn)

	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)

func _exit_tree() -> void:
	remove_control_from_docks(_dock)
	if _dock:
		_dock.queue_free()

func _on_regenerate_pressed() -> void:
	_destroy_game_tiles()
	_create_game_tiles()

func _on_destroy_pressed() -> void:
	_destroy_game_tiles()


func _create_game_tiles() -> void:
	var root := get_editor_interface().get_edited_scene_root()
	if root == null:
		push_error("No scene open!")
		return

	# Find the TileMapLayer in the scene
	var tilemap_layer: TileMapLayer = _find_node_of_type(root, "TileMapLayer") as TileMapLayer
	if tilemap_layer == null:
		push_error("No TileMapLayer found in the scene!")
		return

	# Load all GameTileType resources from the resources directory
	var game_tile_types: Array[GameTileType] = []
	var dir := DirAccess.open("res://resources/game_tile_types")
	if dir:
		dir.list_dir_begin()
		var file_name := dir.get_next()
		while file_name != "":
			if file_name.ends_with(".tres") or file_name.ends_with(".res"):
				var res = load("res://resources/game_tile_types/" + file_name)
				if res is GameTileType:
					game_tile_types.append(res)
			file_name = dir.get_next()

	if game_tile_types.is_empty():
		push_error("No GameTileType resources found in res://resources/game_tile_types/")
		return

	# Build atlas_id -> GameTileType mapping
	var type_map: Dictionary = {}
	for gtt in game_tile_types:
		if gtt.tile_atlas_id >= 0:
			type_map[gtt.tile_atlas_id] = gtt

	# Ensure the GameTileTracker exists on the tilemap node
	var tracker: GameTileTracker = null
	for child in tilemap_layer.get_children():
		if child is GameTileTracker:
			tracker = child
			break
	if tracker == null:
		tracker = GameTileTracker.new()
		tracker.name = "GameTileTracker"
		tilemap_layer.add_child(tracker)
		tracker.owner = root

	# Get all used cells and generate GameTile nodes
	var used_cells := tilemap_layer.get_used_cells()
	# Group cells by (x, y) and only keep the highest z
	# In Godot 4's TileMapLayer, cells are Vector2i (no Z layers in a single layer),
	# so we treat the atlas coordinates or alternative tile to determine tile type.
	# For multi-height, users should use multiple TileMapLayers.
	for cell in used_cells:
		var atlas_coords := tilemap_layer.get_cell_atlas_coords(cell)
		var source_id := tilemap_layer.get_cell_source_id(cell)
		var alt_id := tilemap_layer.get_cell_alternative_tile(cell)

		# Use source_id or atlas_coords to map to GameTileType
		# Default approach: use atlas_coords.x as the tile_atlas_id
		var tile_id: int = atlas_coords.x + atlas_coords.y * 100  # Unique ID from atlas position
		if not type_map.has(tile_id):
			# Try just x coordinate
			tile_id = atlas_coords.x
		if not type_map.has(tile_id):
			push_warning("No GameTileType found for atlas coords %s at cell %s" % [atlas_coords, cell])
			continue

		var gtt: GameTileType = type_map[tile_id]

		# Create the GameTile node
		var game_tile := GameTile.new()
		game_tile.name = "GameTile X:%d Y:%d" % [cell.x, cell.y]
		game_tile.game_tile_type = gtt
		game_tile.cell_position_x = cell.x
		game_tile.cell_position_y = cell.y
		game_tile.cell_position_z = 0  # Z managed by layer stacking in Godot

		# Position in world space
		var world_pos := tilemap_layer.map_to_local(cell)
		game_tile.position = world_pos

		# Determine surface orientation (check if tile is flipped)
		if gtt.surface_orientation == GameTileType.SurfaceOrientation.FLAT:
			game_tile._surface_orientation = GameTileType.SurfaceOrientation.FLAT
		else:
			# alt_id indicates flipping in Godot's TileMap
			var is_flipped: bool = (alt_id & 1) != 0  # Horizontal flip bit
			if gtt.surface_orientation == GameTileType.SurfaceOrientation.INCLINED_DOWN_TO_LEFT:
				game_tile._surface_orientation = GameTileType.SurfaceOrientation.INCLINED_DOWN_TO_RIGHT if is_flipped \
					else GameTileType.SurfaceOrientation.INCLINED_DOWN_TO_LEFT
			else:
				game_tile._surface_orientation = GameTileType.SurfaceOrientation.INCLINED_DOWN_TO_LEFT if is_flipped \
					else GameTileType.SurfaceOrientation.INCLINED_DOWN_TO_RIGHT

		# Add collision area for raycasting
		var area := Area2D.new()
		area.name = "ClickArea"
		var collision := CollisionShape2D.new()
		collision.name = "CollisionShape"
		# Use a rectangle matching a standard isometric tile (64x32 default)
		var shape := RectangleShape2D.new()
		var tile_size := tilemap_layer.tile_set.tile_size if tilemap_layer.tile_set else Vector2i(64, 32)
		shape.size = Vector2(tile_size.x * 0.8, tile_size.y * 0.8)
		collision.shape = shape
		area.add_child(collision)
		collision.owner = root
		game_tile.add_child(area)
		area.owner = root

		tilemap_layer.add_child(game_tile)
		game_tile.owner = root

	print("Game Tile Manager: Generated %d GameTile nodes" % used_cells.size())


func _destroy_game_tiles() -> void:
	var root := get_editor_interface().get_edited_scene_root()
	if root == null:
		return

	# Find all GameTile nodes and remove them
	var to_remove: Array[Node] = []
	_collect_game_tiles(root, to_remove)
	for node in to_remove:
		node.get_parent().remove_child(node)
		node.queue_free()

	print("Game Tile Manager: Destroyed %d GameTile nodes" % to_remove.size())


func _collect_game_tiles(node: Node, result: Array[Node]) -> void:
	if node is GameTile:
		result.append(node)
		return  # Don't recurse into GameTile children
	for child in node.get_children():
		_collect_game_tiles(child, result)


func _find_node_of_type(node: Node, type_name: String) -> Node:
	if node.get_class() == type_name:
		return node
	for child in node.get_children():
		var found := _find_node_of_type(child, type_name)
		if found:
			return found
	return null
