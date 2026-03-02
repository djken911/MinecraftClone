extends Node3D

const ChunkScript = preload("res://scripts/world/chunk.gd")
const ChunkMeshBuilderScript = preload("res://scripts/world/chunk_mesh_builder.gd")
const TerrainGeneratorScript = preload("res://scripts/terrain/terrain_generator.gd")
const ChunkDataScript = preload("res://scripts/world/chunk_data.gd")

var chunks: Dictionary = {}
var terrain_generator = null
var block_material: StandardMaterial3D
var water_material: StandardMaterial3D

var _player_chunk_pos: Vector2i = Vector2i(99999, 99999)
var _chunks_to_generate: Array[Vector2i] = []
var _player: CharacterBody3D

# Threading
var _threads: Array[Thread] = []
var _input_mutex: Mutex = Mutex.new()
var _output_mutex: Mutex = Mutex.new()
var _semaphore: Semaphore = Semaphore.new()
var _thread_input_queue: Array = []
var _thread_output_queue: Array = []
var _generating_set: Dictionary = {}
var _threads_running: bool = false

# Deferred border rebuild
var _dirty_chunks: Array[Vector2i] = []
var _dirty_set: Dictionary = {}

# Torch lighting
const MAX_TORCH_LIGHTS := 50
const TORCH_UPDATE_INTERVAL := 1.0
var _torch_positions: Dictionary = {}
var _torch_lights: Array[OmniLight3D] = []
var _torch_update_timer: float = 0.0

# Saved chunk data (loaded from save file)
var _saved_chunk_data: Dictionary = {}


func _ready() -> void:
	terrain_generator = TerrainGeneratorScript.new()
	block_material = load("res://assets/materials/block_material.tres") as StandardMaterial3D
	water_material = load("res://assets/materials/water_material.tres") as StandardMaterial3D
	_start_threads()


func _start_threads() -> void:
	_threads_running = true
	for i in range(GameSettings.THREAD_COUNT):
		var t = Thread.new()
		t.start(_thread_worker)
		_threads.append(t)


func _exit_tree() -> void:
	_threads_running = false
	for i in range(_threads.size()):
		_semaphore.post()
	for t in _threads:
		t.wait_to_finish()
	_threads.clear()


func set_player(player: CharacterBody3D) -> void:
	_player = player


func force_load_area(center: Vector3, radius: int) -> void:
	var center_cp = world_to_chunk_pos(center)
	for x in range(center_cp.x - radius, center_cp.x + radius + 1):
		for z in range(center_cp.y - radius, center_cp.y + radius + 1):
			var cp = Vector2i(x, z)
			if not chunks.has(cp):
				_load_chunk_sync(cp)


func _process(_delta: float) -> void:
	if _player == null:
		return

	var new_pos = world_to_chunk_pos(_player.global_position)
	if new_pos != _player_chunk_pos:
		_player_chunk_pos = new_pos
		_update_visible_chunks()

	_process_chunk_queue()
	_process_dirty_chunks()

	_torch_update_timer += _delta
	if _torch_update_timer >= TORCH_UPDATE_INTERVAL:
		_torch_update_timer = 0.0
		_update_torch_lights()


func world_to_chunk_pos(world_pos: Vector3) -> Vector2i:
	return Vector2i(
		floori(world_pos.x / GameSettings.CHUNK_SIZE.x),
		floori(world_pos.z / GameSettings.CHUNK_SIZE.z)
	)


func world_to_local_block(world_pos: Vector3) -> Vector3i:
	return Vector3i(
		posmod(floori(world_pos.x), GameSettings.CHUNK_SIZE.x),
		floori(world_pos.y),
		posmod(floori(world_pos.z), GameSettings.CHUNK_SIZE.z)
	)


func get_block_at_world(world_pos: Vector3) -> int:
	var cp = world_to_chunk_pos(world_pos)
	var chunk = chunks.get(cp)
	if chunk == null:
		return -1
	var local = world_to_local_block(world_pos)
	return chunk.get_block(local.x, local.y, local.z)


