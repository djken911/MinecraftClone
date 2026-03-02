extends RefCounted
class_name TerrainGenerator

var height_noise: FastNoiseLite
var cave_noise: FastNoiseLite
var cave_noise_2: FastNoiseLite
var cave_noise_3: FastNoiseLite
var tree_noise: FastNoiseLite
var tree_type_noise: FastNoiseLite
var tree_size_noise: FastNoiseLite
var ore_noise_coal: FastNoiseLite
var ore_noise_iron: FastNoiseLite
var biome_temp_noise: FastNoiseLite
var biome_moisture_noise: FastNoiseLite
var seed_value: int

enum Biome { PLAINS, DESERT, SNOW, FOREST }

const SEA_LEVEL = 32
const TERRAIN_HEIGHT = 20
const BASE_HEIGHT = 30


func _init(p_seed: int = 0) -> void:
	if p_seed == 0:
		seed_value = randi()
	else:
		seed_value = p_seed

	height_noise = FastNoiseLite.new()
	height_noise.seed = seed_value
	height_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	height_noise.frequency = 0.008
	height_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	height_noise.fractal_octaves = 4
	height_noise.fractal_lacunarity = 2.0
	height_noise.fractal_gain = 0.5

	# Worm tunnel noise 1
	cave_noise = FastNoiseLite.new()
	cave_noise.seed = seed_value + 1000
	cave_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	cave_noise.frequency = 0.03
	cave_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	cave_noise.fractal_octaves = 3

	# Worm tunnel noise 2
	cave_noise_2 = FastNoiseLite.new()
	cave_noise_2.seed = seed_value + 1001
	cave_noise_2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	cave_noise_2.frequency = 0.04
	cave_noise_2.fractal_type = FastNoiseLite.FRACTAL_FBM
	cave_noise_2.fractal_octaves = 2

	# Large cavern noise
	cave_noise_3 = FastNoiseLite.new()
	cave_noise_3.seed = seed_value + 1002
	cave_noise_3.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	cave_noise_3.frequency = 0.015
	cave_noise_3.fractal_type = FastNoiseLite.FRACTAL_FBM
	cave_noise_3.fractal_octaves = 2

	tree_noise = FastNoiseLite.new()
	tree_noise.seed = seed_value + 2000
	tree_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	tree_noise.frequency = 0.5

	tree_type_noise = FastNoiseLite.new()
	tree_type_noise.seed = seed_value + 3000
	tree_type_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	tree_type_noise.frequency = 0.02

	tree_size_noise = FastNoiseLite.new()
	tree_size_noise.seed = seed_value + 4000
	tree_size_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	tree_size_noise.frequency = 0.1

	ore_noise_coal = FastNoiseLite.new()
	ore_noise_coal.seed = seed_value + 5000
	ore_noise_coal.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ore_noise_coal.frequency = 0.08
	ore_noise_coal.fractal_type = FastNoiseLite.FRACTAL_FBM
	ore_noise_coal.fractal_octaves = 2

	ore_noise_iron = FastNoiseLite.new()
	ore_noise_iron.seed = seed_value + 6000
	ore_noise_iron.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ore_noise_iron.frequency = 0.08
	ore_noise_iron.fractal_type = FastNoiseLite.FRACTAL_FBM
	ore_noise_iron.fractal_octaves = 2

	biome_temp_noise = FastNoiseLite.new()
	biome_temp_noise.seed = seed_value + 7000
	biome_temp_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	biome_temp_noise.frequency = 0.005
	biome_temp_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	biome_temp_noise.fractal_octaves = 2

	biome_moisture_noise = FastNoiseLite.new()
	biome_moisture_noise.seed = seed_value + 8000
	biome_moisture_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	biome_moisture_noise.frequency = 0.005
	biome_moisture_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	biome_moisture_noise.fractal_octaves = 2


func _get_biome(world_x: int, world_z: int) -> int:
	var temp: float = biome_temp_noise.get_noise_2d(world_x, world_z)
	var moisture: float = biome_moisture_noise.get_noise_2d(world_x, world_z)
	if temp > 0.3:
		return Biome.DESERT
	elif temp < -0.3:
		return Biome.SNOW
	elif moisture > 0.1:
		return Biome.FOREST
	else:
		return Biome.PLAINS


