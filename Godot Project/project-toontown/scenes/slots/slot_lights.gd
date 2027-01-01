extends Node

## The bulbs on a slot machine in a house. They chase around the sign, and flash together for a
## moment after a jackpot.

const _ON := Color(1.5, 1.35, 0.9)
const _ODDS := preload("res://scenes/slots/slot_odds.gd")
const _POT := preload("res://scenes/slots/slot_pot.gd")
const _SIGN := preload("res://scenes/slots/slot_sign.gd")
const _OFF := Color(0.5, 0.36, 0.28)

var party := 0.0
var _bulbs: Array[StandardMaterial3D] = [null, null]
var _clock := 0.0
var _step := -1
var _number := Label3D.new()


func _ready() -> void:
	name = "Lights"
	# What the jackpot is right now, on the dark part of the sign.
	_number.font = ToonGui.font()
	_number.font_size = 96
	_number.outline_size = 26
	_number.pixel_size = 0.0038
	_number.modulate = Color(1.0, 0.86, 0.3)
	_number.outline_modulate = Color(0.58, 0.06, 0.17)
	_number.position = Vector3(0.0, 4.27, 0.57)
	get_parent().add_child.call_deferred(_number)
	for node in get_parent().find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for index in mesh.mesh.get_surface_count():
			var coat := mesh.mesh.surface_get_material(index) as StandardMaterial3D
			for half in 2:
				if coat != null and coat.resource_name.ends_with("bulb_%d" % half):
					_bulbs[half] = coat.duplicate() as StandardMaterial3D
					mesh.set_surface_override_material(index, _bulbs[half])


func _process(delta: float) -> void:
	_clock += delta
	party = maxf(party - delta, 0.0)
	_SIGN.look()
	_number.text = _POT.commas(_ODDS.jackpot(_ODDS.BETS[-1]))
	var step := int(_clock * (10.0 if party > 0.0 else 2.2)) % 2
	if step == _step:
		return
	_step = step
	for half in 2:
		if _bulbs[half] != null:
			var lit := step == 0 if party > 0.0 else step == half
			_bulbs[half].albedo_color = _ON if lit else _OFF
