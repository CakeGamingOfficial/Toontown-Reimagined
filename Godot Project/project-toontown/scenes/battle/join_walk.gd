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
