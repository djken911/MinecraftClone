extends CanvasLayer

const InventoryUIScript = preload("res://scripts/ui/inventory_ui.gd")

@onready var debug_label: Label = $DebugLabel
@onready var hotbar_container: HBoxContainer = $HotbarPanel/HotbarContainer
@onready var block_name_label: Label = $BlockNameLabel

var _player: CharacterBody3D
var _world = null
var _inventory_ui: Control = null
var _heart_labels: Array[Label] = []
var _damage_overlay: ColorRect = null
var _save_label: Label = null
var _save_timer: float = 0.0

const SLOT_SIZE = 48
const HEART_SIZE = 18
const HEART_GAP = 2
const SLOT_SELECTED_COLOR = Color(1, 1, 1, 1)
const SLOT_NORMAL_COLOR = Color(0.6, 0.6, 0.6, 0.8)


func _ready() -> void:
	_player = get_node_or_null("/root/Main/Player")
	_world = get_node_or_null("/root/Main/World")

	if _player:
		_player.hotbar_changed.connect(_on_hotbar_changed)
		_player.inventory_toggled.connect(_on_inventory_toggled)
		_player.health_changed.connect(_on_health_changed)
		_player.damage_taken.connect(_on_damage_taken)
		_setup_hotbar()
		_setup_health_bar()
		_update_hotbar_visual(_player.get_hotbar_index())

		# Create inventory UI
		_inventory_ui = Control.new()
		_inventory_ui.set_script(InventoryUIScript)
		_inventory_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
		_inventory_ui.visible = false
		add_child(_inventory_ui)
		_inventory_ui.setup(_player.inventory)

	# Damage flash overlay
	_damage_overlay = ColorRect.new()
	_damage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_overlay.color = Color(1, 0, 0, 0)
	_damage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_damage_overlay)

	# Save indicator
	_save_label = Label.new()
	_save_label.text = "Saved!"
	_save_label.add_theme_font_size_override("font_size", 20)
	_save_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_save_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_save_label.position = Vector2(-30, 10)
	_save_label.visible = false
	add_child(_save_label)


func _setup_hotbar() -> void:
	if _player == null:
		return
	var slots = _player.get_hotbar_slots()
	for i in range(slots.size()):
		var panel = Panel.new()
		panel.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)

		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.2, 0.2, 0.2, 0.8)
		style.border_width_left = 2
		style.border_width_right = 2
		style.border_width_top = 2
		style.border_width_bottom = 2
		style.border_color = SLOT_NORMAL_COLOR
		style.corner_radius_top_left = 4
		style.corner_radius_top_right = 4
		style.corner_radius_bottom_left = 4
		style.corner_radius_bottom_right = 4
		panel.add_theme_stylebox_override("panel", style)

		var label = Label.new()
		label.text = str(i + 1)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.add_theme_font_size_override("font_size", 14)

		var block_label = Label.new()
		block_label.name = "BlockLabel"
		block_label.text = BlockTypes.block_names.get(slots[i], "?")
		block_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		block_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		block_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		block_label.add_theme_font_size_override("font_size", 8)

		panel.add_child(label)
		panel.add_child(block_label)
		hotbar_container.add_child(panel)

	_update_hotbar_visual(0)


func _update_hotbar_visual(selected_index: int) -> void:
	for i in range(hotbar_container.get_child_count()):
		var panel = hotbar_container.get_child(i)
		var style = panel.get_theme_stylebox("panel")
		if style and style is StyleBoxFlat:
			if i == selected_index:
				style.border_color = SLOT_SELECTED_COLOR
				style.border_width_left = 3
				style.border_width_right = 3
				style.border_width_top = 3
				style.border_width_bottom = 3
			else:
				style.border_color = SLOT_NORMAL_COLOR
				style.border_width_left = 2
				style.border_width_right = 2
				style.border_width_top = 2
				style.border_width_bottom = 2

	if _player:
		var slots = _player.get_hotbar_slots()
		if selected_index < slots.size():
			var block_id = slots[selected_index]
			block_name_label.text = BlockTypes.block_names.get(block_id, "Unknown")

		# Also update hotbar slot labels
		for i in range(hotbar_container.get_child_count()):
			var panel = hotbar_container.get_child(i)
			if panel.has_node("BlockLabel") and i < slots.size():
				panel.get_node("BlockLabel").text = BlockTypes.block_names.get(slots[i], "?")


