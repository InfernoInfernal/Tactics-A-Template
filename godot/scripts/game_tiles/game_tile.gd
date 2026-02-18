## Component class for holding game-specific info about a game tile node.
## Data is derived from a GameTileType resource.
class_name GameTile
extends Node2D

## Character node if occupied, null if not
var occupying_character: Node2D = null

## Type resource containing tile information
@export var game_tile_type: GameTileType

## The highlight texture from the tile type
var game_tile_highlight: Texture2D:
	get: return game_tile_type.game_tile_highlight if game_tile_type else null

## Grid cell coordinates
var cell_position_x: int = 0
var cell_position_y: int = 0
var cell_position_z: int = 0

## Properties delegated to GameTileType
var incline_game_height: int:
	get: return game_tile_type.incline_game_height if game_tile_type else 0

var movement_cost: int:
	get: return game_tile_type.movement_cost if game_tile_type else 1

var surface_orientation: GameTileType.SurfaceOrientation:
	get: return _surface_orientation

var incline_rise: GameTileType.InclineRise:
	get: return game_tile_type.incline_rise if game_tile_type else GameTileType.InclineRise.ZERO

var inaccessible: bool:
	get: return game_tile_type.inaccessible if game_tile_type else false

var water: bool:
	get: return game_tile_type.water if game_tile_type else false

## Runtime surface orientation (may differ from type default if tile is rotated)
var _surface_orientation: GameTileType.SurfaceOrientation = GameTileType.SurfaceOrientation.FLAT

## The highlight sprite renderer child node
var _highlight_sprite: Sprite2D = null

func _ready() -> void:
	add_to_group(Constants.GROUP_GAME_TILE)
	_setup_highlight()

## Creates the highlight sprite as a child node (disabled by default)
func _setup_highlight() -> void:
	_highlight_sprite = Sprite2D.new()
	_highlight_sprite.name = "Highlight"
	_highlight_sprite.visible = false
	if game_tile_highlight:
		_highlight_sprite.texture = game_tile_highlight
	if _surface_orientation == GameTileType.SurfaceOrientation.INCLINED_DOWN_TO_RIGHT:
		_highlight_sprite.flip_h = true
	add_child(_highlight_sprite)

## Enable the highlight with the given color
func highlight(color: Color) -> void:
	if _highlight_sprite:
		_highlight_sprite.modulate = color
		_highlight_sprite.visible = true

## Disable the highlight
func unhighlight() -> void:
	if _highlight_sprite:
		_highlight_sprite.visible = false
