extends CharacterBody3D

const InventoryScript = preload("res://scripts/player/inventory.gd")

@onready var camera_pivot: Node3D = $CameraPivot
@onready var raycast: RayCast3D = $CameraPivot/Camera3D/RayCast3D

var world: Node = null
var selected_block_type: int = BlockTypes.Block.DIRT
var _in_water: bool = false
var _was_in_water: bool = false
var _footstep_timer: float = 0.0
const FOOTSTEP_INTERVAL: float = 0.4
var inventory = null
var inventory_open: bool = false

# Health system
var health: int = 20
const MAX_HEALTH: int = 20
const SAFE_FALL_DISTANCE: float = 3.0
var _fall_start_y: float = 0.0
var _is_falling: bool = false
var _regen_timer: float = 0.0
const REGEN_INTERVAL: float = 5.0
var _damage_flash_timer: float = 0.0
var _spawn_position: Vector3 = Vector3.ZERO

signal hotbar_changed(index: int, block_id: int)
signal inventory_toggled(is_open: bool)
signal health_changed(new_health: int, max_health: int)
signal damage_taken()
signal player_died()


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	world = get_node_or_null("/root/Main/World")
	inventory = InventoryScript.new()
	inventory.hotbar_changed.connect(func(idx, bid): hotbar_changed.emit(idx, bid))
	selected_block_type = inventory.get_selected_block()


func _unhandled_input(event: InputEvent) -> void:
	# Inventory toggle
	if event.is_action_pressed("toggle_inventory"):
		inventory_open = not inventory_open
		if inventory_open:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		inventory_toggled.emit(inventory_open)
		return

	# Block game input while inventory is open
	if inventory_open:
		return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * GameSettings.MOUSE_SENSITIVITY)
		camera_pivot.rotate_x(-event.relative.y * GameSettings.MOUSE_SENSITIVITY)
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(-89), deg_to_rad(89))

	if event.is_action_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# Block interaction
	if event.is_action_pressed("break_block"):
		_break_block()
	elif event.is_action_pressed("place_block"):
		_place_block()

	# Hotbar selection
	for i in range(9):
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			_select_hotbar(i)
			return

	if event.is_action_pressed("hotbar_scroll_up"):
		_scroll_hotbar(-1)
	elif event.is_action_pressed("hotbar_scroll_down"):
		_scroll_hotbar(1)


func _physics_process(delta: float) -> void:
	if inventory_open:
		return

	_in_water = _check_in_water()

	if _in_water:
		# Swimming physics
		if not is_on_floor():
			velocity.y -= GameSettings.GRAVITY * 0.15 * delta
		velocity.y = maxf(velocity.y, -3.0)

		if Input.is_action_pressed("jump"):
			velocity.y = 3.0

		var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		var water_speed = GameSettings.PLAYER_SPEED * 0.5
		if direction != Vector3.ZERO:
			velocity.x = direction.x * water_speed
			velocity.z = direction.z * water_speed
		else:
			velocity.x = move_toward(velocity.x, 0, water_speed * delta * 10)
			velocity.z = move_toward(velocity.z, 0, water_speed * delta * 10)
	else:
		# Land physics
		if not is_on_floor():
			velocity.y -= GameSettings.GRAVITY * delta

		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = GameSettings.JUMP_VELOCITY

		var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

		if direction != Vector3.ZERO:
			velocity.x = direction.x * GameSettings.PLAYER_SPEED
			velocity.z = direction.z * GameSettings.PLAYER_SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, GameSettings.PLAYER_SPEED * delta * 10)
			velocity.z = move_toward(velocity.z, 0, GameSettings.PLAYER_SPEED * delta * 10)

	# Fall tracking: record start height when leaving ground
	if not is_on_floor() and not _in_water:
		if not _is_falling:
			_is_falling = true
			_fall_start_y = global_position.y

	move_and_slide()

	# Fall damage check after landing
	if _is_falling and (is_on_floor() or _in_water):
		if not _in_water:
			var fall_distance = _fall_start_y - global_position.y
			if fall_distance > SAFE_FALL_DISTANCE:
				var damage = int(fall_distance - SAFE_FALL_DISTANCE)
				if damage > 0:
					_take_damage(damage)
		_is_falling = false

	# Water splash detection
	if _in_water and not _was_in_water:
		SoundManager.play_splash(global_position)
	_was_in_water = _in_water

	# Footstep sounds
	if is_on_floor() and velocity.length() > 1.0 and not _in_water:
		_footstep_timer += delta
		if _footstep_timer >= FOOTSTEP_INTERVAL:
			_footstep_timer = 0.0
			if world != null:
				var feet_pos = global_position - Vector3(0, 0.1, 0)
				var block_below = world.get_block_at_world(feet_pos)
				if block_below > 0:
					SoundManager.play_footstep(block_below, global_position)
	else:
		_footstep_timer = 0.0

	# Health regeneration
	if health < MAX_HEALTH and health > 0:
		_regen_timer += delta
		if _regen_timer >= REGEN_INTERVAL:
			_regen_timer = 0.0
			health += 1
			health_changed.emit(health, MAX_HEALTH)

	# Damage flash timer
	if _damage_flash_timer > 0:
		_damage_flash_timer -= delta


