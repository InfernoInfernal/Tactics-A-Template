## Static master reference for constant project settings
class_name Constants

## The number of pixels in a single tile height unit
const PIXEL_PER_GAME_UNIT_HEIGHT: int = 8

## The number of game units a character sprite is treated as being.
## Determines how many game units an occupied tile is treated as higher
## when calculating if an opposing unit can leap over it.
const CHARACTER_SPRITE_GAME_HEIGHT: int = 3

## Speed multiplied by delta to determine how quickly a character
## moves between different game tiles during movement states.
const ANIMATION_TRAVEL_SPEED: float = 1.0

## Animation trigger names
const ANIM_DEFAULT: StringName = &"default"
const ANIM_IDLE: StringName = &"idle"
const ANIM_CROUCH: StringName = &"crouch"
const ANIM_JUMP: StringName = &"jump"

## Group names (Godot equivalent of Unity tags)
const GROUP_TILEMAP: StringName = &"tilemap"
const GROUP_GAME_TILE: StringName = &"game_tile"
