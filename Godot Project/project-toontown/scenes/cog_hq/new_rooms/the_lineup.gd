extends "res://scenes/cog_hq/new_room.gd"

## The second D.A. Office's own room. Four Cogs stand in a police lineup. The clue cards
## say who did it, and each floor plate has a Cog's number on it. If the group steps on
## the right one, that Cog starts the battle stunned. There is only one guess.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -110.0))
const SPACE: Array = [[-36.0, 0.0, -110.0, 36.0, 36.0, 0.0]]
const HINT := "Read the clues, then step on the number of the Cog who did it!"
const ROWS := 1
## The key facility_trips.gd reads when the battle starts.
const STUNNED := "stun:%d"

const _CHART := "res://assets/cog_hq/new_rooms/height_chart.png"
const _RIGHT := preload("res://assets/cog_hq/audio/LB_receive_evidence.ogg")
const _WRONG := preload("res://assets/cog_hq/audio/LB_gavel.ogg")

const _HALF := 36.0
const _HIGH := 36.0
const _ROW := -84.0
const _APART := 5.0
## The plates, the way they go across, by version: where the first is, the step to the
## next, and how the clue cards hang.
const _PLATES: Array = [[Vector3(-19.5, 0.0, -44.0), Vector3(13.0, 0.0, 0.0)], [Vector3(-24.0, 0.0, -30.0), Vector3(16.0, 0.0, 0.0)]]
const _WIDE := 7.0
const _HOLD := 0.8


class Plate:
	var at := Vector3.ZERO
	var paint: StandardMaterial3D
	var held := 0.0


var _plates: Array[Plate] = []
var _cards: Array[Label3D] = []
var _suspects: Array[Dictionary] = []
var _guilty: Array[int] = []
var _guess := -1
## What hangs over each place in the row.
var _numbers: Array[Node3D] = []
var _first := true


## The four Cogs, the way offices.json writes them.
static func cogs(_which: int) -> Array[Dictionary]:
	var row: Array[Dictionary] = []
	for index: int in 4:
		row.append({"parent": 0, "pos": [(index - 1.5) * _APART, 0.0, _ROW], "yaw": 180.0, "skeleton": int(index == 1 or index == 2), "boss": 0, "cell": 0, "hidden": false})
	return row


func _build() -> void:
	_skin("wall", "res://assets/cog_hq/offices/hd/room_101_2.png", 12.0, Color(1.35, 1.3, 1.3))
	_skin("floor", "res://assets/cog_hq/hd/bossbot_ceo_15.png", 12.0)
	_skin("chart", _CHART, 16.0)
	_skin("wood", "res://assets/cog_hq/offices/hd/hall_0_2.png", 10.0, Color(1.3, 1.2, 1.15))
	var long := WAY_OUT.origin.z
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, -0.5))
	_door_wall("chart", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, long + 0.5))
	for way: float in [-1.0, 1.0]:
		_block("wall", Vector3(1.0, _HIGH, -long), Vector3(way * (_HALF + 0.5), _HIGH * 0.5, long * 0.5))
		_block("wood", Vector3(0.6, 4.0, -long - 2.0), Vector3(way * (_HALF - 0.3), 2.0, long * 0.5))
	_block("wall", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, _HIGH + 0.5, long * 0.5))
	_block("floor", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, -0.5, long * 0.5))
	for spot: float in [-18.0, -50.0]:
		_lamp(Vector3(0.0, _HIGH - 1.0, spot))
	var tape := plain(Color(0.93, 0.73, 0.1))
	var line := _piece(BoxMesh.new(), tape, Vector3(0.0, 0.03, _ROW + 12.0))
	(line.mesh as BoxMesh).size = Vector3(_HALF * 2.0 - 2.0, 0.06, 1.0)
	# A bright lamp and a number over each Cog.
	for index: int in 4:
		var over := Node3D.new()
		add_child(over)
		over.position = Vector3((index - 1.5) * _APART, 0.0, _ROW)
		_numbers.append(over)
		var the_sign := _piece(BoxMesh.new(), plain(Color(0.2, 0.21, 0.24)), Vector3(0.0, 19.0, 0.0), over)
		(the_sign.mesh as BoxMesh).size = Vector3(3.6, 3.6, 0.5)
		var number := _words(str(index + 1), Vector3.ZERO, 0.0, Vector2(3.0, 2.6), Color(1.0, 0.85, 0.4))
		number.reparent(over, false)
		number.position = Vector3(0.0, 17.8, 0.3)
		var rod := _piece(BoxMesh.new(), plain(Color(0.2, 0.21, 0.24)), Vector3(0.0, 28.4, 0.0), over)
		(rod.mesh as BoxMesh).size = Vector3(0.3, 15.2, 0.3)
	var rack := _piece(BoxMesh.new(), plain(Color(1.0, 0.97, 0.85), 1.0), Vector3(0.0, 24.0, _ROW + 4.0))
	(rack.mesh as BoxMesh).size = Vector3(24.0, 0.6, 1.4)
	for index: int in 4:
		_add_plate(index, _PLATES[version][0] + _PLATES[version][1] * index)
	_build_cards()


