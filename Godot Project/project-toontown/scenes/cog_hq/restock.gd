extends RefCounted

## The restock barrels of every Cog HQ facility: Laff, gags and jellybeans. Each Toon can use
## a barrel once, and what one Toon takes leaves it full for the others, as in
## DistributedBarrelBaseAI. A used one turns dark. One that has nothing to give a Toon, because
## their Laff or their pouch is full, waits until it does.
##
## A barrel is a row with "root", "kind", "grab", "track" and "level". "cell" is there
## when a row of Cogs guards it.

const _LABEL := preload("res://scenes/cog_hq/barrel_label.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _TANK := preload("res://assets/cogs/bosses/gag_tank.glb")
const _GRAB := preload("res://assets/audio/sfx/SZ_DD_treasure.ogg")
## How close a Toon has to come, and how far above or below they can be.
const _REACH := 3.4
const _HIGH := 4.0
const _SCALE := 0.5
## The tank is Z up with its picture on the -Y side. This stands it up facing +Z.
const _UP := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
const _USED := 0.5
const _NEW := preload("res://scenes/cog_hq/new_rooms.gd")
## What one Toon can take out of a whole run: Laff, gags and jellybeans. Runs have different
## rooms, so this is shared out over the barrels a run happens to have. Every trip to the
## same place gives about the same, and harder places give more.
const SUPPLIES: Dictionary[String, Array] = {
	# Oil, Gear, Wire, Body.
	"factory": [[30, 10, 40], [36, 13, 45], [42, 16, 50], [50, 18, 60]],
	# Coin, Dollar, Bullion, Gemstone.
	"mint": [[55, 18, 30], [65, 20, 35], [75, 22, 40], [90, 25, 50]],
	# A, B, C, D.
	"office": [[80, 24, 45], [90, 26, 50], [105, 28, 55], [125, 32, 65]],
	# Front, Middle, Back, Side. The putting game gives gags and Laff as well.
	"course": [[70, 16, 40], [80, 18, 45], [100, 22, 60], [90, 20, 50]],
	# Blueprint Hall, Prototype Works, Test Chamber, Concept Lab.
	"protobot": [[80, 20, 45], [95, 22, 50], [115, 26, 60], [75, 18, 40]],
}
const _KINDS: Array[String] = ["healBarrel", "gagBarrel", "beanBarrel"]
## The least and the most one barrel gives.
const _LEAST: Array[int] = [6, 2, 5]
const _MOST: Array[int] = [80, 14, 100]
## A barrel that Cogs guard holds this much more than one that stands open.
const GUARDED := 1.5
## The one room that every run of a facility has, so each trip has Jellybeans in it. The Body
## Factory always has the Paint Mixer, and that came with its own.
const _BEAN_ROOMS: Array[int] = [1004, 1014, 1015, 1001, 1002, 1003, 1012, 1005, 1006, 1007, 1008, 1009, 1010, 1011, 1013]
## The Golf Courses had no barrels at all, and a D.A. Office could run short, so these rooms
## have Laff and gags too.
const _FULL_ROOMS: Array[int] = [1005, 1006, 1007, 1008, 1009, 1010, 1011, 1013]
## Where they stand, from the middle of the way out. This floor is clear in all of these rooms.
const _BEAN_SPOT := Vector3(13.0, 0.0, 5.0)
## The judge sits there in the Courtroom, so those are in front of the desk.
const _DESK := {1007: Vector3(0.0, 0.0, 9.0)}
const _LAFF_SPOT := Vector3(-13.0, 0.0, 5.0)
const _GAG_SPOT := Vector3(-13.0, 0.0, 11.0)
## Either side of the gate in a Golf Course's entrance.
const _GATE: Array[Vector3] = [Vector3(34.0, 0.0, -22.0), Vector3(34.0, 0.0, 20.0)]
const GAG_LEVEL := 5


## Gives this Toon what is in every full barrel they are standing at. `open` says whether the
## Cogs of a guarded one are beaten.
static func poll(barrels: Array[Dictionary], toon: Node, here: Vector3, open := Callable()) -> void:
	for row: Dictionary in barrels:
		if bool(row.get("used", false)):
			continue
		var root: Node3D = row["root"]
		if root == null or not is_instance_valid(root):
			continue
		var away := here - root.global_position
		if absf(away.y) > _HIGH or Vector2(away.x, away.z).length() > _REACH or not root.is_visible_in_tree():
			continue
		if row.has("cell") and not (open.is_valid() and bool(open.call(int(row["cell"])))):
			continue
		if give(row, toon):
			row["used"] = true
			spend(root)


## Whether the Toon got anything.
static func give(row: Dictionary, toon: Node) -> bool:
	var grab := int(row["grab"])
	match String(row["kind"]):
		"healBarrel":
			if int(toon.call("laff_missing")) <= 0:
				return false
			toon.call("heal", grab)
			return true
		"beanBarrel":
			if not _BEANS.has_room():
				return false
			_BEANS.earn(grab * int(_HOLIDAYS.bean_scale("barrel")))
			return true
		"gagBarrel":
			return _gags(ToonLoadout.in_play(), int(row["track"]), int(row["level"]), grab) > 0
	return false


## DistributedGagBarrelAI. When no more of a gag fits, the rest are the next one down.
static func _gags(loadout: ToonLoadout, track: int, level: int, grab: int) -> int:
	var got := 0
	while loadout != null and track >= 0 and level >= 0 and got < grab and not loadout.pouch_full():
		if loadout.purchase(track, level) > 0:
			got += 1
		else:
			level -= 1
	return got


## The used look, and DistributedBarrelBase.setGrab's sound and small jump.
static func spend(root: Node3D, quiet := false) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		_dim(node as MeshInstance3D)
	if quiet or not root.is_inside_tree():
		return
	var size := root.scale
	var hop := root.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	hop.tween_property(root, "scale", size * 1.1, 0.2)
	hop.tween_property(root, "scale", size, 0.2)
	var voice := AudioStreamPlayer.new()
	voice.stream = _GRAB
	root.add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()


static func _dim(mesh: MeshInstance3D) -> void:
	if mesh.mesh == null:
		return
	for surface: int in mesh.mesh.get_surface_count():
		var paint := mesh.get_active_material(surface) as BaseMaterial3D
		if paint == null:
			continue
		paint = paint.duplicate() as BaseMaterial3D
		paint.albedo_color = Color(paint.albedo_color.r * _USED, paint.albedo_color.g * _USED, paint.albedo_color.b * _USED, paint.albedo_color.a)
		if mesh.material_override != null:
			mesh.material_override = paint
			return
		mesh.set_surface_override_material(surface, paint)


## The track of a barrel. A random one changes from trip to trip. One this Toon has no use
## for is swapped for one they do, and only they see that.
static func track_for(ent_id: int, raw: Variant, trip: int) -> int:
	var loadout := ToonLoadout.in_play()
	if loadout == null:
		loadout = ToonLoadout.for_selected()
	if raw is int or raw is float or (raw is String and String(raw).is_valid_int()):
		var fixed := _LABEL.track_for(ent_id, raw)
		if loadout == null or loadout.unlocked(fixed, 0):
			return fixed
	var track := 0
	for turn: int in 12:
		track = _LABEL.track_for(hash([ent_id, trip, turn]), "random")
		if loadout == null or loadout.unlocked(track, 0):
			break
	return track


## Stands a new barrel in a room, facing the way `at` does, and gives back its row.
static func stand(room: Node3D, at: Transform3D, kind: String, track := 0, level := 0) -> Dictionary:
	var place := Node3D.new()
	place.name = "Restock"
	# A floor that turns what it shows solid would do it twice.
	place.set_meta("not_solid", true)
	room.add_child(place, true)
	place.transform = at
	var tank := _TANK.instantiate() as Node3D
	place.add_child(tank)
	tank.transform = Transform3D(_UP.scaled(Vector3.ONE * _SCALE), Vector3.ZERO)
	_LABEL.dress(tank, kind, track, level)
	var round_shape := CylinderShape3D.new()
	round_shape.radius = 1.3
	round_shape.height = 4.0
	var shape := CollisionShape3D.new()
	shape.shape = round_shape
	shape.position.y = 2.0
	var body := StaticBody3D.new()
	body.add_child(shape)
	place.add_child(body)
	return {"root": place, "kind": kind, "grab": 0, "track": track, "level": level}


## The kinds furnish() puts in a room.
static func in_room(id: int) -> Array[String]:
	if _FULL_ROOMS.has(id):
		return _KINDS
	return ["beanBarrel"] if _BEAN_ROOMS.has(id) else []


## The barrels of a room that was not in the original game.
static func furnish(room: Node3D, id: int, trip: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if not _BEAN_ROOMS.has(id):
		return rows
	var door: Vector3 = (_NEW.facts(id)["WAY_OUT"] as Transform3D).origin + _DESK.get(id, Vector3.ZERO)
	rows.append(stand(room, Transform3D(Basis.IDENTITY, door + _BEAN_SPOT), "beanBarrel"))
	if _FULL_ROOMS.has(id):
		rows.append(stand(room, Transform3D(Basis.IDENTITY, door + _LAFF_SPOT), "healBarrel"))
		rows.append(stand(room, Transform3D(Basis.IDENTITY, door + _GAG_SPOT), "gagBarrel", track_for(id, "random", trip), GAG_LEVEL))
	return rows


## A Golf Course's entrance after a kart ride. It faces the Toons who walk to the gate.
static func tee(room: Node3D, trip: int) -> Array[Dictionary]:
	var way := Basis(Vector3.UP, -PI * 0.5)
	return [
		stand(room, Transform3D(way, _GATE[0]), "healBarrel"),
		stand(room, Transform3D(way, _GATE[1]), "gagBarrel", track_for(0, "random", trip), GAG_LEVEL),
	]


## Shares what a run of this place gives over its barrels. `whole` is how much barrel the whole
## run has of each kind, for a place whose run is more than one floor.
static func share(barrels: Array[Dictionary], place: String, which: int, whole: Dictionary = {}) -> void:
	var totals: Array = SUPPLIES[place][clampi(which, 0, SUPPLIES[place].size() - 1)]
	for index: int in _KINDS.size():
		var kind := _KINDS[index]
		var parts := float(whole.get(kind, 0.0))
		if parts <= 0.0:
			for row: Dictionary in barrels:
				if String(row["kind"]) == kind:
					parts += GUARDED if row.has("cell") else 1.0
		for row: Dictionary in barrels:
			if String(row["kind"]) == kind:
				var part := GUARDED if row.has("cell") else 1.0
				row["grab"] = clampi(roundi(float(totals[index]) * part / parts), _LEAST[index], _MOST[index])
