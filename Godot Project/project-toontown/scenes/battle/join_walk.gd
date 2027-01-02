extends RefCounted

## How a Toon joins a battle that has already begun, as DistributedBattleBase does it. It bumps
## into the battle, and from then on it is one of the four. It runs round the edge to a place
## behind the line, waits there, and takes its place in the line when a gag can be picked.
##
## A battle keeps those Toons in "joiners", apart from "toons", so nothing in the round is ever
## about them: nobody attacks, heals or pays a Toon who is not in the line yet.

## setupCollisions: CollisionTube(0, 0, 0, 0, 0, 9, 9), and LocalAvatar.setupControls.
const TUBE_RADIUS := 9.0
const TUBE_TALL := 9.0
const TOON_RADIUS := 1.4
## BattleBase.toonSpeed.
const SPEED := 8.0
## MAX_JOIN_T and SERVER_BUFFER_TIME. Nobody is on the way for longer than this.
const LONGEST := 22.0
## camJoinPos (0, -12, 13) with camJoinHpr (0, -45, 0), and camFov.
const CAMERA_BACK := 12.0
const CAMERA_UP := 13.0
const CAMERA_FOV := 80.0
## BattleBase.toonPendingPoints, with their headings. They are mirrored, like every other place
## in our line. See _TOON_HEAD in street_fights.gd.
const _PENDING: Array[Vector3] = [Vector3(-3.0, -8.0, 5.0), Vector3(0.0, -9.0, 0.0), Vector3(3.0, -8.0, -5.0), Vector3(5.5, -5.5, -20.0)]
## BattleBase.allPoints: posA in front, and then all the way round.
const _ROUND: Array[Vector2] = [
	Vector2(0.0, 10.0), Vector2(-7.071, 7.071), Vector2(-10.0, 0.0), Vector2(-7.071, -7.071),
	Vector2(0.0, -10.0), Vector2(7.071, -7.071), Vector2(10.0, 0.0), Vector2(7.071, 7.071),
]


## BattleBase.suitPendingPoints. The Cogs queue up here, behind their own line.
const _COG_PENDING: Array[Vector2] = [Vector2(-4.0, 8.2), Vector2(0.0, 9.0), Vector2(4.0, 8.2), Vector2(8.0, 3.2)]
## BattleBase.suitSpeed.
const COG_SPEED := 4.8
## What two Cogs who walk round keep between them, and how many times one waits a bit longer.
const _COG_ROOM := 2.6
const _TURN := 0.5
const _TURNS := 10


## The same walk for a Cog. It goes round to the other side, where the Cogs stand.
static func cog_plan(origin: Vector3, forward: Vector3, right: Vector3, start: Vector3, place: int) -> Dictionary:
	var goal := _COG_PENDING[clampi(place, 0, _COG_PENDING.size() - 1)]
	var off := start - origin
	var here := Vector2(off.dot(right), off.dot(forward))
	var nearest := 0
	for index in _ROUND.size():
		if here.distance_squared_to(_ROUND[index]) < here.distance_squared_to(_ROUND[nearest]):
			nearest = index
	var stops: Array[Vector2] = []
	if here.distance_to(goal) >= here.distance_to(_ROUND[nearest]):
		if nearest >= 4:
			stops.assign(_ROUND.slice(nearest + 1))
		for index in range(nearest - 1, 0, -1) if nearest < 4 else []:
			stops.append(_ROUND[index])
		stops.append(_ROUND[0])
	stops.append(goal)
	var path: Array = []
	var long := 0.0
	for stop in stops:
		long += here.distance_to(stop)
		here = stop
		var at := origin + right * stop.x + forward * stop.y
		path.append([at.x, origin.y, at.z])
	return {"path": path, "walk": minf(long / COG_SPEED, LONGEST)}


## The way for a Cog that stays clear of the ones who are on their way already. They can set off
## together, and they all go round the same side. So it tries every place that is free, and then to
## wait a little before it goes, and takes the first way that nobody else is on.
static func clear_plan(origin: Vector3, forward: Vector3, right: Vector3, start: Vector3, coming: Array) -> Dictionary:
	var free: Array[int] = []
	for place in _COG_PENDING.size():
		if not coming.any(func(row: Dictionary) -> bool: return int(row["place"]) == place):
			free.append(place)
	if free.is_empty():
		free.append(_COG_PENDING.size() - 1)
	var plans: Array[Dictionary] = []
	for place in free:
		var plan := cog_plan(origin, forward, right, start, place)
		plan["place"] = place
		plan["wait"] = 0.0
		plans.append(plan)
	var best := plans[0]
	if coming.is_empty():
		best["room"] = 1.0
		return best
	var widest := -1.0
	for turn in _TURNS:
		for plan in plans:
			var room := _room_on(start, plan, turn * _TURN, coming)
			if room > widest + 0.05:
				widest = room
				best = plan
				best["wait"] = turn * _TURN
				best["room"] = room
			if room >= 1.0:
				return best
	return best


