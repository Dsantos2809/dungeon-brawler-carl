class_name Enemy

extends Character

@export var player : Player

var player_slot : EnemySlot = null

func input() -> void:
	if player and can_move():
		if player_slot == null:
			player_slot = player.reserve_slot(self)
		if player_slot != null:
				var direction := (player_slot.global_position - global_position). normalized()
				if (player_slot.global_position - global_position).length() < 1:
					velocity = Vector2.ZERO
				else:	
					velocity = direction * speed

func on_received_damage(damage_received : int, direction: Vector2, hit_type : DamageReceiver.HitType) -> void:
	super.on_received_damage(damage_received, direction, hit_type)
	if current_health == 0:
		player.free_slot(self)
