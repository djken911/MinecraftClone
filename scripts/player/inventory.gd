extends RefCounted

signal slot_changed(slot_index: int, block_id: int, count: int)
signal hotbar_changed(index: int, block_id: int)

const HOTBAR_SIZE: int = 9
const INVENTORY_SIZE: int = 27
const TOTAL_SLOTS: int = 36

var slots: Array = []
var hotbar_index: int = 0


func _init() -> void:
	slots.resize(TOTAL_SLOTS)
	for i in range(TOTAL_SLOTS):
		slots[i] = {"block_id": BlockTypes.Block.AIR, "count": 0}
	_init_creative_hotbar()


func _init_creative_hotbar() -> void:
	var defaults = [
		BlockTypes.Block.DIRT,
		BlockTypes.Block.GRASS,
		BlockTypes.Block.STONE,
		BlockTypes.Block.WOOD_LOG,
		BlockTypes.Block.WOOD_PLANKS,
		BlockTypes.Block.SAND,
		BlockTypes.Block.COBBLESTONE,
		BlockTypes.Block.LEAVES,
		BlockTypes.Block.WATER,
	]
	for i in range(defaults.size()):
		slots[i] = {"block_id": defaults[i], "count": 99}


func get_slot(index: int) -> Dictionary:
	if index < 0 or index >= TOTAL_SLOTS:
		return {"block_id": BlockTypes.Block.AIR, "count": 0}
	return slots[index]


func set_slot(index: int, block_id: int, count: int) -> void:
	if index < 0 or index >= TOTAL_SLOTS:
		return
	slots[index] = {"block_id": block_id, "count": count}
	slot_changed.emit(index, block_id, count)


func swap_slots(index_a: int, index_b: int) -> void:
	if index_a < 0 or index_a >= TOTAL_SLOTS:
		return
	if index_b < 0 or index_b >= TOTAL_SLOTS:
		return
	var temp = slots[index_a]
	slots[index_a] = slots[index_b]
	slots[index_b] = temp
	slot_changed.emit(index_a, slots[index_a]["block_id"], slots[index_a]["count"])
	slot_changed.emit(index_b, slots[index_b]["block_id"], slots[index_b]["count"])


func get_selected_block() -> int:
	return slots[hotbar_index]["block_id"]


func select_hotbar(index: int) -> void:
	hotbar_index = clampi(index, 0, HOTBAR_SIZE - 1)
	hotbar_changed.emit(hotbar_index, get_selected_block())