## Who of a group that sets off together goes first, so that nobody has to walk through one who is
## still standing there. starts is where they are. Gives their numbers in that order.
static func clear_order(origin: Vector3, forward: Vector3, right: Vector3, starts: Array[Vector3]) -> Array:
	var best: Array = range(starts.size())
	var widest := -1.0
	for order: Array in _orders(best):
		var coming: Array = []
		var least := 1.0
		for index: int in order:
			var start := starts[index]
			var plan := clear_plan(origin, forward, right, start, coming)
			least = minf(least, float(plan["room"]))
			coming.append({"start": [start.x, start.y, start.z], "path": plan["path"], "walk": plan["walk"], "walked": -float(plan["wait"]), "place": plan["place"]})
		if least > widest + 0.05:
			widest = least
			best = order
		if least >= 1.0:
			break
	return best


static func _orders(of: Array) -> Array:
	if of.size() < 2:
		return [of]
	var all: Array = []
	for first: Variant in of:
		var others := of.duplicate()
		others.erase(first)
		for rest: Array in _orders(others):
			all.append([first] + rest)
	return all


## How much of the room that it should have it always has on this way. 1 is all of it.
static func _room_on(start: Vector3, plan: Dictionary, wait: float, coming: Array) -> float:
	var least := 1.0
	for row: Dictionary in coming:
		var from := Vector3(float(row["start"][0]), float(row["start"][1]), float(row["start"][2]))
		var walked := float(row["walked"])
		# The ones who stood closer than that to begin with can't be further apart.
		var now := along(from, row["path"], maxf(walked, 0.0) * COG_SPEED)[0]
		var should := clampf(Vector2(now.x - start.x, now.z - start.z).length() * 0.95, 0.5, _COG_ROOM)
		var clock := 0.0
		var end := maxf(float(plan["walk"]) + wait, float(row["walk"]) - walked)
		while clock <= end:
			var mine := along(start, plan["path"], maxf(clock - wait, 0.0) * COG_SPEED)[0]
			var other := along(from, row["path"], maxf(walked + clock, 0.0) * COG_SPEED)[0]
			least = minf(least, Vector2(mine.x - other.x, mine.z - other.z).length() / should)
			clock += 0.25
	return least


## Toons in the line, and the ones on their way to it.
static func members(fight: Dictionary) -> int:
	return (fight.get("toons", []) as Array).size() + (fight.get("joiners", []) as Array).size()


static func row_of(fight: Dictionary, peer: int) -> Dictionary:
	for row: Dictionary in fight.get("joiners", []):
		if int(row.get("id", -1)) == peer:
			return row
	return {}


## enterFaceOff, enterWaitForInput and enterPlayMovie are joinable. enterReward and enterResume
## are not. Nobody walks in on a floor of a building.
static func is_open(fight: Dictionary) -> bool:
	return String(fight.get("state", "")) in ["faceoff", "input", "movie", "reserves"] and int(fight.get("building", 0)) == 0 and members(fight) < 4


## Whether a Toon who went from one spot to the other has touched the battle.
static func touches(origin: Vector3, from: Vector3, to: Vector3) -> bool:
	var lift := to.y - origin.y
	lift -= clampf(lift, 0.0, TUBE_TALL)
	var near := Geometry2D.get_closest_point_to_segment(Vector2(origin.x, origin.z), Vector2(from.x, from.z), Vector2(to.x, to.z))
	return Vector3(near.x - origin.x, lift, near.y - origin.z).length() <= TUBE_RADIUS + TOON_RADIUS


## BattleBase.buildJoinPointList: the shorter way round, along the edge, to a place to wait.
## right is the side the first one in the line stands on.
static func plan(origin: Vector3, forward: Vector3, right: Vector3, start: Vector3, place: int) -> Dictionary:
	var spot := _PENDING[clampi(place, 0, _PENDING.size() - 1)]
	var goal := Vector2(spot.x, spot.y)
	var off := start - origin
	var here := Vector2(off.dot(right), off.dot(forward))
	var nearest := 0
	for index in _ROUND.size():
		if here.distance_squared_to(_ROUND[index]) < here.distance_squared_to(_ROUND[nearest]):
			nearest = index
	var stops: Array[Vector2] = []
	if here.distance_to(goal) >= here.distance_to(_ROUND[nearest]):
		if nearest == 4:
			stops.append(_ROUND[4])
		elif nearest < 4:
			for index in range(nearest + 1, 5):
				stops.append(_ROUND[index])
		else:
			for index in range(nearest - 1, 3, -1):
				stops.append(_ROUND[index])
	stops.append(goal)
	var path: Array = []
	var long := 0.0
	for stop in stops:
		long += here.distance_to(stop)
		here = stop
		var at := origin + right * stop.x + forward * stop.y
		path.append([at.x, origin.y, at.z])
	return {"path": path, "h": spot.z, "walk": minf(long / SPEED, LONGEST)}


## Where a Toon is after walking this far: the spot, and the way it goes. ZERO once it is there.
static func along(start: Vector3, path: Array, far: float) -> Array[Vector3]:
	var here := start
	for item: Variant in path:
		var stop := Vector3(float(item[0]), float(item[1]), float(item[2]))
		var gap := stop - here
		var long := Vector2(gap.x, gap.z).length()
		if far < long:
			return [here + gap * (far / long), gap]
		far -= long
		here = stop
	return [here, Vector3.ZERO]
