extends "res://scenes/trolley/trolley_minigame.gd"

## Toon Memory Game. Match two cards of the same rank.
## The bonus card pays an extra point. Everyone plays on one table: each flip is told to
## the group and every screen plays the same flips in the same order.

const _CARD := preload("res://scenes/trolley/memory_card.gd")
## PairingGameGlobals.MaxRankIndexUsed. Three and four toons get a bigger deck.
const _RANKS: Array[int] = [8, 8, 9, 10]
## Where each seat starts in a group, and the way it faces.
const _STARTS: Array[Vector3] = [Vector3(0, 0, -45), Vector3(28, 16, 135), Vector3(28, 0, 45), Vector3(0, 16, -135)]
const _PANEL := preload("res://scenes/trolley/counter_panel.gd")
const _PERFECT := preload("res://scenes/trolley/perfect_sign.gd")
## A held signal waves again this often.
const _SIGNAL_TIME := 1.67
## How long the glow stays on a card. The original moved it twice a second, too fast to
## chase. A toon runs from one corner of the table to the other in three seconds.
const _GLOW_TIME := 4.0
## It blinks for this long before it moves on.
const _GLOW_BLINK := 1.0
## OrthoDrive on the pairing game. Speed 11 is a run. One frame never moves more than 1.
const _TOON_SPEED := 11.0
const _MAX_FRAME_MOVE := 1.0
var _cards: Array[_CARD] = []
var _ranks: Array[int] = []
## The cards each rider has face up, oldest first.
var _open: Dictionary = {}
var _matched: Array[int] = []
var _flips := 0
var _done: Dictionary = {}
var _told_done := false
var _closing := false
var _hold_end := 0.0
var _signal_left := 0.0
var _signalling := false
var _bonus := 0
var _px := 0.0
var _py := 0.0
var _heading_goal := 0.0
var _rest_heading := 0.0
var _rest_pending := 0.0
var _rest_wait := 0.0
var _last_x := 0
var _last_y := 0
var _panel: _PANEL
var _glow: Node3D
var _bonus_order: Array[int] = []
var _bonus_index := -1
# Cards that are face up and were flipped while they glowed. They keep their extra point.
var _lucky: Array[int] = []
var _played := 0.0
var _view_fov := 0.0


func _init() -> void:
	title = "Toon Memory Game"
	instructions = "Press Delete to open a card. Match 2 cards to score a point.  Make a match with the bonus glow and earn an extra point.  Earn more points by keeping the flips low.  Match every card for a Perfect bonus!"
	duration = 120.0


func _build() -> void:
	# PairingGameGlobals.calcGameDuration: 120 seconds in the easiest
	# playground, down to 90 in the hardest.
	duration = 120.0 - 30.0 * _RIDE.difficulty()
	if party_size() > 1:
		instructions = "Press Delete to open a card. Press Control to signal another player to open a card. Match 2 cards to score a point.  Make a match with the bonus glow and earn an extra point.  Earn more points by keeping the flips low.  Match every card for a Perfect bonus!"
	_show("res://assets/minigames/memory_room.glb")
	var deck: Array[int] = []
	for rank in _RANKS[party_size() - 1]:
		for _suit in 4:
			deck.append(rank)
	shared_shuffle(deck)
	var levels := _pick_gags()
	# With only four rows the original spreads them out to fill the table.
	var gap := 5.0 if deck.size() <= 32 else 4.0
	for index in deck.size():
		var col := index % 8
		var row := int(index / 8)
		var card := _lay_card(float(col) * 4.0, float(row) * gap, deck[index], levels[deck[index]])
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(3.2, 2.3, 0.35)
		shape.shape = box
		body.add_child(shape)
		body.set_meta("card", index)
		card.add_child(body)
		_cards.append(card)
		_ranks.append(deck[index])
	_bonus_order = _bonus_path()
	_glow = _make_glow()
	_seat_glow(0, false)
	if party_size() > 1:
		var start := _STARTS[party_index()]
		_px = start.x
		_py = start.y
		_heading_goal = start.z
		_rest_heading = start.z
	_make_toon(_panda(_px, _py, 0.0))
	# The actor stands up through a quarter turn, so the whole turn is set at once.
	_toon.rotation_degrees = Vector3(-90.0, _heading_goal, 0.0)
	_toon.set_locomotion(0.0, false, false, 0.0)
	# Closer than the old 33-unit pullback, with a margin past a tight crop of the grid.
	_aim(14.0, -5.5, 20.7, 14.0, 6.0, 0.0)
	_view_fov = _camera.fov
	_fit_view()
	get_viewport().size_changed.connect(_fit_view)
	_hud.visible = false
	_panel = _PANEL.new()
	_hud.get_parent().add_child(_panel)
	_panel.add(Rect2(-0.33, 0.9, 0.44, 0.125), "Points:", Color(0.24, 0.55, 0.9), Color(0.0, 0.5, 0.0))
	_panel.add(Rect2(0.33, 0.9, 0.44, 0.125), "Flips:", Color(0.95, 0.55, 0.15), Color(0.0, 0.6, 0.0))
	_panel.visible = false


