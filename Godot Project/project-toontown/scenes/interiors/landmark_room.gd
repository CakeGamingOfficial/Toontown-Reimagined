extends RefCounted

## Puts Toontown Central's Toon Hall, Bank, School House and Library in rooms
## made for them. The original stays underneath for its door and the places its
## Toons stand, and the Toon Hall keeps its gag exhibits, pictures, Silly Meter
## and furniture. Without its model, a place keeps the room it had.
## The models come from tools/build_landmark_rooms.py.

const SCHOOL_HOUSE := 2516
const _FARM := preload("res://scenes/interiors/farm_room.gd")
const _MODELS := "res://assets/interiors/themed/%s.glb"
const _HALL_OLD: Array[String] = ["mainhall", "hallway", "office", "paintSplat", "light1", "light2", "light3", "light4"]
const _GOLD := Color(1.0, 0.86, 0.42)
const _RED := Color(0.80, 0.24, 0.24)
const _INK := Color(0.28, 0.16, 0.10)
const _CHALK := Color(0.96, 0.98, 0.94)
## The words on the walls: text, place, turn in degrees, width, height, color.
const _WORDS: Dictionary = {
	"toon_hall": [
		["Toon Hall", Vector3(-25.7, 14.5, -25.7), 45.0, 12.0, 1.3, _RED],
		["Flippy's Office", Vector3(-36.8, 13.3, 0.0), 90.0, 10.0, 1.2, _RED],
		["Playground", Vector3(26.4, 10.4, 26.4), -135.0, 8.0, 1.1, _RED],
	],
	"bank": [
		["Toontown Bank", Vector3(0.0, 14.9, -26.42), 0.0, 17.0, 1.7, _GOLD],
		["Deposits", Vector3(-18.1, 7.78, -18.75), 0.0, 4.6, 0.44, _GOLD],
		["Jellybeans", Vector3(-10.9, 7.78, -18.75), 0.0, 4.6, 0.44, _GOLD],
		["Piggy Banks", Vector3(10.9, 7.78, -18.75), 0.0, 4.6, 0.44, _GOLD],
	],
	"school": [
		["Welcome to Class!", Vector3(21.7, 9.1, -10.0), -90.0, 12.0, 1.25, _CHALK],
		["Lesson 1: Laugh every day", Vector3(21.7, 7.6, -11.6), -90.0, 10.0, 0.75, Color(1.0, 0.88, 0.42)],
		["1 pie + 1 Cog makes SPLAT!", Vector3(21.7, 6.4, -12.4), -90.0, 8.8, 0.75, Color(0.66, 0.88, 1.0)],
	],
	"library": [
		["Quiet, please. Giggling is allowed.", Vector3(-4.0, 10.36, -30.72), 0.0, 15.0, 0.46, _GOLD],
		["Jokes", Vector3(-12.0, 5.4, 5.6), 90.0, 1.3, 0.42, _INK],
		["Riddles", Vector3(-12.0, 5.4, -1.6), 90.0, 1.3, 0.42, _INK],
		["Gags", Vector3(-12.0, 5.4, -8.8), 90.0, 1.3, 0.42, _INK],
		["Puns", Vector3(-12.0, 5.4, -16.0), 90.0, 1.3, 0.42, _INK],
		["Tales", Vector3(-12.0, 5.4, -23.2), 90.0, 1.3, 0.42, _INK],
	],
}


## The Toon Hall's halls and office are new. Everything standing in them stays.
static func dress_hall(room: Node3D) -> bool:
	var shell := _model("toon_hall")
	if shell == null:
		return false
	for title: String in _HALL_OLD:
		var old := room.find_child(title, true, false)
		if old != null:
			old.get_parent().remove_child(old)
			old.free()
	room.add_child(shell)
	# Flippy is short, so his new desk is lower. The lamp came down with it.
	var lamp := room.find_child("furniture_lamp_space", true, false) as Node3D
	var shade := room.find_child("prop_lamp_space", true, false) as Node3D
	for part: Node3D in [lamp, shade]:
		if part != null:
			part.position.z -= 0.3
	_write(room, "toon_hall")
	return true


## For a plain shop room, which is stripped to its door and markers.
static func dress(room: Node3D, title: String) -> bool:
	var shell := _model(title)
	if shell == null:
		return false
	_FARM.strip(room)
	room.add_child(shell)
	_write(room, title)
	return true


static func _model(title: String) -> Node3D:
	var path := _MODELS % title
	if not ResourceLoader.exists(path):
		push_warning("Landmark room is missing: %s" % path)
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var model := packed.instantiate() as Node3D
	model.name = "Landmark_" + title
	return model


static func _write(room: Node3D, title: String) -> void:
	for row: Array in _WORDS[title]:
		_letter(room, String(row[0]), row[1] as Vector3, float(row[2]), float(row[3]), float(row[4]), row[5] as Color)
	if title == "school":
		# The cards run the other way as you face them, so A is the last one.
		for index: int in 13:
			var card := String.chr(65 + 12 - index)
			_letter(room, card, Vector3(-23.76, 11.2, -21.8 + index * 2.15), 90.0, 1.5, 1.3, Color(0.24, 0.34, 0.62))


static func _letter(room: Node3D, text: String, at: Vector3, turn: float, wide: float, tall: float, tint: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = ToonGui.sign_font()
	label.font_size = 96
	label.modulate = tint
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	# As large as the width and the height allow.
	var drawn := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size)
	label.pixel_size = minf(wide / maxf(drawn.x, 1.0), tall / maxf(drawn.y, 1.0))
	label.position = at
	label.rotation_degrees.y = turn
	room.add_child(label)
