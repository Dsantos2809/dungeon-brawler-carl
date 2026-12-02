class_name Collectible
extends Area2D

const GRAVITY := 600.0

@export var damage : int
@export var speed : float
@export var knockback_intensity : float
@export var type : Type

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var collectible_sprite: Sprite2D = $CollectibleSprite
@onready var damage_emmiter: Area2D = $DamageEmmiter

enum Type {KNIFE, GUN, FOOD}

enum State {FALL, GROUNDED, FLY}

var anim_map := {
	State.FALL: "fall",
	State.FLY: "fly",
	State.GROUNDED: "grounded",
}

var direction := Vector2.ZERO
var velocity := Vector2.ZERO
var height := 0.0
var height_speed := 0.0 
var state = State.FALL

func _ready() -> void:
	height_speed = knockback_intensity
	if state == State.FLY:
		velocity = direction * speed
	damage_emmiter.area_entered.connect(on_emit_damage.bind())
	damage_emmiter.body_exited.connect(on_exit_screen.bind())
	damage_emmiter.position = Vector2.UP * height
	damage_emmiter.monitoring = state == State.FLY


func _process(delta: float) -> void:
	handle_fall(delta)
	handle_animations()
	collectible_sprite.flip_h = velocity.x < 0
	collectible_sprite.position = Vector2.UP * height
	position += velocity * delta

func handle_animations() -> void:
	animation_player.play(anim_map[state])
	
func handle_fall(delta : float) -> void:
	if state == State.FALL:
		height += height_speed * delta
		if height < 0:
			height = 0
			state = State.GROUNDED
		else:
			height_speed -= GRAVITY * delta

func on_emit_damage(receiver: DamageReceiver) -> void:
	receiver.damage_received.emit(damage, direction, DamageReceiver.HitType.KNOCKDOWN)
	queue_free()

func on_exit_screen(_wall: AnimatableBody2D) -> void:
	queue_free()
