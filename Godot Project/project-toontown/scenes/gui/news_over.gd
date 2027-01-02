extends CanvasLayer

## Toon HQ's card for a message from the server where there is no chat to show it: Pick A Toon and
## Make A Toon. OTPClientRepository.handleSystemMessage shows one anywhere, and the loading screen
## covers it. Holiday news needs a Toon in the game, so only speed_chat.gd has that.

const _BULLETIN := preload("res://scenes/gui/toon_bulletin.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
## Under the loading screen, which is on 120.
const _LAYER := 110
const _REF_HEIGHT := 974.0
const _LOOK_EVERY := 0.25

static var _showing := false
## What was shown here, for the System tab of the chat.
static var _told: PackedStringArray = []

var _box: Control
var _queue: PackedStringArray = []
var _left := 0.0
var _wait := 0.0


## Whether a card is still up here, so the chat does not put a second one over it.
static func showing() -> bool:
	return _showing


static func take_told() -> PackedStringArray:
	var found := _told.duplicate()
	_told.clear()
	return found


func _init() -> void:
	name = "NewsOver"
	layer = _LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = _LOOK_EVERY
		if _no_chat():
			_queue.append_array(ToonSocial.take_notices())
	_showing = not _queue.is_empty() or (_box != null and _box.visible)
	# A card waits behind the loading screen, and is read out to the end after it.
	if not _showing or ToonLoading.busy():
		return
	if _box == null:
		_box = _BULLETIN.new()
		add_child(_box)
	if _box.visible:
		# A frame can take long right after loading. That does not count as time to read.
		_left -= minf(delta, 0.1)
		_seat()
		if _left > 0.0:
			return
	if _queue.is_empty():
		_left = 1.0
		_box.call("put_away")
		return
	var line := _queue[0].replace("\n", " ").strip_edges()
	_queue.remove_at(0)
	_told.append(line)
	_box.call("show_news", line)
	_left = _BULLETIN.seconds(line, not _queue.is_empty())
	_seat()


func _seat() -> void:
	var view := get_viewport().get_visible_rect().size
	_box.call("seat", view, clampf(view.y / _REF_HEIGHT, 0.4, 4.0) * _UI.size_up())


func _no_chat() -> bool:
	var scene := get_tree().current_scene
	return scene != null and not ToonLoading.busy() and scene.find_child("SpeedChat", true, false) == null
