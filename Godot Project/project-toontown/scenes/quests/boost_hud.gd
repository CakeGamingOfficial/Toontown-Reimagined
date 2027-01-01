extends "res://scenes/quests/boost_medals.gd"

## The boosts that are on, as medals beside the Laff meter, each with everything that adds up to
## it and the time until the first part runs out. A boost that has to wait its turn is grey.

const _UI := preload("res://scenes/shticker/ui_settings.gd")
## One medal with its time under it, on a window 720 pixels tall.
const _CELL := Vector2(56.0, 66.0)
const _MEDAL := 23.0
const _EDGE := 8.0

var _hop: Tween
var _meter: Control
var _book: Node


func _init() -> void:
	super()
	name = "BoostHud"
	visible = false


func _ready() -> void:
	super()
	get_viewport().size_changed.connect(_place)


func screen_rect() -> Rect2:
	return Rect2(position, size) if visible else Rect2()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 or _changes != _BOOSTS.changes:
		_look()
	var show_now := not _shown.is_empty() and _clear()
	if visible != show_now:
		visible = show_now


## The Laff meter goes away in a battle, and the open book covers the corner. The Gag Shop has
## its own row.
func _clear() -> bool:
	var shop := get_tree().get_first_node_in_group("gag_shop") as Control
	if shop != null and shop.is_visible_in_tree():
		return false
	if not is_instance_valid(_meter):
		_meter = get_parent().get_node_or_null("LaffMeter") as Control
	if not is_instance_valid(_book):
		_book = get_parent().get_node_or_null("ShtickerBook")
	return (_meter == null or _meter.visible) and (_book == null or not bool(_book.call("is_open")))


## Beside the Laff meter, as wide as the room up to the task tracker allows.
func _place() -> void:
	if _shown.is_empty() or not is_inside_tree():
		return
	var view := get_viewport_rect().size
	_k = view.y / 720.0 * _UI.size_up()
	var cell := _CELL * _k
	var left := LaffMeter.docked_reach(view) + _EDGE * _k
	var free := view.x * 0.5 - 170.0 * _k - left
	_across = clampi(floori(free / cell.x), 1, maxi(_shown.size(), 1))
	var deep := ceili(_shown.size() / float(_across))
	size = Vector2(cell.x * _across, cell.y * deep)
	pivot_offset = size * 0.5
	position = _UI.moved("boosts", Vector2(left, view.y - size.y - _EDGE * _k), size, view)
	queue_redraw()


func _grown() -> void:
	if not visible:
		return
	if _hop != null:
		_hop.kill()
	scale = Vector2.ONE
	_hop = create_tween()
	_hop.tween_property(self, "scale", Vector2.ONE * 1.25, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hop.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _area(index: int) -> Rect2:
	return Rect2(Vector2(index % _across, index / _across) * _CELL * _k, _CELL * _k)


func _draw() -> void:
	for index: int in _shown.size():
		var it := _shown[index]
		var at := _area(index).position
		var lit := bool(it["on"])
		var hub := at + Vector2(_CELL.x * 0.5, _MEDAL + 2.0) * _k
		medal(self, hub, _MEDAL * _k, String(it["kind"]), int(it["of"]), String(it["says"]), lit)
		tally(self, hub + Vector2(_MEDAL * 0.74, -_MEDAL * 0.7) * _k, 8.0 * _k, int(it["count"]))
		var pill := Rect2(at + Vector2(3.0, 50.0) * _k, Vector2(_CELL.x - 6.0, 15.0) * _k)
		_ART.blob(self, pill, 7.0 * _k, _ART.INK, _ART.INK)
		_ART.write(self, String(it["time"]), pill.get_center(), int(12.0 * _k), pill.size.x - 6.0 * _k, Color.WHITE if lit else Color(0.75, 0.75, 0.8))
