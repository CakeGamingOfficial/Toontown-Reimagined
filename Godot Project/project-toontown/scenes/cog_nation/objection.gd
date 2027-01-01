extends "res://scenes/cog_nation/district_place.gd"

## Objection Junction, the Lawbot corner of the Cog Nation city. Its model and its plan come from
## tools/pipeline_pass/objection.py. The scales go by the clock of the server, so that two players
## see each other on the same pan at the same height.

const _GAVEL_SFX := "res://assets/cog_hq/audio/LB_gavel.ogg"
const _JURY_SFX := "res://assets/cog_hq/audio/LB_cog_jury.ogg"
const _POUND_SFX := "res://assets/cog_hq/audio/CHQ_FACT_stomper_med.ogg"
const _CREAK_SFX := "res://assets/cog_hq/audio/CHQ_FACT_arms_retracting.ogg"

## The scales: how long a pan waits, how long it takes to go up or down and how wide it is.
const _WAIT := 6.0
const _TIP := 4.0
const _PAN_WIDE := 13.6
const _PAN_THICK := 1.4
## The pillars of the courthouse: how often they pound, how high they go and how far that is heard.
const _POUND := 7.0
const _POUND_UP := 6.0
const _POUND_HEARD := 230.0
const _IN_DOCK := 6.5
const _BY_JURY := 22.0
const _BANGS: Array[float] = [0.45, 0.95, 1.45]
const _JUMP := 2.6
const _DRAWER_OUT := 15.0
const _NO_CARD := "NO KEY CARD, NO COURT.\nYOUR APPEAL TO COME IN HAS BEEN DENIED."
const _CHARGES: Array[String] = [
	"GUILTY of smiling without a permit! Next!",
	"GUILTY of throwing a pie with intent to splat!",
	"GUILTY of being funny in a no-funny zone!",
	"I find you GUILTY. I found you easily. You are very colorful.",
	"GUILTY! What was the question?",
	"You have the right to remain silly. I take it back. GUILTY!",
	"GUILTY of loitering on my nice floor!",
	"The court calls a recess! Not that kind. GUILTY!",
	"GUILTY of owning more than one squirting flower!",
	"Your lawyer is also your prosecutor. GUILTY!",
	"GUILTY by reason of being a Toon!",
	"I sentence you to this sentence. GUILTY!",
]
const _VERDICTS: Array[String] = [
	"WEIGHED: ONE TOON. VERDICT: TOO HAPPY.",
	"GOING UP! SO ARE THE FEES.",
	"THE SCALES OF JUSTICE SAY: GET OFF.",
	"YOU WEIGH LESS THAN THE PAPERWORK.",
]
const _JURY_SAYS: Array[String] = [
	"WE THE JURY FIND THE TOON... RIGHT THERE!",
	"GUILTY! GUILTY! WHAT WAS THE CASE?",
	"ALL TWELVE OF US AGREE. WE WERE BUILT TO.",
]

var _beam: Node3D
var _pans: Array[StaticBody3D] = []
var _pan_shapes: Array[CollisionShape3D] = []
## How long its arms are, how high the beam hangs, how far it tips and how long the chains are.
var _arm := 45.0
var _pivot := 66.0
var _swing := 16.0
var _rope := 48.2
var _riding := -1
var _weighed := 0
var _creaked := -1
var _pillars: Array[Node3D] = []
var _pounded: Array[int] = []
var _judge: Node3D
var _judge_arm: Node3D
var _dock := Vector3.INF
var _bench := Vector3.ZERO
var _judged := -100.0
var _bangs_left := 0
var _was_in_dock := false
var _charge := 0
var _jurors: Array[Node3D] = []
var _jury_at := Vector3.INF
var _jury_mouth := Vector3.ZERO
var _jury_up := -100.0
var _was_by_jury := false
var _jury_said := 0
var _drawers: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _shop_gavel: Node3D
var _lens: Node3D


func _init() -> void:
	slug = "objection"
	no_card = _NO_CARD


