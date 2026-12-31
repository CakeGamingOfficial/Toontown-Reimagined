extends "res://scenes/cog_hq/protobot_place.gd"

## Protobot HQ, zone 14000: the yard past the end of Pitchfork Place. This sits on
## the yard model. It puts up the tunnel, the names, plain solids, everything that
## moves, and the five sets of doors. protobot_ride.gd takes toons into the four
## buildings, and the tower asks for a Protobot disguise. The model carries its own light in its vertex colors.
## Its axes are Panda's: X across, Y north, Z up. The tunnel is at the south end.

const _PLAN := "res://assets/cog_hq/protobot/proto_yard.json"
## The Concept Lab came later, so its front is a model of its own.
const _LAB := preload("res://assets/cog_hq/protobot/proto_concept_front.glb")
const _LAB_PLAN := "res://assets/cog_hq/protobot/proto_concept_front.json"
const _LINK := "linktunnel_ff_7300_DNARoot"
const _MOUTH := Vector3(0.0, -175.0, 0.0)
const _CRASH_FROM := -140.0
const _CRASH_AT := 5.2

## Each set of doors: where its middle is, the way it looks, how wide the doorway
## is, the name over it, how high the name is and the room the letters have.
const _DOORS: Array[Dictionary] = [
	{"at": Vector3(0, 134, 0), "out": Vector3(0, -1, 0), "wide": 20.0, "name": "PROTOBOT HQ", "high": 27.3, "room": Vector2(30, 7.5)},
	{"at": Vector3(-134, 70, 0), "out": Vector3(1, 0, 0), "wide": 18.0, "name": "PROTOTYPE WORKS", "high": 21.2, "room": Vector2(23, 5)},
	{"at": Vector3(134, 70, 0), "out": Vector3(-1, 0, 0), "wide": 18.0, "name": "TEST CHAMBER", "high": 20.2, "room": Vector2(23, 4.4)},
	{"at": Vector3(134, -60, 0), "out": Vector3(-1, 0, 0), "wide": 18.0, "name": "BLUEPRINT HALL", "high": 20.6, "room": Vector2(23, 4.6)},
	{"at": Vector3(-95, 134, 0), "out": Vector3(0, -1, 0), "wide": 18.0, "name": "CONCEPT LAB", "high": 20.2, "room": Vector2(23, 4.4)},
]
const _NO_SUIT := "You'll get caught going in there as a Toon! You need to complete your Protobot Disguise first!\n\nYou can win suit parts in the Concept Lab, Blueprint Hall, Prototype Works and the Test Chamber."
const _DISGUISE := preload("res://scenes/shticker/disguise_page.gd")
const _PROTOBOT := 4
const _BOSS_HIGH := 15.5
const _HALL_DOORS: Array[int] = [1, 2, 3, 4]
## Which building each of those is, the way facility_trips.gd counts them.
const _COUNTED: Dictionary[String, int] = {"BLUEPRINT HALL": 0, "PROTOTYPE WORKS": 1, "TEST CHAMBER": 2, "CONCEPT LAB": 3}