func _check_in_water() -> bool:
	if world == null:
		return false
	var feet_block = world.get_block_at_world(global_position)
	var head_block = world.get_block_at_world(global_position + Vector3(0, GameSettings.PLAYER_HEIGHT, 0))
	return feet_block == BlockTypes.Block.WATER or head_block == BlockTypes.Block.WATER


# --- Hotbar ---
func _select_hotbar(index: int) -> void:
	inventory.select_hotbar(index)
	selected_block_type = inventory.get_selected_block()
	hotbar_changed.emit(inventory.hotbar_index, selected_block_type)


func _scroll_hotbar(dir: int) -> void:
	_select_hotbar(posmod(inventory.hotbar_index + dir, inventory.HOTBAR_SIZE))


func get_hotbar_index() -> int:
	return inventory.hotbar_index


func get_hotbar_slots() -> Array[int]:
	var result: Array[int] = []
	for i in range(inventory.HOTBAR_SIZE):
		result.append(inventory.get_slot(i)["block_id"])
	return result


# --- Block Interaction ---
func _break_block() -> void:
	if world == null or not raycast.is_colliding():
		return
	var collision_point = raycast.get_collision_point()
	var collision_normal = raycast.get_collision_normal()
	var block_pos = collision_point - collision_normal * 0.5
	var block_world = Vector3(floor(block_pos.x), floor(block_pos.y), floor(block_pos.z))
	var block_id = world.get_block_at_world(block_world)
	if block_id > 0:
		SoundManager.play_break_sound(block_id, block_world + Vector3(0.5, 0.5, 0.5))
	world.set_block_at_world(block_world, BlockTypes.Block.AIR)


func _place_block() -> void:
	if world == null or not raycast.is_colliding():
		return
	var collision_point = raycast.get_collision_point()
	var collision_normal = raycast.get_collision_normal()
	var place_pos = collision_point + collision_normal * 0.5
	var block_world = Vector3(floor(place_pos.x), floor(place_pos.y), floor(place_pos.z))

	# Prevent placing inside the player
	var player_block = Vector3i(floori(global_position.x), floori(global_position.y), floori(global_position.z))
	var target_block = Vector3i(floori(block_world.x), floori(block_world.y), floori(block_world.z))
	if target_block == player_block or target_block == player_block + Vector3i(0, 1, 0):
		return

	var block_to_place = inventory.get_selected_block()

	# Torch placement rules
	if block_to_place == BlockTypes.Block.TORCH:
		var below = Vector3(block_world.x, block_world.y - 1, block_world.z)
		if not BlockTypes.is_solid(world.get_block_at_world(below)):
			return
		if world.get_block_at_world(block_world) == BlockTypes.Block.WATER:
			return

	world.set_block_at_world(block_world, block_to_place)
	SoundManager.play_place_sound(block_world + Vector3(0.5, 0.5, 0.5))


# --- Health System ---
func _take_damage(amount: int) -> void:
	if health <= 0:
		return
	health = maxi(health - amount, 0)
	_regen_timer = 0.0
	_damage_flash_timer = 0.3
	health_changed.emit(health, MAX_HEALTH)
	damage_taken.emit()
	SoundManager.play_hurt(global_position)
	if health <= 0:
		_die()


func _die() -> void:
	player_died.emit()
	health = MAX_HEALTH
	global_position = _spawn_position
	velocity = Vector3.ZERO
	_is_falling = false
	health_changed.emit(health, MAX_HEALTH)


func get_damage_flash() -> float:
	return _damage_flash_timer
