extends StaticBody2D

@onready var damage_receiver: DamageReceiver = $DamageReceiver
@onready var sprite_2d: Sprite2D = $Sprite2D

@export var knockback_intensity : float

enum State {IDLE, DESTROYED}

const GRAVITY := 600

var height := 0.0
var height_speed := 0.0
var state := State.IDLE
var velocity := Vector2.ZERO
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	damage_receiver.damage_received.connect(on_receive_damage.bind())
	
func _process(delta: float) -> void:
	position += velocity * delta
	sprite_2d.position = Vector2.UP * height * 5
	handle_air_time(delta)
	
func on_receive_damage(_damage: int, direction : Vector2, _hit_type : DamageReceiver.HitType) -> void:
	if state == State.IDLE:
		sprite_2d.frame = 1
		height_speed = knockback_intensity
		state = State.DESTROYED
		velocity = direction * knockback_intensity

func handle_air_time (delta: float) -> void:
	if state == State.DESTROYED:
		modulate.a -= delta
		height += height_speed * delta
		if height < 0:
			height = 0
			queue_free()
		else:
			height_speed -= GRAVITY * delta
