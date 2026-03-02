extends RefCounted
class_name ChunkMeshBuilder

# Face vertex offsets relative to block origin (min corner).
# 4 vertices per face in counter-clockwise winding order.
const FACE_TOP = [
	Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, 0)
]
const FACE_BOTTOM = [
	Vector3(0, 0, 1), Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1)
]
const FACE_NORTH = [  # -Z
	Vector3(1, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, 0), Vector3(0, 1, 0)
]
const FACE_SOUTH = [  # +Z
	Vector3(0, 1, 1), Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 1, 1)
]
const FACE_EAST = [   # +X
	Vector3(1, 1, 1), Vector3(1, 0, 1), Vector3(1, 0, 0), Vector3(1, 1, 0)
]
const FACE_WEST = [   # -X
	Vector3(0, 1, 0), Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 1)
]

# Water top face is slightly lowered
const WATER_TOP = [
	Vector3(0, 0.875, 0), Vector3(0, 0.875, 1), Vector3(1, 0.875, 1), Vector3(1, 0.875, 0)
]

const FACE_NORMALS = {
	"top": Vector3.UP,
	"bottom": Vector3.DOWN,
	"north": Vector3(0, 0, -1),
	"south": Vector3(0, 0, 1),
	"east": Vector3.RIGHT,
	"west": Vector3.LEFT,
}

const UV_COORDS = [
	Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)
]

# Cross-shape (X pattern) for torches
const CROSS_A = [
	Vector3(0.15, 0.8, 0.15), Vector3(0.15, 0.0, 0.15),
	Vector3(0.85, 0.0, 0.85), Vector3(0.85, 0.8, 0.85)
]
const CROSS_A_BACK = [
	Vector3(0.85, 0.8, 0.85), Vector3(0.85, 0.0, 0.85),
	Vector3(0.15, 0.0, 0.15), Vector3(0.15, 0.8, 0.15)
]
const CROSS_B = [
	Vector3(0.85, 0.8, 0.15), Vector3(0.85, 0.0, 0.15),
	Vector3(0.15, 0.0, 0.85), Vector3(0.15, 0.8, 0.85)
]
const CROSS_B_BACK = [
	Vector3(0.15, 0.8, 0.85), Vector3(0.15, 0.0, 0.85),
	Vector3(0.85, 0.0, 0.15), Vector3(0.85, 0.8, 0.15)
]

const TRI_INDICES = [0, 1, 2, 0, 2, 3]


static func build_mesh(chunk, world, opaque_material: Material,
		water_material: Material) -> Dictionary:
	var st_opaque = SurfaceTool.new()
	st_opaque.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_water = SurfaceTool.new()
	st_water.begin(Mesh.PRIMITIVE_TRIANGLES)

	var cx: int = chunk.chunk_position.x * GameSettings.CHUNK_SIZE.x
	var cz: int = chunk.chunk_position.y * GameSettings.CHUNK_SIZE.z
	var size_x: int = GameSettings.CHUNK_SIZE.x
	var size_y: int = GameSettings.CHUNK_SIZE.y
	var size_z: int = GameSettings.CHUNK_SIZE.z
	var has_opaque = false
	var has_water = false

	for y in range(size_y):
		for z in range(size_z):
			for x in range(size_x):
				var block_id: int = chunk.get_block(x, y, z)
				if block_id == BlockTypes.Block.AIR:
					continue

				var block_pos = Vector3(x, y, z)

				if BlockTypes.is_cross_shape(block_id):
					_add_cross(st_opaque, block_id, block_pos)
					has_opaque = true
					continue

				var is_water: bool = (block_id == BlockTypes.Block.WATER)

				if is_water:
					# Water faces: only draw when neighbor is AIR
					if _should_draw_water_face(chunk, world, x, y + 1, z, cx, cz):
						_add_face(st_water, block_id, block_pos, WATER_TOP, "top", FACE_NORMALS["top"])
						has_water = true
					if _should_draw_water_face(chunk, world, x, y - 1, z, cx, cz):
						_add_face(st_water, block_id, block_pos, FACE_BOTTOM, "bottom", FACE_NORMALS["bottom"])
						has_water = true
					if _should_draw_water_face(chunk, world, x, y, z - 1, cx, cz):
						_add_face(st_water, block_id, block_pos, FACE_NORTH, "side", FACE_NORMALS["north"])
						has_water = true
					if _should_draw_water_face(chunk, world, x, y, z + 1, cx, cz):
						_add_face(st_water, block_id, block_pos, FACE_SOUTH, "side", FACE_NORMALS["south"])
						has_water = true
					if _should_draw_water_face(chunk, world, x + 1, y, z, cx, cz):
						_add_face(st_water, block_id, block_pos, FACE_EAST, "side", FACE_NORMALS["east"])
						has_water = true
					if _should_draw_water_face(chunk, world, x - 1, y, z, cx, cz):
						_add_face(st_water, block_id, block_pos, FACE_WEST, "side", FACE_NORMALS["west"])
						has_water = true
				else:
					# Opaque block faces
					if _should_draw_face(chunk, world, x, y + 1, z, cx, cz):
						_add_face(st_opaque, block_id, block_pos, FACE_TOP, "top", FACE_NORMALS["top"])
						has_opaque = true
					if _should_draw_face(chunk, world, x, y - 1, z, cx, cz):
						_add_face(st_opaque, block_id, block_pos, FACE_BOTTOM, "bottom", FACE_NORMALS["bottom"])
						has_opaque = true
					if _should_draw_face(chunk, world, x, y, z - 1, cx, cz):
						_add_face(st_opaque, block_id, block_pos, FACE_NORTH, "side", FACE_NORMALS["north"])
						has_opaque = true
					if _should_draw_face(chunk, world, x, y, z + 1, cx, cz):
						_add_face(st_opaque, block_id, block_pos, FACE_SOUTH, "side", FACE_NORMALS["south"])
						has_opaque = true
					if _should_draw_face(chunk, world, x + 1, y, z, cx, cz):
						_add_face(st_opaque, block_id, block_pos, FACE_EAST, "side", FACE_NORMALS["east"])
						has_opaque = true
					if _should_draw_face(chunk, world, x - 1, y, z, cx, cz):
						_add_face(st_opaque, block_id, block_pos, FACE_WEST, "side", FACE_NORMALS["west"])
						has_opaque = true

	var result = {}
	if has_opaque:
		st_opaque.set_material(opaque_material)
		result["opaque"] = st_opaque.commit()
	else:
		result["opaque"] = null
	if has_water:
		st_water.set_material(water_material)
		result["water"] = st_water.commit()
	else:
		result["water"] = null
	return result


