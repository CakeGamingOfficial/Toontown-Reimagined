class_name ToonAudio
extends Node

## Music and sound-effect levels from the Shticker Book Options page.
## Each bus multiplies the volume a track already chose for itself.

const _PATH := "user://audio.cfg"
const _MUSIC := "Music"
const _SFX := "SFX"
## Rain and wind. It goes through the sound effects, so turning those down turns it down too.
const _WEATHER := "Weather"

static var _music_on := true
static var _sfx_on := true
static var _music_volume := 1.0
static var _sfx_volume := 1.0
static var _weather_on := true
static var _weather_volume := 0.5
static var _master_volume := 1.0
static var _device := ""
## Quiet while another window is in front.
static var _hush := false
static var _away := false


func _ready() -> void:
	_ensure_bus(_MUSIC)
	_ensure_bus(_SFX)
	_ensure_bus(_WEATHER, _SFX)
	_load()
	_apply()
	# The window mode has to be in place before the first scene, and this bus is already running then.
	DisplaySettings.apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_away = what == NOTIFICATION_APPLICATION_FOCUS_OUT
		if _hush:
			_apply_bus("Master", not _away, _master_volume)


static func hush_on() -> bool:
	return _hush


static func set_hush_on(on: bool) -> void:
	_hush = on
	_apply()
	_save()


static func restore() -> void:
	_music_on = true
	_sfx_on = true
	_master_volume = 1.0
	_music_volume = 1.0
	_sfx_volume = 1.0
	_weather_on = true
	_weather_volume = 0.5
	_hush = false
	set_device("")
	_apply()


static func music_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = _MUSIC
	return player


static func effect_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = _SFX
	return player


static func weather_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = _WEATHER
	return player


static func effect_3d() -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.bus = _SFX
	return player


## An exported game stores the imported sound, not the source file. Callers
## that still read the .ogg or .mp3 bytes get silence.
static func stream(path: String) -> AudioStream:
	if path == "":
		return null
	if ResourceLoader.exists(path):
		var loaded := load(path) as AudioStream
		if loaded != null:
			var copy := loaded.duplicate() as AudioStream
			if copy != null:
				return copy
			return loaded
	if not FileAccess.file_exists(path):
		return null
	if path.ends_with(".mp3"):
		return AudioStreamMP3.load_from_file(path)
	if path.ends_with(".ogg"):
		return AudioStreamOggVorbis.load_from_file(path)
	return load(path) as AudioStream


static func present(path: String) -> bool:
	return path != "" and (ResourceLoader.exists(path) or FileAccess.file_exists(path))


static func music_on() -> bool:
	return _music_on


static func sfx_on() -> bool:
	return _sfx_on


static func music_volume() -> float:
	return _music_volume


static func sfx_volume() -> float:
	return _sfx_volume


static func weather_sound_on() -> bool:
	return _weather_on


static func weather_volume() -> float:
	return _weather_volume


static func master_volume() -> float:
	return _master_volume


static func device_name() -> String:
	if _device == "":
		return "Default"
	return _device


static func devices() -> PackedStringArray:
	var found := AudioServer.get_output_device_list()
	var lines := PackedStringArray()
	lines.append("Default")
	for the_name in found:
		var device := String(the_name)
		if device == "" or device == "Default" or lines.has(device):
			continue
		lines.append(device)
	return lines


static func set_device(the_name: String) -> void:
	_device = "" if the_name == "" or the_name == "Default" else the_name
	_apply_device()
	_save()


static func set_music_on(enabled: bool) -> void:
	_music_on = enabled
	_apply()
	_save()


static func set_sfx_on(enabled: bool) -> void:
	_sfx_on = enabled
	_apply()
	_save()


static func set_music_volume(linear: float) -> void:
	_music_volume = clampf(linear, 0.0, 1.0)
	_apply()
	_save()


static func set_sfx_volume(linear: float) -> void:
	_sfx_volume = clampf(linear, 0.0, 1.0)
	_apply()
	_save()


static func set_weather_sound_on(enabled: bool) -> void:
	_weather_on = enabled
	_apply()
	_save()


static func set_weather_volume(linear: float) -> void:
	_weather_volume = clampf(linear, 0.0, 1.0)
	_apply()
	_save()


static func set_master_volume(linear: float) -> void:
	_master_volume = clampf(linear, 0.0, 1.0)
	_apply()
	_save()


static func _ensure_bus(bus_name: String, into := "Master") -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, into)


static func _apply() -> void:
	_apply_bus("Master", not (_hush and _away), _master_volume)
	_apply_bus(_MUSIC, _music_on, _music_volume)
	_apply_bus(_SFX, _sfx_on, _sfx_volume)
	_apply_bus(_WEATHER, _weather_on, _weather_volume)
	_apply_device()


static func _apply_device() -> void:
	var wanted := "Default" if _device == "" else _device
	if not devices().has(wanted):
		wanted = "Default"
	AudioServer.output_device = wanted


static func _apply_bus(bus_name: String, enabled: bool, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	var level := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(level, 0.0001)))
	AudioServer.set_bus_mute(index, not enabled or level <= 0.001)


static func _load() -> void:
	var config := ConfigFile.new()
	if config.load(_PATH) != OK:
		return
	_music_on = bool(config.get_value("audio", "music_on", true))
	_sfx_on = bool(config.get_value("audio", "sfx_on", true))
	_music_volume = clampf(float(config.get_value("audio", "music_volume", 1.0)), 0.0, 1.0)
	_sfx_volume = clampf(float(config.get_value("audio", "sfx_volume", 1.0)), 0.0, 1.0)
	_weather_on = bool(config.get_value("audio", "weather_on", true))
	_weather_volume = clampf(float(config.get_value("audio", "weather_volume", 0.5)), 0.0, 1.0)
	_master_volume = clampf(float(config.get_value("audio", "master_volume", 1.0)), 0.0, 1.0)
	_device = String(config.get_value("audio", "device", ""))
	_hush = bool(config.get_value("audio", "hush", false))


static func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music_on", _music_on)
	config.set_value("audio", "sfx_on", _sfx_on)
	config.set_value("audio", "music_volume", _music_volume)
	config.set_value("audio", "sfx_volume", _sfx_volume)
	config.set_value("audio", "weather_on", _weather_on)
	config.set_value("audio", "weather_volume", _weather_volume)
	config.set_value("audio", "master_volume", _master_volume)
	config.set_value("audio", "device", _device)
	config.set_value("audio", "hush", _hush)
	config.save(_PATH)
