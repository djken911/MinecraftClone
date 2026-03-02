extends Node3D

const DayNightScript = preload("res://scripts/world/day_night_cycle.gd")
const SaveManagerScript = preload("res://scripts/world/save_manager.gd")
const TerrainGeneratorScript = preload("res://scripts/terrain/terrain_generator.gd")

var day_night_cycle: Node = null
var _autosave_timer: float = 0.0
const AUTOSAVE_INTERVAL: float = 60.0


func _ready() -> void:
	var world = $World
	var player = $Player
	var sun = $DirectionalLight3D
	var world_env = $WorldEnvironment

	# Try loading saved world
	var save_data = SaveManagerScript.load_world()
	var has_save = save_data.size() > 0

	if has_save:
		# Restore seed
		world.terrain_generator = TerrainGeneratorScript.new(save_data["seed"])

	world.set_player(player)

	if has_save:
		# Load saved chunk data into world
		world._saved_chunk_data = save_data.get("chunks", {})

		# Restore player position
		var px = save_data["player_x"]
		var py = save_data["player_y"]
		var pz = save_data["player_z"]
		player.global_position = Vector3(px, py, pz)

		# Force-load around saved position
		world.force_load_area(player.global_position, 3)

		# Restore rotation
		player.rotation.y = save_data["player_rot_y"]
		player.camera_pivot.rotation.x = save_data["camera_rot_x"]

		# Restore health
		player.health = save_data.get("health", 20)
		player.health_changed.emit(player.health, player.MAX_HEALTH)

		# Restore hotbar
		var hotbar = save_data.get("hotbar", [])
		for i in range(mini(hotbar.size(), player.inventory.HOTBAR_SIZE)):
			player.inventory.set_slot(i, hotbar[i]["block_id"], hotbar[i]["count"])
		player.selected_block_type = player.inventory.get_selected_block()
	else:
		# Fresh world
		var spawn_pos = player.global_position
		world.force_load_area(spawn_pos, 3)

		var spawn_y = world.get_spawn_height(spawn_pos.x, spawn_pos.z)
		player.global_position = Vector3(spawn_pos.x, spawn_y, spawn_pos.z)

	player._spawn_position = player.global_position

	# Setup day/night cycle
	day_night_cycle = Node.new()
	day_night_cycle.set_script(DayNightScript)
	day_night_cycle.name = "DayNightCycle"
	add_child(day_night_cycle)

	var sky_mat = world_env.environment.sky.sky_material as ProceduralSkyMaterial
	day_night_cycle.setup(sun, world_env.environment, sky_mat)

	if has_save:
		day_night_cycle.set_time_of_day(save_data.get("time_of_day", 0.25))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quick_save"):
		_do_save()


func _process(delta: float) -> void:
	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		_do_save()


func _do_save() -> void:
	var world = $World
	var player = $Player
	var success = SaveManagerScript.save_world(world, player, day_night_cycle)
	if success:
		var hud = get_node_or_null("/root/Main/HUD")
		if hud and hud.has_method("show_save_indicator"):
			hud.show_save_indicator()