func set_block_at_world(world_pos: Vector3, block_id: int) -> void:
	var cp = world_to_chunk_pos(world_pos)
	var chunk = chunks.get(cp)
	if chunk == null:
		return

	var old_block = get_block_at_world(world_pos)
	if old_block == BlockTypes.Block.TORCH:
		_unregister_torch(world_pos)

	var local = world_to_local_block(world_pos)
	chunk.set_block(local.x, local.y, local.z, block_id)
	chunk.set_meta("modified", true)

	if block_id == BlockTypes.Block.TORCH:
		_register_torch(world_pos)

	_rebuild_chunk_mesh(chunk)
	_rebuild_border_neighbors(cp, local)


func get_spawn_height(x: float, z: float) -> float:
	var cp = world_to_chunk_pos(Vector3(x, 0, z))
	var chunk = chunks.get(cp)
	if chunk == null:
		return 40.0
	var local = world_to_local_block(Vector3(x, 0, z))
	for y in range(GameSettings.CHUNK_SIZE.y - 1, 0, -1):
		var block_id = chunk.get_block(local.x, y, local.z)
		if BlockTypes.is_solid(block_id):
			return float(y + 2)
	return 40.0


func _update_visible_chunks() -> void:
	var rd: int = GameSettings.RENDER_DISTANCE
	var needed: Dictionary = {}

	for x in range(_player_chunk_pos.x - rd, _player_chunk_pos.x + rd + 1):
		for z in range(_player_chunk_pos.y - rd, _player_chunk_pos.y + rd + 1):
			var cp = Vector2i(x, z)
			needed[cp] = true
			if not chunks.has(cp) and not _chunks_to_generate.has(cp) \
					and not _generating_set.has(cp):
				_chunks_to_generate.append(cp)

	# Unload distant chunks
	var to_remove: Array[Vector2i] = []
	for cp in chunks.keys():
		if not needed.has(cp):
			to_remove.append(cp)
	for cp in to_remove:
		_unload_chunk(cp)

	# Sort by distance to player (nearest first)
	_chunks_to_generate.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.distance_squared_to(_player_chunk_pos) < b.distance_squared_to(_player_chunk_pos)
	)


func _process_chunk_queue() -> void:
	# Submit pending chunks to thread input queue
	_input_mutex.lock()
	while _chunks_to_generate.size() > 0 and _thread_input_queue.size() < 16:
		var cp = _chunks_to_generate.pop_front()
		if not _generating_set.has(cp) and not chunks.has(cp):
			_thread_input_queue.append(cp)
			_generating_set[cp] = true
			_semaphore.post()
	_input_mutex.unlock()

	# Apply completed chunks (main thread)
	_output_mutex.lock()
	var results = _thread_output_queue.duplicate()
	_thread_output_queue.clear()
	_output_mutex.unlock()

	var applied = 0
	for result in results:
		if applied >= GameSettings.CHUNKS_PER_FRAME_APPLY:
			_output_mutex.lock()
			_thread_output_queue.append(result)
			_output_mutex.unlock()
			continue

		var cp: Vector2i = result["position"]
		_generating_set.erase(cp)

		var rd: int = GameSettings.RENDER_DISTANCE
		if abs(cp.x - _player_chunk_pos.x) > rd or abs(cp.y - _player_chunk_pos.y) > rd:
			continue

		if chunks.has(cp):
			continue

		_apply_chunk_result(result)
		applied += 1


func _thread_worker() -> void:
	var local_gen = TerrainGeneratorScript.new(terrain_generator.seed_value)

	while _threads_running:
		_semaphore.wait()

		if not _threads_running:
			break

		_input_mutex.lock()
		var cp = null
		if _thread_input_queue.size() > 0:
			cp = _thread_input_queue.pop_front()
		_input_mutex.unlock()

		if cp == null:
			continue

		# Check for saved data first
		var saved_blocks: PackedByteArray = PackedByteArray()
		_input_mutex.lock()
		if _saved_chunk_data.has(cp):
			saved_blocks = _saved_chunk_data[cp]
			_saved_chunk_data.erase(cp)
		_input_mutex.unlock()

		var chunk_data = ChunkDataScript.new(cp)
		if saved_blocks.size() > 0:
			chunk_data.blocks = saved_blocks
		else:
			local_gen.generate_chunk(chunk_data)

		# Build mesh (null world = no cross-chunk culling, slight overdraw at borders)
		var meshes = ChunkMeshBuilderScript.build_mesh(
			chunk_data, null, block_material, water_material
		)

		_output_mutex.lock()
		_thread_output_queue.append({
			"position": cp,
			"blocks": chunk_data.blocks,
			"meshes": meshes,
			"from_save": saved_blocks.size() > 0,
		})
		_output_mutex.unlock()


