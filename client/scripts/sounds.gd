class_name Sounds
extends Node
## Plays every sound and song. The files come from tools/sound/make_sounds.mjs.

const SONGS := {"farm": -17.0, "town": -18.0, "christmas": -18.0}
const LOOPS := {"rain": -13.0, "wind": -17.0, "water": -19.0, "crickets": -27.0}
const CRICKETS_EVERY := 60.0  # seconds. They sing for a while, and then it is quiet.
const CRICKETS_FOR := 9.0
const VOICES := 10
const QUIET := -60.0
const HEARING := 15.0  # tiles
const TALK_LEAST := 45.0  # seconds between animals that say something by themselves, wherever they are
const TALK_MOST := 80.0

static var it: Sounds
static var settings_file := "user://settings.cfg"

var played := {}  # name -> how often, for tests
var rain := 0.0  # each from 0 to 1
var water := 0.0
var wind := 0.0
var night := 0.0
var outside := false  # the world is on screen, not the first menus
var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _songs := {}
var _loops := {}
var _song := "farm"
var _settings := ConfigFile.new()
var _animal_wait := 0.0
var _talk_wait := randf_range(8.0, 25.0)
var _bird_wait := randf_range(20.0, 50.0)
var _cricket_time := 0.0


## Safe to call from anywhere, also before the game has sound.
static func play(sound: String, volume := 0.0, pitch_change := 0.04) -> void:
	if is_instance_valid(it):
		it._play(sound, volume, pitch_change)


## An animal's own voice, softer from far away. All animals together say something only about once a minute,
## unless the player asked for it.
static func animal(look: String, growth: float, distance: float, asked := false) -> void:
	if not is_instance_valid(it) or it._animal_wait > 0.0 or distance > HEARING or (not asked and it._talk_wait > 0.0):
		return
	if not asked:
		it._talk_wait = randf_range(TALK_LEAST, TALK_MOST)
	it._animal_wait = 0.7
	var volume := -5.0 - distance * 1.0
	# The young have higher voices.
	var pitch := lerpf(1.6, 1.0, growth)
	match look:
		"cow", "calf":
			it._play(["moo_1", "moo_2"].pick_random(), volume, 0.08, pitch)
		"carabao":
			it._play(["moo_1", "moo_2"].pick_random(), volume, 0.05, 0.72)
		"llama":
			it._play(["hum_1", "hum_2"].pick_random(), volume, 0.08, pitch)
		"chicken":
			it._play(["cluck_1", "cluck_2"].pick_random(), volume, 0.1)
		"chick":
			it._play("peep", volume - 3.0, 0.1)
		"duckling":
			it._play("peep", volume - 3.0, 0.1, 0.8)
		"duck":
			it._play(["quack_1", "quack_2"].pick_random(), volume, 0.08)
		"goat", "kid":
			it._play(["bleat_1", "bleat_2"].pick_random(), volume, 0.08, pitch)
		"sheep", "lamb":
			it._play(["baa_1", "baa_2"].pick_random(), volume, 0.07, pitch)
		"bunny", "baby_bunny":
			it._play(["purr_1", "purr_2"].pick_random(), volume - 2.0, 0.08, pitch)
		"horse", "foal":
			it._play(["neigh", "snort"].pick_random(), volume, 0.05, lerpf(1.35, 1.0, growth))
		"dog":
			it._play(["bark_1", "bark_2"].pick_random(), volume, 0.08, lerpf(1.4, 1.0, growth))
		"cat":
			it._play(["meow_1", "meow_2"].pick_random(), volume, 0.08, lerpf(1.3, 1.0, growth))
		"pig", "piglet":
			it._play(["oink_1", "oink_2"].pick_random(), volume, 0.08, pitch)


func _enter_tree() -> void:
	it = self


func _exit_tree() -> void:
	if it == self:
		it = null


func _ready() -> void:
	_settings.load(settings_file)
	for bus: String in ["Music", "Effects"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), not is_on(bus))
	for i in VOICES:
		_voices.append(_player("Effects"))
	for song: String in SONGS:
		_songs[song] = _looping(song, "Music")
	for sound: String in LOOPS:
		_loops[sound] = _looping(sound, "Effects")
	# Every button clicks, also the ones made later.
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is BaseButton and get_parent().is_ancestor_of(node):
		(node as BaseButton).pressed.connect(play.bind("tap", -8.0))


func is_on(bus: String) -> bool:
	return _settings.get_value("sound", bus, true)


func turn(bus: String, on: bool) -> void:
	_settings.set_value("sound", bus, on)
	_settings.save(settings_file)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), not on)


func set_song(song: String) -> void:
	_song = song


func _player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _looping(sound: String, bus: String) -> AudioStreamPlayer:
	var player := _player(bus)
	player.stream = load("res://sound/%s.wav" % sound)
	player.volume_db = QUIET
	return player


func _play(sound: String, volume: float, pitch_change: float, pitch := 1.0) -> void:
	played[sound] = played.get(sound, 0) + 1
	if not _streams.has(sound):
		_streams[sound] = load("res://sound/%s.wav" % sound)
	for voice in _voices:
		if not voice.playing:
			voice.stream = _streams[sound]
			voice.volume_db = volume
			voice.pitch_scale = pitch * randf_range(1.0 - pitch_change, 1.0 + pitch_change)
			voice.play()
			return


func _process(delta: float) -> void:
	_animal_wait -= delta
	_talk_wait -= delta
	_cricket_time += delta
	for song: String in _songs:
		_fade(_songs[song], (SONGS[song] - 4.0 * night) if song == _song else QUIET, delta)
	var levels := {"rain": rain, "wind": wind, "water": water, "crickets": night * (1.0 - rain) if fmod(_cricket_time, CRICKETS_EVERY) < CRICKETS_FOR else 0.0}
	for sound: String in _loops:
		_fade(_loops[sound], LOOPS[sound] + linear_to_db(levels[sound]) if outside and levels[sound] > 0.02 else QUIET, delta)
	_bird_wait -= delta
	if _bird_wait <= 0.0:
		_bird_wait = randf_range(45.0, 90.0)
		if outside and night < 0.3 and rain < 0.1:
			_play(["bird_1", "bird_2"].pick_random(), randf_range(-24.0, -17.0), 0.12)


## Silent loops stop, so they cost nothing.
func _fade(player: AudioStreamPlayer, goal: float, delta: float) -> void:
	if goal > QUIET and not player.playing:
		player.play()
	var loud := move_toward(db_to_linear(player.volume_db), db_to_linear(goal), delta * 0.12)
	player.volume_db = maxf(QUIET, linear_to_db(loud))
	if player.playing and player.volume_db <= QUIET + 1.0 and goal <= QUIET:
		player.stop()
