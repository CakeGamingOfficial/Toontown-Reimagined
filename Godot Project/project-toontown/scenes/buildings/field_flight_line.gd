extends RefCounted
## The middle line of a flying course. Everything in the game is along, across and up. This
## turns that into a place, and tells which way the course goes there. Layout 1 is straight
## and uses the old sum. The others are straight pieces and quarter or gentle bends.
##
## A turn to the right is more than 0. "Square" bends are rounded only for the Toon's way:
## the walls round them meet in a real corner, like a Tetris piece. "Round" ones have walls
## that follow the curve.

const _RULES := preload("res://scenes/buildings/field_flight_rules.gd")
## The walls' faces and the farthest a Toon goes, from the middle line.
const WALL := 34.0
const SIDE := 29.0
## How much faster or slower the course may count a Toon on the inside or outside of a bend.
const _TIGHTEST := 0.6
const _WIDEST := 1.5

var straight := true
var bends: Array[Bend] = []
var bays: Array[Bay] = []


class Bend:
	var from := 0.0
	var to := 0.0
	## Turn for each unit along.
	var bent := 0.0
	var turned := 0.0
	var at := Vector2.ZERO
	var round_walls := false


## A pocket in one wall. side is 1 for the right.
class Bay:
	var section := 0
	var side := 1.0
	var from := 0.0
	var to := 0.0
	var deep := 0.0


func plan(look: Dictionary, sections: int) -> void:
	bends.clear()
	bays.clear()
	var length := float(sections) * _RULES.SECTION
	var before := 0.0
	var at := Vector2(0.0, 27.0)
	var turned := 0.0
	# Where along the course the turn's middle is, how many degrees, and its radius.
	for row: Vector3 in look.get("turns", []):
		var bend := Bend.new()
		var half := deg_to_rad(absf(row.y)) * row.z * 0.5
		bend.from = row.x - half
		bend.to = row.x + half
		if bend.to > length + 0.01:
			break
		bend.bent = signf(row.y) / row.z
		bend.round_walls = bool(look.get("round", false))
		at += _ahead(turned) * (bend.from - before)
		bend.at = at
		bend.turned = turned
		bends.append(bend)
		at = _on_bend(bend, bend.to)
		turned = bend.turned + deg_to_rad(row.y)
		before = bend.to
	for row: Array in look.get("bays", []):
		if int(row[0]) >= sections:
			continue
		var bay := Bay.new()
		bay.section = int(row[0])
		bay.side = float(row[1])
		bay.from = float(bay.section) * _RULES.SECTION + float(row[2])
		bay.to = float(bay.section) * _RULES.SECTION + float(row[3])
		bay.deep = float(row[4])
		bays.append(bay)
	straight = bends.is_empty() and bays.is_empty()


static func _ahead(turned: float) -> Vector2:
	return Vector2(-sin(turned), cos(turned))


static func _right(turned: float) -> Vector2:
	return Vector2(-cos(turned), -sin(turned))


static func _on_bend(bend: Bend, along: float) -> Vector2:
	var wide := 1.0 / bend.bent
	return bend.at + (_right(bend.turned) - _right(bend.turned + (along - bend.from) * bend.bent)) * wide


## The last bend that starts before this place, or nothing.
func _bend_at(along: float) -> Bend:
	var found: Bend = null
	for bend: Bend in bends:
		if along < bend.from:
			break
		found = bend
	return found


## How far the course has turned here, to the right, in radians.
func turn_at(along: float) -> float:
	var bend := _bend_at(along)
	return bend.turned + (minf(along, bend.to) - bend.from) * bend.bent if bend != null else 0.0


## Where the camera looks: a little ahead, and evenly, so that a bend starts and ends softly.
func look_at(along: float) -> float:
	if bends.is_empty():
		return 0.0
	return (turn_at(along - 4.0) + turn_at(along + 6.0) + turn_at(along + 16.0) + turn_at(along + 26.0) + turn_at(along + 34.0)) / 5.0