## A window narrower than widescreen would cut off the ends of the front row, so it looks wider.
func _fit_view() -> void:
	var view := get_viewport().get_visible_rect().size
	var narrow := maxf(1.62 / (view.x / maxf(view.y, 1.0)), 1.0)
	_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_view_fov) * 0.5) * narrow))


func begin() -> void:
	super.begin()
	_panel.visible = true


func _play(delta: float) -> void:
	var move := _stick()
	var x_vel := int(move.x)
	var y_vel := int(move.y)
	_steer(x_vel, y_vel, delta)
	var speed := 0.0
	if x_vel != 0 or y_vel != 0:
		var step := Vector2(float(x_vel), float(y_vel)).normalized() * _TOON_SPEED * delta
		if step.length() > _MAX_FRAME_MOVE:
			step = step.normalized() * _MAX_FRAME_MOVE
		_px += step.x
		_py += step.y
		speed = _TOON_SPEED
	# The board is 8 by 5 card slots. The toon stays inside that rectangle.
	_px = clampf(_px, 0.0, 28.0)
	_py = clampf(_py, 0.0, 16.0)
	_toon.position = _panda(_px, _py, 0.0)
	var lift: float = 0.15 if _nearest() >= 0 else 0.0
	_toon.position = _panda(_px, _py, lift)
	_toon.set_locomotion(speed, false, false, delta)
	if x_vel != 0 or y_vel != 0:
		_signalling = false
	elif _signalling:
		_signal_left -= delta
		if _signal_left <= 0.0:
			_signal()
	if _closing:
		_hold_end -= delta
		if _hold_end <= 0.0:
			super._end()
		return
	_played += delta
	_tick_glow()
	if _told_done:
		_check_done()


## The clock ran out. A flip on another screen can still be on its way here, so everyone
## reports in before the table closes.
func _end() -> void:
	if _told_done:
		return
	_told_done = true
	_hide_clock()
	tell(["done"])


func _hide_clock() -> void:
	_hold_clock = true
	duration = 1.0
	_clock_face.visible = false


func _check_done() -> void:
	for peer in riders_left():
		if not _done.has(peer):
			return
	_close()


func _close() -> void:
	if _closing:
		return
	_closing = true
	_hide_clock()
	if _glow != null:
		_glow.visible = false
	# Both endings pay for a low flip count. Clearing the table adds a quarter of the cards.
	var matches := _matched.size() / 2
	payout = float(maxi(1, score)) + _low_flips() * float(matches)
	_hold_end = 1.0
	if _matched.size() == _cards.size():
		perfect_run = true
		payout += float(roundi(float(_cards.size()) / 4.0))
		_PERFECT.raise(self, "PERFECT!!")
		_sfx("MG_pairing_all_matched")
		_hold_end = _PERFECT.LENGTH


## PairingGameGlobals.calcLowFlipModifier: 1 for a near perfect memory, down to 0.
func _low_flips() -> float:
	var ideal := maxf(roundf(float(_matched.size()) * 1.6), 2.0)
	return clampf((ideal * 2.0 - float(_flips)) / ideal, 0.0, 1.0)


