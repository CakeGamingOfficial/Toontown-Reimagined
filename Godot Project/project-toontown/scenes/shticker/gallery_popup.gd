extends "res://scenes/gui/bright_screen.gd"

## The Cog Gallery on its own, for the Cog Gallery key. It is the same page the Shticker Book
## has. The key, Escape or the X puts it away.

const _KEYS := preload("res://scenes/shticker/keybinds.gd")

var _page := CogGallery.new()
var _front := Control.new()
var _close: Button


func _init() -> void:
	super()
	name = "GalleryPopup"
	wide = 872.0
	tall = 640.0


func _build() -> void:
	# The whole window, so the summons card the page opens can cover all of it.
	_front.set_anchors_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.set_meta("summons_here", true)
	add_child(_front)
	_front.add_child(_page)
	_page.get_node("Title").queue_free()
	_page.visible = true
	_close = BUTTON.make(card, "no", "", LOOK.RED, _escape, "Close")
	_page.refresh()


func _seat() -> void:
	_close.call("seat", wide - 50.0, 9.0, 40.0, 40.0, k)
	_page.position = card.position + Vector2(9.0, 0.0) * k
	_page.size = Vector2(wide - 18.0, tall - 4.0) * k
	_page.layout(_page.size)


func _paint() -> void:
	SHEET.frame(card, Rect2(Vector2.ZERO, card.size), "Cog Gallery", LOOK.PURPLE, k)


func _escape() -> void:
	queue_free()


func _input(event: InputEvent) -> void:
	# The page closes its own summons card first.
	if _page.get("_summon_dialog") != null:
		return
	if _KEYS.event_is(event, "cogs") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_escape()
		return
	super(event)
