extends "res://scenes/cog_nation/district_place.gd"

## The Lost and Found from the outside: a case as big as a house on a lot of the Cog Nation city,
## which the Cogs say they never lost. The Toons' Hideout is inside. The model and its plan come from
## tools/pipeline_pass/hideout_front.py. city_place.gd sets this down and hangs the gates in it.

const _BELT := preload("res://scenes/cog_nation/lost_belt.gd")
## How long one turn of a question mark takes.
const _ASK_TURN := 9.0

## The gate rows of the plan, for the city to hang.
var gates: Array = []

var _asks: Array[Node3D] = []
var _belt: Node3D


func _init() -> void:
	slug = "hideout_front"


func _furnish(plan: Dictionary) -> void:
	gates = plan.get("gate", [])
	for row: Array in plan.get("ask", []):
		_asks.append(_set_down(row))
	_belt = _BELT.new()
	_belt.name = "Belt"
	add_child(_belt)
	_belt.call("lay", plan.get("ride", []))


func _work_moving() -> void:
	for ask: Node3D in _asks:
		var side := signf(float(ask.get_meta("beat")))
		ask.transform = (ask.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.UP, _age * TAU / _ASK_TURN * side), Vector3(0.0, sin(_age * 1.6 + side) * 0.5, 0.0))


func _work_sounds(camera: Camera3D) -> void:
	_belt.call("work", _age, camera)
