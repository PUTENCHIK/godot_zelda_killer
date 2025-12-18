extends Node2D

enum RandomType {Random, Perlin}

@export var size: Vector2i = Vector2i(10, 10)
@export var random_type: RandomType = RandomType.Random

@onready var water: TileMapLayer = $World/Water
@onready var ground: TileMapLayer = $World/Ground
@onready var trees: TileMapLayer = $World/Trees
@onready var bridges: TileMapLayer = $World/Bridges

var water_tiles = {
	"collision": Vector2i(0, 0),
	"bridge": Vector2i(1, 0),
}

var ground_tiles = {
	"ground": Vector2i(1, 1),
}

var tree_tiles = {
	"small_tree": Vector2i(0, 0),
	"big_tree": Vector2i(1, 0),
	"apple_tree": Vector2i(3, 0),
}

var bridge_tiles = {
	"v_start": Vector2i(1, 0),
	"v_middle": Vector2i(1, 1),
	"v_end": Vector2i(1, 2),
	"h_start": Vector2i(2, 1),
	"h_middle": Vector2i(3, 1),
	"h_end": Vector2i(4, 1),
}

func _ready() -> void:
	for x in range(-1, size.x+1):
		water.set_cell(Vector2i(x, -1), 0, water_tiles["collision"])
		water.set_cell(Vector2i(x, size.y), 0, water_tiles["collision"])
	for y in range(-1, size.y):
		water.set_cell(Vector2i(-1, y), 0, water_tiles["collision"])
		water.set_cell(Vector2i(size.x, y), 0, water_tiles["collision"])
	
	match random_type:
		RandomType.Random:
			_random()
		RandomType.Perlin:
			_perlin()
	
func _random():
	var tree_types: Array = tree_tiles.keys()
	for x in size.x:
		for y in size.y:
			var tile = Vector2i(-1, -1)
			var tile_pos = Vector2i(x, y)
			if randf() < 0.8:
				tile = ground_tiles["ground"]
			if tile != Vector2i(-1, -1):
				ground.set_cell(tile_pos, 0, tile)
				if randf() < 0.1:
					var tree_type: int = randi_range(0, tree_tiles.size()-1)
					trees.set_cell(tile_pos, 0, tree_tiles[tree_types[tree_type]])
			else:
				water.set_cell(tile_pos, 0, water_tiles["collision"])

func zero_like(size: Vector2i) -> Array[Array]:
	var map: Array[Array]
	for y in size.y:
		map.append([])
		map[y].resize(size.x)
		for x in size.x:
			map[y][x] = 0
	return map

func _perlin():
	var noise = FastNoiseLite.new()
	noise.frequency = 0.05
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 3
	noise.fractal_lacunarity = 2
	noise.fractal_gain = 2
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	
	var map = zero_like(size)
	
	for x in size.x:
		for y in size.y:
			var val = noise.get_noise_2d(x, y)
			if val > 0:
				map[y][x] = 1
	
	var labeled = label(map)
	var islands_count = delete_small_islands(labeled, 8)
	
	for x in size.x:
		for y in size.y:
			var tile_pos = Vector2i(x, y)
			if labeled[y][x] > 0:
				ground.set_cell(tile_pos, 0, ground_tiles["ground"])
			else:
				water.set_cell(tile_pos, 0, water_tiles["collision"])
	build_bridges(labeled, islands_count)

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

func delete_small_islands(labeled: Array[Array], area: int = 4) -> int:
	var counts = {}
	for y in size.y:
		for x in size.x:
			var lbl = labeled[y][x]
			if lbl != 0:
				if lbl not in counts:
					counts[lbl] = 1
				else:
					counts[lbl] += 1
	
	var deleted = 0
	for y in size.y:
		for x in size.x:
			var lbl = labeled[y][x]
			if lbl != 0:
				if counts[lbl] <= area:
					labeled[y][x] = 0
	return counts.keys().max() - deleted

