## Base state class for the character state machine.
## All character states extend this.
class_name CharacterBaseState
extends RefCounted

## Called when the state is entered
func start(_state_manager) -> void:
	pass

## Called every frame while this state is active
func update(_state_manager, _delta: float) -> void:
	pass
