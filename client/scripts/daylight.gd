class_name Daylight
extends Node3D
## Sun, moon, clouds and rain. Only for the eye: the server decides the weather and what it does.

## hour: [light, its strength, light from all around, its strength, sky, how much lamps glow]
const HOURS := {
	0.0: [Color("#9db4f0"), 0.22, Color("#7d93d6"), 0.27, Color("#1d2b4c"), 1.0],
	4.5: [Color("#9db4f0"), 0.22, Color("#7d93d6"), 0.27, Color("#1d2b4c"), 1.0],
	6.0: [Color("#ffc894"), 0.4, Color("#dccfe0"), 0.3, Color("#ecc4a0"), 0.35],
	8.0: [Color("#ffecc4"), 0.55, Color("#dde6ff"), 0.32, Color("#a9d8ee"), 0.0],
	16.5: [Color("#ffecc4"), 0.55, Color("#dde6ff"), 0.32, Color("#a9d8ee"), 0.0],
	18.3: [Color("#ffb987"), 0.44, Color("#e2cbcb"), 0.3, Color("#e89f78"), 0.4],
	20.0: [Color("#9db4f0"), 0.22, Color("#7d93d6"), 0.27, Color("#1d2b4c"), 1.0],
	24.0: [Color("#9db4f0"), 0.22, Color("#7d93d6"), 0.27, Color("#1d2b4c"), 1.0],
}
const CALM := 0.1  # plants hardly move unless it is windy
## weather: [sunlight left, light from all around, rain, wind]
const WEATHER := {
	"sunny": [1.0, 1.0, 0.0, CALM], "cloudy": [0.55, 1.05, 0.0, CALM], "windy": [0.95, 1.0, 0.0, 1.0],
	"rain": [0.45, 0.98, 0.65, CALM * 1.5], "storm": [0.3, 0.85, 1.0, 2.6],
}
signal thunder

const RISES := 6.0  # the sun, and at SETS the moon
const SETS := 18.0
const INDOORS := Vector2(-55, -35)  # light that reaches every corner of a room
const DROPS := 420
const CHANGE_SECONDS := 4.0

static var fixed_hour := -1.0  # tests stop the clock with this

var follow: Node3D
var weather := "sunny"
var hour := 10.0
var inside := false  # in a house the light stays where it is
var shelter := 1.0  # less than 1 where a strong wind only comes through in part, such as between the trees of the forest
var _sun := DirectionalLight3D.new()
var _env := Environment.new()
var _rain := MultiMeshInstance3D.new()
var _drops := ShaderMaterial.new()
var _leaves := CPUParticles3D.new()
var _now: Array[float] = [1.0, 1.0, 0.0, CALM]
var _flash := 0.0
var _next_flash := 6.0


## The hour in the game, from 0 to 24. The same for everybody.
static func hour_at(now_ms: float, catalog: Dictionary) -> float:
	if fixed_hour >= 0.0:
		return fixed_hour
	return fposmod(now_ms / 60000.0 / float(catalog["weather"]["dayMinutes"]), 1.0) * 24.0


## The part of the forecast that is happening now.
static func weather_at(now_ms: float, forecast: Array) -> String:
	var kind: String = forecast[0]["kind"]
	for slot: Dictionary in forecast:
		if now_ms >= slot["from"]:
			kind = slot["kind"]
	return kind


static func is_night(at: float) -> bool:
	return at < 5.0 or at >= 19.0


func _ready() -> void:
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 62.0
	add_child(_sun)
	var world := WorldEnvironment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment = _env
	add_child(world)

	var drop := QuadMesh.new()
	drop.size = Vector2(0.025, 0.55)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = drop
	multi.instance_count = DROPS
	for i in DROPS:
		multi.set_instance_transform(i, Transform3D.IDENTITY)
		multi.set_instance_custom_data(i, Color(randf(), randf(), randf(), randf()))
	_rain.multimesh = multi
	_drops.shader = preload("res://scripts/rain.gdshader")
	_rain.material_override = _drops
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.custom_aabb = AABB(Vector3(-17, 0, -13), Vector3(34, 14, 26))
	add_child(_rain)
	_blow_leaves()
	_draw_light()


## Changes at once instead of slowly, for example when the game opens.
func snap() -> void:
	_now.assign(WEATHER[weather])
	_draw_light()


func _process(delta: float) -> void:
	var goal: Array = WEATHER.get(weather, WEATHER["sunny"])
	for i in _now.size():
		_now[i] = move_toward(_now[i], goal[i], delta / CHANGE_SECONDS)
	if follow:
		_rain.position = Vector3(follow.position.x, 0, follow.position.z)
		_leaves.position = _rain.position + Vector3(-9, 3, 0)
	# One soft glow at a time, far apart: quick flashing can harm some people.
	_sun.shadow_enabled = Graphics.has_shadows()
	_flash = move_toward(_flash, 0.0, delta * 1.2)
	if weather == "storm":
		_next_flash -= delta
		if _next_flash <= 0.0:
			_next_flash = randf_range(8.0, 18.0)
			_flash = 0.5
			thunder.emit()
	_draw_light()