func _furnish(plan: Dictionary) -> void:
	for row: Array in plan.get("fall", []):
		_pour(row)
	for row: Array in plan.get("pillar", []):
		_pillars.append(_set_down(row))
		_pounded.append(-1)
	for row: Array in plan.get("clock", []):
		_hands.append(_set_down(row))
	for row: Array in plan.get("bang", []):
		_shop_gavel = _set_down(row)
		_hide_small(_shop_gavel)
	for row: Array in plan.get("lens", []):
		_lens = _set_down(row)
		_hide_small(_lens)
	for row: Array in plan.get("judge", []):
		_judge = _set_down(row)
	for row: Array in plan.get("arm", []):
		_judge_arm = _set_down(row)
	for row: Array in plan.get("drawer", []):
		var drawer := _set_down(row)
		_write_on(drawer, String(row[7]), Vector3(0.0, 5.2, 2.9), Vector2(30.0, 4.0), "red")
		_drawers.append(drawer)
	for row: Array in plan.get("juror", []):
		var juror := _set_down(row)
		_write_on(juror, "GUILTY", Vector3(5.0, 10.0, 3.45), Vector2(6.6, 2.6), "cream")
		_hide_small(juror)
		_jurors.append(juror)
	if plan.has("dock"):
		var spot: Array = plan["dock"]
		_dock = Vector3(spot[0], spot[1], spot[2])
		_bench = Vector3(spot[3], spot[4], spot[5])
	if plan.has("jury"):
		var spot: Array = plan["jury"]
		_jury_at = Vector3(spot[0], spot[1], spot[2])
		_jury_mouth = Vector3(spot[3], spot[4], spot[5])
	if plan.has("scale"):
		var sizes: Array = plan["scale"]
		_arm = float(sizes[0])
		_pivot = float(sizes[1])
		_swing = float(sizes[2])
		_rope = float(sizes[3])
	for row: Array in plan.get("beam", []):
		_beam = _set_down(row)
	for row: Array in plan.get("pan", []):
		_hang_pan(row)
	_tip_scales()


## Words on a thing that moves, in the measures of the thing.
func _write_on(thing: Node3D, words: String, at: Vector3, room: Vector2, ink: String) -> void:
	_plate_of(words, ["", at.x, at.y, at.z, 0.0, room.x, room.y], ink).reparent(thing, false)


## The pan is solid, and it takes whoever stands on it along. See _carry.
func _hang_pan(row: Array) -> void:
	var look := _set_down(row)
	var body := StaticBody3D.new()
	body.name = "ScalePan"
	body.collision_layer = 1
	body.collision_mask = 0
	body.transform = look.transform
	body.set_meta("rest", look.transform)
	body.set_meta("side", float(row[6]))
	add_child(body)
	look.reparent(body, false)
	look.transform = Transform3D.IDENTITY
	var round_ := CylinderShape3D.new()
	round_.radius = _PAN_WIDE
	round_.height = _PAN_THICK
	var shape := CollisionShape3D.new()
	shape.shape = round_
	shape.position = Vector3.DOWN * _PAN_THICK * 0.5
	body.add_child(shape)
	_pans.append(body)
	_pan_shapes.append(shape)


## From -1, the right pan is down, to 1, the left one is.
func _lean() -> float:
	var clock := fposmod(ToonNet.now(), (_WAIT + _TIP) * 2.0)
	if clock < _WAIT:
		return 1.0
	if clock < _WAIT + _TIP:
		return 1.0 - 2.0 * smoothstep(0.0, _TIP, clock - _WAIT)
	if clock < _WAIT * 2.0 + _TIP:
		return -1.0
	return -1.0 + 2.0 * smoothstep(0.0, _TIP, clock - _WAIT * 2.0 - _TIP)


func _tip_scales() -> void:
	if _beam == null:
		return
	var angle := asin(_lean() * _swing / _arm)
	_beam.transform = (_beam.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, angle), Vector3.ZERO)
	for pan: StaticBody3D in _pans:
		var side := float(pan.get_meta("side"))
		pan.transform = (pan.get_meta("rest") as Transform3D).translated_local(Vector3(side * cos(angle) * _arm, _pivot + side * sin(angle) * _arm - _rope, 0.0))


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _beam == null or _bubble == null:
		return
	var before: Array[Vector3] = []
	for pan: StaticBody3D in _pans:
		before.append(pan.global_position)
	_tip_scales()
	_carry(before)


func _carry(before: Array[Vector3]) -> void:
	var place := get_parent().get_parent()
	var toon := place.get_node_or_null("PlaygroundToon")
	var who := place.get_node_or_null("Player") as CharacterBody3D
	if who == null or toon == null or bool(toon.call("battle_busy")):
		return
	var on := -1
	for index: int in _pans.size():
		var now_at := _pans[index].global_position
		var feet := who.global_position.y
		var far := _flat_far(who.global_position, before[index])
		if far < _PAN_WIDE + 0.5 and absf(feet - before[index].y) < 0.7 and who.velocity.y < 1.0:
			who.global_position += now_at - before[index]
			on = index
		elif far < _PAN_WIDE and feet < now_at.y and now_at.y - feet < 2.4:
			# It comes down on a Toon, or a Toon walks up to it: either way they end up on top.
			who.global_position.y = now_at.y + 0.05
			on = index
		# From below it is not there, so nobody is ever pressed into the floor.
		_pan_shapes[index].disabled = far < _PAN_WIDE + 2.0 and who.global_position.y < now_at.y - 0.7
	if on >= 0 and _riding < 0:
		_play(_CREAK_SFX, -16.0)
		_talk(_VERDICTS[_weighed % _VERDICTS.size()], _beam.global_position + Vector3(0.0, 6.0, 0.0))
		_weighed += 1
	_riding = on


