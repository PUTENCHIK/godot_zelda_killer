extends Node2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

@export var destination: String = ""
@export var is_enabled: bool = false

var entered: bool = false
var opened: bool = false

signal fruit_taken

func _ready() -> void:
	fruit_taken.connect(_on_fruit_taken)

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("action") and entered and not opened and is_enabled:
		opened = true
		sprite.play("open")
		await sprite.animation_finished
		if destination:
			GameWorld._load_level(destination)

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		entered = true

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		if opened:
			sprite.play("close")
		entered = false
		opened = false

func _on_fruit_taken():
	is_enabled = true
