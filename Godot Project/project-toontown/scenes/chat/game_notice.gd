extends PanelContainer

## A message from the game itself: a maze's rules, a boarding note, a laff limit. It is a
## blue banner at the top of the screen, away from the Toon, so it does not look like speech.

const _BOX := preload("res://scenes/chat/toon_box.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _NAME := "GameNotice"
const _BLUE := Color(0.13, 0.42, 0.86)
const _GOLD := Color(1.0, 0.78, 0.2)
const _HIGH := 0.07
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
	# So does a small question about a guild, which sits in the same place.
	var friends := get_parent().get_node_or_null("FriendsList") as FriendsList
	if (fight != null and bool(fight.call("in_my_fight"))) or (friends != null and friends.asking_small()):
		visible = false
		return
	_age += delta
	visible = _age < _stay
	if visible:
		_place()


## In the middle, between the chat box and what is on the right.
func _place() -> void:
	var view := get_viewport_rect().size
	var big := view.y / 720.0 * _UI.size_up()
	var px := int(21.0 * big)
	var most := view.x * 0.31
	var wide := ToonGui.font().get_multiline_string_size(_words.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide > most else TextServer.AUTOWRAP_OFF
	_words.custom_minimum_size.x = most if wide > most else 0.0
	ToonGui.style_label(_words, Color.WHITE, px, _BLUE.darkened(0.6), maxi(int(5.0 * big), 2))
	add_theme_stylebox_override("panel", _BOX.make(_BLUE.lightened(0.22), _BLUE, _GOLD, 3.0 * big, 6.0 * big, Vector2(20.0, 8.0) * big))
	reset_size()
	var shown := minf(clampf(_age / _SLIDE, 0.0, 1.0), clampf((_stay - _age) / _SLIDE, 0.0, 1.0))
	modulate.a = shown
	position = _UI.moved("notice", Vector2((view.x - size.x) * 0.5, view.y * _HIGH), size, view) - Vector2(0.0, (1.0 - shown) * 18.0 * big)
