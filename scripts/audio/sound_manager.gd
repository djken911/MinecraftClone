extends Node

enum SoundCategory { STONE, DIRT, WOOD, SAND }

var _block_sound_category: Dictionary = {}
var _break_sounds: Dictionary = {}
var _footstep_sounds: Dictionary = {}
var _place_sound: AudioStream
var _ambient_wind: AudioStream
var _splash_sound: AudioStream
var _hurt_sound: AudioStream
var _ambient_player: AudioStreamPlayer


func _ready() -> void:
	_block_sound_category = {
		BlockTypes.Block.STONE: SoundCategory.STONE,
		BlockTypes.Block.COBBLESTONE: SoundCategory.STONE,
		BlockTypes.Block.BEDROCK: SoundCategory.STONE,
		BlockTypes.Block.COAL_ORE: SoundCategory.STONE,
		BlockTypes.Block.IRON_ORE: SoundCategory.STONE,
		BlockTypes.Block.DIRT: SoundCategory.DIRT,
		BlockTypes.Block.GRASS: SoundCategory.DIRT,
		BlockTypes.Block.WOOD_LOG: SoundCategory.WOOD,
		BlockTypes.Block.WOOD_PLANKS: SoundCategory.WOOD,
		BlockTypes.Block.BIRCH_LOG: SoundCategory.WOOD,
		BlockTypes.Block.SAND: SoundCategory.SAND,
		BlockTypes.Block.LEAVES: SoundCategory.DIRT,
		BlockTypes.Block.BIRCH_LEAVES: SoundCategory.DIRT,
		BlockTypes.Block.CACTUS: SoundCategory.DIRT,
		BlockTypes.Block.SNOW_GRASS: SoundCategory.DIRT,
		BlockTypes.Block.SPRUCE_LOG: SoundCategory.WOOD,
		BlockTypes.Block.SPRUCE_LEAVES: SoundCategory.DIRT,
		BlockTypes.Block.TORCH: SoundCategory.WOOD,
	}

	_break_sounds = {
		SoundCategory.STONE: load("res://assets/sounds/break_stone.wav"),
		SoundCategory.DIRT: load("res://assets/sounds/break_dirt.wav"),
		SoundCategory.WOOD: load("res://assets/sounds/break_wood.wav"),
		SoundCategory.SAND: load("res://assets/sounds/break_sand.wav"),
	}
	_footstep_sounds = {
		SoundCategory.STONE: load("res://assets/sounds/footstep_stone.wav"),
		SoundCategory.DIRT: load("res://assets/sounds/footstep_dirt.wav"),
		SoundCategory.WOOD: load("res://assets/sounds/footstep_wood.wav"),
		SoundCategory.SAND: load("res://assets/sounds/footstep_sand.wav"),
	}
	_place_sound = load("res://assets/sounds/place_block.wav")
	_ambient_wind = load("res://assets/sounds/ambient_wind.wav")
	_splash_sound = load("res://assets/sounds/splash.wav")
	_hurt_sound = load("res://assets/sounds/hurt.wav")

	# Ambient wind loop
	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.stream = _ambient_wind
	_ambient_player.volume_db = -15.0
	_ambient_player.autoplay = true
	add_child(_ambient_player)
	_ambient_player.finished.connect(func(): _ambient_player.play())


func get_block_category(block_id: int) -> int:
	return _block_sound_category.get(block_id, SoundCategory.STONE)


func play_break_sound(block_id: int, pos: Vector3) -> void:
	var cat = get_block_category(block_id)
	var stream = _break_sounds.get(cat)
	if stream:
		_play_3d_sound(stream, pos)


func play_place_sound(pos: Vector3) -> void:
	if _place_sound:
		_play_3d_sound(_place_sound, pos)


func play_footstep(block_id: int, pos: Vector3) -> void:
	var cat = get_block_category(block_id)
	var stream = _footstep_sounds.get(cat)
	if stream:
		_play_3d_sound(stream, pos, -6.0)


func play_splash(pos: Vector3) -> void:
	if _splash_sound:
		_play_3d_sound(_splash_sound, pos)


func play_hurt(pos: Vector3) -> void:
	if _hurt_sound:
		_play_3d_sound(_hurt_sound, pos, 3.0)


func _play_3d_sound(stream: AudioStream, pos: Vector3, volume_db: float = 0.0) -> void:
	var player = AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.max_distance = 20.0
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(player)
	player.global_position = pos
	player.play()
	player.finished.connect(player.queue_free)
