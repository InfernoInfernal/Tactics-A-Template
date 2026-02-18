## Static utility functions for GameTile operations including
## raycasting, pathfinding, and highlighting.
class_name GameTileFunctions


## Cast into the physics space at a position and retrieve the visible GameTile.
## In isometric view, the "visible" tile is the one with the lowest combined
## cell X + Y values (foremost in rendering order).
static func get_game_tile_from_positional_raycast(world_position: Vector2) -> GameTile:
	# Use the scene tree's physics space for the query
	var space_state := Engine.get_main_loop().root.get_world_2d().direct_space_state
	var params := PhysicsPointQueryParameters2D.new()
	params.position = world_position
	params.collide_with_areas = true
	params.collide_with_bodies = true

	var results := space_state.intersect_point(params, 32)
	if results.is_empty():
		return null

	var visible_tile: GameTile = null
	var lowest_xy: float = INF

	for result in results:
		var collider = result["collider"]
		# Walk up to the GameTile node — the Area2D is a child of the GameTile
		var gt: GameTile = null
		if collider is GameTile:
			gt = collider
		elif collider.get_parent() is GameTile:
			gt = collider.get_parent() as GameTile
		else:
			# Try one more level up for Area2D -> CollisionShape2D structure
			var grandparent = collider.get_parent().get_parent() if collider.get_parent() else null
			if grandparent is GameTile:
				gt = grandparent as GameTile

		if gt == null:
			continue

		var combined: float = gt.cell_position_x + gt.cell_position_y
		if combined < lowest_xy:
			visible_tile = gt
			lowest_xy = combined

	return visible_tile


## Movement pathfinding for non-flying/non-teleporting units.
##
## Rules:
## - Can jump up/down adjacent tiles up to max_jump_height
## - When leaping horizontally, destination and all tiles between must be lower than start
## - Inaccessible tiles and empty space can be leapt over
## - Can leap horizontally AND jump down simultaneously
## - CANNOT leap horizontally and jump UP simultaneously
## - Cannot share space or pass through opposing units (unless bypass_opposing_units)
## - CAN leap over opposing units if enough clearance (CHARACTER_SPRITE_GAME_HEIGHT)
## - Water treated as solid unless avoid_water is true
## - Movement cost from the tile being LEFT, not entered
## - Leaping overrides per-tile cost for every tile leapt over
##
## Returns: Dictionary mapping destination GameTile -> preceding GameTile.
## Origin tile maps to null to mark it as the starting point.
static func get_destination_game_tiles(
	game_tile_dictionary: Dictionary,
	origin_coords: Vector2i,
	max_distance: int,
	max_jump_height: int,
	max_leap_width: int,
	bypass_opposing_units: bool = false,
	avoid_water: bool = false
) -> Dictionary:
	var finalized_destinations: Dictionary = {}

	# Get origin character's team for opposing-unit checks
	var origin_tile: GameTile = game_tile_dictionary[origin_coords]
	var origin_character_team: int = origin_tile.occupying_character.get("team")

	# Frontiers: index = total movement cost, value = dict of {destination_coords: previous_coords}
	var frontiers: Array[Dictionary] = []
	for i in range(max_distance + 1):
		frontiers.append({})

	frontiers[0][origin_coords] = origin_coords

	# BFS by movement cost
	for current_distance in range(max_distance + 1):
		for travel_key in frontiers[current_distance]:
			var travel_value = frontiers[current_distance][travel_key]

			# Skip if already finalized
			if finalized_destinations.has(game_tile_dictionary[travel_key]):
				continue
			finalized_destinations[game_tile_dictionary[travel_key]] = game_tile_dictionary[travel_value]

			var current_gt: GameTile = game_tile_dictionary[travel_key]
			var move_cost: int = current_gt.movement_cost
			var origin_height_max: int = current_gt.cell_position_z
			var origin_height_min: int = current_gt.cell_position_z - current_gt.incline_game_height

			# 4 cardinal directions
			for direction in range(4):
				for new_distance in range(1, max_leap_width + 2):
					# Check if max distance exceeded
					if current_distance + (new_distance * move_cost) > max_distance:
						break

					var new_coords: Vector2i
					match direction:
						0: new_coords = Vector2i(travel_key.x + new_distance, travel_key.y)
						1: new_coords = Vector2i(travel_key.x - new_distance, travel_key.y)
						2: new_coords = Vector2i(travel_key.x, travel_key.y + new_distance)
						3: new_coords = Vector2i(travel_key.x, travel_key.y - new_distance)

					if not game_tile_dictionary.has(new_coords):
						continue

					var new_gt: GameTile = game_tile_dictionary[new_coords]
					var new_height_max: int = new_gt.cell_position_z
					var new_height_min: int = new_gt.cell_position_z - new_gt.incline_game_height

					# Check for opposing character blocking
					var opposed_character_blocking := false
					if not bypass_opposing_units and new_gt.occupying_character != null:
						var occupied_team: int = new_gt.occupying_character.get("team")
						var origin_is_enemy: bool = (origin_character_team == CharacterGameData.Team.ENEMY)
						var occupied_is_enemy: bool = (occupied_team == CharacterGameData.Team.ENEMY)

						if (not occupied_is_enemy and origin_is_enemy) or \
						   (occupied_is_enemy and not origin_is_enemy):
							opposed_character_blocking = true
							new_height_max += Constants.CHARACTER_SPRITE_GAME_HEIGHT
							new_height_min += Constants.CHARACTER_SPRITE_GAME_HEIGHT

					var jump_beyond_invalid := false
					# If higher than starting tile at any point in horizontal leap
					if origin_height_min < new_height_max:
						if new_distance > 1 or \
						   origin_height_max + max_jump_height < new_height_min:
							break
						jump_beyond_invalid = true

					# Additional validation
					if finalized_destinations.has(game_tile_dictionary[new_coords]) \
						or new_gt.inaccessible \
						or (avoid_water and new_gt.water) \
						or opposed_character_blocking \
						or (origin_height_min - max_jump_height > new_height_max):
						if jump_beyond_invalid:
							break
						else:
							continue

					# Add to frontier at the appropriate cost level
					frontiers[current_distance + (new_distance * move_cost)][new_coords] = travel_key

					if jump_beyond_invalid:
						break

	# Mark origin tile's source as null so it can be recognized as starting point
	finalized_destinations[game_tile_dictionary[origin_coords]] = null
	return finalized_destinations


## Highlight a GameTile with the given color
static func highlight_game_tile(game_tile: GameTile, color: Color) -> void:
	game_tile.highlight(color)


## Remove highlight from a GameTile
static func unhighlight_game_tile(game_tile: GameTile) -> void:
	game_tile.unhighlight()