func _work_moving() -> void:
	for index: int in _pillars.size():
		var pillar := _pillars[index]
		var clock := fposmod(_age - float(pillar.get_meta("beat")), _POUND)
		var high := smoothstep(0.0, 1.5, clock) if clock < 2.1 else 1.0 - pow(clampf((clock - 2.1) / 0.16, 0.0, 1.0), 2.0)
		pillar.position = (pillar.get_meta("rest") as Transform3D).origin + Vector3.UP * high * _POUND_UP
	for drawer: Node3D in _drawers:
		var clock := fposmod(_age + float(drawer.get_meta("beat")), 8.0)
		var out := smoothstep(0.0, 1.2, clock) - smoothstep(3.6, 3.9, clock)
		drawer.transform = (drawer.get_meta("rest") as Transform3D).translated_local(Vector3.BACK * out * _DRAWER_OUT)
	for hand: Node3D in _hands:
		hand.transform = (hand.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, -_age * float(hand.get_meta("beat"))), Vector3.ZERO)
	if _shop_gavel != null:
		_shop_gavel.transform = (_shop_gavel.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, -_raised(fposmod(_age, 1.7), 1.7) * 0.85), Vector3.ZERO)
	if _lens != null:
		_lens.transform = (_lens.get_meta("rest") as Transform3D).translated_local(Vector3(sin(_age * 0.9) * 5.5, sin(_age * 2.1) * 2.4, 0.0))
	_work_judge()
	var cheer := clampf(1.0 - (_age - _jury_up) / _JUMP, 0.0, 1.0)
	for juror: Node3D in _jurors:
		var beat := float(juror.get_meta("beat"))
		# They nod along, and when somebody comes by they all jump up with their signs.
		var hop := maxf(sin(_age * 1.3 + beat * 2.0), 0.0) * 1.1 + absf(sin(_age * 9.0 + beat)) * 4.0 * cheer
		juror.transform = (juror.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, sin(_age * 2.0 + beat) * 0.07), Vector3.UP * hop)


## A hammer that is lifted slowly and comes down at once: 0 is down.
func _raised(clock: float, whole: float) -> float:
	return smoothstep(0.1, whole - 0.22, clock) * (1.0 - smoothstep(whole - 0.1, whole, clock))


func _work_judge() -> void:
	if _judge == null or _judge_arm == null:
		return
	var since := _age - _judged
	var up := 0.55 + sin(_age * 0.8) * 0.1
	var lean := 0.0
	if since < _BANGS[-1] + 1.2:
		lean = smoothstep(0.0, 0.3, since) * (1.0 - smoothstep(_BANGS[-1] + 0.5, _BANGS[-1] + 1.2, since))
		up = smoothstep(_BANGS[-1] + 0.1, _BANGS[-1] + 1.0, since) * 0.6
		for bang: float in _BANGS:
			if since < bang and since > bang - 0.45:
				up = _raised(since - bang + 0.45, 0.45)
	_judge_arm.transform = (_judge_arm.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, 0.13 - up * 1.0), Vector3.ZERO)
	_judge.transform = (_judge.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, sin(_age * 0.7) * 0.05) * Basis(Vector3.RIGHT, 0.10 + lean * 0.30), Vector3(0.0, 0.0, lean * 5.0))
	if _bangs_left > 0 and since > _BANGS[_BANGS.size() - _bangs_left] - 0.05:
		_bangs_left -= 1
		_play(_GAVEL_SFX, -5.0)


func _work_sounds(camera: Camera3D) -> void:
	for index: int in _pillars.size():
		var clock := _age - float(_pillars[index].get_meta("beat"))
		var turn := int(clock / _POUND)
		if turn == _pounded[index] or fposmod(clock, _POUND) < 2.2:
			continue
		_pounded[index] = turn
		# Every second one is enough to hear the row go by.
		var far := camera.global_position.distance_to(_pillars[index].global_position)
		if index % 2 == 0 and far < _POUND_HEARD:
			_play(_POUND_SFX, -15.0 - 16.0 * far / _POUND_HEARD)


## What a Toon does here: stands before the judge or walks up to the jury.
func _work_toon(at: Vector3) -> void:
	var in_dock := _dock.is_finite() and _flat_far(at, to_global(_dock)) < _IN_DOCK
	if in_dock and not _was_in_dock:
		_judged = _age
		_bangs_left = _BANGS.size()
		_talk(_CHARGES[_charge % _CHARGES.size()], to_global(_bench))
		_charge += 1
	_was_in_dock = in_dock
	var by_jury := _jury_at.is_finite() and _flat_far(at, to_global(_jury_at)) < _BY_JURY
	if by_jury and not _was_by_jury:
		_jury_up = _age
		_play(_JURY_SFX, -8.0)
		_talk(_JURY_SAYS[_jury_said % _JURY_SAYS.size()], to_global(_jury_mouth))
		_jury_said += 1
	_was_by_jury = by_jury
