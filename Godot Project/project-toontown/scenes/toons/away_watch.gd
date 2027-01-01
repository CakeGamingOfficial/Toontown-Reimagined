extends Node

## Notices when nobody has touched the game for a while, which is when a Toon nods off, and
## adds up how long each Toon has been played. toon_social.gd keeps one of these.

const _FEATS := preload("res://scenes/achievements/achievements.gd")
## The original's sleep timeout, in seconds.
const WAIT := 120.0
## Playing time is written down this often, in seconds.
const _SAVE_EVERY := 30.0
## A stick that rests a little off its middle is not somebody playing.
const _STICK := 0.4
const _NAP_START := 800

static var _touched := 0
static var _played := 0.0
## ~sleep puts the Toon to sleep now. Only a key or a click ends that, not a nudged mouse.
static var _nap := 0


static func away() -> bool:
	return _nap > 0 or float(Time.get_ticks_msec() - _touched) >= WAIT * 1000.0


static func wake() -> void:
	_nap = 0
	_touched = Time.get_ticks_msec()


static func nap() -> void:
	_nap = Time.get_ticks_msec()


func _ready() -> void:
	wake()
	# The window hears of everything first, even what a menu keeps to itself.
	get_window().window_input.connect(_heard)


func _heard(event: InputEvent) -> void:
	var stick := event as InputEventJoypadMotion
	if stick != null and absf(stick.axis_value) < _STICK:
		return
	if _nap > 0 and (not event.is_pressed() or Time.get_ticks_msec() - _nap < _NAP_START):
		return
	wake()


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if away() or scene == null or ToonRoster.avatar_id() <= 0 or scene.get_node_or_null("PlaygroundToon") == null:
		return
	_played += minf(delta, 1.0)
	if _played >= _SAVE_EVERY:
		_FEATS.note("seconds", int(_played))
		_played = 0.0