## Along, across and up, to a place under the course's root. Nothing else may do this.
func spot(place: Vector3) -> Vector3:
	var bend := _bend_at(place.x)
	if bend == null:
		return _RULES.spot(place)
	var turned := bend.turned + (minf(place.x, bend.to) - bend.from) * bend.bent
	var flat := _on_bend(bend, minf(place.x, bend.to)) + _right(turned) * place.y
	if place.x > bend.to:
		flat += _ahead(turned) * (place.x - bend.to)
	return Vector3(flat.x, place.z, flat.y)


## Turns what faces along a straight course the way this one goes.
func facing(along: float) -> Basis:
	return Basis(Vector3.UP, -turn_at(along))


## Where to put something that was made for a straight course, with 0 along at its middle.
func frame(along: float, across: float = 0.0) -> Transform3D:
	return Transform3D(facing(along), spot(Vector3(along, across, 0.0))) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -27.0))


## The other way round: from a place under the root to along, across and up.
func place_of(here: Vector3) -> Vector3:
	var best := Vector3(here.z - 27.0, -here.x, here.y)
	if bends.is_empty():
		return best
	var flat := Vector2(here.x, here.z)
	if best.x > bends[0].from:
		best.y = 1.0e6
	for index in bends.size():
		var bend := bends[index]
		var wide := 1.0 / bend.bent
		var out := flat - (bend.at + _right(bend.turned) * wide)
		var outward := out * signf(bend.bent)
		var past := angle_difference(bend.turned, outward.angle()) / bend.bent
		if past >= 0.0 and past <= bend.to - bend.from:
			var across := (absf(wide) - out.length()) * signf(bend.bent)
			if absf(across) < absf(best.y):
				best = Vector3(bend.from + past, across, here.y)
		var turned := bend.turned + (bend.to - bend.from) * bend.bent
		var away := flat - _on_bend(bend, bend.to)
		var along := bend.to + away.dot(_ahead(turned))
		var side := away.dot(_right(turned))
		var end := bends[index + 1].from if index + 1 < bends.size() else INF
		if along >= bend.to and along <= end and absf(side) < absf(best.y):
			best = Vector3(along, side, here.y)
	return best


## How long one unit along really is, this far from the middle line: less on the inside of a
## bend. Speeds are divided by it, so a Toon is as fast on the inside as on the outside.
func stretch(place: Vector3) -> float:
	var bend := _bend_at(place.x)
	if bend == null or place.x > bend.to:
		return 1.0
	return clampf(1.0 - bend.bent * place.y, _TIGHTEST, _WIDEST)


## How far a Toon may go to the left (less than 0) and to the right here. `edge` is how far
## that is on a straight piece.
func room_at(along: float, edge: float = SIDE) -> Vector2:
	var room := Vector2(-edge, edge)
	if straight:
		return room
	var bend := _bend_at(along)
	if bend != null and along < bend.to and not bend.round_walls:
		# The walls are straight and meet in a corner, so they are farther off in its middle.
		var past := (along - bend.from) * absf(bend.bent)
		var lean := cos(minf(past, (bend.to - bend.from) * absf(bend.bent) - past))
		var wide := absf(1.0 / bend.bent)
		var inside := wide - (wide - edge) / lean
		var outside := (wide + edge) / lean - wide
		room = Vector2(-outside, inside) if bend.bent > 0.0 else Vector2(-inside, outside)
	var margin := 0.6 * (WALL - edge)
	for bay: Bay in bays:
		if along > bay.from + margin and along < bay.to - margin:
			if bay.side > 0.0:
				room.y += bay.deep
			else:
				room.x -= bay.deep
	return room


## True where a wall across the way stops a Toon, as at the end of a bay.
func walled(place: Vector3) -> bool:
	if straight:
		return false
	var room := room_at(place.x)
	return place.y < room.x - 3.0 or place.y > room.y + 3.0


## Squared, in the real room.
func apart(one: Vector3, two: Vector3) -> float:
	if bends.is_empty():
		return one.distance_squared_to(two)
	return spot(one).distance_squared_to(spot(two)) if absf(one.x - two.x) < 60.0 else 1.0e6
