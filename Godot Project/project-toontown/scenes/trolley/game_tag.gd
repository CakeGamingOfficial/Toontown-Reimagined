extends "res://scenes/trolley/trolley_minigame.gd"

## Tag Game. Treasures are worth 2 jellybeans each. The toon who is IT cannot
## pick them up and runs 1.3 times faster, until they tag somebody else. A toon
## who was just tagged spins on the spot for a second, so the rest can scatter.
##
## With friends aboard, every game works out who is IT the same way. Each player
## shares one number: their score, how many tags there had been when they last
## tagged someone, and who that was. The newest tag wins. Alone, three other
## toons play along.

const _SPEED := 20.0
const _IT_SPEED := 1.3
const _BOT_SPEED := 17.0
const _BOT_IT_SPEED := 21.5
const _TAG_REACH := 3.0
const _GRAB_REACH := 2.6
const _DAZE := 1.0
## The hedge ring just inside the fence, and the tree at the top of the arena.
const _RADIUS := 60.0
const _TREE := Vector2(0, 60)
const _TREE_R := 9.0
const _TREASURES := 5
const _RESPAWN := 3.0
const _WORTH := 2
const _CAMERA := Vector2(-27.0, 25.0)
const _SPOTS: Array[Vector2] = [
	Vector2(0, 0), Vector2(6, 24), Vector2(0, 42), Vector2(-6, -24),
	Vector2(0, -48), Vector2(24, 0), Vector2(48, 6), Vector2(-24, -6),
	Vector2(-48, 0), Vector2(26, 24), Vector2(-24, 26), Vector2(24, -24),
	Vector2(-30, -24), Vector2(26, 40), Vector2(22, -46), Vector2(-28, 40),
	Vector2(-24, -44), Vector2(42, -26), Vector2(-44, -24), Vector2(44, 28),
]
const _STARTS: Array[Vector2] = [
	Vector2(0, 12), Vector2(12, 0), Vector2(0, -12), Vector2(-12, 0),
]
## The treasure from the playground the trolley left.
const _SHAPES := {
	1000: "res://assets/neighborhoods/donalds_dock/props/starfish_treasure_solid.glb",
	2000: "res://assets/neighborhoods/toontown_central/props/icecream_solid.glb",
	3000: "res://assets/neighborhoods/the_burrrgh/props/snowflake_treasure_solid.glb",
	4000: "res://assets/neighborhoods/minnies_melodyland/props/music_treasure_solid.glb",
	5000: "res://assets/neighborhoods/daisy_gardens/props/flower_treasure_solid.glb",
	9000: "res://assets/neighborhoods/donalds_dreamland/props/zzz_treasure_solid.glb",
}
const _SHADOW := preload("res://assets/neighborhoods/toontown_central/props/drop_shadow.png")

var _live := false
var _me := 0
var _px := 0.0
var _py := 0.0
var _heading := 0.0
var _daze := 0.0
var _it := 0
var _was_it := -1
var _tags_made := 0
## The last tag this toon made, and the seat it caught. It stays in the shared
## number, so a tag that arrives late is still counted.
var _my_tag_at := 0
var _my_tag_on := 0
var _it_age := 0.0
var _missing := 0.0
var _elapsed := 0.0
var _luck := 0
var _sent := -1
var _sent_wait := 0.0
var _bots: Array[Dictionary] = []
var _treasures: Array[Dictionary] = []
var _scores: Array[int] = []
var _cards: Array[MinigameBoard] = []
var _crown: Node3D
var _crown_text: Label3D
var _banner: Label
var _pointer: Control
var _look := Vector2.ZERO


func _init() -> void:
	title = "Tag Game"
	instructions = "Collect the treasures. You cannot collect treasure when you are IT!\nTag another Toon to make them IT."
	duration = 60.0