func generate_chunk(chunk) -> void:
	var cx: int = chunk.chunk_position.x * GameSettings.CHUNK_SIZE.x
	var cz: int = chunk.chunk_position.y * GameSettings.CHUNK_SIZE.z
	var size_x: int = GameSettings.CHUNK_SIZE.x
	var size_y: int = GameSettings.CHUNK_SIZE.y
	var size_z: int = GameSettings.CHUNK_SIZE.z

	# First pass: terrain + caves + ores
	for x in range(size_x):
		for z in range(size_z):
			var world_x: int = cx + x
			var world_z: int = cz + z
			var biome: int = _get_biome(world_x, world_z)

			var noise_val: float = height_noise.get_noise_2d(world_x, world_z)
			var base: int = BASE_HEIGHT + (5 if biome == Biome.DESERT else 0)
			var height: int = int(base + noise_val * TERRAIN_HEIGHT)
			height = clampi(height, 1, size_y - 1)

			for y in range(size_y):
				var block_id: int = BlockTypes.Block.AIR

				if y == 0:
					block_id = BlockTypes.Block.BEDROCK
				elif y < height - 4:
					block_id = BlockTypes.Block.STONE
				elif y < height:
					if biome == Biome.DESERT:
						block_id = BlockTypes.Block.SAND
					else:
						block_id = BlockTypes.Block.DIRT
				elif y == height:
					if height <= SEA_LEVEL + 1:
						block_id = BlockTypes.Block.SAND
					else:
						match biome:
							Biome.DESERT:
								block_id = BlockTypes.Block.SAND
							Biome.SNOW:
								block_id = BlockTypes.Block.SNOW_GRASS
							_:
								block_id = BlockTypes.Block.GRASS

				# Cave carving: worm tunnels
				if block_id != BlockTypes.Block.AIR and block_id != BlockTypes.Block.BEDROCK:
					if y > 1 and y < height - 1:
						var cv1: float = cave_noise.get_noise_3d(world_x, y, world_z)
						var cv2: float = cave_noise_2.get_noise_3d(world_x, y, world_z)
						var tunnel: float = cv1 * cv1 + cv2 * cv2
						if tunnel < 0.006:
							block_id = BlockTypes.Block.AIR

						# Large caverns
						var cavern: float = cave_noise_3.get_noise_3d(world_x, y * 2.0, world_z)
						if cavern > 0.55 and y < 30 and block_id != BlockTypes.Block.AIR:
							block_id = BlockTypes.Block.AIR

				# Ore generation (only in stone)
				if block_id == BlockTypes.Block.STONE:
					if y >= 5 and y <= 50:
						var coal_val: float = ore_noise_coal.get_noise_3d(world_x, y, world_z)
						if coal_val > 0.45:
							block_id = BlockTypes.Block.COAL_ORE
					if block_id == BlockTypes.Block.STONE and y >= 5 and y <= 40:
						var iron_val: float = ore_noise_iron.get_noise_3d(world_x, y, world_z)
						if iron_val > 0.52:
							block_id = BlockTypes.Block.IRON_ORE

				# Fill air below sea level with water
				if block_id == BlockTypes.Block.AIR and y <= SEA_LEVEL:
					block_id = BlockTypes.Block.WATER

				chunk.set_block(x, y, z, block_id)

	# Second pass: trees and vegetation (biome-aware)
	for x in range(2, size_x - 2):
		for z in range(2, size_z - 2):
			var world_x: int = cx + x
			var world_z: int = cz + z
			var biome: int = _get_biome(world_x, world_z)
			var tree_val: float = tree_noise.get_noise_2d(world_x, world_z)

			match biome:
				Biome.DESERT:
					if tree_val > 0.55:
						_place_cactus(chunk, x, z, world_x, world_z)
				Biome.SNOW:
					if tree_val > 0.4:
						_place_spruce_tree(chunk, x, z, world_x, world_z)
				Biome.FOREST:
					if tree_val > 0.25:
						var type_val: float = tree_type_noise.get_noise_2d(world_x, world_z)
						if type_val < -0.2:
							_place_birch_tree(chunk, x, z, world_x, world_z)
						elif type_val > 0.6 and x >= 3 and x <= size_x - 4 and z >= 3 and z <= size_z - 4:
							_place_large_oak(chunk, x, z, world_x, world_z)
						else:
							_place_oak_tree(chunk, x, z, world_x, world_z)
				Biome.PLAINS:
					if tree_val > 0.4:
						var type_val: float = tree_type_noise.get_noise_2d(world_x, world_z)
						if type_val < -0.2:
							_place_birch_tree(chunk, x, z, world_x, world_z)
						elif type_val > 0.6 and x >= 3 and x <= size_x - 4 and z >= 3 and z <= size_z - 4:
							_place_large_oak(chunk, x, z, world_x, world_z)
						else:
							_place_oak_tree(chunk, x, z, world_x, world_z)


