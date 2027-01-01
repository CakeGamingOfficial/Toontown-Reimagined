extends RefCounted

## Where the camera stands while gags are picked, so that every Cog and every Toon can be seen
## next to the gag menu, whatever look it has, wherever the player moved it and whatever shape the
## window is. A menu in the middle of the screen gets the Cogs over it and the Toons under it, and
## the steeper the camera looks down, the further apart those two are.

## Half of the height that the camera sees, one step away from it. Around a gag card it looks from far
## away through a narrow lens, so that even a tall Cog fits over the card. Over a bar at the bottom there
## is room for everybody, and it stays close, away from walls.
const CARD_SPREAD := 0.14
## The original looks 61 degrees down, in BattleCamDefaultHpr. The lens is a little longer than its 65
## degrees, from a little further back, which shows more of the Cogs over the card.
const OLD_ANGLE := 61
const OLD_SPREAD := 0.3
const HIGH_ANGLE := 77
## As close as it needs to be, as half of the height that it sees at the middle of the battle.
const _CLOSE := 10.0
const BAR_SPREAD := 0.45
## Behind the Toons and a little over them, looking at the Cogs.
const BEHIND := 28
const _FLAT := 46
const _STEEP := 86
const _STEP := 2
## How much of every Cog has to show over the card, from its head down. A short one at the end of
## the line, next to a tall one, takes a steeper view than the others for that.
const _SHOWN := 0.55
const _NEAR := 12.0
const _FAR := 110.0
## Room for elbows, from the middle of a body.
const _ELBOW := 1.5
## Room over the highest head, when what is above that has to be cut away.
const _CLEAR := 2.0


## The bodies are [feet, head] for each one. over is the part of the screen for the Cogs and under is
## that for the Toons, from 0 at the top to 1 at the bottom. The same one twice is for everybody.
## Gives the place of the camera, what it looks at, and how far in front of it the first head is.
static func solve(origin: Vector3, forward: Vector3, cogs: Array, toons: Array, over: Vector2, under: Vector2, aspect: float, spread: float, flattest := _FLAT, steepest := _STEEP) -> Dictionary:
	var right := forward.cross(Vector3.UP).normalized()
	var apart := over != under
	var best := {}
	var most := -INF
	for degrees in range(flattest, steepest + 1, _STEP):
		var down := deg_to_rad(degrees)
		var ahead := forward * cos(down) + Vector3.DOWN * sin(down)
		var up := forward * sin(down) + Vector3.UP * cos(down)
		var high := _seen(cogs, origin, ahead, up, right)
		var low := _seen(toons, origin, ahead, up, right)
		var all := high + low
		var shot := _stand(all, 1.0 - over.x * 2.0, 1.0 - under.y * 2.0, aspect, spread)
		var spare := 1.0
		if apart:
			spare = minf(_least_shown(high, shot, spread, over.y) - _SHOWN, _highest(low, shot, spread) - under.x)
		if spare > most + 0.002:
			most = spare
			var pos := origin - ahead * shot.x + up * shot.y
			best = {"pos": pos, "look": pos + ahead * shot.x, "clear": _nearest(all) + shot.x - _CLEAR, "spare": spare, "down": degrees}
		if spare >= 0.0:
			break
	return best


## The closest that the camera can be to the Cogs over a gag card with at least this much of each of
## them over it, and the heads of the Toons no lower than lowest, where their own cards are. Only when that is far
## away, for a short Cog next to a tall one, does it look from higher up.
static func close_up(origin: Vector3, forward: Vector3, cogs: Array, toons: Array, over: Vector2, aspect: float, spread: float, want: float, lowest: float) -> Dictionary:
	var right := forward.cross(Vector3.UP).normalized()
	var top := 1.0 - over.x * 2.0
	var best := {}
	for degrees in range(OLD_ANGLE, HIGH_ANGLE + 1, 4):
		var down := deg_to_rad(degrees)
		var ahead := forward * cos(down) + Vector3.DOWN * sin(down)
		var up := forward * sin(down) + Vector3.UP * cos(down)
		var seen := _seen(cogs, origin, ahead, up, right)
		var behind := _seen(toons, origin, ahead, up, right)
		var near := _NEAR
		var far := _FAR
		for turn in 14:
			var middle := (near + far) * 0.5
			var shot := Vector2(middle, _span(seen, middle, top, -1.0, spread).x)
			var fits := _least_shown(seen, shot, spread, over.y) >= want
			for index in range(1, behind.size(), 2):
				if _on_screen(behind[index], shot, spread) > lowest:
					fits = false
			for point in seen:
				if absf(point.z) + _ELBOW > (point.x + middle) * spread * aspect:
					fits = false
			if fits:
				far = middle
			else:
				near = middle
		if best.is_empty() or far < float(best["back"]) * 0.94:
			var pos := origin - ahead * far + up * _span(seen, far, top, -1.0, spread).x
			best = {"pos": pos, "look": pos + ahead * far, "clear": _nearest(seen + behind) + far - _CLEAR, "spare": _least_shown(seen, Vector2(far, _span(seen, far, top, -1.0, spread).x), spread, over.y), "down": degrees, "back": far}
		if far * spread < _CLOSE:
			break
	return best


## Every foot and head as how far it is ahead, up and to the side.
static func _seen(bodies: Array, origin: Vector3, ahead: Vector3, up: Vector3, right: Vector3) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for body: Array in bodies:
		for point: Vector3 in body:
			var off := point - origin
			found.append(Vector3(off.dot(ahead), off.dot(up), off.dot(right)))
	return found


## The closest that the camera can be with all of them between top and bottom, and how far it moves up
## for that.
static func _stand(points: Array[Vector3], top: float, bottom: float, aspect: float, spread: float) -> Vector2:
	var near := _NEAR
	var far := _FAR
	for turn in 14:
		var middle := (near + far) * 0.5
		var span := _span(points, middle, top, bottom, spread)
		var fits := span.x <= span.y
		for point in points:
			if absf(point.z) + _ELBOW > (point.x + middle) * spread * aspect:
				fits = false
		if fits:
			far = middle
		else:
			near = middle
	var room := _span(points, far, top, bottom, spread)
	return Vector2(far, (room.x + room.y) * 0.5)


static func _span(points: Array[Vector3], back: float, top: float, bottom: float, spread: float) -> Vector2:
	var least := -INF
	var most := INF
	for point in points:
		var reach := maxf(point.x + back, 0.5) * spread
		least = maxf(least, point.y - top * reach)
		most = minf(most, point.y - bottom * reach)
	return Vector2(least, most)


static func _nearest(points: Array[Vector3]) -> float:
	var found := INF
	for point in points:
		found = minf(found, point.x)
	return found


static func _on_screen(point: Vector3, shot: Vector2, spread: float) -> float:
	return (1.0 - (point.y - shot.y) / (maxf(point.x + shot.x, 0.5) * spread)) * 0.5


## The part over the card of the Cog that it covers the most of.
static func _least_shown(points: Array[Vector3], shot: Vector2, spread: float, card: float) -> float:
	var found := 1.0
	for index in range(0, points.size(), 2):
		var feet := _on_screen(points[index], shot, spread)
		var head := _on_screen(points[index + 1], shot, spread)
		found = minf(found, (card - head) / maxf(feet - head, 0.001))
	return found


static func _highest(points: Array[Vector3], shot: Vector2, spread: float) -> float:
	var found := 1.0
	for point in points:
		found = minf(found, _on_screen(point, shot, spread))
	return found
