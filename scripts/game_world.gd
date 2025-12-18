extends Node

@onready var levels = {
	"meadown": "res://scenes/world/meadown.tscn",
	"forest": "res://scenes/world/forest.tscn",
	"maze": "res://scenes/world/maze.tscn"
}

var world: Node2D = null
var player: CharacterBody2D = null
var current_level: Node2D = null

func _set_world(node: Node2D):
	world = node

func _set_player(character: CharacterBody2D):
	player = character

func _load_level(name: String):
	if current_level:
		world.remove_child(current_level)
		current_level.queue_free()
	if name not in levels:
		print("[ERROR] No " + name + " in levels")
		return
	var node: Node2D = load(levels[name]).instantiate()
	current_level = node
	if world:
		world.add_child(current_level)
	if player:
		current_level._place_character(player)
