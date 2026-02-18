## Tracks all GameTile nodes in the scene for pathfinding lookups.
## Attached to the tilemap root node.
## Maintains a dictionary of tiles by their grid coordinates,
## the current pathfinding map, and the currently highlighted path.
class_name GameTileTracker
extends Node

## Dictionary mapping Vector2i grid coords -> GameTile node
var game_tile_dictionary: Dictionary = {}

## Dictionary mapping destination GameTile -> preceding GameTile for pathfinding
var destination_pathfinding_map: Dictionary = {}

## Set of currently highlighted GameTile nodes
var highlighted_path: Array[GameTile] = []

func _ready() -> void:
	add_to_group(Constants.GROUP_TILEMAP)
	# Deferred so all GameTile children have entered the tree
	call_deferred("_build_dictionary")

func _build_dictionary() -> void:
	var game_tiles := get_tree().get_nodes_in_group(Constants.GROUP_GAME_TILE)
	for node in game_tiles:
		var gt: GameTile = node as GameTile
		if gt:
			var key := Vector2i(gt.cell_position_x, gt.cell_position_y)
			game_tile_dictionary[key] = gt
