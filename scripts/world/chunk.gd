extends StaticBody3D
class_name Chunk

var chunk_position: Vector2i = Vector2i.ZERO
var blocks: PackedByteArray

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var water_mesh_instance: MeshInstance3D = $WaterMeshInstance3D


func _init() -> void:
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


func update_collision() -> void:
	if mesh_instance == null or mesh_instance.mesh == null:
		return
	if mesh_instance.mesh.get_surface_count() == 0:
		return

	var faces = mesh_instance.mesh.get_faces()
	if faces.size() == 0:
		return

	var shape = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)

	var col: CollisionShape3D
	if has_node("CollisionShape3D"):
		col = $CollisionShape3D
	else:
		col = CollisionShape3D.new()
		col.name = "CollisionShape3D"
		add_child(col)
	col.shape = shape
