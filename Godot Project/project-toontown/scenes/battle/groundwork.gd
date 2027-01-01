extends RefCounted

## The Groundbreaker's two moves. The server runs the rules on the fight's own Cog rows, the
## way mini_boss.gd does, so everyone sees the same numbers.
##
## Dig In: at the end of a round he jumps into a trench, and every hit on him does half damage. Squirt does all of
## its damage and turns the trench to mud. That washes him out, he misses his turn, and he does
## not dig again until the end of the next round. Luring or freezing him gets him out as well.
##
## Wrecking Ball: at half health he calls in the ball, once. From then on it swings at every
## Toon instead of his own attack, in each round he is still dug in. If he is washed out first,
## it hits him.
##
## A Cog row keeps "dug" (0 out, 1 in the trench, 2 in the mud), "washed" and "ball".

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const _SCALE := preload("res://scenes/buildings/boss_scale.gd")
const OUT := 0
const DUG := 1
const MUD := 2
const HALF := 0.5
## What the ball does to each Toon is this and one more for every Toon in the fight.
const BALL_DAMAGE := 6
## What it does to him, as a share of his full health.
const BALL_SELF := 0.2
## The names that come up at the top of the screen, like those of his other attacks.
const DIG_NAME := "Dig In!"
const BALL_NAME := "Wrecking Ball!"
const DIG_SECONDS := 3.7
const DIG_AT := 1.5
const BALL_IN_SECONDS := 5.0
const WRECK_SECONDS := 5.2
const HIT_AT := 2.4
const DIRT := Color(0.62, 0.4, 0.2)
const IRON := Color(0.95, 0.62, 0.1)
const _TRENCH := "res://assets/buildings/boss/trench.glb"
const _MUD := "res://assets/buildings/boss/mud.glb"
const _BALL := "res://assets/buildings/boss/groundbreaker_ball.glb"
const _DEEP := 2.1
## The rope is tied this high up, and lower when the ball has to reach the Toons.
const _TOP := 21.8
const _TOP_LOW := 19.9
const _SWING := 0.95
## The model of the ball hangs along its own -Z.
const _UPRIGHT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))