func _add_plate(index: int, at: Vector3) -> void:
	var plate := Plate.new()
	plate.at = at
	plate.paint = plain(Color(0.16, 0.42, 0.85), 0.25)
	var rim := _piece(BoxMesh.new(), plain(Color(0.93, 0.73, 0.1)), at + Vector3.UP * 0.05)
	(rim.mesh as BoxMesh).size = Vector3(_WIDE + 0.8, 0.1, _WIDE + 0.8)
	var top := _piece(BoxMesh.new(), plate.paint, at + Vector3.UP * 0.1)
	(top.mesh as BoxMesh).size = Vector3(_WIDE, 0.12, _WIDE)
	var number := _words(str(index + 1), at + Vector3(0.0, 0.2, 2.2), 0.0, Vector2(5.0, 4.6), Color.WHITE)
	number.rotation.x = -PI * 0.5
	_plates.append(plate)


## Three cards. In the second version they hang on both walls and over the way.
func _build_cards() -> void:
	var spots: Array = [[Vector3(-22.0, 19.0, -58.0), 0.0], [Vector3(0.0, 25.0, -58.0), 0.0], [Vector3(22.0, 19.0, -58.0), 0.0]]
	if version == 1:
		spots = [[Vector3(-_HALF + 0.8, 14.0, -52.0), 90.0], [Vector3(0.0, 25.0, -58.0), 0.0], [Vector3(_HALF - 0.8, 14.0, -52.0), -90.0]]
	for index: int in 3:
		var at: Vector3 = spots[index][0]
		var turn := deg_to_rad(float(spots[index][1]))
		var card := Node3D.new()
		add_child(card)
		card.position = at
		card.rotation.y = turn
		var back := _piece(BoxMesh.new(), plain(Color(0.45, 0.28, 0.16)), Vector3(0.0, 0.0, -0.15), card)
		(back.mesh as BoxMesh).size = Vector3(20.0, 7.6, 0.4)
		var paper := _piece(BoxMesh.new(), plain(Color(0.98, 0.95, 0.84)), Vector3.ZERO, card)
		(paper.mesh as BoxMesh).size = Vector3(19.0, 6.6, 0.4)
		if is_zero_approx(turn):
			for way: float in [-1.0, 1.0]:
				var rod := _piece(BoxMesh.new(), plain(Color(0.2, 0.21, 0.24)), Vector3(way * 7.0, (_HIGH - at.y) * 0.5 + 1.8, 0.0), card)
				(rod.mesh as BoxMesh).size = Vector3(0.3, _HIGH - at.y - 3.6, 0.3)
		var title := _words("CLUE %d" % (index + 1), Vector3.ZERO, 0.0, Vector2(10.0, 1.3), Color(0.75, 0.1, 0.08))
		title.reparent(card, false)
		title.position = Vector3(0.0, 1.2, 0.25)
		var text := _words("...", Vector3.ZERO, 0.0, Vector2(17.0, 1.7), Color(0.12, 0.1, 0.14))
		text.reparent(card, false)
		text.position = Vector3(0.0, -1.9, 0.25)
		_cards.append(text)


