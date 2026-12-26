extends CanvasLayer

## The cards after the Chief Research Director falls: the Prototype it left
## behind, then the news about the Toon's Protobot suit. One card at a time.

const _LAB := preload("res://scenes/battle/prototypes.gd")
const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _OK_UP := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_UP.png")
const _OK_DOWN := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_DN.png")
const _OK_HOVER := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_Rllvr.png")
const _INK := Color(0.08, 0.08, 0.08)

signal _pressed

var _card: TextureRect
var _title: Label
var _icon: TextureRect
var _text: Label
var _ok: TextureButton
var _age := 0.0


func _ready() -> void:
	layer = 60
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	_card = TextureRect.new()
	_card.texture = _DIALOG
	_card.modulate = Color(1, 1, 0.75)
	_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(_card)
	_icon = TextureRect.new()
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(_icon)
	_title = _words(root)
	_text = _words(root)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ok = TextureButton.new()
	_ok.name = "Ok"
	_ok.texture_normal = _OK_UP
	_ok.texture_pressed = _OK_DOWN
	_ok.texture_hover = _OK_HOVER
	_ok.ignore_texture_size = true
	_ok.stretch_mode = TextureButton.STRETCH_SCALE
	_ok.focus_mode = Control.FOCUS_NONE
	_ok.pressed.connect(_pressed.emit)
	ToonGui.button_sounds(_ok)
	root.add_child(_ok)


func _process(delta: float) -> void:
	_age += delta
	_icon.scale = Vector2.ONE * (ease(clampf(_age / 0.35, 0.0, 1.0), 0.3) + 0.03 * sin(_age * 3.0))
	_icon.rotation = 0.06 * sin(_age * 2.0)
	_seat()


## Shows one card and waits for its OK button. No picture when which is -1.
func show_card(title: String, words: String, which: int = -1) -> void:
	_age = 0.0
	_title.text = title
	_text.text = words
	_icon.texture = _LAB.icon(which) if which >= 0 else null
	_icon.visible = _icon.texture != null
	_seat()
	await _pressed


func _seat() -> void:
	var tall := get_viewport().get_visible_rect().size.y
	var view := get_viewport().get_visible_rect().size
	var size := Vector2(tall * 1.0, tall * (0.66 if _icon.visible else 0.48))
	var at := (view - size) * 0.5
	_card.size = size
	_card.position = at
	ToonGui.style_label(_title, _INK, int(tall * 0.042), Color(0, 0, 0, 0), 0)
	ToonGui.style_label(_text, _INK, int(tall * 0.031), Color(0, 0, 0, 0), 0)
	_title.position = at + Vector2(size.x * 0.1, tall * 0.055)
	_title.size = Vector2(size.x * 0.8, tall * 0.06)
	var top := at.y + tall * 0.125
	if _icon.visible:
		_icon.size = Vector2.ONE * tall * 0.2
		_icon.pivot_offset = _icon.size * 0.5
		_icon.position = Vector2(view.x * 0.5 - _icon.size.x * 0.5, top)
		top += tall * 0.205
	_ok.size = Vector2.ONE * tall * 0.075
	_ok.position = Vector2(view.x * 0.5 - _ok.size.x * 0.5, at.y + size.y - tall * 0.135)
	_text.position = Vector2(at.x + size.x * 0.1, top)
	_text.size = Vector2(size.x * 0.8, _ok.position.y - top - tall * 0.01)


func _words(parent: Node) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