func _build() -> void:
	_show("res://assets/minigames/tag_arena.glb")
	_live = party_size() > 1
	_luck = shared_int(1000000)
	var count := party_size() if _live else 4
	_me = party_index() if _live else 0
	_it = shared_int(count)
	for _i in count:
		_scores.append(0)
	var spot: Vector2 = _STARTS[_me]
	_px = spot.x
	_py = spot.y
	_look = spot
	_make_toon(_panda(_px, _py, 0.0))
	_heading = _heading_of(spot)
	_stand(_toon, _heading)
	if not _live:
		for who in range(1, count):
			_add_bot(who)
	for slot in _TREASURES:
		_add_treasure(slot)
	_build_crown()
	_build_hud()
	show_board("avatar")
	_make_cards()
	_follow(1.0)
	_announce(false)


func begin() -> void:
	super.begin()
	for card in _cards:
		card.visible = true
		card.prime(0)
		card.relayout()
	_banner.visible = true
	_pop()


func _play(delta: float) -> void:
	_elapsed += delta
	_it_age += delta
	if _live:
		_hear()
		_replace_missing(delta)
	_walk(delta)
	for bot in _bots:
		_drive(bot, delta)
	_tick_treasures(delta)
	_try_tag()
	_follow(1.0 - exp(-9.0 * delta))
	_move_crown()
	_pointer.queue_redraw()
	_scores[_me] = score
	for index in _cards.size():
		if _cards[index] != _board:
			_cards[index].sync(_scores[index])
	if _live:
		_tell(delta)


# ---- Moving ----------------------------------------------------------------


func _walk(delta: float) -> void:
	var wish := _stick()
	if wish.length() > 1.0:
		wish = wish.normalized()
	if _daze > 0.0:
		_daze -= delta
		var turn := 1.0 - clampf(_daze / _DAZE, 0.0, 1.0)
		_stand(_toon, _heading + 720.0 * (1.0 - (1.0 - turn) * (1.0 - turn)))
		_toon.set_locomotion(0.0, false, false, delta)
		return
	var moving := wish.length() > 0.1
	if moving:
		var speed := _SPEED * (_IT_SPEED if _it == _me else 1.0)
		var next := _fence(Vector2(_px, _py) + wish * speed * delta)
		_px = next.x
		_py = next.y
		_heading = rad_to_deg(lerp_angle(deg_to_rad(_heading), deg_to_rad(_heading_of(wish)), 1.0 - exp(-14.0 * delta)))
	_toon.position = _panda(_px, _py, 0.0)
	_stand(_toon, _heading)
	_toon.set_locomotion(9.0 if moving else 0.0, false, false, delta)


## Keeps a toon inside the ring of the arena and out of the tree.
func _fence(at: Vector2) -> Vector2:
	var away := at - _TREE
	if away.length() < _TREE_R:
		at = _TREE + (away.normalized() if away.length() > 0.01 else Vector2(0, -1)) * _TREE_R
	return at.limit_length(_RADIUS)


func _heading_of(move: Vector2) -> float:
	return rad_to_deg(atan2(-move.x, move.y))


## The actor stands up through a quarter turn of its own. Without it the toon
## lies on its back.
func _stand(actor: Node3D, heading: float) -> void:
	actor.rotation_degrees = Vector3(-90.0, wrapf(heading, -180.0, 180.0), 0.0)


func _follow(share: float) -> void:
	_look = _look.lerp(Vector2(_px, _py), share)
	_aim(_look.x, _look.y + _CAMERA.x, _CAMERA.y, _look.x, _look.y + 4.0, 1.0)


# ---- The three toons who play along when nobody else is aboard --------------


func _add_bot(who: int) -> void:
	var actor := ToonActor.new()
	actor.name = "Racer%d" % who
	add_child(actor)
	var style := ToonStyle.random_named("f" if who == 2 else "m")
	# A long name does not fit on the score card.
	for _try in 40:
		if style.display_name().length() <= 14:
			break
		style = ToonStyle.random_named("f" if who == 2 else "m")
	actor.show_style(style)
	var at: Vector2 = _STARTS[who]
	actor.position = _panda(at.x, at.y, 0.0)
	var called := style.display_name()
	if _tags != null and called != "":
		_tags.add(actor, called, "player")
	var bot := {
		"who": who, "actor": actor, "style": style, "name": called,
		"at": at, "way": at.normalized(), "daze": 0.0, "drift": randf() * TAU,
	}
	_bots.append(bot)
	_stand(actor, _heading_of(at))


