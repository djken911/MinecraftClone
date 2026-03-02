extends Node

enum Block {
	AIR = 0,
	GRASS = 1,
	DIRT = 2,
	STONE = 3,
	WOOD_LOG = 4,
	WOOD_PLANKS = 5,
	SAND = 6,
	COBBLESTONE = 7,
	BEDROCK = 8,
	LEAVES = 9,
	WATER = 10,
	COAL_ORE = 11,
	IRON_ORE = 12,
	BIRCH_LOG = 13,
	BIRCH_LEAVES = 14,
	CACTUS = 15,
	SNOW_GRASS = 16,
	SPRUCE_LOG = 17,
	SPRUCE_LEAVES = 18,
	TORCH = 19,
}

# Atlas coordinates (column, row) in a 16x16 atlas.
# Each entry: { "top": Vector2i, "bottom": Vector2i, "side": Vector2i }
var block_data: Dictionary = {
	Block.GRASS:       { "top": Vector2i(0, 0), "bottom": Vector2i(2, 0), "side": Vector2i(1, 0) },
	Block.DIRT:        { "top": Vector2i(2, 0), "bottom": Vector2i(2, 0), "side": Vector2i(2, 0) },
	Block.STONE:       { "top": Vector2i(3, 0), "bottom": Vector2i(3, 0), "side": Vector2i(3, 0) },
	Block.WOOD_LOG:    { "top": Vector2i(5, 0), "bottom": Vector2i(5, 0), "side": Vector2i(4, 0) },
	Block.WOOD_PLANKS: { "top": Vector2i(6, 0), "bottom": Vector2i(6, 0), "side": Vector2i(6, 0) },
	Block.SAND:        { "top": Vector2i(7, 0), "bottom": Vector2i(7, 0), "side": Vector2i(7, 0) },
	Block.COBBLESTONE: { "top": Vector2i(8, 0), "bottom": Vector2i(8, 0), "side": Vector2i(8, 0) },
	Block.BEDROCK:     { "top": Vector2i(9, 0), "bottom": Vector2i(9, 0), "side": Vector2i(9, 0) },
	Block.LEAVES:      { "top": Vector2i(10, 0), "bottom": Vector2i(10, 0), "side": Vector2i(10, 0) },
	Block.WATER:       { "top": Vector2i(11, 0), "bottom": Vector2i(11, 0), "side": Vector2i(11, 0) },
	Block.COAL_ORE:    { "top": Vector2i(12, 0), "bottom": Vector2i(12, 0), "side": Vector2i(12, 0) },
	Block.IRON_ORE:    { "top": Vector2i(13, 0), "bottom": Vector2i(13, 0), "side": Vector2i(13, 0) },
	Block.BIRCH_LOG:   { "top": Vector2i(15, 0), "bottom": Vector2i(15, 0), "side": Vector2i(14, 0) },
	Block.BIRCH_LEAVES:{ "top": Vector2i(0, 1), "bottom": Vector2i(0, 1), "side": Vector2i(0, 1) },
	Block.CACTUS:      { "top": Vector2i(2, 1), "bottom": Vector2i(2, 1), "side": Vector2i(1, 1) },
	Block.SNOW_GRASS:  { "top": Vector2i(3, 1), "bottom": Vector2i(2, 0), "side": Vector2i(4, 1) },
	Block.SPRUCE_LOG:  { "top": Vector2i(6, 1), "bottom": Vector2i(6, 1), "side": Vector2i(5, 1) },
	Block.SPRUCE_LEAVES:{ "top": Vector2i(7, 1), "bottom": Vector2i(7, 1), "side": Vector2i(7, 1) },
	Block.TORCH:       { "top": Vector2i(8, 1), "bottom": Vector2i(8, 1), "side": Vector2i(8, 1) },
}

# Block display names for the hotbar
var block_names: Dictionary = {
	Block.GRASS: "Grass",
	Block.DIRT: "Dirt",
	Block.STONE: "Stone",
	Block.WOOD_LOG: "Wood Log",
	Block.WOOD_PLANKS: "Planks",
	Block.SAND: "Sand",
	Block.COBBLESTONE: "Cobblestone",
	Block.BEDROCK: "Bedrock",
	Block.LEAVES: "Leaves",
	Block.WATER: "Water",
	Block.COAL_ORE: "Coal Ore",
	Block.IRON_ORE: "Iron Ore",
	Block.BIRCH_LOG: "Birch Log",
	Block.BIRCH_LEAVES: "Birch Leaves",
	Block.CACTUS: "Cactus",
	Block.SNOW_GRASS: "Snowy Grass",
	Block.SPRUCE_LOG: "Spruce Log",
	Block.SPRUCE_LEAVES: "Spruce Leaves",
	Block.TORCH: "Torch",
}


func is_solid(block_id: int) -> bool:
	return block_id != Block.AIR and block_id != Block.WATER and block_id != Block.TORCH


func is_transparent(block_id: int) -> bool:
	return block_id == Block.AIR or block_id == Block.WATER \
		or block_id == Block.LEAVES or block_id == Block.BIRCH_LEAVES \
		or block_id == Block.SPRUCE_LEAVES or block_id == Block.TORCH


func is_cross_shape(block_id: int) -> bool:
	return block_id == Block.TORCH


func get_uv(block_id: int, face: String) -> Vector2:
	var data = block_data.get(block_id)
	if data == null:
		return Vector2.ZERO
	var atlas_pos: Vector2i
	if face == "top":
		atlas_pos = data["top"]
	elif face == "bottom":
		atlas_pos = data["bottom"]
	else:
		atlas_pos = data["side"]
	return Vector2(atlas_pos.x, atlas_pos.y) * GameSettings.TILE_SIZE
