extends Control

## The strip under Goofy's Gag Shop after a trolley game: a card for every rider with what
## they have chosen, and the two buttons that leave the shop.

signal chosen(reason: String)

const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _BLUE := Color(0.2, 0.55, 0.95)
const _TALL := 100.0
const _CARD := 148.0

var _faces := _FACES.new()
var _riders: Array[Dictionary] = []
var _bubbles: Array[PanelContainer] = []
var _again := _FORM.Push.new("Play Again", _FORM.GREEN)
var _exit := _FORM.Push.new("Back to Playground", _FORM.YELLOW)
var _k := 1.0


## Each rider is {peer, name, style, worn, actor}. The actor is the one that speaks.
func _init(riders: Array[Dictionary]) -> void:
	_riders = riders
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_faces)
	_again.pressed.connect(chosen.emit.bind("again"))
	_exit.pressed.connect(chosen.emit.bind("home"))
	add_child(_again)
	add_child(_exit)
	for rider in riders:
		add_child(_bubble())


func _bubble() -> PanelContainer:
	var bubble := PanelContainer.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.visible = false
	bubble.z_index = 4
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 1.0, 1.0, 0.98)
	fill.border_color = Color(0.05, 0.05, 0.05)
	fill.set_border_width_all(3)
	fill.set_corner_radius_all(12)
	fill.set_content_margin_all(6.0)
	bubble.add_theme_stylebox_override("panel", fill)
	var words := Label.new()
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(words)
	_bubbles.append(bubble)
	return bubble


## The strip stands under the shop's 900 wide panel, on the same scale.
func arrange(at: Vector2, scale_by: float) -> void:
	_k = scale_by
	position = at
	size = Vector2(900.0, _TALL) * _k
	_again.put(Rect2(Vector2(644.0, 8.0) * _k, Vector2(238.0, 42.0) * _k), int(22.0 * _k))
	_exit.put(Rect2(Vector2(644.0, 54.0) * _k, Vector2(238.0, 38.0) * _k), int(18.0 * _k))
	queue_redraw()


## Play Again has been pressed. The next game starts once everyone else has chosen too.
func wait_for_others() -> void:
	_again.disabled = true
	_again.say("Waiting...")


func _process(_delta: float) -> void:
	for index in _riders.size():
		_speak(index)
	queue_redraw()


func _speak(index: int) -> void:
	var actor: Node = _riders[index]["actor"]
	var bubble := _bubbles[index]
	var line := String(actor.get_meta("chat_line", ""))
	bubble.visible = line != "" and Time.get_ticks_msec() < int(actor.get_meta("chat_until", 0))
	if not bubble.visible:
		return
	var words := bubble.get_child(0) as Label
	ToonGui.style_label(words, Color.BLACK, int(15.0 * _k), Color.TRANSPARENT, 0)
	ToonGui.show_speech(words, line, int(15.0 * _k))
	bubble.reset_size()
	bubble.position = Vector2(_card(index).get_center().x * _k - bubble.size.x * 0.5, -bubble.size.y - 4.0)


func _card(index: int) -> Rect2:
	return Rect2(18.0 + index * (_CARD + 6.0), 8.0, _CARD, 84.0)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _k)
	_ART.card(self, Rect2(0.0, 0.0, 900.0, _TALL), 24.0, _BLUE, 6.0)
	var row := ToonNet.trolley_row()
	for index in _riders.size():
		var rider := _riders[index]
		var area := _card(index)
		var state := _state(row, int(rider["peer"]))
		var tint: Color = state[1]
		_ART.card(self, area, 16.0, tint, 3.0)
		var face := _faces.face(int(rider["peer"]), rider["style"], rider["worn"])
		if face != null:
			draw_texture_rect(face, Rect2(area.position + Vector2(4.0, 6.0), Vector2(62.0, 62.0)), false)
		_ART.fit(self, String(rider["name"]), area.position + Vector2(105.0, 30.0), 15, 78.0, _ART.INK)
		_ART.fit(self, String(state[0]), area.position + Vector2(105.0, 58.0), 14, 78.0, tint.darkened(0.45))


func _state(row: Dictionary, peer: int) -> Array:
	if not ToonNet.trolley_left(row).has(peer):
		return ["Went home", Color(0.55, 0.58, 0.66)]
	for rider: Variant in row.get("again", []):
		if int(rider) == peer:
			return ["Play Again!", Color(0.25, 0.72, 0.3)]
	return ["Buying", Color(1.0, 0.72, 0.25)]
