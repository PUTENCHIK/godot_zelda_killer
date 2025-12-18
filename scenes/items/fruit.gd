extends Node2D

var entered: bool = false

signal taken

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("action") and entered:
		taken.emit()
		queue_free()

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		entered = true

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		entered = false