func _drive(bot: Dictionary, delta: float) -> void:
	var actor := bot["actor"] as ToonActor
	var who := int(bot["who"])
	var at: Vector2 = bot["at"]
	var way: Vector2 = bot["way"]
	if float(bot["daze"]) > 0.0:
		bot["daze"] = float(bot["daze"]) - delta
		var turn := 1.0 - clampf(float(bot["daze"]) / _DAZE, 0.0, 1.0)
		_stand(actor, _heading_of(way) + 720.0 * (1.0 - (1.0 - turn) * (1.0 - turn)))
		actor.set_locomotion(0.0, false, false, delta)
		return
	bot["drift"] = float(bot["drift"]) + delta * 1.7
	var wish := _hunt(who, at) if who == _it else _dodge(who, at, float(bot["drift"]))
	# The rim turns them back before they run along it.
	var rim := smoothstep(_RADIUS - 16.0, _RADIUS, at.length())
	if who != _it:
		wish -= at.normalized() * rim * 2.4
	var trunk := at - _TREE
	if trunk.length() < _TREE_R + 7.0:
		wish += trunk.normalized() * 1.5
	if wish.length() > 0.05:
		var turned := lerp_angle(way.angle(), wish.angle(), 1.0 - exp(-7.0 * delta))
		way = Vector2.from_angle(turned)
	bot["way"] = way
	var speed := _BOT_IT_SPEED if who == _it else _BOT_SPEED
	at = _fence(at + way * speed * delta)
	bot["at"] = at
	actor.position = _panda(at.x, at.y, 0.0)
	_stand(actor, _heading_of(way))
	actor.set_locomotion(9.0, false, false, delta)


## Close toons and toons with a full pocket are worth chasing. The one who just
## made this toon IT is not, or the same two would swap it back and forth.
func _hunt(who: int, at: Vector2) -> Vector2:
	var best := 1e9
	var prey := Vector2.ZERO
	for other in _scores.size():
		if other == who:
			continue
		var gap := at.distance_to(_feet(other)) - minf(float(_scores[other]), 30.0) * 0.5
		if other == _was_it and _scores.size() > 2:
			gap += 60.0
		if gap < best:
			best = gap
			prey = _feet(other)
	return (prey - at).normalized()


func _dodge(who: int, at: Vector2, drift: float) -> Vector2:
	var threat := at - _feet(_it)
	var scare := clampf((24.0 - threat.length()) / 16.0, 0.0, 1.0)
	var wish := threat.normalized() * scare * 2.6
	# Sidestep rather than run in a straight line that a faster toon always wins.
	wish += threat.normalized().orthogonal() * scare * sin(drift)
	var best := 1e9
	var bean := Vector2.ZERO
	for treasure in _treasures:
		if float(treasure["wait"]) > 0.0:
			continue
		var spot: Vector2 = treasure["at"]
		var cost := at.distance_to(spot) - minf(_feet(_it).distance_to(spot), 24.0) * 0.8
		if cost < best:
			best = cost
			bean = spot
	if best < 1e8:
		wish += (bean - at).normalized() * (1.0 - scare * 0.7)
	for other in _scores.size():
		var gap := at - _feet(other)
		if other != who and other != _it and gap.length() < 6.0 and gap.length() > 0.01:
			wish += gap.normalized() * 0.5
	return wish


# ---- Treasures --------------------------------------------------------------


