class_name Character

extends CharacterBody2D

const GRAVITY := 600.0

@export var health : int
@export var damage : int
@export var jump_intensity : float
@export var speed : float
@export var knockback_intensity : float
@export var knockdown_intensity : float
@export var duration_grounded : float

@onready var animation_player := $AnimationPlayer
@onready var character_sprite := $characterSprite
@onready var damage_emmiter:= $DamageEmmiter
@onready var damage_receiver: DamageReceiver = $DamageReceiver
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D


enum State {IDLE, WALK, ATTACK, TAKEOFF, JUMP, LAND, JUMPKICK, HURT, FALL, GROUNDED}

var anim_map : = {
	State.IDLE : "idle",
	State.WALK : "walk",
	State.ATTACK : "punch",
	State.TAKEOFF : "take_off",
	State.JUMP : "jump",
	State.LAND : "landing",
	State.JUMPKICK : "jumpkick",
	State.HURT : "hurt",
	State.FALL : "fall",
	State.GROUNDED : "grounded",
}

var current_health := 0
var height := 0.0
var height_speed := 0.0
var state = State.IDLE
var time_since_grounded := Time.get_ticks_msec()

func _ready() -> void:
	damage_emmiter.area_entered.connect(on_emit_damage.bind())
	damage_receiver.damage_received.connect(on_received_damage.bind())
	current_health = health

func _process(delta: float) -> void:
	input()
	movement()
	animation()
	handle_air_time(delta)
	handle_grounded()
	flip()
	character_sprite.position = Vector2.UP * height
	collision_shape_2d.disabled = state == State.GROUNDED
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
	if animation_player.has_animation(anim_map[state]):
		animation_player.play(anim_map[state])

func flip() -> void:
	if velocity.x > 0 :
		character_sprite.flip_h = false
		damage_emmiter.scale.x = 1
	elif velocity.x < 0:
		character_sprite.flip_h = true
		damage_emmiter.scale.x = -1

func can_attack() -> bool:
	return state == State.IDLE or state == State.WALK
	
func can_move() -> bool:
	return state == State.IDLE or state == State.WALK

func can_jump() -> bool:
	return state == State.IDLE or state == State.WALK

func can_jumpkick() -> bool: 
	return state == State.JUMP
	
func on_action_complete() -> void:
	state = State.IDLE
	
func on_takeoff_complete() -> void:
	state = State.JUMP
	height_speed = jump_intensity
	
func on_land_complete() -> void:
	state = State.IDLE
	
func on_received_damage(damage_received : int, direction: Vector2, hit_type : DamageReceiver.HitType) -> void:
	current_health = clamp(current_health - damage_received, 0, health)
	if current_health == 0 or hit_type == DamageReceiver.HitType.KNOCKDOWN:
		state = State.FALL
		height_speed = knockdown_intensity 
	else:
		state = State.HURT
	velocity = direction * knockback_intensity

func on_emit_damage(receiver: DamageReceiver) -> void:
	var hit_type := DamageReceiver.HitType.NORMAL
	var direction := Vector2.LEFT if receiver.global_position.x < global_position.x else Vector2.RIGHT
	if state == State.JUMPKICK: hit_type = DamageReceiver.HitType.KNOCKDOWN
	receiver.damage_received.emit(damage, direction, hit_type)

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
		state = State.LAND
