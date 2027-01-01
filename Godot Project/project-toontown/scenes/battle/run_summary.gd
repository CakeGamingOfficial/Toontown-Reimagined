extends RefCounted
class_name RunSummary

## A short card at the end of a facility or a boss. The numbers are the gags
## that landed during the run: damage, laff restored, how many gags were used,
## and how long the run took.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _OK_UP := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_UP.png")
const _OK_DOWN := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_DN.png")
const _OK_HOVER := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_Rllvr.png")

static var _on := false
static var _kind := ""
static var _started := 0
static var _rows: Dictionary = {}
# The score of every battle seen this run, by battle id.
static var _fights: Dictionary = {}
# What each Toon earned in the battles of this trip that showed no card.
static var _held: Dictionary = {}


static func start(kind: String) -> void:
	_on = true
	_kind = kind
	_started = Time.get_ticks_msec()
	_rows.clear()
	_fights.clear()
	drop_held(true)
	(load("res://scenes/shticker/disguise_page.gd") as GDScript).get("trip_pay").fill(0)


## The server keeps the score on the battle, and the battle goes out to everyone
## in the room. The card is drawn on each player's own screen, so it reads that.
static func note(fight: Dictionary, peer: int, who: String, damage: int, healed: int, gags: int) -> void:
	if peer <= 0:
		return
	var score: Array = fight.get("score", [])
	fight["score"] = score
	var row: Dictionary = {}
	for item: Dictionary in score:
		if int(item.get("id", 0)) == peer:
			row = item
	if row.is_empty():
		# A trap laid by a called-in friend still scores for the toon who called.
		for toon: Dictionary in fight.get("toons", []):
			if int(toon.get("id", 0)) == peer:
				who = String(toon.get("name", who))
		row = {"id": peer, "name": who, "damage": 0, "toonup": 0, "gags": 0}
		score.append(row)
	row["damage"] = int(row["damage"]) + maxi(damage, 0)
	row["toonup"] = int(row["toonup"]) + maxi(healed, 0)
	row["gags"] = int(row["gags"]) + maxi(gags, 0)


## Each battle carries its whole score, so reading the same one twice is safe.
static func take(fights: Array) -> void:
	if not _on or not _inside():
		return
	for item: Variant in fights:
		if item is Dictionary and (item as Dictionary).has("score"):
			var fight: Dictionary = item
			_fights[int(fight.get("id", 0))] = (fight["score"] as Array).duplicate(true)


static func _add_up() -> void:
	_rows.clear()
	for score: Array in _fights.values():
		for item: Dictionary in score:
			var peer := int(item.get("id", 0))
			var row: Dictionary = _rows.get(peer, {"name": String(item.get("name", "")), "damage": 0, "toonup": 0, "gags": 0})
			for field: String in ["damage", "toonup", "gags"]:
				row[field] = int(row[field]) + int(item.get(field, 0))
			_rows[peer] = row


static func present() -> void:
	if not _on:
		return
	_on = false
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.name = "RunSummary"
	tree.current_scene.add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	var view := root.get_viewport().get_visible_rect().size
	var u := view.y / 720.0
	var card := Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size = Vector2(660.0, 420.0) * u
	card.position = (view - card.size) * 0.5
	root.add_child(card)
	var facts := _facts()
	card.draw.connect(func() -> void: _draw_card(card, u, facts))
	var button := TextureButton.new()
	button.texture_normal = _OK_UP
	button.texture_pressed = _OK_DOWN
	button.texture_hover = _OK_HOVER
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.size = Vector2(54.0, 54.0) * u
	button.position = card.position + Vector2(card.size.x * 0.5 - button.size.x * 0.5, card.size.y - 80.0 * u)
	ToonGui.button_sounds(button)
	root.add_child(button)
	# A lambda gets its own copy of a plain local, so setting it inside the
	# button's callback never reached this loop. An array is shared, so the
	# press is seen here and the card closes.
	var done: Array[bool] = [false]
	button.pressed.connect(func() -> void: done[0] = true)
	while not done[0] and is_instance_valid(layer):
		await tree.process_frame
	if is_instance_valid(layer):
		layer.queue_free()


static func _inside() -> bool:
	var path := _scene_path()
	return path.contains("sellbot_factory") or path.contains("cashbot_mint") or path.contains("lawbot_office") or path.contains("bossbot_course") or path.contains("protobot_blueprint") or path.contains("protobot_works") or path.contains("protobot_chamber") or path.contains("protobot_concept") or path.ends_with("sellbot_vp.tscn") or path.ends_with("cashbot_cfo.tscn") or path.ends_with("lawbot_cj.tscn") or path.ends_with("bossbot_ceo.tscn") or path.ends_with("protobot_crd.tscn")


static func _scene_path() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return ""
	return tree.current_scene.scene_file_path


