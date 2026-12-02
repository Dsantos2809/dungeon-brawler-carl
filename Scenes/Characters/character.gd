class_name Character

extends CharacterBody2D

const GRAVITY := 600.0

@export var can_respawn : bool
@export var can_respawn_knife : bool
@export var health : int
@export var damage : int
@export var jump_intensity : float
@export var speed : float
@export var knockback_intensity : float
@export var knockdown_intensity : float
@export var duration_grounded : float
@export var power_damage : int
@export var flight_speed : float
@export var has_knife : bool
@export var duration_until_knife_respawns : int

@onready var animation_player := $AnimationPlayer
@onready var character_sprite := $characterSprite
@onready var damage_emmiter:= $DamageEmmiter
@onready var damage_receiver: DamageReceiver = $DamageReceiver
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var collateral_damage_emitter: Area2D = $CollateralDamageEmitter
@onready var knife_sprite: Sprite2D = $KnifeSprite
@onready var projectile_aim: RayCast2D = $ProjectileAim
@onready var collectible_sensor: Area2D = $CollectibleSensor
@onready var weapon_position: Node2D = $KnifeSprite/WeaponPosition


enum State {IDLE, WALK, ATTACK, TAKEOFF, JUMP, LAND, JUMPKICK, HURT, FALL, GROUNDED, DEATH, FLY, PREP, THROW, PICKUP}

var anim_attacks := []

var anim_map : Dictionary = {
	State.IDLE : "idle",
	State.WALK : "walk",
	State.TAKEOFF : "take_off",
	State.JUMP : "jump",
	State.LAND : "landing",
	State.JUMPKICK : "jumpkick",
	State.HURT : "hurt",
	State.FALL : "fall",
	State.GROUNDED : "grounded",
	State.DEATH : "grounded",
	State.FLY : "fly",
	State.PREP : "idle",
	State.THROW : "throw",
	State.PICKUP : "pickup",
}

var combo_index := 0
var current_health := 0
var height := 0.0
var height_speed := 0.0
var state = State.IDLE
var time_since_grounded := Time.get_ticks_msec()
var is_last_hit_successful := false
var heading := Vector2.RIGHT
var time_since_knife_dismiss := Time.get_ticks_msec()

func _ready() -> void:
	damage_emmiter.area_entered.connect(on_emit_damage.bind())
	damage_receiver.damage_received.connect(on_received_damage.bind())
	collateral_damage_emitter.area_entered.connect(on_emit_collateral_damage.bind())
	collateral_damage_emitter.body_entered.connect(on_wall_hit.bind())
	current_health = health

func _process(delta: float) -> void:
	input()
	movement()
	animation()
	handle_air_time(delta)
	handle_grounded()
	handle_death(delta)
	handle_prep_attack()
	handle_knife_respawns()
	set_heading()
	flip()
	knife_sprite.visible = has_knife
	character_sprite.position = Vector2.UP * height
	knife_sprite.position = Vector2.UP * height
	collision_shape_2d.disabled = is_collision_enabled()
	damage_emmiter.monitoring = is_attacking()
	damage_receiver.monitorable = can_get_hurt()
	move_and_slide()

func movement():
	if can_move():
		if velocity.length() == 0:
			state = State.IDLE
		else:
			state = State.WALK

func input() -> void:
	pass
	
func animation() -> void:
	if state == State.ATTACK:
		animation_player.play(anim_attacks[combo_index])
	elif animation_player.has_animation(anim_map[state]):
		animation_player.play(anim_map[state])

func flip() -> void:
	if heading == Vector2.RIGHT :
		character_sprite.flip_h = false
		knife_sprite.scale.x = 1
		damage_emmiter.scale.x = 1
		projectile_aim.scale.x = 1
	else:
		character_sprite.flip_h = true
		knife_sprite.scale.x = -1
		damage_emmiter.scale.x = -1
		projectile_aim.scale.x = -1

func can_attack() -> bool:
	return state == State.IDLE or state == State.WALK
	
func can_move() -> bool:
	return state == State.IDLE or state == State.WALK

func can_jump() -> bool:
	return state == State.IDLE or state == State.WALK

func can_jumpkick() -> bool: 
	return state == State.JUMP

func can_get_hurt() -> bool:
	return [State.IDLE, State.WALK, State.ATTACK, State.TAKEOFF, State.LAND, State.PREP].has(state)
	
