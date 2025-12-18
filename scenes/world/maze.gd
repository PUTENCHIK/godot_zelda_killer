extends Node2D

@export var complexity: float = 0.6
@export var density: float = 0.8
@export var size: Vector2i = Vector2i(50, 50)

@onready var spawn: Marker2D = $Spawn
@onready var water: TileMapLayer = $World/Water
@onready var ground: TileMapLayer = $World/Ground
@onready var teleport: Node2D = $Teleport
@onready var fruit: Node2D = $Fruit

var map: Array = []

func _get_random_pos(
	coords: Array,
	limit_min: Vector2 = Vector2(),
	limit_max: Vector2 = Vector2(0.5, 0.5)
) -> Vector2i:
	if limit_min.x >= limit_max.x or limit_min.y >= limit_max.y:
		print("[ERROR] Limit Min and limit Max are set incorrectly")
		return Vector2i()
	var min_x = floor(size.x * limit_min.x)
	var min_y = floor(size.y * limit_min.y)
	var max_x = floor(size.x * limit_max.x)
	var max_y = floor(size.y * limit_max.y)
	while true:
		var pos_tile = coords.pick_random()
		var pos = Vector2i(pos_tile[0], pos_tile[1])
		var tile = ground.get_cell_atlas_coords(pos)
		var tilemap_size = ground.get_used_rect().size
		if tile != Vector2i(-1, -1):
			if ((pos.x >= min_x and pos.x <= max_x or
				pos.x <= tilemap_size.x - min_x and pos.x >= tilemap_size.x + max_x) and 
				(pos.y >= min_y and pos.y <= max_y or
				pos.y <= tilemap_size.y - min_y and pos.y >= tilemap_size.y + max_y)):
					return ground.map_to_local(pos)
	return Vector2i()

func _place_character(character: CharacterBody2D):
	var labeled_map = label(map)
	var labels = {}
	for y in size.y:
		for x in size.x:
			var value = labeled_map[y][x]
			if value not in labels:
				labels[value] = [[x, y]]
			else:
				labels[value].append([x, y])
	
	var place_label = 0
	var place_count = 0
	for label_ in labels:
		if len(labels[label_]) > place_count:
			place_count = len(labels[label_])
			place_label = label_
	
	character.global_position = _get_random_pos(
		labels[place_label],
		Vector2(0.4, 0.4)
	)
	teleport.global_position = _get_random_pos(
		labels[place_label],
		Vector2(0.2, 0.2),
		Vector2(0.4, 0.4)
	)
	fruit.global_position = _get_random_pos(
		labels[place_label],
		Vector2(),
		Vector2(0.1, 0.1),
	)

func _ready():
	fruit.taken.connect(_on_fruit_taken)
	if not size.x % 2:
		size.x += 1
	if not size.y % 2:
		size.y += 1
	map = _get_map()
	_draw_map()

func _draw_map():
	for y in size.y:
		for x in size.x:
			if map[y][x] == 0:
				ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 1))
			else:
				water.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))

func neighbours(pos: Vector2i) -> Array[Vector2i]:
	return [Vector2i(pos.x, pos.y-1), Vector2i(pos.x-1, pos.y),
		Vector2i(pos.x, pos.y+1), Vector2i(pos.x+1, pos.y)]

func fill(array: Array[Array], pos: Vector2i, lbl: int):
	for n in neighbours(pos):
		if n.x >= 0 and n.x < size.x and n.y >= 0 and n.y < size.y and array[n.y][n.x] == -1:
			array[n.y][n.x] = lbl
			fill(array, n, lbl)

func label(resource: Array[Array]) -> Array[Array]:
	var labeled = resource.duplicate_deep()
	var lbl = 1
	for y in size.y:
		for x in size.x:
			if labeled[y][x] == 1:
				labeled[y][x] = -1
	
	for y in size.y:
		for x in size.x:
			if labeled[y][x] == -1:
				labeled[y][x] = lbl
				fill(labeled, Vector2i(x, y), lbl)
				lbl += 1
	
	return labeled

func _get_map() -> Array[Array]:
	var arr: Array[Array] = []
	for y in size.y:
		arr.append([])
		arr[y].resize(size.x)
		for x in size.x:
			arr[y][x] = 0
	
	var scaled_density = floor(density * (floor(size.x/2)) * floor(size.y/2))
	var scaled_complexity = floor(5 * complexity * (size.x + size.y))
	
	for i in scaled_density:
		var x = randi_range(0, floor(size.x / 2)) * 2 + 1
		var y = randi_range(0, floor(size.y / 2)) * 2 + 1
		if x < size.x and y < size.y:
			arr[y][x] = 1
			for j in scaled_complexity:
				var nbrs = []
				if x > 2:
					nbrs.append([y, x-2])
				if y > 2:
					nbrs.append([y-2, x])
				if x < size.x - 2:
					nbrs.append([y, x+2])
				if y < size.y - 2:
					nbrs.append([y+2, x])
				
				if nbrs.size() > 0:
					var neighbour = nbrs[randi_range(0, nbrs.size()-1)]
					var yn = neighbour[0]
					var xn = neighbour[1]
					if arr[yn][xn] == 0:
						arr[yn][xn] = 1
						arr[yn + floor((y-yn) / 2)][xn + floor((x-xn) / 2)] = 1
						x = xn
						y = yn
	
	return arr

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_LEFT:
			var mouse_pos = get_global_mouse_position()
			var tile_pos = ground.local_to_map(mouse_pos)
			var tile = ground.get_cell_atlas_coords(tile_pos)
			if tile != Vector2i(-1, -1):
				var nav = get_world_2d().navigation_map
				var character_pos = GameWorld.player.global_position
				var path = NavigationServer2D.map_get_path(nav, character_pos,
					mouse_pos, true)
				var new_path = []
				for p in path:
					new_path.append(ground.map_to_local(ground.local_to_map(p)))
				
				#GameWorld.player.set_path(new_path)

func _on_fruit_taken():
	teleport.fruit_taken.emit()
