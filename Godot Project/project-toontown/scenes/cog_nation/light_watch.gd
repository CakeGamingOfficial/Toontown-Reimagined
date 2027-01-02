extends Node

## Decides who the light on the plaza of the Cog Nation city has caught, and sends a Cog down to
## check their papers. Only the server does this, or the game itself when it is not online.
## plaza_light.gd shows the light. Where it is depends on the clock alone, so they always agree.

const SLUG := "cog_city"
const SCENE := "res://scenes/cog_nation/cog_city.tscn"
## How far from its middle the light reaches, and how long a Toon may be in it.
const REACH := 26.0
const _GRACE := 0.45
## A Toon this far up is on the train, a platform or the stairs.
const _GROUND := 6.0
## How long the light stays on a Toon it caught, and how long it leaves that Toon alone then.
const HOLD := 5.0
const _REST := 45.0
## How often in a row the light may catch anybody in one district.
const _BETWEEN := 9.0
const _LOOK := 0.1
## Beside the Toon, so that whoever is quick can still get away from the Cog.
const _ASIDE := 5.0

var _wait := 0.0
## By Toon: how long they have been in the light, and when it may catch them again.
var _lit: Dictionary[int, float] = {}
var _rest: Dictionary[int, float] = {}
## By district: when the light may catch somebody again.
var _next: Dictionary[int, float] = {}


static func channel(district: int) -> String:
	return "plaza_light:%d" % district


## Where the middle of the light is. It goes to and fro over the front of the plaza.
static func spot(time: float) -> Vector2:
	var t := fposmod(time, 86400.0)
	var at := Vector2(sin(t * TAU / 71.0) * 290.0, 318.0 + sin(t * TAU / 29.0 + 1.0) * 88.0)
	return at.limit_length(425.0)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _LOOK
	if not ToonNet.is_authority():
		return
	var light := spot(ToonNet.now())
	var seen: Dictionary[int, bool] = {}
	for row: Array in _toons():
		var id: int = row[0]
		var at: Vector3 = row[2]
		if at.y > _GROUND or Vector2(at.x, at.z).distance_to(light) > REACH:
			continue
		seen[id] = true
		_lit[id] = float(_lit.get(id, 0.0)) + _LOOK
		if _lit[id] >= _GRACE:
			_catch(id, int(row[1]), at)
	for id: int in _lit.keys():
		if not seen.has(id):
			_lit.erase(id)


## Everybody who stands in the city, as [id, district, place].
func _toons() -> Array[Array]:
	var found: Array[Array] = []
	for id: int in multiplayer.get_peers():
		var card := ToonNet.latest("toon:%d" % id)
		if card.has("x") and String(card.get("place", "")).get_slice("?", 0) == SCENE:
			found.append([id, int(card.get("district", 1)), Vector3(float(card["x"]), float(card["y"]), float(card["z"]))])
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path == SCENE:
		var toon := scene.get_node_or_null("PlaygroundToon")
		var body := toon.get("_body") as Node3D if toon != null else null
		if body != null and not bool(toon.call("battle_busy")):
			found.append([ToonNet.peer_id(), ToonNet.district_id(), body.global_position])
	return found


func _catch(id: int, district: int, at: Vector3) -> void:
	var now := ToonNet.now()
	if now < float(_rest.get(id, 0.0)) or now < float(_next.get(district, 0.0)) or ToonNet.stored_laff(id).x == 0:
		return
	var fights := get_parent().get_node_or_null("StreetFights")
	if fights != null and bool(fights.call("toon_fights", id)):
		return
	var turn := randf() * TAU
	if not bool(get_parent().call("drop_in", district, SLUG, at + Vector3(sin(turn), 0.0, cos(turn)) * _ASIDE)):
		return
	_rest[id] = now + _REST
	_next[district] = now + _BETWEEN
	ToonNet.publish(channel(district), {"id": id, "x": at.x, "z": at.z, "at": now})