func _find_surface(chunk, x: int, z: int, surface_block: int) -> int:
	for y in range(GameSettings.CHUNK_SIZE.y - 1, 0, -1):
		if chunk.get_block(x, y, z) == surface_block:
			return y
	return -1


func _place_cactus(chunk, x: int, z: int, world_x: int, world_z: int) -> void:
	var surface_y: int = _find_surface(chunk, x, z, BlockTypes.Block.SAND)
	if surface_y < 0 or surface_y <= SEA_LEVEL + 1:
		return
	var size_val: float = tree_size_noise.get_noise_2d(world_x, world_z)
	var h: int = 1 + int((size_val + 1.0) * 1.0)
	h = clampi(h, 1, 3)
	if surface_y + h >= GameSettings.CHUNK_SIZE.y:
		return
	for y in range(1, h + 1):
		chunk.set_block(x, surface_y + y, z, BlockTypes.Block.CACTUS)


func _place_spruce_tree(chunk, x: int, z: int, world_x: int, world_z: int) -> void:
	var surface_y: int = _find_surface(chunk, x, z, BlockTypes.Block.SNOW_GRASS)
	if surface_y < 0:
		return
	var size_val: float = tree_size_noise.get_noise_2d(world_x, world_z)
	var trunk_height: int = 6 + int((size_val + 1.0) * 2.0)
	trunk_height = clampi(trunk_height, 6, 10)
	if surface_y + trunk_height + 2 >= GameSettings.CHUNK_SIZE.y:
		return

	# Trunk
	for y in range(1, trunk_height + 1):
		chunk.set_block(x, surface_y + y, z, BlockTypes.Block.SPRUCE_LOG)

	# Conical leaves
	var leaf_start: int = surface_y + 3
	var leaf_top: int = surface_y + trunk_height + 1
	for ly in range(leaf_start, leaf_top + 1):
		var progress: float = float(ly - leaf_start) / maxf(float(leaf_top - leaf_start), 1.0)
		var radius: int = int((1.0 - progress) * 3.0)
		radius = clampi(radius, 0, 3)
		if radius == 0:
			if ly == leaf_top and ly < GameSettings.CHUNK_SIZE.y:
				if chunk.get_block(x, ly, z) == BlockTypes.Block.AIR:
					chunk.set_block(x, ly, z, BlockTypes.Block.SPRUCE_LEAVES)
			continue
		for lx in range(-radius, radius + 1):
			for lz in range(-radius, radius + 1):
				if abs(lx) + abs(lz) > radius:
					continue
				var bx: int = x + lx
				var bz: int = z + lz
				if bx >= 0 and bx < GameSettings.CHUNK_SIZE.x and \
				   bz >= 0 and bz < GameSettings.CHUNK_SIZE.z and \
				   ly < GameSettings.CHUNK_SIZE.y:
					if chunk.get_block(bx, ly, bz) == BlockTypes.Block.AIR:
						chunk.set_block(bx, ly, bz, BlockTypes.Block.SPRUCE_LEAVES)