## What the card says: the name of each number and the number.
static func _facts() -> Array[PackedStringArray]:
	_add_up()
	var elapsed := maxi(Time.get_ticks_msec() - _started, 0) / 1000
	var gags := 0
	for peer in _rows.keys():
		gags += int((_rows[peer] as Dictionary).get("gags", 0))
	var solo: Dictionary = _rows.values()[0] if _rows.size() == 1 else {}
	var damage := _leader("damage") if _rows.size() > 1 else str(int(solo.get("damage", 0)))
	var healed := _leader("toonup") if _rows.size() > 1 else str(int(solo.get("toonup", 0)))
	return [
		PackedStringArray(["Time", "%d:%02d" % [elapsed / 60, elapsed % 60]]),
		PackedStringArray(["Damage", damage]),
		PackedStringArray(["Toon-Up", healed]),
		PackedStringArray(["Gags used", str(gags)]),
	]


static func _draw_card(card: Control, u: float, facts: Array[PackedStringArray]) -> void:
	card.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * u)
	var blue := Color(0.2, 0.5, 0.95)
	var red := Color(0.92, 0.22, 0.28)
	var whole := Rect2(0.0, 14.0, 660.0, 396.0)
	_ART.card(card, whole, 34.0, blue, 9.0)
	_ART.blob(card, whole.grow(-15.0), 22.0, Color(1.0, 1.0, 0.94), Color(1.0, 0.95, 0.72))
	for side: float in [-1.0, 1.0]:
		card.draw_colored_polygon(PackedVector2Array([Vector2(330.0 + side * 230.0, 18.0), Vector2(330.0 + side * 286.0, 18.0), Vector2(330.0 + side * 270.0, 39.0), Vector2(330.0 + side * 286.0, 60.0), Vector2(330.0 + side * 230.0, 60.0)]), red.darkened(0.35))
	var band := Rect2(80.0, 4.0, 500.0, 48.0)
	_ART.blob(card, band, 10.0, red.lightened(0.25), red.darkened(0.08))
	_ART.write(card, _kind, band.get_center(), 30, band.size.x - 30.0, Color(1.0, 0.94, 0.3), red.darkened(0.65), 7)
	var tints: Array[Color] = [Color(1.0, 0.65, 0.2), Color(0.95, 0.35, 0.35), Color(0.75, 0.45, 0.95), Color(0.3, 0.75, 0.35)]
	for index: int in facts.size():
		var row := Rect2(42.0, 78.0 + index * 60.0, 576.0, 52.0)
		var tint := tints[index % tints.size()]
		_ART.blob(card, row, 14.0, tint.lightened(0.2), tint.darkened(0.12))
		_ART.blob(card, row.grow(-3.0), 11.5, Color.WHITE, Color.WHITE.lerp(tint, 0.18))
		var y := row.get_center().y
		_ART.write(card, facts[index][0], Vector2(row.position.x + 20.0, y), 25, 130.0, tint.darkened(0.5), Color.WHITE, 0, 0.0)
		_ART.write(card, facts[index][1], Vector2(row.end.x - 20.0, y), 25, 390.0, _ART.INK, Color.WHITE, 0, 1.0)


static func _leader(field: String) -> String:
	var best := 0
	var names: PackedStringArray = []
	for peer in _rows.keys():
		var row: Dictionary = _rows[peer]
		var amount := int(row.get(field, 0))
		if amount <= 0 or amount < best:
			continue
		if amount > best:
			best = amount
			names = PackedStringArray()
		var who := String(row.get("name", "A toon"))
		if who == "":
			who = "A toon"
		names.append(who)
	if best <= 0:
		return "0"
	return "%s  %d" % [" and ".join(names), best]


## Keeps the gag points of a battle for the card at the end of the trip.
static func hold(rows: Array) -> void:
	for item: Variant in rows:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		var peer := int(row.get("id", 0))
		if not _held.has(peer):
			_held[peer] = row.duplicate(true)
			continue
		var sum: Array = _held[peer].get("earned", [])
		var more: Array = row.get("earned", [])
		for track: int in mini(sum.size(), more.size()):
			sum[track] = int(sum[track]) + int(more[track])


## Points of this trip that no card has shown yet, for the battle screen.
static func held_points(peer: int, track: int) -> int:
	var sum: Array = (_held.get(peer, {}) as Dictionary).get("earned", [])
	return int(sum[track]) if track < sum.size() and _inside() else 0


## The last battle's rows with everything held on the way added in.
static func with_held(rows: Array) -> Array:
	hold(rows)
	var whole: Array = []
	for item: Variant in rows:
		if item is Dictionary:
			whole.append(_held.get(int((item as Dictionary).get("id", 0)), item))
	_held.clear()
	return whole


## Forgets what an unfinished trip or a lost battle held, so that the next victory screen only
## has its own battle on it. The points themselves were saved as they came.
static func drop_held(always: bool) -> void:
	if not always and _inside():
		return
	_held.clear()
	(load("res://scenes/shticker/disguise_page.gd") as GDScript).call("take_reward")
	var tasks := ToonTasks.live()
	if tasks != null:
		tasks.take_battle_notes()
		tasks.take_quest_gains()
