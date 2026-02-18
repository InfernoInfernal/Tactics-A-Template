## Assigns a character to the GameTile it's standing on at startup,
## then removes itself (one-shot initialization).
class_name AssignCharacterToGameTile
extends Node

func _ready() -> void:
	# Defer so all GameTiles are ready and the tracker dictionary is built
	call_deferred("_assign")

func _assign() -> void:
	var character_node: Node2D = get_parent()
	var visible_tile := GameTileFunctions.get_game_tile_from_positional_raycast(character_node.position)

	if visible_tile != null:
		var char_pos := CharacterFunctions.get_character_position_on_game_tile(visible_tile)
		character_node.position = Vector2(char_pos.x, char_pos.y)
		character_node.z_index = roundi(char_pos.z)
		visible_tile.occupying_character = character_node
	else:
		push_error("No GameTile found beneath Character %s" % character_node.name)

	# Self-destruct once assignment is complete
	queue_free()