func can_pickup_collectible() -> bool:
	var collectible_areas := collectible_sensor.get_overlapping_areas()
	if collectible_areas.size() == 0:
		return false
	var collectible : Collectible = collectible_areas[0]
	if collectible.type == Collectible.Type.KNIFE and not has_knife:
		return true
	else: 
		return false
		
func on_action_complete() -> void:
	state = State.IDLE
	
func on_takeoff_complete() -> void:
	state = State.JUMP
	height_speed = jump_intensity
	
func on_land_complete() -> void:
	state = State.IDLE
	
func on_received_damage(damage_received : int, direction: Vector2, hit_type : DamageReceiver.HitType) -> void:
	if can_get_hurt():	
		can_respawn_knife = false
		if has_knife: 
			has_knife = false
			time_since_knife_dismiss = Time.get_ticks_msec()
		current_health = clamp(current_health - damage_received, 0, health)
		if current_health == 0 or hit_type == DamageReceiver.HitType.KNOCKDOWN:
			state = State.FALL
			height_speed = knockdown_intensity 
			velocity = direction * knockback_intensity
		elif hit_type == DamageReceiver.HitType.POWER:
			state = State.FLY
			velocity = direction * flight_speed
		else:
			state = State.HURT
			velocity = direction * knockback_intensity

func on_emit_damage(receiver: DamageReceiver) -> void:
	var hit_type := DamageReceiver.HitType.NORMAL
	var direction := Vector2.LEFT if receiver.global_position.x < global_position.x else Vector2.RIGHT
	var current_damage = damage
	if state == State.JUMPKICK: hit_type = DamageReceiver.HitType.KNOCKDOWN
	if combo_index == anim_attacks.size() - 1:
		hit_type = DamageReceiver.HitType.POWER
		current_damage = power_damage
	receiver.damage_received.emit(current_damage, direction, hit_type)
	is_last_hit_successful = true
	
func on_throw_complete() -> void:
	state = State.IDLE
	has_knife = false
	var knife_global_position:= Vector2(weapon_position.global_position.x, global_position.y)
	var knife_height := -weapon_position.position.y
	EntityManager.spawn_collectible.emit(Collectible.Type.KNIFE, Collectible.State.FLY, knife_global_position, heading, knife_height)
	
func on_pickup_complete() -> void:
	state = State.IDLE
	pickup_collectible()

func handle_air_time(delta : float) -> void:
	if [State.JUMP, State.JUMPKICK, State.FALL].has(state):
		height += height_speed * delta
		if height < 0:
			height = 0
			if state == State.FALL:
				state = State.GROUNDED
				time_since_grounded = Time.get_ticks_msec()
			else:
				state = State.LAND
			velocity = Vector2.ZERO
		else: 
			height_speed -= GRAVITY * delta

func handle_grounded() -> void:
	if state == State.GROUNDED and (Time.get_ticks_msec() - time_since_grounded) > duration_grounded:
		if current_health == 0:
			state = State.DEATH
		else:
			state = State.LAND

func handle_death(delta : float) -> void:
	if state == State.DEATH and not can_respawn:
		modulate.a -= delta / 2.0
		if modulate.a <= 0:
			queue_free()

func is_collision_enabled() -> bool:
	return [State.GROUNDED, State.DEATH, State.FLY].has(state)
	
func is_attacking() -> bool:
	return [State.ATTACK, State.JUMPKICK].has(state)

func on_emit_collateral_damage(receiver: DamageReceiver) -> void:
	if receiver != damage_receiver:
		var direction := Vector2.LEFT if receiver.global_position.x < global_position.x else Vector2.RIGHT
		receiver.damage_received.emit(0, direction, DamageReceiver.HitType.KNOCKDOWN)
	
func on_wall_hit(_wall : AnimatableBody2D) -> void:
	state = State.FALL
	height_speed = knockback_intensity
	velocity = -velocity / 2.0

func set_heading() -> void:
	pass

func handle_prep_attack() -> void:
	pass

func handle_knife_respawns() -> void:
	if can_respawn_knife and not has_knife and (Time.get_ticks_msec() - time_since_knife_dismiss > duration_until_knife_respawns):
		has_knife = true

func pickup_collectible() -> void:
	if can_pickup_collectible():
		var collectible_areas := collectible_sensor.get_overlapping_areas()
		var collectible : Collectible = collectible_areas[0]
		if collectible.type == Collectible.Type.KNIFE and not has_knife:
			has_knife = true
		collectible.queue_free()
