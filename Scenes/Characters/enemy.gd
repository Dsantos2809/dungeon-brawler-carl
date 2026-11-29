class_name enemy

extends Character

@export var player : Player

func input() -> void:
	if player and can_move():
		var direction := (player.position - position). normalized()
		velocity = direction * speed
