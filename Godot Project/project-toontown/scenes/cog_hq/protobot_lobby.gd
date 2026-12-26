extends "res://scenes/cog_hq/protobot_place.gd"

## The lobby behind the tower doors in Protobot HQ, zone 14100. All eight
## Protobot heads float here, one for each rank. The elevator at the north end
## goes to the Chief Research Director and stays shut until that fight is built.

const _PLAN := "res://assets/cog_hq/protobot/proto_lobby.json"
const _PALE := Color(0.8, 0.92, 1.0)
const _OUT_HIGH := 12.4
const _DOORS: Array[Dictionary] = [
	{"at": Vector3(0, -46, 0), "out": Vector3(0, 1, 0), "wide": 20.0},
	{"at": Vector3(0, 46, 0), "out": Vector3(0, -1, 0), "wide": 20.0},
]
const _NOT_YET := "The elevator to the Chief Research Director is still being tested.\n\nSo far it only goes sideways."
## The tanks, in the order the ranks go up: along the left wall, then the right.
const _TANKS: Array[Vector2] = [
	Vector2(-31, -24), Vector2(-31, -8), Vector2(-31, 8), Vector2(-31, 24),
	Vector2(31, -24), Vector2(31, -8), Vector2(31, 8), Vector2(31, 24),
]

var _age := 0.0
var _heads: Array[Node3D] = []
var _gears: Array[Node3D] = []
var _lamps: Array[Node3D] = []
var _scan: Node3D


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_use_painted_light()
	_block(_PLAN)
	if trip == "lobby in":
		_lift("OutDoor", _OUT_HIGH, false)
	var south := Vector3(0, -1, 0)
	var north := Vector3(0, 1, 0)
	_letter("CHIEF RESEARCH DIRECTOR", Vector3(0, 44.1, 25.0), south, Vector2(34, 3.4))
	_letter("GOING UP. PROBABLY.", Vector3(0, 44.1, 21.8), south, Vector2(24, 1.7), _PALE)
	_letter("TESTING GROUNDS", Vector3(0, -44.1, 24.4), north, Vector2(23, 3.0))
	_letter("SUIT CHECK", Vector3(0, -31.7, 17.2), south, Vector2(17, 2.6))
	_letter("THANK YOU FOR NOT BEING A TOON", Vector3(0, -28.3, 17.2), north, Vector2(23, 2.0))
	_letter("FIG. 1: A GEAR", Vector3(-30.6, 45.8, 26.6), south, Vector2(9.6, 1.4), _PALE)
	_letter("FIG. 2: THE BOSS?", Vector3(30.6, 45.8, 26.6), south, Vector2(9.6, 1.4), _PALE)
	_fill_tanks()
	for index: int in [1, 2]:
		_gears.append(_part("Gear%d" % index))
		_lamps.append(_part("Lamp%d" % index))
	_scan = _part("Scan")


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_age += delta
	for index: int in _heads.size():
		_heads[index].position.y = 5.2 + sin(_age * 0.8 + float(index) * 1.7) * 0.6
		_heads[index].rotation.y = float(_heads[index].get_meta("face")) + sin(_age * 0.35 + float(index)) * 0.6
	for index: int in _gears.size():
		_gears[index].rotation = Vector3(0.0, _age * (0.4 if index == 0 else -0.4), 0.0)
		_lamps[index].visible = fposmod(_age + float(index) * 0.6, 1.6) < 1.0
	if _scan != null:
		_scan.position.z = 7.4 + sin(_age * 1.3) * 6.6


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or get_parent() == null:
		return
	match _door_at(_DOORS):
		-1:
			_told = -1
		0:
			_go_through("OutDoor", _OUT_HIGH, "lobby out")
		1:
			_tell(1, _NOT_YET)


func _fill_tanks() -> void:
	for row: Dictionary in CogCatalog.cog_rows():
		var rank := int(row.get("type", 0))
		if String(row.get("dept", "")) != "p" or rank < 1 or rank > _TANKS.size():
			continue
		var at := _TANKS[rank - 1]
		var inward := Vector3(-signf(at.x), 0, 0)
		_letter("%d. %s" % [rank, String(row.get("name", "")).to_upper()], Vector3(at.x, at.y, 0) + inward * 6.95 + Vector3(0, 0, 1.45), inward, Vector2(6.4, 1.1))
		var tank := _part("Glass%d" % rank)
		var head := _model_head(String(row.get("code", "")), 2.1)
		if tank == null or head == null:
			continue
		var stand := Node3D.new()
		stand.basis = _STAND
		tank.add_child(stand)
		stand.add_child(head)
		head.set_meta("face", inward.x * PI * 0.5)
		_heads.append(head)