func _add_treasure(slot: int) -> void:
	var hood := int(_RIDE.hood)
	var root := Node3D.new()
	root.name = "Treasure%d" % slot
	add_child(root)
	var model := _prop(String(_SHAPES.get(hood, _SHAPES[2000])))
	if model == null:
		model = _ball(0.8, Color(1.0, 0.85, 0.15))
		model.position.y = 1.0
	root.add_child(model)
	model.scale *= 1.35
	var shade := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = Vector2(3.4, 3.4)
	shade.mesh = quad
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(0, 0, 0, 0.5)
	paint.albedo_texture = _SHADOW
	shade.material_override = paint
	root.add_child(shade)
	shade.position.y = 0.06
	_treasures.append({"node": root, "model": model, "at": Vector2.ZERO, "turn": 0, "wait": 0.0})
	_put_out(slot)


## Every game puts the same treasure in the same place, because the spot comes
## from the trolley's shared number, the treasure, and how often it was taken.
func _put_out(slot: int) -> void:
	var treasure: Dictionary = _treasures[slot]
	var roll := RandomNumberGenerator.new()
	roll.seed = hash("%d:%d:%d" % [_luck, slot, int(treasure["turn"])])
	# Each treasure keeps to its own share of the spots, so two never overlap.
	var pick := slot + _TREASURES * roll.randi_range(0, _SPOTS.size() / _TREASURES - 1)
	var spot: Vector2 = _SPOTS[pick] + Vector2(roll.randf_range(-4.0, 4.0), roll.randf_range(-4.0, 4.0))
	treasure["at"] = spot
	treasure["wait"] = 0.0
	var node := treasure["node"] as Node3D
	node.position = _panda(spot.x, spot.y, 0.0)
	node.scale = Vector3.ONE * 0.05
	node.visible = true
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _tick_treasures(delta: float) -> void:
	var taken: Array = []
	if _live:
		var raw: Variant = ToonNet.minigame_state().get("taken", [])
		if raw is Array:
			for item in raw as Array:
				taken.append(int(item))
	for slot in _treasures.size():
		var treasure: Dictionary = _treasures[slot]
		(treasure["model"] as Node3D).rotate_y(delta * 1.2)
		if float(treasure["wait"]) > 0.0:
			treasure["wait"] = float(treasure["wait"]) - delta
			if float(treasure["wait"]) <= 0.0:
				treasure["turn"] = int(treasure["turn"]) + 1
				_put_out(slot)
			continue
		var id := int(treasure["turn"]) * _TREASURES + slot
		if taken.has(id):
			_pick_up(slot)
			continue
		for who in _scores.size():
			if who == _it or (_live and who != _me):
				continue
			if _feet(who).distance_to(treasure["at"]) > _GRAB_REACH:
				continue
			if who == _me:
				score += _WORTH
				_sfx("SZ_DD_treasure")
				if _live and id < 256:
					ToonNet.note_minigame("take", id)
			else:
				_scores[who] += _WORTH
			_pick_up(slot)
			break