var _age := 0.0
var _buggy: Node3D
var _head: Node3D
var _idea: Array[Node3D] = []
var _crane: Node3D
var _floaters: Array[Node3D] = []
var _gears: Array[Node3D] = []
var _lamps: Array[Node3D] = []


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_child(_LAB.instantiate())
	_use_painted_light()
	_block(_PLAN)
	_block(_LAB_PLAN)
	_tunnel()
	for door: Dictionary in _DOORS:
		var over := _letter(String(door["name"]), door["at"] as Vector3 + (door["out"] as Vector3) * 2.0 + Vector3(0, 0, float(door["high"])), door["out"], door["room"])
		preload("res://scenes/cog_hq/facility_rank.gd").hang(self, "protobot_yard.tscn", int(_COUNTED.get(String(door["name"]), -1)), 9.5, over.global_transform, Vector3(0.0, -4.6, 1.2))
	_letter("PITCHFORK PLACE", _MOUTH + Vector3(0, 4.0, 18.2), Vector3(0, 1, 0), Vector2(24, 2.6))
	_letter("FUNNY FARM", _MOUTH + Vector3(0, 4.0, 15.4), Vector3(0, 1, 0), Vector2(20, 2.2))
	_darken(Vector3(0.0, 8.5, -133.94), Vector2(20.0, 17.0), 0.0)
	_darken(Vector3(133.94, 7.0, 60.0), Vector2(18.0, 14.0), -PI * 0.5)
	_darken(Vector3(-133.94, 7.0, -70.0), Vector2(18.0, 14.0), PI * 0.5)
	_darken(Vector3(133.94, 7.0, -70.0), Vector2(18.0, 14.0), -PI * 0.5)
	_darken(Vector3(-95.0, 7.0, -133.94), Vector2(18.0, 14.0), 0.0)
	# A toon who won comes back through a hole, and the door stays shut.
	if preload("res://scenes/playgrounds/playground_toon.gd").portal_in:
		pass
	elif trip == "lobby out":
		_lift("BossDoor", _BOSS_HIGH, false)
	elif trip == "hall out":
		_lift("Site3", 12.6, false)
	elif trip == "works out":
		_lift("Site1", 12.6, false)
	elif trip == "chamber out":
		_lift("Site2", 12.6, false)
	elif trip == "concept out":
		_lift("Site4", 12.6, false)
	_idea = [_part("IdeaLit"), _part("IdeaOff")]
	_buggy = _part("Buggy")
	_head = _part("BigHead")
	_crane = _part("Crane")
	for index: int in [1, 2]:
		_gears.append(_part("Gear%d" % index))
		_lamps.append(_part("Lamp%d" % index))
		_fill_tank(_part("Glass%d" % index), ["lr", "bt"][index - 1])
	var driver := _model_head("td", 1.52)
	if _buggy != null and driver != null:
		driver.transform = Transform3D(_STAND * Basis(Vector3.UP, PI), Vector3(0.0, -2.4, 9.28))
		_buggy.add_child(driver)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_age += delta
	for index: int in _floaters.size():
		var head := _floaters[index]
		head.position.y = 4.2 + sin(_age * 0.8 + float(index) * 1.7) * 0.9
		head.rotation.y = -PI * 0.5 + sin(_age * 0.35 + float(index)) * 0.9
	for index: int in _gears.size():
		_gears[index].rotation = Vector3(0.0, _age * (0.4 if index == 0 else -0.48), 0.0)
	for index: int in _lamps.size():
		_lamps[index].visible = fposmod(_age + float(index) * 0.6, 1.6) < 1.0
	if _idea.size() == 2 and _idea[0] != null and _idea[1] != null:
		# The bulb on the Concept Lab has an idea now and then, and loses it again.
		var spark := fposmod(_age, 6.0)
		_idea[0].visible = spark > 2.4 or (spark > 1.6 and fposmod(spark * 7.0, 1.0) < 0.5)
		_idea[1].visible = not _idea[0].visible
	if _crane != null:
		_crane.rotation = Vector3(0.0, 0.0, 0.5 + sin(_age * 0.11) * 0.75)
	if _head != null:
		# It looks slowly around the yard, with a jerk now and then.
		var jerk := 0.05 * sin(_age * 31.0) if fposmod(_age, 7.0) < 0.35 else 0.0
		_head.rotation = Vector3(0.08, 0.0, sin(_age * 0.4) * 0.3 + jerk)
	_run_buggy()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or get_parent() == null:
		return
	var near := _door_at(_DOORS)
	if near < 0:
		_told = -1
	elif _leaving or _told == near or _HALL_DOORS.has(near):
		return
	elif _DISGUISE.suit_complete(_PROTOBOT):
		_go_through("BossDoor", _BOSS_HIGH, "lobby in")
	else:
		_tell(near, _NO_SUIT)


## Off it goes, into the wall, a moment to think about it, and back again.
func _run_buggy() -> void:
	if _buggy == null:
		return
	var clock := fposmod(_age, 15.0)
	var along := _CRASH_FROM
	var squash := 0.0
	if clock > 2.0 and clock <= 4.6:
		along = lerpf(_CRASH_FROM, _CRASH_AT, pow((clock - 2.0) / 2.6, 2.0))
	elif clock > 4.6 and clock <= 7.0:
		var since := clock - 4.6
		squash = exp(-since * 4.0) * cos(since * 22.0)
		along = _CRASH_AT - absf(squash) * 1.4
	elif clock > 7.0 and clock <= 14.4:
		along = lerpf(_CRASH_AT, _CRASH_FROM, smoothstep(7.0, 14.4, clock))
	_buggy.position.y = along
	_buggy.scale = Vector3(1.0 + squash * 0.12, 1.0 - squash * 0.2, 1.0 + squash * 0.14)


func _fill_tank(tank: Node3D, code: String) -> void:
	var head := _model_head(code, 2.5)
	if tank == null or head == null:
		return
	var stand := Node3D.new()
	stand.basis = _STAND
	tank.add_child(stand)
	stand.add_child(head)
	_floaters.append(head)


## The shaft is part of the model. tunnel_links.gd looks for this name, and the toon
## runs along tunnel_origin, whose +Y points out into the yard.
func _tunnel() -> void:
	var link := Node3D.new()
	link.name = _LINK
	link.set_meta("link_from_zone", 14000)
	var origin := Node3D.new()
	origin.name = "tunnel_origin"
	origin.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(_MOUTH.x, 0.0, -_MOUTH.y))
	link.add_child(origin)
	add_child(link)


## The walls run on behind the doors that open, so they are painted dark there.
func _darken(at: Vector3, size: Vector2, turn: float) -> void:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(0.03, 0.035, 0.05)
	var card := QuadMesh.new()
	card.size = size
	card.material = paint
	var dark := MeshInstance3D.new()
	dark.name = "Doorway"
	dark.mesh = card
	dark.position = at
	dark.rotation.y = turn
	add_child(dark)