func _setup_health_bar() -> void:
	var health_container = HBoxContainer.new()
	health_container.name = "HealthContainer"
	health_container.add_theme_constant_override("separation", 0)
	# Position at bottom-left
	health_container.anchor_left = 0.0
	health_container.anchor_right = 0.0
	health_container.anchor_top = 1.0
	health_container.anchor_bottom = 1.0
	var total_w = 10 * 22
	health_container.offset_left = 10.0
	health_container.offset_right = 10.0 + total_w
	health_container.offset_top = -34.0
	health_container.offset_bottom = -10.0
	health_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(health_container)

	for i in range(10):
		var heart = Label.new()
		heart.text = "\u2665"
		heart.add_theme_font_size_override("font_size", 22)
		heart.add_theme_color_override("font_color", Color(0.9, 0.1, 0.1))
		heart.add_theme_color_override("font_outline_color", Color(0.3, 0, 0))
		heart.add_theme_constant_override("outline_size", 2)
		heart.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heart.custom_minimum_size = Vector2(22, 24)
		heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		health_container.add_child(heart)
		_heart_labels.append(heart)


func _on_health_changed(new_health: int, _max_health: int) -> void:
	for i in range(_heart_labels.size()):
		var hp_for_heart = (i + 1) * 2
		if new_health >= hp_for_heart:
			_heart_labels[i].add_theme_color_override("font_color", Color(0.9, 0.1, 0.1))
		elif new_health >= hp_for_heart - 1:
			_heart_labels[i].add_theme_color_override("font_color", Color(0.9, 0.5, 0.1))
		else:
			_heart_labels[i].add_theme_color_override("font_color", Color(0.3, 0.3, 0.3, 0.4))


func _on_damage_taken() -> void:
	if _damage_overlay:
		_damage_overlay.color = Color(1, 0, 0, 0.3)


func show_save_indicator() -> void:
	_save_timer = 2.0
	if _save_label:
		_save_label.visible = true


func _on_hotbar_changed(index: int, _block_id: int) -> void:
	_update_hotbar_visual(index)


func _on_inventory_toggled(is_open: bool) -> void:
	if _inventory_ui:
		_inventory_ui.visible = is_open
		if not is_open:
			# Refresh hotbar when inventory closes
			_update_hotbar_visual(_player.get_hotbar_index())


func _process(delta: float) -> void:
	# Fade damage overlay
	if _damage_overlay and _damage_overlay.color.a > 0:
		_damage_overlay.color.a = maxf(0, _damage_overlay.color.a - delta * 1.0)

	# Save indicator timer
	if _save_timer > 0:
		_save_timer -= delta
		if _save_timer <= 0 and _save_label:
			_save_label.visible = false

	if _player and _world:
		var pos = _player.global_position
		var chunk_pos = _world.world_to_chunk_pos(pos)
		var time_str := ""
		var day_night = get_node_or_null("/root/Main/DayNightCycle")
		if day_night:
			var t: float = day_night.time_of_day
			var hours: int = int(t * 24.0) % 24
			var minutes: int = int(t * 24.0 * 60.0) % 60
			time_str = "\nTime: %02d:%02d" % [hours, minutes]

		debug_label.text = "FPS: %d\nPos: %.1f, %.1f, %.1f\nChunk: %d, %d\nLoaded: %d%s" % [
			Engine.get_frames_per_second(),
			pos.x, pos.y, pos.z,
			chunk_pos.x, chunk_pos.y,
			_world.chunks.size(),
			time_str
		]
