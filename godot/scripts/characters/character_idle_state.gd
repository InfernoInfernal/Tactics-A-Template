## Idle state that characters assume when not doing anything else.
class_name CharacterIdleState
extends CharacterBaseState

func start(state_manager) -> void:
	CharacterFunctions.change_animation_state(Constants.ANIM_IDLE, state_manager.character_data)
	state_manager.character_data.animator_state = Constants.ANIM_IDLE

func update(_state_manager, _delta: float) -> void:
	pass