## The treasure hops up over the toon who took it and shrinks away.
func _pick_up(slot: int) -> void:
	var treasure: Dictionary = _treasures[slot]
	treasure["wait"] = _RESPAWN
	var node := treasure["node"] as Node3D
	var tween := node.create_tween()
	tween.tween_property(node, "position", node.position + Vector3(0.0, 4.5, 0.0), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(node, "scale", Vector3.ONE * 0.05, 0.4)
	tween.tween_callback(func() -> void: node.visible = false)


# ---- Who is IT --------------------------------------------------------------


func _feet(who: int) -> Vector2:
	if who == _me:
		return Vector2(_px, _py)
	if _live:
		var actor := _remotes.actor_for(party_peer(who)) if _remotes != null else null
		# Somebody who has left is nowhere near anyone.
		return panda_of(actor) if actor != null and actor.visible else Vector2(9999, 9999)
	return _bots[who - 1]["at"]


func _body(who: int) -> Node3D:
	if who == _me:
		return _toon
	if _live:
		return _remotes.actor_for(party_peer(who)) if _remotes != null else null
	return _bots[who - 1]["actor"]


func _called(who: int) -> String:
	if _live:
		return party_name(who)
	return String(_bots[who - 1]["name"]) if who > 0 else "You"


## The toon who is IT decides whether they touched someone. Alone, this game
## decides for everyone.
func _try_tag() -> void:
	if _it_age < _DAZE + 0.2:
		return
	if _live and _it != _me:
		return
	var from := _feet(_it)
	var best := _TAG_REACH
	var caught := -1
	for who in _scores.size():
		if who == _it:
			continue
		var gap := from.distance_to(_feet(who))
		if gap < best:
			best = gap
			caught = who
	if caught >= 0:
		_claim(caught)


func _claim(who: int) -> void:
	_tags_made += 1
	_my_tag_at = _tags_made
	_my_tag_on = who
	_make_it(who)
	_sent_wait = 0.0


func _make_it(who: int) -> void:
	_was_it = _it
	_it = who
	_it_age = 0.0
	_missing = 0.0
	if who == _me:
		_daze = _DAZE
	elif not _live:
		_bots[who - 1]["daze"] = _DAZE
	_sfx("MG_Tag_A" if who == _me else "MG_Tag_C")
	_announce(true)


## One number for each player: score, tags so far, and who the last tag caught.
func _tell(delta: float) -> void:
	_sent_wait -= delta
	var word := clampi(score, 0, 255)
	word |= (_my_tag_at & 1023) << 8
	word |= _my_tag_on << 18
	if word == _sent or _sent_wait > 0.0:
		return
	_sent = word
	_sent_wait = 0.25
	ToonNet.note_minigame("tug", word)


func _hear() -> void:
	var raw: Variant = ToonNet.minigame_state().get("tugs", {})
	if not (raw is Dictionary):
		return
	var newest := _tags_made
	var caught := -1
	for who in _scores.size():
		var word := int((raw as Dictionary).get(str(party_peer(who)), 0))
		if who == _me:
			continue
		_scores[who] = word & 255
		var made := (word >> 8) & 1023
		if made > newest or (made == newest and made > 0 and made == _my_tag_at and who < _me):
			newest = made
			caught = (word >> 18) & 3
	if caught < 0:
		return
	_tags_made = newest
	# Two tags at once. The lower seat's one counts, in every game.
	if _my_tag_at == newest:
		_my_tag_at = 0
	if caught < _scores.size() and caught != _it:
		_make_it(caught)


## Whoever is IT may drop out of the ride. The first toon still here takes over.
func _replace_missing(delta: float) -> void:
	if _elapsed < 5.0 or _it == _me or _body(_it) != null:
		_missing = 0.0
		return
	_missing += delta
	if _missing < 2.5:
		return
	for who in _me:
		if _body(who) != null:
			return
	_claim(_me)


# ---- Signs ------------------------------------------------------------------


func _build_crown() -> void:
	_crown = Node3D.new()
	_crown.name = "ItSign"
	add_child(_crown)
	_crown_text = Label3D.new()
	_crown_text.text = "IT!"
	_crown_text.font = ToonGui.sign_font()
	_crown_text.font_size = 96
	_crown_text.pixel_size = 0.022
	_crown_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_crown_text.modulate = Color(1.0, 0.25, 0.15)
	_crown_text.outline_modulate = Color(1, 1, 1)
	_crown_text.outline_size = 22
	_crown.add_child(_crown_text)
	var ring := MeshInstance3D.new()
	var hoop := TorusMesh.new()
	hoop.inner_radius = 1.9
	hoop.outer_radius = 2.3
	ring.mesh = hoop
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(1.0, 0.25, 0.15)
	ring.material_override = paint
	ring.scale = Vector3(1.0, 0.25, 1.0)
	ring.position.y = 0.1
	_crown.add_child(ring)


func _move_crown() -> void:
	var body := _body(_it)
	_crown.visible = body != null and body.visible
	if not _crown.visible:
		return
	_crown.position = Vector3(body.position.x, 0.0, body.position.z)
	_crown_text.position.y = 6.6 + absf(sin(_elapsed * 5.0)) * 0.7


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 21
	add_child(layer)
	_pointer = Control.new()
	_pointer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(_draw_pointer)
	layer.add_child(_pointer)
	_banner = Label.new()
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	layer.add_child(_banner)


func _announce(pop: bool) -> void:
	if _banner == null:
		return
	var mine := _it == _me
	_banner.text = "You are IT!" if mine else "%s is IT!" % _called(_it)
	var px := _font_px(0.15)
	ToonGui.style_sign(_banner, Color(1.0, 0.35, 0.2) if mine else Color(1.0, 0.95, 0.4), px, Color(0.1, 0.1, 0.3), maxi(int(px / 6), 2))
	var box := _aspect_rect(0.0, -0.78, 2.4, 0.24)
	_banner.position = box.position
	_banner.size = box.size
	_banner.pivot_offset = box.size * 0.5
	if pop:
		_pop()


func _pop() -> void:
	_banner.scale = Vector2.ONE * 1.8
	var tween := _banner.create_tween()
	tween.tween_property(_banner, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_view_resized() -> void:
	super._on_view_resized()
	_announce(false)


## An arrow at the edge of the screen. It points at IT, or at the nearest toon to
## chase when this toon is IT.
func _draw_pointer() -> void:
	if not playing or _camera == null:
		return
	var goal := _it
	if _it == _me:
		var best := 1e9
		for who in _scores.size():
			var gap := _feet(who).distance_to(Vector2(_px, _py))
			if who != _me and gap < best:
				best = gap
				goal = who
	var there := _feet(goal)
	if goal == _me or there.x > 9000.0:
		return
	var view := _pointer.size
	var point := _panda(there.x, there.y, 2.0)
	var shown := _camera.unproject_position(point)
	if not _camera.is_position_behind(point) and Rect2(Vector2.ZERO, view).grow(-20.0).has_point(shown):
		return
	var way := Vector2(there.x - _px, _py - there.y).normalized()
	# Clear of the score cards on top and the banner underneath.
	var middle := Vector2(view.x * 0.5, view.y * 0.47)
	var reach := minf((middle.x - view.y * 0.08) / maxf(absf(way.x), 0.001), view.y * 0.27 / maxf(absf(way.y), 0.001))
	var tip := middle + way * reach
	var side := way.orthogonal()
	var size := view.y * 0.045
	var color := Color(1.0, 0.95, 0.4) if _it == _me else Color(1.0, 0.25, 0.15)
	for pass_ in 2:
		var grow := size * (1.35 if pass_ == 0 else 1.0)
		_pointer.draw_colored_polygon(PackedVector2Array([tip + way * grow, tip - way * grow * 0.6 + side * grow * 0.8, tip - way * grow * 0.6 - side * grow * 0.8]), Color(0.1, 0.1, 0.3) if pass_ == 0 else color)


## Everyone's score card, right to left from the clock.
func _make_cards() -> void:
	var count := _scores.size()
	for index in count:
		var card := _board
		if index != _me:
			card = MinigameBoard.new()
			if _live:
				var rider: Dictionary = _RIDE.riders[index] if index < _RIDE.riders.size() else {}
				var look: Variant = rider.get("style", {})
				if look is Dictionary and not (look as Dictionary).is_empty():
					card.who = ToonStyle.from_dict(look)
				var state := ToonNet.latest("toon:%d" % party_peer(index))
				card.who_laff = Vector2i(int(state.get("hp", 15)), int(state.get("max_hp", 15)))
			else:
				card.who = _bots[index - 1]["style"]
			card.who_name = _called(index)
			_board.get_parent().add_child(card)
			card.visible = false
			card.open("avatar")
		card.move_to(Vector2(0.75 - 0.4 * float(count - 1 - index), 0.85))
		_cards.append(card)
