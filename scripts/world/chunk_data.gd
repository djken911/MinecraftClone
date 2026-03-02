extends RefCounted
class_name ChunkData

var chunk_position: Vector2i = Vector2i.ZERO
var blocks: PackedByteArray


func _init(cp: Vector2i = Vector2i.ZERO) -> void:
	chunk_position = cp
	blocks = PackedByteArray()
	blocks.resize(GameSettings.CHUNK_SIZE.x * GameSettings.CHUNK_SIZE.y * GameSettings.CHUNK_SIZE.z)
	blocks.fill(0)


func _get_index(x: int, y: int, z: int) -> int:
	return x + z * GameSettings.CHUNK_SIZE.x + y * GameSettings.CHUNK_SIZE.x * GameSettings.CHUNK_SIZE.z


func get_block(x: int, y: int, z: int) -> int:
	if x < 0 or x >= GameSettings.CHUNK_SIZE.x:
		return -1
	if y < 0 or y >= GameSettings.CHUNK_SIZE.y:
		return -1
	if z < 0 or z >= GameSettings.CHUNK_SIZE.z:
		return -1
	return blocks[_get_index(x, y, z)]


func set_block(x: int, y: int, z: int, block_id: int) -> void:
	if x < 0 or x >= GameSettings.CHUNK_SIZE.x:
		return
	if y < 0 or y >= GameSettings.CHUNK_SIZE.y:
		return
	if z < 0 or z >= GameSettings.CHUNK_SIZE.z:
		return
	blocks[_get_index(x, y, z)] = block_id
