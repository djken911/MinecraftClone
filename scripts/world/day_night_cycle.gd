extends Node

var time_of_day: float = 0.3
var day_length: float = GameSettings.DAY_LENGTH
var paused: bool = false

var _sun: DirectionalLight3D
var _environment: Environment
var _sky_material: ProceduralSkyMaterial

const SKY_NOON = Color(0.35, 0.55, 0.85, 1)
const SKY_SUNSET = Color(0.85, 0.45, 0.2, 1)
const SKY_NIGHT = Color(0.02, 0.02, 0.08, 1)
const SKY_SUNRISE = Color(0.85, 0.5, 0.3, 1)

const HORIZON_NOON = Color(0.65, 0.78, 0.9, 1)
const HORIZON_SUNSET = Color(0.9, 0.4, 0.15, 1)
const HORIZON_NIGHT = Color(0.05, 0.05, 0.1, 1)
const HORIZON_SUNRISE = Color(0.9, 0.5, 0.25, 1)


func setup(sun: DirectionalLight3D, env: Environment, sky_mat: ProceduralSkyMaterial) -> void:
	_sun = sun
	_environment = env
	_sky_material = sky_mat


func _process(delta: float) -> void:
	if paused or _sun == null:
		return
	time_of_day += delta / day_length
	if time_of_day >= 1.0:
		time_of_day -= 1.0
	_update_sun()
	_update_sky()
	_update_ambient()


func _update_sun() -> void:
	var angle: float = time_of_day * TAU
	var sun_pitch: float = -cos(angle) * 90.0
	_sun.rotation_degrees = Vector3(sun_pitch, -30.0, 0.0)

	var sun_height: float = sin(angle)
	_sun.light_energy = clampf(sun_height * 1.5, 0.0, 1.0)
	_sun.visible = sun_height > -0.1


func _update_sky() -> void:
	var top_color: Color
	var horizon_color: Color

	if time_of_day < 0.2:
		top_color = SKY_NIGHT
		horizon_color = HORIZON_NIGHT
	elif time_of_day < 0.3:
		var t: float = (time_of_day - 0.2) / 0.1
		top_color = SKY_NIGHT.lerp(SKY_SUNRISE, t)
		horizon_color = HORIZON_NIGHT.lerp(HORIZON_SUNRISE, t)
	elif time_of_day < 0.4:
		var t: float = (time_of_day - 0.3) / 0.1
		top_color = SKY_SUNRISE.lerp(SKY_NOON, t)
		horizon_color = HORIZON_SUNRISE.lerp(HORIZON_NOON, t)
	elif time_of_day < 0.65:
		top_color = SKY_NOON
		horizon_color = HORIZON_NOON
	elif time_of_day < 0.75:
		var t: float = (time_of_day - 0.65) / 0.1
		top_color = SKY_NOON.lerp(SKY_SUNSET, t)
		horizon_color = HORIZON_NOON.lerp(HORIZON_SUNSET, t)
	elif time_of_day < 0.85:
		var t: float = (time_of_day - 0.75) / 0.1
		top_color = SKY_SUNSET.lerp(SKY_NIGHT, t)
		horizon_color = HORIZON_SUNSET.lerp(HORIZON_NIGHT, t)
	else:
		top_color = SKY_NIGHT
		horizon_color = HORIZON_NIGHT

	_sky_material.sky_top_color = top_color
	_sky_material.sky_horizon_color = horizon_color
	_sky_material.ground_horizon_color = horizon_color


func _update_ambient() -> void:
	var sun_angle: float = time_of_day * TAU
	var sun_height: float = sin(sun_angle)
	var ambient_energy: float = lerpf(0.05, 0.3, clampf((sun_height + 0.2) / 1.2, 0.0, 1.0))
	_environment.ambient_light_energy = ambient_energy


func get_time_of_day() -> float:
	return time_of_day


func set_time_of_day(t: float) -> void:
	time_of_day = fmod(t, 1.0)
