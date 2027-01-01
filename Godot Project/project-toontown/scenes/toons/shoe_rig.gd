extends RefCounted

## Moves shoes in clips that were saved without them. A clip holds the corners of the feet
## and the legs in every frame. The original shoes hang on the same ankles, balls and knees
## as those, so the joints are read back out of the feet and legs and the shoes put on them.
## The result is the original pose. "tools/export_shoe_bindings.py" writes what is needed.

const NAMES: Array[String] = ["shoes", "boots_short", "boots_long"]
const _FILES := "res://assets/toons/parts/shoes/"

## Every file that has been read, shared by every Toon. Empty if there is no such file.
static var _books: Dictionary[String, Dictionary] = {}


## The name of the leg clips the joints are read from, such as "legs_m_250", or "" if these
## legs have no such shoes.
static func source(legs: String, shoe: String) -> String:
	var book := _book(legs)
	return String(book["source"]) if (book.get("meshes", {}) as Dictionary).has(shoe) else ""


## The shoes in one clip, in the form ToonActor keeps every other part. No frame is worked out
## yet, because most of them are never seen. fill does that when one is about to be drawn.
static func surfaces(legs: String, shoe: String, clip: Dictionary) -> Array:
	var parts: Dictionary = clip.get("surfaces", {})
	if not parts.has("feet") or not parts.has("legs") or source(legs, shoe) == "":
		return []
	var feet: Array = parts["feet"][0]["frames"]
	var above: Array = parts["legs"][0]["frames"]
	var frames: Array = []
	frames.resize(mini(feet.size(), above.size()))
	frames.fill(PackedVector3Array())
	var mesh: Dictionary = _book(legs)["meshes"][shoe]
	return [{"uv": mesh["uv"], "frames": frames, "shoe": mesh, "sides": _book(legs)["sides"], "from": [feet, above]}]


## Works out one frame, the first time anybody needs it.
static func fill(surface: Dictionary, frame: int) -> void:
	var frames: Array = surface["frames"]
	if not (frames[frame] as PackedVector3Array).is_empty():
		return
	var feet: PackedVector3Array = surface["from"][0][frame]
	var above: PackedVector3Array = surface["from"][1][frame]
	# The x, y, z and place of each joint, as this frame has them.
	var rows := PackedVector3Array()
	for side: Dictionary in surface["sides"]:
		var corners: PackedInt32Array = side["corners"]
		var shares: PackedFloat32Array = side["shares"]
		var count := corners.size() / 2
		var points := PackedVector3Array()
		points.resize(count)
		for index in count:
			points[index] = (feet if corners[index * 2] == 0 else above)[corners[index * 2 + 1]]
		var at := 0
		for _row in 12:
			var sum := Vector3.ZERO
			for point in points:
				sum += point * shares[at]
				at += 1
			rows.append(sum)
	var mesh: Dictionary = surface["shoe"]
	var placed := PackedVector3Array()
	for group: Array in mesh["groups"]:
		var first: int = group[0]
		var second: int = group[1]
		var share: float = group[2]
		var on := Transform3D(rows[first], rows[first + 1], rows[first + 2], rows[first + 3])
		if share < 1.0:
			var other := Transform3D(rows[second], rows[second + 1], rows[second + 2], rows[second + 3])
			# Added up as they are. Blending them as turns is not what the original did.
			on = Transform3D(other.basis.x.lerp(on.basis.x, share), other.basis.y.lerp(on.basis.y, share), other.basis.z.lerp(on.basis.z, share), other.origin.lerp(on.origin, share))
		placed.append_array(on * (group[3] as PackedVector3Array))
	var order: PackedInt32Array = mesh["order"]
	var posed := PackedVector3Array()
	posed.resize(order.size())
	for index in order.size():
		posed[index] = placed[order[index]]
	frames[frame] = posed


static func _book(legs: String) -> Dictionary:
	if _books.has(legs):
		return _books[legs]
	var book: Dictionary = {}
	var path := "%s%s.json" % [_FILES, legs]
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if read is Dictionary:
		var sides: Array[Dictionary] = []
		for side: Dictionary in read["sides"]:
			sides.append({"corners": PackedInt32Array(side["corners"]), "shares": PackedFloat32Array(side["shares"])})
		var meshes: Dictionary = {}
		for shoe: String in read["meshes"]:
			meshes[shoe] = _read_shoe(read["meshes"][shoe])
		book = {"source": read["source"], "sides": sides, "meshes": meshes}
	_books[legs] = book
	return book


static func _read_shoe(row: Dictionary) -> Dictionary:
	var numbers: Array = row["points"]
	var groups: Array = []
	var at := 0
	for index in (row["groups"] as Array).size():
		var points := PackedVector3Array()
		for _point in int(row["sizes"][index]):
			points.append(Vector3(numbers[at], numbers[at + 1], numbers[at + 2]))
			at += 3
		var hung: Array = row["groups"][index]
		groups.append([int(hung[0]) * 4, int(hung[1]) * 4, float(hung[2]), points])
	var flat: Array = row["uv"]
	var corners: Array = row["corners"]
	var order := PackedInt32Array()
	var uv := PackedVector2Array()
	for index in range(0, corners.size(), 2):
		order.append(int(corners[index]))
		var spot := int(corners[index + 1]) * 2
		uv.append(Vector2(flat[spot], flat[spot + 1]))
	return {"groups": groups, "order": order, "uv": uv}
