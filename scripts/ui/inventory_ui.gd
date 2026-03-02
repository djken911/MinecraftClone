extends Control

const SLOT_SIZE: int = 48
const SLOT_MARGIN: int = 4
const COLS: int = 9

var _inventory = null
var _held_item: Dictionary = {"block_id": 0, "count": 0}
var _slot_panels: Array = []
var _hotbar_panels: Array = []
var _cursor_label: Label = null


func setup(inventory) -> void:
	_inventory = inventory
	_build_ui()


func _build_ui() -> void:
	# Dark overlay background
	var bg = ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	# Center container
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 8)
	center.add_child(main_vbox)

	# Title
	var title = Label.new()
	title.text = "Inventory"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	main_vbox.add_child(title)

	# All Blocks section (creative mode)
	var avail_label = Label.new()
	avail_label.text = "All Blocks"
	avail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avail_label.add_theme_font_size_override("font_size", 14)
	main_vbox.add_child(avail_label)

	var avail_grid = GridContainer.new()
	avail_grid.columns = COLS
	avail_grid.add_theme_constant_override("h_separation", SLOT_MARGIN)
	avail_grid.add_theme_constant_override("v_separation", SLOT_MARGIN)
	main_vbox.add_child(avail_grid)

	# Add all placeable blocks
	for block_id in BlockTypes.block_names.keys():
		if block_id == BlockTypes.Block.AIR:
			continue
		var panel = _create_source_slot(block_id)
		avail_grid.add_child(panel)

	# Separator
	var sep = HSeparator.new()
	main_vbox.add_child(sep)

	# Inventory grid (slots 9-35)
	var inv_label = Label.new()
	inv_label.text = "Inventory"
	inv_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inv_label.add_theme_font_size_override("font_size", 14)
	main_vbox.add_child(inv_label)

	var inv_grid = GridContainer.new()
	inv_grid.columns = COLS
	inv_grid.add_theme_constant_override("h_separation", SLOT_MARGIN)
	inv_grid.add_theme_constant_override("v_separation", SLOT_MARGIN)
	main_vbox.add_child(inv_grid)

	for i in range(9, 36):
		var panel = _create_inv_slot(i)
		inv_grid.add_child(panel)
		_slot_panels.append(panel)

	# Separator
	var sep2 = HSeparator.new()
	main_vbox.add_child(sep2)

	# Hotbar row (slots 0-8)
	var hotbar_label = Label.new()
	hotbar_label.text = "Hotbar"
	hotbar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hotbar_label.add_theme_font_size_override("font_size", 14)
	main_vbox.add_child(hotbar_label)

	var hotbar_grid = GridContainer.new()
	hotbar_grid.columns = COLS
	hotbar_grid.add_theme_constant_override("h_separation", SLOT_MARGIN)
	hotbar_grid.add_theme_constant_override("v_separation", SLOT_MARGIN)
	main_vbox.add_child(hotbar_grid)

	for i in range(0, 9):
		var panel = _create_inv_slot(i)
		hotbar_grid.add_child(panel)
		_hotbar_panels.append(panel)

	# Floating cursor label
	_cursor_label = Label.new()
	_cursor_label.visible = false
	_cursor_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor_label.add_theme_font_size_override("font_size", 12)
	_cursor_label.add_theme_color_override("font_color", Color.YELLOW)
	add_child(_cursor_label)


func _create_inv_slot(slot_index: int) -> Panel:
	var panel = Panel.new()
	panel.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.15, 0.15, 0.9)
	style.border_color = Color(0.5, 0.5, 0.5, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", style)

	var label = Label.new()
	label.name = "BlockName"
	var slot_data = _inventory.get_slot(slot_index)
	if slot_data["block_id"] != BlockTypes.Block.AIR:
		label.text = BlockTypes.block_names.get(slot_data["block_id"], "")
	else:
		label.text = ""
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", 9)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)

	panel.gui_input.connect(_on_slot_clicked.bind(slot_index))
	panel.set_meta("slot_index", slot_index)
	return panel


func _create_source_slot(block_id: int) -> Panel:
	var panel = Panel.new()
	panel.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.2, 0.1, 0.9)
	style.border_color = Color(0.3, 0.6, 0.3, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", style)

	var label = Label.new()
	label.text = BlockTypes.block_names.get(block_id, "?")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", 9)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)

	panel.gui_input.connect(_on_source_clicked.bind(block_id))
	return panel


func _on_slot_clicked(event: InputEvent, slot_index: int) -> void:
	if not event is InputEventMouseButton:
		return
	if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return

	if _held_item["block_id"] == BlockTypes.Block.AIR:
		# Pick up from slot
		var slot_data = _inventory.get_slot(slot_index)
		if slot_data["block_id"] != BlockTypes.Block.AIR:
			_held_item = slot_data.duplicate()
			_inventory.set_slot(slot_index, BlockTypes.Block.AIR, 0)
	else:
		# Place into slot (swap)
		var existing = _inventory.get_slot(slot_index).duplicate()
		_inventory.set_slot(slot_index, _held_item["block_id"], _held_item["count"])
		_held_item = existing

	_update_cursor()
	_refresh_all_slots()


func _on_source_clicked(event: InputEvent, block_id: int) -> void:
	if not event is InputEventMouseButton:
		return
	if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	_held_item = {"block_id": block_id, "count": 99}
	_update_cursor()


func _update_cursor() -> void:
	_cursor_label.visible = _held_item["block_id"] != BlockTypes.Block.AIR
	if _cursor_label.visible:
		_cursor_label.text = BlockTypes.block_names.get(_held_item["block_id"], "?")


func _refresh_all_slots() -> void:
	for panel in _hotbar_panels:
		var idx: int = panel.get_meta("slot_index")
		var label = panel.get_node("BlockName")
		var slot_data = _inventory.get_slot(idx)
		if slot_data["block_id"] != BlockTypes.Block.AIR:
			label.text = BlockTypes.block_names.get(slot_data["block_id"], "")
		else:
			label.text = ""

	for panel in _slot_panels:
		var idx: int = panel.get_meta("slot_index")
		var label = panel.get_node("BlockName")
		var slot_data = _inventory.get_slot(idx)
		if slot_data["block_id"] != BlockTypes.Block.AIR:
			label.text = BlockTypes.block_names.get(slot_data["block_id"], "")
		else:
			label.text = ""


func _process(_delta: float) -> void:
	if _cursor_label.visible:
		_cursor_label.global_position = get_viewport().get_mouse_position() + Vector2(15, 5)
