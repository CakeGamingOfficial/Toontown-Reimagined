extends "res://scenes/cog_hq/golf_room.gd"

## Side Six's own room: a meadow nobody has mowed. A row of Cogs hides in one of the
## patches, and that patch keeps rustling. Toons who go around and come up behind them
## stun one for the first round. The grass falls flat when the battle starts.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -130.0))
const SPACE: Array = [[-38.0, -2.0, -130.0, 38.0, 30.0, 0.0]]
const HINT := "Cogs are hiding where the grass rustles. Sneak up on them from behind!"
const ROWS := 1
## Where the Cogs stand. Their places are written the way the old rooms write them, with Z up.
const _ENT := 101200
const _STUNNED := "stun:%d"

const _GRASS := "res://assets/cog_hq/new_rooms/tall_grass.png"
const _GATE_UP := preload("res://assets/cog_hq/audio/CHQ_FACT_door_unlock.ogg")
const _SNEAK := preload("res://assets/cog_hq/audio/LB_receive_evidence.ogg")

const _HALF := 38.0
const _HIGH := 18.0
const _WIDE := 11.0
const _BLADES := 150
const _APART := 4.0
## The last three in each layout are deep enough to hide a row of Cogs.
const _PATCHES: Array = [
	[Vector2(-21.0, -28.0), Vector2(17.0, -36.0), Vector2(-8.0, -56.0), Vector2(-25.0, -82.0), Vector2(23.0, -74.0), Vector2(0.0, -102.0)],
	[Vector2(22.0, -26.0), Vector2(-14.0, -38.0), Vector2(12.0, -58.0), Vector2(-24.0, -72.0), Vector2(25.0, -88.0), Vector2(-5.0, -104.0)],
]
const _FIRST_DEEP := 3

const _BLOWING := "
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float shake = 0.0;
uniform float flat_down = 0.0;
uniform vec3 walker = vec3(0.0, -999.0, 0.0);
void vertex() {
	float up = 1.0 - UV.y;
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float beat = root.x * 1.7 + root.z * 2.3;
	float near = 1.0 - smoothstep(2.5, 6.0, distance(root, walker));
	float low = max(flat_down * 0.93, near * 0.72);
	VERTEX.x += up * up * (sin(TIME * 1.4 + beat) * 0.45 + sin(TIME * 19.0 + beat) * shake * 0.9);
	VERTEX.z += up * up * (cos(TIME * 1.1 + beat) * 0.3 + cos(TIME * 23.0 + beat) * shake * 0.7) + up * low * 5.0;
	VERTEX.y *= 1.0 - low;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec4 look = texture(picture, UV);
	ALBEDO = look.rgb * mix(0.45, 1.15, 1.0 - UV.y);
	ALPHA = look.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 1.0;
}
"


class Patch:
	var spot := Vector3.ZERO
	var paint: ShaderMaterial
	var flat_down := 0.0
	var shake := 0.0


var _patches: Array[Patch] = []
var _hiding: Patch
var _row: Array[Node3D] = []
var _gate: AnimatableBody3D
var _lift := 0.0
var _open := false
var _sneaked := false
var _first := true


## Four Cogs in one of the deep patches, facing the way in.
static func cogs(which: int, place: int) -> Array[Dictionary]:
	var spot: Vector2 = _PATCHES[which][_FIRST_DEEP + place]
	var row: Array[Dictionary] = []
	for index: int in 4:
		row.append({"parent": _ENT, "pos": [spot.x + (index - 1.5) * _APART, -spot.y, 0.0], "h": 180.0, "skeleton": 0, "boss": 0, "cell": 0})
	return row


func _build() -> void:
	_lawn(Color(0.86, 0.9, 0.62), Color(1.7, 1.9, 1.1))
	var long := WAY_OUT.origin.z
	_block("grass", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, -0.5, long * 0.5))
	_hedges(_HALF, long, _HIGH)
	var origin := Node3D.new()
	origin.name = "ent-%d" % _ENT
	add_child(origin)
	origin.basis = Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
	var dice := RandomNumberGenerator.new()
	dice.seed = 6 + version
	var card := _card()
	for spot: Vector2 in _PATCHES[version]:
		_patches.append(_grow(dice, card, Vector3(spot.x, 0.0, spot.y)))
	# Rocks and an old log, so it looks like nobody comes here.
	var rock := plain(Color(0.46, 0.46, 0.42))
	for spot: Vector3 in [Vector3(-33.0, 0.6, -52.0), Vector3(32.0, 0.8, -52.0), Vector3(33.0, 0.7, -112.0), Vector3(-31.0, 0.9, -112.0)]:
		var stone := _ball(spot, 2.4, rock)
		stone.scale = Vector3(1.3, 0.7, 1.0)
		_solid(Vector3(4.4, 2.6, 3.4), spot)
	_gate = _mover(Vector3(16.0, 15.0, 0.8), Vector3(0.0, 7.5, long + 5.6))
	var wood := plain(Color(0.42, 0.29, 0.17))
	for index: int in 6:
		_box(Vector3((index - 2.5) * 2.6, 0.0, 0.0), Vector3(1.9, 15.0, 0.5), wood, _gate)
	for high: float in [-5.0, 5.0]:
		_box(Vector3(0.0, high, 0.4), Vector3(16.0, 1.4, 0.4), plain(Color(0.3, 0.2, 0.12)), _gate)


