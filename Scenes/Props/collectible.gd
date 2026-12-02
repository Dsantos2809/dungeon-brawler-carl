class_name Collectible
extends Area2D

const GRAVITY := 600.0

@export var speed : float
@export var knockback_intensity : float
@export var type : Type

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var collectible_sprite: Sprite2D = $CollectibleSprite

enum Type {KNIFE, GUN, FOOD}

enum State {FALL, GROUNDED, FLY}

var anim_map := {
	State.FALL: "fall",
	State.FLY: "fly",
	State.GROUNDED: "grounded",
}

var height := 0.0
var height_speed := 0.0 
var state = State.FALL

func _ready() -> void:
	height_speed = knockback_intensity


func _process(delta: float) -> void:
	handle_fall(delta)
	handle_animations()
	collectible_sprite.position = Vector2.UP * height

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
