extends Node

## The server's half of the treasures in the playgrounds. It decides where they lie and who got
## to one first, so everyone in a district sees the same ones. playground_treasures.gd shows
## them, and asks here before it gives anyone their Laff.
##
## A playground is looked after from the first time somebody walks into it. What lies there is
## shared as "treasures:<district>:<playground>": "out" has [spot, number] for each treasure, and
## "took" has [number, player] for the last few that were picked up.

const _TREASURES := preload("res://scenes/playgrounds/playground_treasures.gd")
const KINDS: Array[String] = ["tt", "dd", "dg", "mm", "br", "dl", "oz", "aa", "ff", "cn", "cn2", "cn3"]
const _REMEMBER := 8

var _plans: Dictionary[String, Dictionary] = {}
var _number := 0


static func channel_of(district: int, kind: String) -> String:
	return "treasures:%d:%s" % [district, kind]


func act(peer: int, district: int, action: String, payload: Dictionary) -> void:
	var kind := String(payload.get("kind", ""))
	if not ToonNet.is_authority() or not KINDS.has(kind):
		return
	var channel := channel_of(district, kind)
	if not _plans.has(channel):
		_begin(channel, kind)
	if action == "treasure_grab":
		_grab(channel, peer, int(payload.get("spot", -1)), int(payload.get("number", 0)))


func _process(delta: float) -> void:
	for channel: String in _plans:
		var plan := _plans[channel]
		plan["wait"] = float(plan["wait"]) - delta
		if float(plan["wait"]) <= 0.0:
			plan["wait"] = float(plan["every"])
			if _place(plan):
				_share(channel)


func _begin(channel: String, kind: String) -> void:
	var rules := _TREASURES.rules(kind)
	var plan := {"out": {}, "took": [], "spots": rules["spots"], "most": rules["most"], "every": rules["every"], "wait": rules["every"]}
	_plans[channel] = plan
	for _n: int in int(plan["most"]):
		_place(plan)
	_share(channel)


func _place(plan: Dictionary) -> bool:
	var out: Dictionary = plan["out"]
	if out.size() >= int(plan["most"]):
		return false
	var empty: Array[int] = []
	for spot: int in int(plan["spots"]):
		if not out.has(spot):
			empty.append(spot)
	if empty.is_empty():
		return false
	_number += 1
	out[empty.pick_random()] = _number
	return true


## The first one to ask gets it. Anyone after that is asking for a number that is gone.
func _grab(channel: String, peer: int, spot: int, number: int) -> void:
	var plan := _plans[channel]
	var out: Dictionary = plan["out"]
	if int(out.get(spot, 0)) != number or number <= 0:
		return
	out.erase(spot)
	var took: Array = plan["took"]
	took.append([number, peer])
	plan["took"] = took.slice(-_REMEMBER)
	_share(channel)


func _share(channel: String) -> void:
	var plan := _plans[channel]
	var rows: Array = []
	for spot: int in plan["out"]:
		rows.append([spot, plan["out"][spot]])
	ToonNet.publish(channel, {"out": rows, "took": (plan["took"] as Array).duplicate(true)})