## Two cards that cross, so a clump looks full from every side.
static func _card() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn: float in [0.0, PI * 0.5]:
		var side := Vector3(cos(turn), 0.0, sin(turn)) * 3.0
		var corners: Array[Vector3] = [-side, -side + Vector3.UP * 10.5, side + Vector3.UP * 10.5, side]
		var spots: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)]
		for pick: int in [0, 1, 2, 0, 2, 3]:
			tool.set_uv(spots[pick])
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corners[pick])
	return tool.commit()


func _grow(dice: RandomNumberGenerator, card: ArrayMesh, spot: Vector3) -> Patch:
	var patch := Patch.new()
	patch.spot = spot
	patch.paint = ShaderMaterial.new()
	var look := Shader.new()
	look.code = _BLOWING
	patch.paint.shader = look
	patch.paint.set_shader_parameter("picture", load(_GRASS))
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = card
	field.instance_count = _BLADES
	for index: int in _BLADES:
		var far := _WIDE * sqrt(dice.randf())
		var turn := dice.randf() * TAU
		var tall := dice.randf_range(0.85, 1.15) * lerpf(1.0, 0.72, smoothstep(0.75, 1.0, far / _WIDE))
		field.set_instance_transform(index, Transform3D(Basis(Vector3.UP, dice.randf() * PI).scaled(Vector3(1.0, tall, 1.0)), Vector3(cos(turn) * far, -0.1, sin(turn) * far)))
	var mesh := MultiMeshInstance3D.new()
	mesh.multimesh = field
	mesh.material_override = patch.paint
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	mesh.position = spot
	_drum(spot + Vector3.UP * 0.02, _WIDE + 0.8, _WIDE + 0.8, 0.05, plain(Color(0.3, 0.36, 0.16)), 28)
	return patch


func _run(delta: float, toon: CharacterBody3D, free: bool) -> void:
	var suits := get_tree().current_scene.get_node_or_null("StreetSuits") if get_tree().current_scene != null else null
	var piece := int(get_parent().get_meta("piece", 0))
	_look_for(suits, piece)
	var fighting := false
	for cog: Node3D in _row:
		fighting = fighting or bool(cog.get_meta("in_fight", false))
	var clear := suits != null and suits.has_method("piece_clear") and bool(suits.call("piece_clear", piece))
	var spot := to_local(toon.global_position) if toon != null else Vector3(0.0, 0.0, 999.0)
	for patch: Patch in _patches:
		var down := patch == _hiding and (fighting or clear)
		patch.flat_down = move_toward(patch.flat_down, 1.0 if down else 0.0, delta * 1.6)
		# It rustles for a moment, then keeps still for a moment.
		var rustle := patch == _hiding and not down and fmod(clock(), 3.0) < 1.5
		patch.shake = move_toward(patch.shake, 1.0 if rustle else 0.0, delta * 4.0)
		patch.paint.set_shader_parameter("shake", patch.shake)
		patch.paint.set_shader_parameter("flat_down", patch.flat_down)
		patch.paint.set_shader_parameter("walker", toon.global_position if toon != null else Vector3.DOWN * 999.0)
	for cog: Node3D in _row:
		# A name over the grass would give them away.
		var near := to_local(cog.global_position).distance_to(spot) < 9.0
		cog.set_meta("undercover", not fighting and not near)
	if _hiding != null and not _row.is_empty() and not fighting:
		_sneak(spot, free)
	if clear and not _open:
		_open = true
		_lift = 1.0 if _first else 0.0
		if not _first:
			_sound(_GATE_UP, Vector3(0.0, 4.0, WAY_OUT.origin.z))
	_first = false
	if _open:
		_lift = minf(_lift + delta / 1.4, 1.0)
		_gate.position.y = 7.5 + 14.6 * smoothstep(0.0, 1.0, _lift)


## Finds the Cogs of this room and the patch they are in.
func _look_for(suits: Node, piece: int) -> void:
	_row.clear()
	if suits == null:
		return
	var standing: Dictionary = suits.get("_spawned")
	for cog: Node3D in standing.values():
		if is_instance_valid(cog) and int(cog.get_meta("piece", -1)) == piece:
			_row.append(cog)
	if _hiding == null and not _row.is_empty():
		var at := to_local(_row[0].get_meta("stand"))
		for patch: Patch in _patches:
			if _hiding == null or patch.spot.distance_to(at) < _hiding.spot.distance_to(at):
				_hiding = patch


## Coming from the far side counts as sneaking.
func _sneak(spot: Vector3, free: bool) -> void:
	if not _sneaked and bool(_read("sneak", false)):
		_sneaked = true
		if not _first:
			_sound(_SNEAK, _hiding.spot)
			_say("You snuck up on them! One Cog is stunned for the first round!")
	if _sneaked or not free:
		return
	var gap := spot - _hiding.spot
	if gap.z < -4.5 and Vector2(gap.x, gap.z).length() < _WIDE + 2.0:
		TRIPS.mark(_STUNNED % int(_row[0].get_meta("do_id", 0)), true)
		_write("sneak", true)
