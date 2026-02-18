## Component of a Character node that stores all relevant game data.
## Attach to a CharacterBody2D or Node2D representing a character.
class_name CharacterGameData
extends Node

## Direction the character is facing from the camera's perspective
enum DirectionFacing {
	FRONT_LEFT,
	FRONT_RIGHT,
	BACK_LEFT,
	BACK_RIGHT,
}

## Unit allegiance
enum Team {
	PLAYER,
	ENEMY,
	ALLY,
}

@export_group("Graphic References")

## The sprite renderer for the character
@export var character_sprite: Sprite2D

## The AnimationPlayer driving character animations
@export var character_animator: AnimationPlayer

## SpriteFrames or separate textures for front/back facing
## In Godot we swap the SpriteFrames on an AnimatedSprite2D,
## or swap textures. Using separate sprite sheets here.
@export var front_sprite_frames: SpriteFrames
@export var back_sprite_frames: SpriteFrames

## Animation curve for leaping arcs (use a Godot Curve resource)
@export var leaping_curve: Curve

@export_group("Character Data")

## Team the character is controlled by
@export var team: Team = Team.PLAYER

## Character direction faced
@export var direction_faced: DirectionFacing = DirectionFacing.FRONT_LEFT

## Current animator state name
var animator_state: StringName = Constants.ANIM_IDLE

## Whether the character can act this turn
@export var character_active: bool = false

## Number of game tiles that can be traversed in one move
@export var movement: int = 4

## Number of game height units that can be jumped up
@export var vertical_jump: int = 2

## Number of game tiles that can be leapt across
@export var horizontal_leap: int = 2