## OrthoDrive turns toward the keys, then back to the last held heading when they are released.
func _steer(x_vel: int, y_vel: int, delta: float) -> void:
	if _rest_wait > 0.0:
		_rest_wait = maxf(_rest_wait - delta, 0.0)
		if _rest_wait == 0.0:
			_rest_heading = _rest_pending
	if x_vel != _last_x or y_vel != _last_y:
		_rest_wait = 0.0
		if x_vel == 0 and y_vel == 0:
			_heading_goal = _rest_heading
		else:
			var heading := _move_heading(x_vel, y_vel)
			var was_diagonal := _last_x != 0 and _last_y != 0
			var now_diagonal := x_vel != 0 and y_vel != 0
			if was_diagonal and not now_diagonal:
				_rest_pending = heading
				_rest_wait = 0.05
			else:
				_rest_heading = heading
			_heading_goal = heading
		_last_x = x_vel
		_last_y = y_vel
	var current := deg_to_rad(_toon.rotation_degrees.y)
	var goal := deg_to_rad(_heading_goal)
	_toon.rotation_degrees.y = rad_to_deg(rotate_toward(current, goal, deg_to_rad(900.0) * delta))


## OrthoDrive's heading table. Panda heading 0 faces +Y, which is this toon's yaw 0.
func _move_heading(x_vel: int, y_vel: int) -> float:
	if x_vel == 0 and y_vel > 0:
		return 0.0
	if x_vel == 0 and y_vel < 0:
		return 180.0
	if x_vel > 0 and y_vel == 0:
		return -90.0
	if x_vel < 0 and y_vel == 0:
		return 90.0
	if x_vel > 0 and y_vel > 0:
		return -45.0
	if x_vel < 0 and y_vel > 0:
		return 45.0
	if x_vel > 0 and y_vel < 0:
		return -135.0
	return 135.0


func _unhandled_input(event: InputEvent) -> void:
	if not playing or _closing:
		return
	if event is InputEventJoypadButton:
		if Keybinds.matches(event, "jump") and party_size() > 1:
			_signalling = event.is_pressed()
			if _signalling:
				_signal()
			else:
				_toon.clear_gesture()
		elif Keybinds.event_is(event, "use"):
			_ask_flip(_nearest())
	if event is InputEventKey:
		var key := event as InputEventKey
		if (Keybinds.matches(event, "jump") or (key.keycode == KEY_CTRL and Keybinds.spare(KEY_CTRL, "jump"))) and not key.echo and party_size() > 1:
			_signalling = key.pressed
			if key.pressed:
				_signal()
			else:
				_toon.clear_gesture()
		elif key.pressed and not key.echo and (key.keycode == KEY_DELETE or key.keycode == KEY_INSERT):
			_ask_flip(_nearest())
	elif event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			# A toon can only turn the card it stands on, with the mouse as with the key.
			var at := _clicked(click.position)
			if at >= 0 and at == _nearest():
				_ask_flip(at)


func _clicked(spot: Vector2) -> int:
	var origin := _camera.project_ray_origin(spot)
	var end := origin + _camera.project_ray_normal(spot) * 80.0
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin, end))
	var collider := hit.get("collider") as Node
	return int(collider.get_meta("card")) if collider != null and collider.has_meta("card") else -1


## Jump and call, so another toon knows which card to open.
func _signal() -> void:
	_signal_left = _SIGNAL_TIME
	_toon.play_emote(1)
	tell(["signal"])


## The card underfoot. One that is already matched still counts, so nothing flips there.
func _nearest() -> int:
	var best := -1
	var gap := 3.6
	for index in _cards.size():
		var dist := _cards[index].position.distance_to(_toon.position)
		if dist < gap:
			gap = dist
			best = index
	return best


func _ask_flip(index: int) -> void:
	if index >= 0 and not _matched.has(index) and not _is_open(index):
		tell(["flip", index, _bonus])


func _is_open(index: int) -> bool:
	for shown: Array in _open.values():
		if shown.has(index):
			return true
	return false


func _heard(peer: int, note: Array) -> void:
	match String(note[0]):
		"signal":
			_sfx("MG_pairing_jumping_signal")
		"done":
			_done[peer] = true
		"flip":
			if not _closing:
				_flip(peer, int(note[1]), int(note[2]))


