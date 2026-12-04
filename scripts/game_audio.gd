extends Node

const SAVE_PATH := "user://audio_settings.cfg"
const BUS_NAMES := ["Master", "Music", "Ambience"]
const DEFAULTS := [100.0, 65.0, 45.0]
const MENU_TRACK = preload("res://assets/audio/music/cc_menu.ogg")
const SHIFT_TRACK = preload("res://assets/audio/music/cc_shift.ogg")
const AMBIENCE_TRACK = preload("res://assets/audio/music/cc_store_ambience.ogg")
const CLICK_TRACK = preload("res://assets/audio/sfx/cc_menu_click.wav")

var click_player: AudioStreamPlayer

static func ensure_buses() -> void:
	for bus_name in ["Music", "Ambience"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, "Master")

static func load_settings() -> Dictionary:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	var values := {}
	for i in range(BUS_NAMES.size()):
		var bus_name: String = BUS_NAMES[i]
		var saved = config.get_value("audio", bus_name, DEFAULTS[i])
		values[bus_name] = clampf(float(saved), 0.0, 100.0) if saved is float or saved is int else DEFAULTS[i]
	return values

static func apply_volume(bus_name: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value / 100.0, 0.001)))
	AudioServer.set_bus_mute(index, value <= 0.0)

static func apply_saved_settings() -> void:
	ensure_buses()
	var values := load_settings()
	for bus_name in BUS_NAMES:
		apply_volume(bus_name, float(values[bus_name]))

static func save_volume(bus_name: String, value: float) -> bool:
	ensure_buses()
	value = clampf(value, 0.0, 100.0)
	apply_volume(bus_name, value)
	var values := load_settings()
	values[bus_name] = value
	var config := ConfigFile.new()
	for key in BUS_NAMES:
		config.set_value("audio", key, values[key])
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save audio settings: " + str(error))
	return error == OK

func start_audio(in_menu: bool) -> void:
	apply_saved_settings()
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if in_menu:
		play_loop(MENU_TRACK, "Music", -12.0)
		click_player = make_player(CLICK_TRACK, "Master", -14.0)
	else:
		play_loop(SHIFT_TRACK, "Music", -16.0)
		play_loop(AMBIENCE_TRACK, "Ambience", -21.0)

func make_player(stream: AudioStream, bus_name: String, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus_name
	player.volume_db = volume
	add_child(player)
	return player

func play_loop(track: AudioStreamOggVorbis, bus_name: String, volume: float) -> void:
	var stream := track.duplicate() as AudioStreamOggVorbis
	stream.loop = true
	stream.loop_offset = 0.0
	var player := make_player(stream, bus_name, volume)
	player.play()

func play_click() -> void:
	if is_instance_valid(click_player):
		click_player.play()