func _apply_chunk_result(result: Dictionary) -> void:
	var cp: Vector2i = result["position"]
	var block_data: PackedByteArray = result["blocks"]
	var meshes: Dictionary = result["meshes"]

	var chunk = ChunkScript.new()
	chunk.chunk_position = cp
	chunk.blocks = block_data.duplicate()
	chunk.position = Vector3(
		cp.x * GameSettings.CHUNK_SIZE.x,
		0,
		cp.y * GameSettings.CHUNK_SIZE.z
	)

	var mi = MeshInstance3D.new()
	mi.name = "MeshInstance3D"
	mi.mesh = meshes["opaque"]
	chunk.add_child(mi)

	var water_mi = MeshInstance3D.new()
	water_mi.name = "WaterMeshInstance3D"
	water_mi.mesh = meshes["water"]
	chunk.add_child(water_mi)

	chunks[cp] = chunk
	add_child(chunk)

	if result.get("from_save", false):
		chunk.set_meta("modified", true)

	# Use thread-built mesh for initial display + collision (has extra border faces but correct)
	chunk.update_collision()
	_scan_chunk_for_torches(chunk)

	# Queue self and neighbors for deferred border-correct rebuild
	_queue_dirty(cp)
	_queue_dirty(cp + Vector2i(-1, 0))
	_queue_dirty(cp + Vector2i(1, 0))
	_queue_dirty(cp + Vector2i(0, -1))
	_queue_dirty(cp + Vector2i(0, 1))


func _rebuild_all_borders(cp: Vector2i) -> void:
	_rebuild_if_exists(cp + Vector2i(-1, 0))
	_rebuild_if_exists(cp + Vector2i(1, 0))
	_rebuild_if_exists(cp + Vector2i(0, -1))
	_rebuild_if_exists(cp + Vector2i(0, 1))


func _queue_dirty(cp: Vector2i) -> void:
	if chunks.has(cp) and not _dirty_set.has(cp):
		_dirty_chunks.append(cp)
		_dirty_set[cp] = true


func _process_dirty_chunks() -> void:
	var count := 0
	while _dirty_chunks.size() > 0 and count < GameSettings.BORDER_REBUILDS_PER_FRAME:
		var cp = _dirty_chunks.pop_front()
		_dirty_set.erase(cp)
		if chunks.has(cp):
			_rebuild_chunk_mesh(chunks[cp])
			count += 1


# Synchronous loading for spawn area
func _load_chunk_sync(cp: Vector2i) -> void:
	var chunk = ChunkScript.new()
	chunk.chunk_position = cp
	chunk.position = Vector3(
		cp.x * GameSettings.CHUNK_SIZE.x,
		0,
		cp.y * GameSettings.CHUNK_SIZE.z
	)

	var mi = MeshInstance3D.new()
	mi.name = "MeshInstance3D"
	chunk.add_child(mi)

	var water_mi = MeshInstance3D.new()
	water_mi.name = "WaterMeshInstance3D"
	chunk.add_child(water_mi)

	if _saved_chunk_data.has(cp):
		chunk.blocks = _saved_chunk_data[cp]
		_saved_chunk_data.erase(cp)
		chunk.set_meta("modified", true)
	else:
		terrain_generator.generate_chunk(chunk)

	var meshes = ChunkMeshBuilderScript.build_mesh(chunk, self, block_material, water_material)
	mi.mesh = meshes["opaque"]
	water_mi.mesh = meshes["water"]

	chunks[cp] = chunk
	add_child(chunk)
	chunk.update_collision()
	_scan_chunk_for_torches(chunk)


