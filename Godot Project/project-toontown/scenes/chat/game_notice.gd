extends PanelContainer

## A message from the game itself: a maze's rules, a boarding note, a laff limit. It drops in
## under the top of the screen and leaves by itself. The Toon does not say it.

const _BOX := preload("res://scenes/chat/toon_box.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _NAME := "GameNotice"
const _BLUE := Color(0.2, 0.55, 0.95)
const _SLIDE := 0.25

var _words: Label
var _age := 0.0
var _stay := 4.0


## A new message takes the place of the one on the screen.
static func tell(hud: CanvasLayer, message: String) -> void:
	var clean := message.strip_edges()
	if hud == null or clean == "":
		return
	var board := hud.get_node_or_null(_NAME) as PanelContainer
	if board == null:
		board = (load("res://scenes/chat/game_notice.gd") as GDScript).new() as PanelContainer
		board.name = _NAME
		hud.add_child(board)
	board.call("_open", clean)
	var chat := hud.get_node_or_null("SpeedChat")
	if chat != null and chat.has_method("log_game_line"):
		chat.call("log_game_line", clean)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 20
	_words = Label.new()
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_words)


func _open(message: String) -> void:
	_words.text = message
	_age = 0.0
	_stay = clampf(2.5 + message.length() * 0.05, 3.5, 8.0)
	visible = true
	_place()


func _process(delta: float) -> void:
	if not visible and _age >= _stay:
		return
	# A battle has the top of the screen. The message waits for it to end.
	var stage := get_tree().current_scene
	var fight := stage.get_node_or_null("StreetFight") if stage != null else null
	if fight != null and bool(fight.call("in_my_fight")):
		visible = false
		return
	_age += delta
	visible = _age < _stay
	if visible:
		_place()


## In the middle, below the maze clock and the chat box and above the Toon.
func _place() -> void:
	var view := get_viewport_rect().size
	var big := view.y / 720.0 * _UI.size_up()
	var px := int(21.0 * big)
	var most := view.x * 0.38
	var wide := ToonGui.font().get_multiline_string_size(_words.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide > most else TextServer.AUTOWRAP_OFF
	_words.custom_minimum_size.x = most if wide > most else 0.0
	ToonGui.style_label(_words, Color(0.1, 0.16, 0.36), px, Color.TRANSPARENT, 0)
	add_theme_stylebox_override("panel", _BOX.make(Color.WHITE, Color(0.86, 0.94, 1.0), _BLUE, 3.0 * big, 16.0 * big, Vector2(20.0, 9.0) * big))
	reset_size()
	var shown := minf(clampf(_age / _SLIDE, 0.0, 1.0), clampf((_stay - _age) / _SLIDE, 0.0, 1.0))
	modulate.a = shown
	position = Vector2((view.x - size.x) * 0.5, view.y * 0.335 - (1.0 - shown) * 18.0 * big)