func _place_oak_tree(chunk, x: int, z: int, world_x: int, world_z: int) -> void:
	var surface_y: int = _find_surface(chunk, x, z, BlockTypes.Block.GRASS)
	if surface_y < 0:
		return

	var size_val: float = tree_size_noise.get_noise_2d(world_x, world_z)
	var trunk_height: int = 4 + int((size_val + 1.0) * 1.5)
	trunk_height = clampi(trunk_height, 4, 7)

	if surface_y + trunk_height + 3 >= GameSettings.CHUNK_SIZE.y:
		return

	# Trunk
	for y in range(1, trunk_height + 1):
		chunk.set_block(x, surface_y + y, z, BlockTypes.Block.WOOD_LOG)

	# Leaves
	var leaf_base: int = surface_y + trunk_height - 1
	for ly in range(3):
		var radius: int = 2 if ly < 2 else 1
		for lx in range(-radius, radius + 1):
			for lz in range(-radius, radius + 1):
				# Skip corners randomly for organic look
				if absf(lx) == radius and absf(lz) == radius and ly < 2:
					if (lx + lz + ly) % 2 == 0:
						continue
				var bx: int = x + lx
				var bz: int = z + lz
				var by: int = leaf_base + ly
				if bx >= 0 and bx < GameSettings.CHUNK_SIZE.x and \
				   bz >= 0 and bz < GameSettings.CHUNK_SIZE.z and \
				   by < GameSettings.CHUNK_SIZE.y:
					if chunk.get_block(bx, by, bz) == BlockTypes.Block.AIR:
						chunk.set_block(bx, by, bz, BlockTypes.Block.LEAVES)


func _place_birch_tree(chunk, x: int, z: int, world_x: int, world_z: int) -> void:
	var surface_y: int = _find_surface(chunk, x, z, BlockTypes.Block.GRASS)
	if surface_y < 0:
		return

	var size_val: float = tree_size_noise.get_noise_2d(world_x, world_z)
	var trunk_height: int = 5 + int((size_val + 1.0) * 1.5)
	trunk_height = clampi(trunk_height, 5, 8)

	if surface_y + trunk_height + 3 >= GameSettings.CHUNK_SIZE.y:
		return

	# Trunk (birch log)
	for y in range(1, trunk_height + 1):
		chunk.set_block(x, surface_y + y, z, BlockTypes.Block.BIRCH_LOG)

	# Leaves: thinner canopy (radius 1 for all layers, 3 layers)
	var leaf_base: int = surface_y + trunk_height - 1
	for ly in range(4):
		var radius: int
		if ly < 2:
			radius = 2
		elif ly == 2:
			radius = 1
		else:
			radius = 1
		for lx in range(-radius, radius + 1):
			for lz in range(-radius, radius + 1):
				if absf(lx) == radius and absf(lz) == radius:
					if ly >= 2:
						continue
				var bx: int = x + lx
				var bz: int = z + lz
				var by: int = leaf_base + ly
				if bx >= 0 and bx < GameSettings.CHUNK_SIZE.x and \
				   bz >= 0 and bz < GameSettings.CHUNK_SIZE.z and \
				   by < GameSettings.CHUNK_SIZE.y:
					if chunk.get_block(bx, by, bz) == BlockTypes.Block.AIR:
						chunk.set_block(bx, by, bz, BlockTypes.Block.BIRCH_LEAVES)


func _place_large_oak(chunk, x: int, z: int, world_x: int, world_z: int) -> void:
	var surface_y: int = _find_surface(chunk, x, z, BlockTypes.Block.GRASS)
	if surface_y < 0:
		return

	var size_val: float = tree_size_noise.get_noise_2d(world_x, world_z)
	var trunk_height: int = 6 + int((size_val + 1.0) * 1.5)
	trunk_height = clampi(trunk_height, 6, 9)

	if surface_y + trunk_height + 4 >= GameSettings.CHUNK_SIZE.y:
		return

	# Trunk
	for y in range(1, trunk_height + 1):
		chunk.set_block(x, surface_y + y, z, BlockTypes.Block.WOOD_LOG)

	# Large canopy
	var leaf_base: int = surface_y + trunk_height - 2
	for ly in range(5):
		var radius: int
		if ly < 2:
			radius = 3
		elif ly < 4:
			radius = 2
		else:
			radius = 1
		for lx in range(-radius, radius + 1):
			for lz in range(-radius, radius + 1):
				# Round corners
				if absf(lx) == radius and absf(lz) == radius and radius >= 2:
					continue
				var bx: int = x + lx
				var bz: int = z + lz
				var by: int = leaf_base + ly
				if bx >= 0 and bx < GameSettings.CHUNK_SIZE.x and \
				   bz >= 0 and bz < GameSettings.CHUNK_SIZE.z and \
				   by < GameSettings.CHUNK_SIZE.y:
					if chunk.get_block(bx, by, bz) == BlockTypes.Block.AIR:
						chunk.set_block(bx, by, bz, BlockTypes.Block.LEAVES)
