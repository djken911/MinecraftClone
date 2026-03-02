extends RefCounted
class_name SaveManager

const SAVE_PATH = "user://world_save.dat"
const MAGIC = "MCSV"
const VERSION = 1


static func save_world(world, player, day_night) -> bool:
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: Cannot open save file for writing")
		return false

	# Header
	file.store_buffer(MAGIC.to_ascii_buffer())
	file.store_32(VERSION)

	# Seed
	file.store_64(world.terrain_generator.seed_value)

	# Player position & rotation
	var pos = player.global_position
	file.store_float(pos.x)
	file.store_float(pos.y)
	file.store_float(pos.z)
	file.store_float(player.rotation.y)
	file.store_float(player.camera_pivot.rotation.x)

	# Player health
	file.store_32(player.health)

	# Hotbar (9 slots: block_id + count)
	for i in range(player.inventory.HOTBAR_SIZE):
		var slot = player.inventory.get_slot(i)
		file.store_16(slot["block_id"])
		file.store_16(slot["count"])

	# Day/night time
	if day_night:
		file.store_float(day_night.time_of_day)
	else:
		file.store_float(0.25)

	# Modified chunks
	var modified_chunks: Array = []
	for cp in world.chunks.keys():
		var chunk = world.chunks[cp]
		if chunk.has_meta("modified") and chunk.get_meta("modified"):
			modified_chunks.append(cp)

	file.store_32(modified_chunks.size())

	for cp in modified_chunks:
		var chunk = world.chunks[cp]
		file.store_64(cp.x)
		file.store_64(cp.y)
		file.store_buffer(chunk.blocks)

	file.close()
	return true


static func load_world() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}

	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return {}

	# Verify header
	var magic = file.get_buffer(4).get_string_from_ascii()
	if magic != MAGIC:
		file.close()
		return {}

	var version = file.get_32()
	if version != VERSION:
		file.close()
		return {}

	var result = {}

	# Seed
	result["seed"] = file.get_64()

	# Player
	result["player_x"] = file.get_float()
	result["player_y"] = file.get_float()
	result["player_z"] = file.get_float()
	result["player_rot_y"] = file.get_float()
	result["camera_rot_x"] = file.get_float()

	# Health
	result["health"] = file.get_32()

	# Hotbar
	var hotbar: Array = []
	for i in range(9):
		var block_id = file.get_16()
		var count = file.get_16()
		hotbar.append({"block_id": block_id, "count": count})
	result["hotbar"] = hotbar

	# Time
	result["time_of_day"] = file.get_float()

	# Modified chunks
	var chunk_count = file.get_32()
	var chunk_data: Dictionary = {}
	var block_size = GameSettings.CHUNK_SIZE.x * GameSettings.CHUNK_SIZE.y * GameSettings.CHUNK_SIZE.z

	for i in range(chunk_count):
		var cx = file.get_64()
		var cz = file.get_64()
		var blocks = file.get_buffer(block_size)
		chunk_data[Vector2i(cx, cz)] = blocks

	result["chunks"] = chunk_data
	file.close()
	return result


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)