func distance(p1: Vector2i, p2: Vector2i) -> float:
	return ((p2.x-p1.x)**2 + (p2.y-p1.y)**2)**0.5

func link_island(
	island: int,
	all_bridges: Array,
	linked_inslands: Array,
	queue: Array
):
	if island not in linked_inslands:
		linked_inslands.append(island)
	for bridge in all_bridges:
		if bridge.i1 == island and bridge.i2 not in linked_inslands or \
			bridge.i2 == island and bridge.i1 not in linked_inslands:
			queue.append(bridge)
	queue.sort_custom(func(a, b): return a.dist < b.dist)

func build_bridges(labeled: Array[Array], islands_count: int):
	var dict_bridges = {}
	var dict_distances = {}
	
	for start_y in size.y:
		for start_x in size.x:
			var start = labeled[start_y][start_x]
			if start > 0:
				for end_y in range(start_y, size.y):
					for end_x in range(start_x, size.x):
						var end = labeled[end_y][end_x]
						if end > 0 and start != end and (start_x == end_x or start_y == end_y):
							var p1 = Vector2i(start_x, start_y)
							var p2 = Vector2i(end_x, end_y)
							var bridge = [min(start, end), max(start, end)]
							var dist = distance(p1, p2)
							if bridge not in dict_bridges:
								dict_bridges[bridge] = [p1, p2]
								dict_distances[bridge] = dist
							else:
								var old_dist = dict_distances[bridge]
								if dist < old_dist:
									dict_bridges[bridge] = [p1, p2]
									dict_distances[bridge] = dist
	
	var all_bridges = []
	for bridge in dict_bridges:
		all_bridges.append({
			"i1": bridge[0],
			"i2": bridge[1],
			"dist": dict_distances[bridge],
			"start": dict_bridges[bridge][0],
			"end": dict_bridges[bridge][1],
		})
	
	all_bridges.sort_custom(func(a, b): return a.dist < b.dist)
	
	var linked_inslands = []
	var linked_bridges = []
	var queue = []
	
	link_island(all_bridges[0].i1, all_bridges, linked_inslands, queue)
	
	while len(linked_inslands) < islands_count:
		if len(queue) == 0:
			break
		var nearest = queue[0]
		queue.remove_at(0)
		if nearest.i2 not in linked_inslands:
			linked_bridges.append(nearest)
			link_island(nearest.i2, all_bridges, linked_inslands, queue)
		elif nearest.i1 not in linked_inslands:
			linked_bridges.append(nearest)
			link_island(nearest.i1, all_bridges, linked_inslands, queue)
		
	for bridge in linked_bridges:
		if bridge.start.x == bridge.end.x:
			bridges.set_cell(bridge.start, 0, bridge_tiles["v_start"])
			for y in range(bridge.start.y+1, bridge.end.y):
				var pos = Vector2i(bridge.start.x, y)
				bridges.set_cell(pos, 0, bridge_tiles["v_middle"])
				water.set_cell(pos, 0, water_tiles["bridge"])
				
			bridges.set_cell(bridge.end, 0, bridge_tiles["v_end"])
		elif bridge.start.y == bridge.end.y:
			bridges.set_cell(bridge.start, 0, bridge_tiles["h_start"])
			for x in range(bridge.start.x+1, bridge.end.x):
				var pos = Vector2i(x, bridge.start.y)
				bridges.set_cell(pos, 0, bridge_tiles["h_middle"])
				water.set_cell(pos, 0, water_tiles["bridge"])
				
			bridges.set_cell(bridge.end, 0, bridge_tiles["h_end"])
		else:
			print("[ERROR] Cannot build not orthogonal bridge: ", bridge)

func _place_character(character: CharacterBody2D):
	while true:
		var x = randi_range(0, size.x)
		var y = randi_range(0, size.y)
		var pos = Vector2i(x, y)
		
		var tile = ground.get_cell_atlas_coords(pos)
		if tile != Vector2i(-1, -1):
			character.global_position = ground.map_to_local(pos)
			break