func _run(delta: float, toon: CharacterBody3D, free: bool) -> void:
	if _suspects.is_empty():
		_look_up()
	if _guess < 0:
		_guess = int(_read("guess", -1))
		if _guess >= 0:
			_show_guess(_first)
	_first = false
	if _guess >= 0 or _suspects.is_empty() or toon == null or not free:
		return
	var spot := to_local(toon.global_position)
	for index: int in mini(_plates.size(), _suspects.size()):
		var plate := _plates[index]
		var on := absf(spot.x - plate.at.x) < _WIDE * 0.5 and absf(spot.z - plate.at.z) < _WIDE * 0.5 and spot.y < 1.0
		plate.held = plate.held + delta if on else 0.0
		plate.paint.emission_energy_multiplier = 0.25 + plate.held * 1.5
		if plate.held > _HOLD:
			plate.held = 0.0
			if _guilty.has(index):
				TRIPS.mark(STUNNED % int(_suspects[index]["id"]), true)
			_write("guess", index)
			return


## Who is standing here. The server picked them, so everyone sees the same four.
func _look_up() -> void:
	var suits := get_tree().current_scene.get_node_or_null("StreetSuits") if get_tree().current_scene != null else null
	if suits == null:
		return
	var piece := int(get_parent().get_meta("piece", 0))
	var found: Array[Dictionary] = []
	for row: Dictionary in ToonNet.latest("suits:%d:%s" % [int(suits.get("district_id")), String(suits.get("street_slug"))]).get("rows", []):
		var cog: Dictionary = row["cog"]
		if int(cog.get("piece", -1)) == piece:
			found.append({"id": int(row["do_id"]), "name": String(cog["name"]), "level": int(cog["level"]), "bones": bool(cog.get("skeleton", false)), "x": float(cog["pos"][0])})
	if found.is_empty():
		return
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["x"] < b["x"])
	# A small group meets fewer Cogs. The plates past the last one are put out.
	for index: int in range(found.size(), _plates.size()):
		_plates[index].paint.albedo_color = Color(0.3, 0.3, 0.33)
		_plates[index].paint.emission = Color.BLACK
	for index: int in _numbers.size():
		_numbers[index].visible = index < found.size()
		if index < found.size():
			_numbers[index].position.x = found[index]["x"]
	_suspects = found
	var ids := 0
	for each: Dictionary in found:
		ids += int(each["id"]) * 7 + int(each["level"])
	var culprit := found[ids % found.size()]
	var clues := _clues(culprit)
	for index: int in 3:
		_write_card(_cards[index], clues[index])
	# Two that look just the same are both right.
	for index: int in found.size():
		if _clues(found[index]) == clues:
			_guilty.append(index)


static func _clues(cog: Dictionary) -> Array[String]:
	var name_in := String(cog["name"])
	var clues: Array[String] = [
		"It is all bones and no suit!" if bool(cog["bones"]) else "It is wearing a suit!",
		"It is Level %d!" % int(cog["level"]),
		"Its name starts with %s!" % name_in.left(1).to_upper(),
	]
	return clues


static func _write_card(label: Label3D, text: String) -> void:
	label.text = text
	var size := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96)
	label.pixel_size = minf(17.0 / maxf(size.x, 1.0), 1.7 / label.font.get_ascent(96))


func _show_guess(quiet: bool) -> void:
	var right := _guilty.has(_guess)
	for index: int in _plates.size():
		var paint := _plates[index].paint
		paint.albedo_color = Color(0.3, 0.3, 0.33)
		if index == _guess:
			paint.albedo_color = Color(0.2, 0.85, 0.3) if right else Color(0.85, 0.15, 0.12)
		paint.emission = paint.albedo_color
		paint.emission_energy_multiplier = 0.5 if index == _guess else 0.0
	if quiet:
		return
	_sound(_RIGHT if right else _WRONG, _plates[_guess].at)
	_say("You got the right Cog! It's stunned for the first round!" if right else "That's not the one. Here they come!")