## DistributedPairingGameAI.openCardRequest. A toon alone may have two cards up, and the
## third turns both back down. In a group each toon has one, and anyone's cards can match.
func _flip(peer: int, index: int, bonus: int) -> void:
	if index < 0 or index >= _cards.size() or _matched.has(index) or _is_open(index):
		return
	var mine: Array = _open.get_or_add(peer, [])
	var most := 2 if party_size() == 1 else 1
	if mine.size() >= most:
		for _card in mine.size():
			var old := int(mine.pop_front())
			_lucky.erase(old)
			_turn(_cards[old], false)
	mine.append(index)
	_turn(_cards[index], true)
	if bonus == index:
		_lucky.append(index)
	_flips += 1
	var other := _match_for(index)
	if other >= 0:
		for shown: Array in _open.values():
			shown.erase(index)
			shown.erase(other)
		_matched.append(index)
		_matched.append(other)
		var lucky := bonus == index or bonus == other or _lucky.has(other)
		score += 2 if lucky else 1
		_sfx("MG_pairing_match_bonus_both" if lucky else "MG_pairing_match")
		_lucky.erase(index)
		_lucky.erase(other)
		_cards[index].fade()
		_cards[other].fade()
	_panel.set_count(0, score)
	_panel.set_count(1, _flips)
	# Green while the memory is good, then red as the bonus runs out.
	var good := _low_flips()
	_panel.set_ink(1, Color(0.85 * (1.0 - good), 0.6 * good, 0.0))
	if _matched.size() == _cards.size():
		_close()


func _match_for(index: int) -> int:
	for shown: Array in _open.values():
		for card: int in shown:
			if card != index and _ranks[card] == _ranks[index]:
				return card
	return -1


## A random gag from each card's own track, the same ones on every screen. Two kinds of card
## from one track never share a gag, or they would look like a match.
func _pick_gags() -> Array[int]:
	var levels: Array[int] = []
	var used: Array[Vector2i] = []
	for track in _CARD.TRACKS:
		var level := shared_int(ToonLoadout.LEVEL_COUNT)
		while used.has(Vector2i(track, level)):
			level = (level + 1) % ToonLoadout.LEVEL_COUNT
		used.append(Vector2i(track, level))
		levels.append(level)
	return levels


func _lay_card(x: float, y: float, rank: int, level: int) -> _CARD:
	var card := _CARD.new()
	add_child(card)
	card.setup(rank, level, _panda(x, y, 0.08))
	return card


func _turn(card: _CARD, face_up: bool) -> void:
	card.turn(face_up)
	_sfx("MG_pairing_card_flip_face_up" if face_up else "MG_pairing_card_flip_face_down")


## The glow is the garden-sign glow, scaled like the original bonus marker.
func _make_glow() -> Node3D:
	var the_sign := _prop("res://assets/minigames/garden_sign.glb")
	if the_sign == null:
		return null
	add_child(the_sign)
	the_sign.scale = Vector3(2.5, 2.5, 2.5)
	_keep_named(the_sign, "glow")
	return the_sign


## calcBonusTraversal walks every card, two columns at a time.
func _bonus_path() -> Array[int]:
	var order: Array[int] = []
	var half := 4
	for i in half:
		for side in 2:
			var col := i + side * half
			for row in 5:
				var card := row * 8 + col
				if card >= 0 and card < _cards.size():
					order.append(card)
	return order


func _tick_glow() -> void:
	if _bonus_order.is_empty():
		return
	var count := _bonus_order.size()
	var index := int(_played / _GLOW_TIME) % count
	# It never sits on a card that is already matched.
	for _card in count:
		if not _matched.has(_bonus_order[index]):
			break
		index = (index + 1) % count
	if index != _bonus_index:
		_seat_glow(index, true)
	if _glow != null:
		var left := _GLOW_TIME - fmod(_played, _GLOW_TIME)
		_glow.visible = left > _GLOW_BLINK or fmod(left, 0.25) < 0.16


func _seat_glow(index: int, chime: bool) -> void:
	_bonus_index = index
	_bonus = _bonus_order[index]
	if _glow != null:
		_glow.position = _cards[_bonus].position + Vector3(0.0, 0.05, 0.0)
	if chime:
		_sfx("MG_pairing_bonus_moves", 0.25)


func _keep_named(root: Node, keep: String) -> void:
	if root is MeshInstance3D and root.name != keep:
		(root as MeshInstance3D).visible = false
	for child in root.get_children():
		_keep_named(child, keep)
