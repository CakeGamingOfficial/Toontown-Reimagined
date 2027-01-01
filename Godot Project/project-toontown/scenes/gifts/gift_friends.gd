extends "res://scenes/gui/bright_screen.gd"

## Picks the friend a gift from Clarabelle's Cattlelog is for. The ones who are playing come first.

signal picked(friend: Dictionary)

const _ROW := preload("res://scenes/friends/friend_row.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")

var _friends: Array = []
var _rows: Array[Button] = []
var _faces: Node
var _scroll: ScrollContainer
var _grid: GridContainer
var _shut: Button


func _init() -> void:
	super()
	layer = 102  # Over the Cattlelog.


func _build() -> void:
	_friends = FriendsBook.page(2).filter(func(friend: Dictionary) -> bool: return FriendsBook.avatar_of(friend) > 0)
	var here := _friends.filter(FriendsBook.is_online)
	_friends = here + _friends.filter(func(friend: Dictionary) -> bool: return not FriendsBook.is_online(friend))
	wide = 600.0
	tall = 136.0 + clampf(ceili(_friends.size() / 2.0) * 54.0, 120.0, 378.0)
	_faces = _FACES.new()
	add_child(_faces)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = 2
	_scroll.add_child(_grid)
	for friend: Dictionary in _friends:
		var row := _ROW.new()
		row.record = friend
		row.pressed.connect(_pick.bind(friend))
		_grid.add_child(row)
		_rows.append(row)
	_shut = BUTTON.make(card, "no", "Never Mind", LOOK.RED, _escape)


func _seat() -> void:
	_scroll.position = Vector2(20.0, 66.0) * k
	_scroll.size = Vector2(wide - 36.0, tall - 136.0) * k
	_grid.add_theme_constant_override("h_separation", int(8.0 * k))
	_grid.add_theme_constant_override("v_separation", int(6.0 * k))
	for row in _rows:
		row.call("fit", 272.0, k)
	_shut.call("seat", wide * 0.5 - 80.0, tall - 58.0, 160.0, 40.0, k)


func _process(_delta: float) -> void:
	for index: int in _rows.size():
		var friend: Dictionary = _friends[index]
		var av := FriendsBook.avatar_of(friend)
		var where := ToonSocial.lookup(av)
		var style: Variant = where.get("style", friend.get("style", {}))
		var worn: Variant = where.get("accessories", friend.get("worn", {}))
		var face: Texture2D = _faces.call("face", av, style if style is Dictionary else {}, worn if worn is Dictionary else {})
		_rows[index].call("update", not where.is_empty(), "Playing now" if not where.is_empty() else "Gets it next time they play", face)


func _paint() -> void:
	SHEET.frame(card, Rect2(Vector2.ZERO, card.size), "Who is the gift for?", LOOK.PINK, k)
	if _friends.is_empty():
		put("Your friends list is empty.", wide * 0.5, 112.0, 22.0, wide - 60.0)
		put("Click a Toon and make friends first, then you can send them gifts.", wide * 0.5, 140.0, 15.0, wide - 60.0)


func _pick(friend: Dictionary) -> void:
	picked.emit(friend)
	queue_free()


func _escape() -> void:
	queue_free()