func rain() -> float:
	return _now[2]


## 0 on a calm day, 1 when it is windy or stormy.
func wind() -> float:
	return clampf((_now[3] - 0.3) / 0.7, 0.0, 1.0)


## Leaves that fly by when it is windy.
func _blow_leaves() -> void:
	_leaves.mesh = MeshKit.new().leaf(Vector3(-0.1, 0, 0), Vector3(0.2, 0.02, 0), 0.12, Color("#a9cf4e")).build()
	_leaves.amount = 26
	_leaves.lifetime = 5.0
	_leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_leaves.emission_box_extents = Vector3(5, 2, 9)
	_leaves.direction = Vector3(1, 0.05, 0.12)
	_leaves.spread = 12.0
	_leaves.gravity = Vector3(0, -0.5, 0)
	_leaves.initial_velocity_min = 3.0
	_leaves.initial_velocity_max = 5.5
	_leaves.particle_flag_rotate_y = true
	_leaves.angle_max = 360.0
	_leaves.angular_velocity_min = 90.0
	_leaves.angular_velocity_max = 260.0
	_leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leaves.emitting = false
	add_child(_leaves)


## Where the light comes from: steep and sideways, in degrees. In the morning the sun is low in the east and shadows are long.
## It is high at noon and low in the west in the evening. The moon takes the same way back, so shadows never jump.
static func light_from(at: float) -> Vector2:
	var day := at >= RISES and at < SETS
	var part := (at - RISES) / (SETS - RISES) if day else fposmod(at - SETS, 24.0) / (24.0 - SETS + RISES)
	return Vector2(-lerpf(27.0, 60.0 if day else 50.0, sin(PI * part)), lerpf(68.0, -68.0, part if day else 1.0 - part))


## The renderer adds a sun with shadows after it has made the colors ready for the screen, which is brighter.
## A sun without shadows gets the light that makes the ground look the same.
func _match_shadowed_light() -> void:
	var slant := sin(-_sun.rotation.x)  # how directly the sun hits the ground
	var sun := _sun.light_color.srgb_to_linear() * _sun.light_energy * slant
	var around := _env.ambient_light_color.srgb_to_linear() * _env.ambient_light_energy
	var wanted := Color.BLACK
	for i in 3:
		wanted[i] = (pow(pow(sun[i], 1.0 / 2.2) + pow(around[i], 1.0 / 2.2), 2.2) - around[i]) / slant
	var most := maxf(maxf(wanted.r, wanted.g), maxf(wanted.b, 0.001))
	_sun.light_energy = most * 0.92  # measured
	_sun.light_color = Color(wanted.r / most, wanted.g / most, wanted.b / most).linear_to_srgb()


func _draw_light() -> void:
	var hours := HOURS.keys()
	var i := 1
	while hours[i] < hour:
		i += 1
	var part := inverse_lerp(hours[i - 1], hours[i], hour)
	var from: Array = HOURS[hours[i - 1]]
	var to: Array = HOURS[hours[i]]
	var gray := 1.0 - _now[0]
	var ambient: Color = from[2].lerp(to[2], part)
	var sky: Color = from[4].lerp(to[4], part)
	_sun.light_color = from[0].lerp(to[0], part)
	var way := INDOORS if inside else light_from(hour)
	_sun.rotation_degrees = Vector3(way.x, way.y, 0)
	# Low light only brushes the ground. A little more of it keeps the farm as bright as the hour should be.
	_sun.light_energy = lerpf(from[1], to[1], part) * _now[0] * clampf(0.82 / sin(deg_to_rad(-way.x)), 0.95, 1.6)
	_env.ambient_light_color = ambient.lerp(Color("#b9c4d2") * ambient.get_luminance(), gray * 0.5)
	_env.ambient_light_energy = lerpf(from[3], to[3], part) * _now[1] + _flash * 0.35
	if not _sun.shadow_enabled:
		_match_shadowed_light()
	_env.background_color = sky.lerp(Color("#8fa0ae") * sky.get_luminance(), gray)
	RenderingServer.global_shader_parameter_set("night", clampf(lerpf(from[5], to[5], part) + gray * 0.3, 0.0, 1.0))
	RenderingServer.global_shader_parameter_set("wind", minf(_now[3], maxf(CALM * 1.5, _now[3] * shelter)))
	Scenery.wind_speed = 0.25 + 1.5 * wind()
	if _leaves.emitting != (wind() > 0.5):
		_leaves.emitting = not _leaves.emitting
	_rain.visible = _now[2] > 0.01
	if _rain.visible:
		_rain.multimesh.visible_instance_count = int(DROPS * _now[2] * Graphics.rain())
		_drops.set_shader_parameter("strength", clampf(_now[2] * 2.0, 0.0, 1.0))
