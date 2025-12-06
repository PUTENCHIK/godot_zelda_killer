extends CharacterBody2D

enum State {IDLE, WALK}
const SPEED: float = 100.0

@onready var animation_player: AnimationPlayer = $AnimationPlayer

var current_state: State = State.IDLE

func handle_idle():
	animation_player.play("RESET")
	var direction = Input.get_vector("left", "right", "up", "down")
	if direction != Vector2.ZERO:
		current_state = State.WALK

func handle_walk():
	var direction = Input.get_vector("left", "right", "up", "down")
	if direction == Vector2.ZERO:
		current_state = State.IDLE
	direction = direction.normalized()
	velocity = direction * SPEED
	if direction == Vector2.DOWN:
		animation_player.play("down")
	elif direction == Vector2.UP:
		animation_player.play("up")
	elif direction == Vector2.RIGHT:
		animation_player.play("right")
	elif direction == Vector2.LEFT:
		animation_player.play("left")
	
	velocity = direction * SPEED

func _physics_process(delta: float) -> void:
	match current_state:
		State.IDLE:
			handle_idle()
		State.WALK:
			handle_walk()
	
	move_and_slide()
