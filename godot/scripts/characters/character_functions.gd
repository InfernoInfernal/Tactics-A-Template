## Static utility functions for character operations:
## animation changes, orientation, and positioning on tiles.
class_name CharacterFunctions


## Changes the animation played for the character.
## Triggers the named animation on the AnimationPlayer.
static func change_animation_state(new_state: StringName, data: CharacterGameData) -> void:
	if data.character_animator and data.character_animator.has_animation(new_state):
		data.character_animator.play(new_state)


## Changes the orientation of the character and flips/swaps sprites accordingly.
static func change_orientation(new_orientation: CharacterGameData.DirectionFacing, data: CharacterGameData) -> void:
	match new_orientation:
		CharacterGameData.DirectionFacing.FRONT_LEFT:
			_apply_sprite_library(data, true, false)   # front, not flipped
		CharacterGameData.DirectionFacing.FRONT_RIGHT:
			_apply_sprite_library(data, true, true)    # front, flipped
		CharacterGameData.DirectionFacing.BACK_RIGHT:
			_apply_sprite_library(data, false, false)  # back, not flipped
		CharacterGameData.DirectionFacing.BACK_LEFT:
			_apply_sprite_library(data, false, true)   # back, flipped
		_:
			push_error("Invalid Character Orientation")
			return

	data.direction_faced = new_orientation


## Helper to swap sprite frames and flip based on facing direction.
static func _apply_sprite_library(data: CharacterGameData, is_front: bool, flip_x: bool) -> void:
	# If using AnimatedSprite2D with SpriteFrames
	var animated_sprite := data.get_parent().get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if animated_sprite:
		if is_front and data.front_sprite_frames:
			animated_sprite.sprite_frames = data.front_sprite_frames
		elif not is_front and data.back_sprite_frames:
			animated_sprite.sprite_frames = data.back_sprite_frames
		animated_sprite.flip_h = flip_x
	# Fallback: if using a plain Sprite2D
	elif data.character_sprite:
		data.character_sprite.flip_h = flip_x


## Orientation calculator based on origin and destination grid coordinates.
## Prioritizes Down/Left when tiles are exactly diagonal.
static func determine_orientation(origin: Vector2i, destination: Vector2i) -> CharacterGameData.DirectionFacing:
	var dx: int = destination.x - origin.x
	var dy: int = destination.y - origin.y

	# FrontLeft: moving in -X direction, and |dx| >= |dy|
	if dx < 0 and abs(dx) >= abs(dy):
		return CharacterGameData.DirectionFacing.FRONT_LEFT
	# FrontRight: moving in -Y direction, and |dy| >= |dx|
	elif dy < 0 and abs(dx) <= abs(dy):
		return CharacterGameData.DirectionFacing.FRONT_RIGHT
	# BackLeft: moving in +Y direction, and |dy| >= |dx|
	elif dy > 0 and abs(dx) <= abs(dy):
		return CharacterGameData.DirectionFacing.BACK_LEFT
	# BackRight: moving in +X direction (default)
	else:
		return CharacterGameData.DirectionFacing.BACK_RIGHT


## Gets the Vector3 position (x, y, z_index) a character should be at
## to render correctly over a GameTile.
static func get_character_position_on_game_tile(game_tile: GameTile) -> Vector3:
	var y_offset: float = -float(game_tile.incline_game_height) / Constants.PIXEL_PER_GAME_UNIT_HEIGHT
	var z_offset: float = -float(game_tile.incline_game_height) / 2.0 + 0.75

	return Vector3(
		game_tile.position.x,
		game_tile.position.y + y_offset,
		game_tile.z_index + z_offset
	)