func _unload_chunk(cp: Vector2i) -> void:
	var chunk = chunks[cp]
	# Remove torch positions for this chunk
	var cx: int = cp.x * GameSettings.CHUNK_SIZE.x
	var cz: int = cp.y * GameSettings.CHUNK_SIZE.z
	var to_erase: Array = []
	for key in _torch_positions.keys():
		if key.x >= cx and key.x < cx + GameSettings.CHUNK_SIZE.x and \
		   key.z >= cz and key.z < cz + GameSettings.CHUNK_SIZE.z:
			to_erase.append(key)
	for key in to_erase:
		_torch_positions.erase(key)
	chunk.queue_free()
	chunks.erase(cp)
	_dirty_set.erase(cp)


func _rebuild_chunk_mesh(chunk) -> void:
	var meshes = ChunkMeshBuilderScript.build_mesh(chunk, self, block_material, water_material)
	chunk.mesh_instance.mesh = meshes["opaque"]
	chunk.water_mesh_instance.mesh = meshes["water"]
	chunk.update_collision()


func _rebuild_border_neighbors(cp: Vector2i, local: Vector3i) -> void:
	if local.x == 0:
		_rebuild_if_exists(cp + Vector2i(-1, 0))
	if local.x == GameSettings.CHUNK_SIZE.x - 1:
		_rebuild_if_exists(cp + Vector2i(1, 0))
	if local.z == 0:
		_rebuild_if_exists(cp + Vector2i(0, -1))
	if local.z == GameSettings.CHUNK_SIZE.z - 1:
		_rebuild_if_exists(cp + Vector2i(0, 1))


func _rebuild_if_exists(cp: Vector2i) -> void:
	if chunks.has(cp):
		_rebuild_chunk_mesh(chunks[cp])


func _register_torch(world_pos: Vector3) -> void:
	var key = Vector3i(floori(world_pos.x), floori(world_pos.y), floori(world_pos.z))
	_torch_positions[key] = true


func _unregister_torch(world_pos: Vector3) -> void:
	var key = Vector3i(floori(world_pos.x), floori(world_pos.y), floori(world_pos.z))
	_torch_positions.erase(key)


func _scan_chunk_for_torches(chunk) -> void:
	var cx: int = chunk.chunk_position.x * GameSettings.CHUNK_SIZE.x
	var cz: int = chunk.chunk_position.y * GameSettings.CHUNK_SIZE.z
	for y in range(GameSettings.CHUNK_SIZE.y):
		for z in range(GameSettings.CHUNK_SIZE.z):
			for x in range(GameSettings.CHUNK_SIZE.x):
				if chunk.get_block(x, y, z) == BlockTypes.Block.TORCH:
					_torch_positions[Vector3i(cx + x, y, cz + z)] = true


func _update_torch_lights() -> void:
	if _player == null:
		return
	var player_pos = _player.global_position

	var sorted_torches: Array = []
	for pos_key in _torch_positions.keys():
		var pos = Vector3(pos_key.x + 0.5, pos_key.y + 0.5, pos_key.z + 0.5)
		var dist = player_pos.distance_squared_to(pos)
		sorted_torches.append({"pos": pos, "dist": dist})
	sorted_torches.sort_custom(func(a, b): return a["dist"] < b["dist"])

	var needed_count: int = mini(sorted_torches.size(), MAX_TORCH_LIGHTS)

	while _torch_lights.size() < needed_count:
		var light = OmniLight3D.new()
		light.light_color = Color(1.0, 0.85, 0.55)
		light.light_energy = 1.0
		light.omni_range = 8.0
		light.omni_attenuation = 1.5
		light.shadow_enabled = false
		add_child(light)
		_torch_lights.append(light)

	for i in range(needed_count):
		_torch_lights[i].global_position = sorted_torches[i]["pos"]
		_torch_lights[i].visible = true

	for i in range(needed_count, _torch_lights.size()):
		_torch_lights[i].visible = false
