class_name Graphics
## How much work the picture is for the phone. High is how the game is meant to look.

## picture: how much of the screen's sharpness is drawn. shadow: how fine shadows are, 0 for none. fps: at most.
const LEVELS := {
	"low": {"picture": 0.7, "shadow": 0, "smooth": false, "rain": 0.4, "fps": 30},
	"medium": {"picture": 0.85, "shadow": 2048, "smooth": false, "rain": 0.7, "fps": 60},
	"high": {"picture": 1.0, "shadow": 4096, "smooth": true, "rain": 1.0, "fps": 60},
}
const SMALL_PHONE := 3_600_000_000  # bytes. Phones with 3 GB start on medium.

static var settings_file := "user://graphics.cfg"
static var level := "high"


## What the player chose, or what suits this device. Browsers draw slower than the app, so they start on medium.
static func load_choice() -> void:
	var file := ConfigFile.new()
	file.load(settings_file)
	var memory := int(OS.get_memory_info()["physical"])
	var fitting := "medium" if OS.has_feature("web") or OS.has_feature("mobile") and memory > 0 and memory < SMALL_PHONE else "high"
	level = file.get_value("graphics", "level", fitting)
	if not LEVELS.has(level):
		level = fitting


static func choose(wanted: String, window: Window) -> void:
	level = wanted
	var file := ConfigFile.new()
	file.set_value("graphics", "level", level)
	file.save(settings_file)
	apply(window)


static func apply(window: Window) -> void:
	var how: Dictionary = LEVELS[level]
	window.scaling_3d_scale = how["picture"]
	window.msaa_3d = Viewport.MSAA_2X if how["smooth"] else Viewport.MSAA_DISABLED
	if how["shadow"] > 0:
		var most := int(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/size"))
		RenderingServer.directional_shadow_atlas_set_size(mini(how["shadow"], most), true)
	Engine.max_fps = how["fps"]


static func has_shadows() -> bool:
	return LEVELS[level]["shadow"] > 0


## On phones that are not strong, crops lie in their own painted shade only.
static func saves_work() -> bool:
	return level != "high"


static func rain() -> float:
	return LEVELS[level]["rain"]