static func _should_draw_face(chunk, world, nx: int, ny: int, nz: int, cx: int, cz: int) -> bool:
	var neighbor_id: int
	if nx >= 0 and nx < GameSettings.CHUNK_SIZE.x and \
	   ny >= 0 and ny < GameSettings.CHUNK_SIZE.y and \
	   nz >= 0 and nz < GameSettings.CHUNK_SIZE.z:
		neighbor_id = chunk.get_block(nx, ny, nz)
	else:
		if world != null:
			var world_pos = Vector3(cx + nx, ny, cz + nz)
			neighbor_id = world.get_block_at_world(world_pos)
			if neighbor_id == -1:
				return true
		else:
			return true
	return BlockTypes.is_transparent(neighbor_id)


static func _should_draw_water_face(chunk, world, nx: int, ny: int, nz: int, cx: int, cz: int) -> bool:
	var neighbor_id: int
	if nx >= 0 and nx < GameSettings.CHUNK_SIZE.x and \
	   ny >= 0 and ny < GameSettings.CHUNK_SIZE.y and \
	   nz >= 0 and nz < GameSettings.CHUNK_SIZE.z:
		neighbor_id = chunk.get_block(nx, ny, nz)
	else:
		if world != null:
			var world_pos = Vector3(cx + nx, ny, cz + nz)
			neighbor_id = world.get_block_at_world(world_pos)
			if neighbor_id == -1:
				return true
		else:
			return true
	# Water face only draws when neighbor is AIR (not other water, not solid)
	return neighbor_id == BlockTypes.Block.AIR


static func _add_cross(st: SurfaceTool, block_id: int, block_pos: Vector3) -> void:
	var uv_offset = BlockTypes.get_uv(block_id, "side")
	var tile: float = GameSettings.TILE_SIZE
	var normal_a = Vector3(0.707, 0, 0.707)
	var normal_b = Vector3(-0.707, 0, 0.707)

	for face_verts in [CROSS_A, CROSS_A_BACK, CROSS_B, CROSS_B_BACK]:
		var normal = normal_a if (face_verts == CROSS_A or face_verts == CROSS_A_BACK) else normal_b
		for i in TRI_INDICES:
			st.set_normal(normal)
			var uv = uv_offset + UV_COORDS[i] * tile
			st.set_uv(uv)
			st.add_vertex(block_pos + face_verts[i])


static func _add_face(st: SurfaceTool, block_id: int, block_pos: Vector3,
		face_verts: Array, face_name: String, normal: Vector3) -> void:
	var uv_offset = BlockTypes.get_uv(block_id, face_name)
	var tile: float = GameSettings.TILE_SIZE

	for i in TRI_INDICES:
		st.set_normal(normal)
		var uv = uv_offset + UV_COORDS[i] * tile
		st.set_uv(uv)
		st.add_vertex(block_pos + face_verts[i])
