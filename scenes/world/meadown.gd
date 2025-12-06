extends Node2D

@onready var spawn: Marker2D = $Spawn

func _place_character(character: CharacterBody2D):
	character.global_position = spawn.global_position
