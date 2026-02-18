## Resource class holding game-specific info about a tile type.
## Godot equivalent of the Unity ScriptableObject GameTileType.
class_name GameTileType
extends Resource

## Enum for the surface orientation of the tile
enum SurfaceOrientation {
	FLAT,
	INCLINED_DOWN_TO_LEFT,
	INCLINED_DOWN_TO_RIGHT,
}

## Enum for the game height of an incline's rise (ZERO if flat)
enum InclineRise {
	ZERO,
	SINGLE,
	DOUBLE,
}

## The tile ID used in the TileSet atlas to identify this tile type
@export var tile_atlas_id: int = -1

## The highlight sprite shown when the tile is selected/highlighted
@export var game_tile_highlight: Texture2D

@export_group("Tile Properties")

## Game height for inclined tiles, 0 if flat.
## Subtracted from Z to get the lowest point of the incline (highest is Z itself).
@export var incline_game_height: int = 0

## Cost to walk to the tile from an adjacent one using normal movement
@export var movement_cost: int = 1

## The default orientation of the tile's incline, if any
@export var surface_orientation: SurfaceOrientation = SurfaceOrientation.FLAT

## The rise of the tile's incline, if any
@export var incline_rise: InclineRise = InclineRise.ZERO

## Set to true if the tile cannot be landed on (but could be leapt or flown over)
@export var inaccessible: bool = false

## Whether the tile is water
@export var water: bool = false