static func is_digger(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.GROUNDBREAKER


static func digger(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_digger(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


# The rules

static func begin_round(fight: Dictionary) -> void:
	var boss := digger(fight)
	if boss.is_empty():
		return
	boss.erase("washed")
	if _held(boss):
		boss["dug"] = OUT


static func _held(boss: Dictionary) -> bool:
	return bool(boss.get("lured", false)) or int(boss.get("frozen", 0)) > 0


## Lured or frozen, so he comes out of the trench.
static func pull_out(cog: Dictionary) -> void:
	if is_digger(cog):
		cog["dug"] = OUT


## What is left of a hit on him.
static func cut(cog: Dictionary, damage: int, track: int) -> int:
	if int(cog.get("dug", OUT)) != DUG or track == ToonLoadout.SQUIRT or damage <= 0:
		return damage
	return maxi(ceili(float(damage) * HALF), 1)


## Squirt landed on him.
static func wash(cog: Dictionary, track: int) -> bool:
	if int(cog.get("dug", OUT)) != DUG or track != ToonLoadout.SQUIRT:
		return false
	cog["dug"] = MUD
	cog["washed"] = true
	return true


## Whether he does something else this round than one of his attacks.
static func sits_out(cog: Dictionary) -> bool:
	return is_digger(cog) and (bool(cog.get("washed", false)) or ball_swings(cog))


static func ball_swings(cog: Dictionary) -> bool:
	return bool(cog.get("ball", false)) and (bool(cog.get("washed", false)) or int(cog.get("dug", OUT)) == DUG)


static func ball_damage(cog: Dictionary, toons: int) -> int:
	return _SCALE.hit(cog, BALL_DAMAGE + clampi(toons, 1, 4))


static func ball_self(cog: Dictionary) -> int:
	return maxi(ceili(float(cog.get("max_hp", 1)) * BALL_SELF), 1)


## He calls the ball in the first round that ends with him at half health or less, and digs
## in again when he can.
static func end_round(fight: Dictionary, beats: Array) -> void:
	var boss := digger(fight)
	if boss.is_empty() or _held(boss) or not _any_standing(fight):
		return
	if not bool(boss.get("ball", false)) and int(boss["hp"]) * 2 <= int(boss.get("max_hp", 1)):
		_call_ball(boss, beats)
	if bool(boss.get("washed", false)):
		return
	if int(boss.get("dug", OUT)) == DUG:
		return
	boss["dug"] = DUG
	beats.append({
		"text": "%s dug in!" % String(boss.get("name", "The Groundbreaker")),
		"attack": DIG_NAME,
		"kind": "dig",
		"cog": int(boss.get("id", 0)),
		"toon": 0,
		"hit": true,
		"damage": 0,
		"dug": DUG,
		"said": _SCENES.any_line(boss, "digs"),
	})


static func _any_standing(fight: Dictionary) -> bool:
	for toon: Dictionary in fight.get("toons", []):
		if int(toon.get("hp", 0)) > 0 and not bool(toon.get("running", false)):
			return true
	return false


static func _call_ball(boss: Dictionary, beats: Array) -> void:
	boss["ball"] = true
	beats.append({
		"text": "%s called in the wrecking ball!" % String(boss.get("name", "The Groundbreaker")),
		"banner": "Here comes the wrecking ball!",
		"attack": BALL_NAME,
		"kind": "ball_in",
		"cog": int(boss.get("id", 0)),
		"toon": 0,
		"hit": true,
		"damage": 0,
		"said": _SCENES.any_line(boss, "ball_in"),
	})


# The words

static func notice(fight: Dictionary) -> String:
	var boss := digger(fight)
	if boss.is_empty():
		return ""
	if bool(boss.get("lured", false)):
		return "Lured! He can't dig in!"
	match int(boss.get("dug", OUT)):
		DUG:
			return "Squirt him, or the ball hits you all!" if bool(boss.get("ball", false)) else "He's dug in! Wash him out with Squirt!"
		MUD:
			return "He's out of his trench! Hit him now!"
	return ""


static func notice_look(fight: Dictionary) -> Dictionary:
	var boss := digger(fight)
	if boss.is_empty():
		return {}
	if int(boss.get("dug", OUT)) != DUG:
		return {"kind": "undug"}
	return {"kind": "wreck" if bool(boss.get("ball", false)) else "dug"}


## What he says as a round starts.
static func line(cog: Dictionary, round_number: int) -> String:
	if int(cog.get("hp", 0)) <= 0 or bool(cog.get("lured", false)):
		return ""
	var what := ""
	match int(cog.get("dug", OUT)):
		DUG:
			what = "swings" if bool(cog.get("ball", false)) else ""
		MUD:
			what = "muddy"
	if what == "":
		return ""
	var lines: Array = _SCENES.of(cog)[what]
	return String(lines[(round_number + int(cog.get("id", 0))) % lines.size()])


# How it looks

## The trench or the mud under him, and how far down he stands. at is his place in the line.
static func show_trench(cog: Node3D, state: int, at: Vector3, delta: float) -> float:
	var deep := move_toward(float(cog.get_meta("dug_deep", 0.0)), _DEEP if state == DUG else 0.0, delta * (4.5 if state == DUG else 7.0))
	cog.set_meta("dug_deep", deep)
	if int(cog.get_meta("dug_state", OUT)) == state:
		return deep
	cog.set_meta("dug_state", state)
	var old := cog.get_node_or_null("Trench") as Node3D
	if old != null:
		old.name = "TrenchGone"
		var out := old.create_tween()
		out.tween_property(old, "scale", Vector3(1.0, 0.02, 1.0), 0.3)
		out.tween_callback(old.queue_free)
	if state == OUT:
		return deep
	var packed := load(_TRENCH if state == DUG else _MUD) as PackedScene
	var hole := packed.instantiate() as Node3D
	hole.name = "Trench"
	hole.top_level = true
	cog.add_child(hole)
	hole.global_transform = Transform3D(Basis.IDENTITY, at)
	hole.scale = Vector3(0.5, 0.02, 0.5)
	var up := hole.create_tween()
	up.tween_property(hole, "scale", Vector3.ONE * 0.85, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return deep


## How far down in his trench a Cog stands. Every other Cog stands on the floor.
static func depth(cog: Node3D) -> float:
	return float(cog.get_meta("dug_deep", 0.0))


## Where a Cog would stand if he were out of the trench. Gags that move him start from here.
static func floor_of(cog: Node3D) -> Vector3:
	return cog.global_position + Vector3.UP * depth(cog)


## The ball hangs beside him from the half of the fight on. side points along the line.
static func show_ball(cog: Node3D, on: bool, at: Vector3, side: Vector3) -> void:
	var ball := cog.get_node_or_null("WreckingBall") as Node3D
	if not on:
		if ball != null:
			ball.queue_free()
		return
	if ball == null:
		ball = (load(_BALL) as PackedScene).instantiate() as Node3D
		ball.name = "WreckingBall"
		ball.top_level = true
		cog.add_child(ball)
	if not ball.has_meta("swinging"):
		hang(ball, rest(at, side), side, 0.06 * sin(Time.get_ticks_msec() * 0.0014))


static func rest(at: Vector3, side: Vector3) -> Vector3:
	return at + side * 9.0 + Vector3.UP * _TOP


## Hangs the ball from this point, leaning along side by this much.
static func hang(ball: Node3D, from: Vector3, side: Vector3, lean: float) -> void:
	ball.global_transform = Transform3D(Basis(side.cross(Vector3.UP).normalized(), lean) * _UPRIGHT, from)


## One whole swing: over to the target, back, through at HIT_AT, and home again.
static func swing(ball: Node3D, home: Vector3, target: Vector3, low: bool, side: Vector3, elapsed: float) -> void:
	var over := target
	over.y = target.y + (_TOP_LOW if low else _TOP)
	var there := smoothstep(0.1, 1.3, elapsed) * (1.0 - smoothstep(4.0, WRECK_SECONDS - 0.1, elapsed))
	var lean := 0.0
	if elapsed < 1.7:
		lean = _SWING * smoothstep(0.5, 1.7, elapsed)
	else:
		# Down, through the target, and smaller each time after that.
		var fade := 1.0 - smoothstep(HIT_AT, 4.6, elapsed)
		lean = _SWING * cos((elapsed - 1.7) / (HIT_AT - 1.7) * PI * 0.5) * (fade if elapsed > HIT_AT else 1.0)
	hang(ball, home.lerp(over, there), side, lean)


## He whistles, and it comes down through the roof beside him.
static func lower(ball: Node3D, home: Vector3, side: Vector3, elapsed: float) -> void:
	var down := smoothstep(1.4, 2.6, elapsed)
	hang(ball, home + Vector3.UP * 17.0 * (1.0 - down), side, 0.22 * sin(elapsed * 3.4) * smoothstep(2.2, 2.7, elapsed) * (1.0 - smoothstep(3.6, BALL_IN_SECONDS, elapsed)))


## The dirt that flies up as he goes in.
static func spray(parent: Node, at: Vector3) -> CPUParticles3D:
	var dirt := CPUParticles3D.new()
	var clod := SphereMesh.new()
	clod.radius = 0.24
	clod.height = 0.4
	clod.radial_segments = 6
	clod.rings = 3
	var brown := StandardMaterial3D.new()
	brown.albedo_color = DIRT
	brown.roughness = 1.0
	clod.material = brown
	dirt.mesh = clod
	dirt.one_shot = true
	dirt.explosiveness = 0.92
	dirt.amount = 36
	dirt.lifetime = 1.3
	dirt.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dirt.emission_sphere_radius = 1.4
	dirt.direction = Vector3.UP
	dirt.spread = 42.0
	dirt.initial_velocity_min = 8.0
	dirt.initial_velocity_max = 15.0
	dirt.gravity = Vector3(0.0, -26.0, 0.0)
	dirt.scale_amount_min = 0.5
	dirt.scale_amount_max = 1.5
	parent.add_child(dirt)
	dirt.global_position = at
	dirt.emitting = true
	return dirt
