extends Control

## The star on the Shticker Book, and on the Know-How tab inside it, while this Toon has points to
## spend. It sits on a corner of whatever it is a child of.

const _KNOW := preload("res://scenes/know_how/know_how.gd")
const _SHEET := preload("res://scenes/shticker/book_sheet.gd")
const _EVERY := 0.5

var tasks: ToonTasks
## Where its middle goes, and how big it is, as a share of its parent.
var corner := Vector2(0.84, 0.2)
var big := 0.24
var _tick := 0.0
var _clock := 0.0


func _init() -> void:
	name = "KnowStar"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	visible = false


func _ready() -> void:
	# The parent's own picture can hide, and then this does too.
	_look()


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = _EVERY
		_look()
	if visible:
		_clock += delta
		queue_redraw()


func _look() -> void:
	visible = tasks != null and tasks.book_ready() and _KNOW.can_spend(tasks)


func _draw() -> void:
	var by := minf(size.x, size.y) * big * (1.0 + 0.1 * sin(_clock * 4.5))
	_SHEET.star(self, size * corner, by, _SHEET.GOLD.lightened(0.1))
