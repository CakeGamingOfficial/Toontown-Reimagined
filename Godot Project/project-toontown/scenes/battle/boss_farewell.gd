extends Node3D

## The last act of a taskline mini-boss. It takes the place of the usual end of a Cog: it says
## where in the defeat clip he is, moves him around, and films it all. The big burst at the end
## is still the one every Cog has. See cog_finale.gd.
##
## The Groundbreaker's pit opens under him. He hangs in the air, falls in, says he is fine, and
## his own wrecking ball comes down on him. The Metronome can't stop swinging. He counts faster
## and faster, gets it wrong, stands dead still for one last tick, and flies to pieces. The
## Critic hears applause for the first time in his life. He takes a bow by mistake, likes it,
## and takes one bow too many. The Night Auditor loses count and starts over with sheep, which
## puts him to sleep, until his own alarm clock goes off. The Abominable Lawbot bangs his gavel
## one time too many. It breaks, lands on his head, and he freezes solid in his own cold. The
## Branch Manager does something himself for once, and saws off the limb he is standing on. The
## Mastermind thinks so hard that all of his corn pops, and it takes him out through the roof.
## The Wet Blanket gets the joke, days late. He tries to hold the laugh in, and it is too big.
## The Pressure Point stays very calm until he blows his top. All of the steam goes out of him, and he
## goes around the room like a balloon. The hat comes back down last.
## The Clean Sweep slips on his own floor, goes through every tower of buckets he has, and sweeps
## himself out. What blows up is the vacuum he left behind.
## The Lockout hides in his vault and locks all seven doors. From the inside. It was the wrong side.

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _GROUND := preload("res://scenes/battle/groundwork.gd")
const _FINALE := preload("res://scenes/battle/cog_finale.gd")
const _SFX := "res://assets/audio/sfx/"
const _HIT := "res://assets/audio/battle/"
const _CRACK := "res://assets/buildings/boss/crack.glb"
const _BALL := "res://assets/buildings/boss/groundbreaker_ball.glb"
const _ROSE := "res://assets/buildings/boss/critic_rose.glb"
const _NOTE := "res://assets/buildings/boss/loud_note.glb"
const _NIGHT := "res://assets/buildings/boss/auditor_%s.glb"
const _LAB := preload("res://scenes/battle/prototypes.gd")
const _ICY := "res://assets/buildings/boss/abominable_%s.glb"
const _WOOD := "res://assets/buildings/boss/branch_%s.glb"
## When the burst comes for each boss. The rest of the clip plays after it.
const _BOOM_AT: Dictionary = {_OUTFITS.GROUNDBREAKER: 7.5, _OUTFITS.METRONOME: 8.5, _OUTFITS.CRITIC: 8.6, _OUTFITS.AUDITOR: 9.0, _OUTFITS.LAWBOT: 9.0, _OUTFITS.MANAGER: 9.4, _OUTFITS.MASTERMIND: 10.8, _OUTFITS.BLANKET: 10.2, _OUTFITS.PRESSURE: 11.4, _OUTFITS.SWEEP: 13.4, _OUTFITS.LOCKOUT: 12.6}
const _AFTER := 2.85
## The theater goes dark behind the smoke, just before the Toons start to dance.
const _LIGHTS_OUT := 10.3
## The model of the ball hangs along its own -Z.
const _UPRIGHT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
## [when it starts, how long it stays, what he says]
const _LINES: Dictionary = {
	_OUTFITS.GROUNDBREAKER: [
		[0.1, 1.9, "But... my six lanes..."],
		[2.35, 1.2, "Uh-oh."],
		[4.75, 1.4, "I'm okay!"],
	],
	_OUTFITS.METRONOME: [
		[0.1, 2.0, "I... missed... a beat?"],
		[2.3, 1.9, "One! Two! Three! Four!"],
		[4.3, 1.9, "Five! Nine! Two! Eleventy!"],
		[7.6, 0.8, "...Is this a rest?"],
	],
	_OUTFITS.CRITIC: [
		[0.2, 1.5, "What's that noise?"],
		[2.0, 2.0, "Is that... applause? For me?"],
		[4.4, 2.0, "Thank you! Thank you! You're too kind!"],
		[6.8, 1.6, "Five stars! ENCORE!"],
	],
	_OUTFITS.AUDITOR: [
		[0.1, 1.8, "Wait! I lost count!"],
		[2.1, 1.3, "One sheep..."],
		[3.5, 1.2, "Two sheep..."],
		[4.8, 1.9, "Three... shee... zzz..."],
		[7.9, 1.1, "I'M AWAKE! I'M AWA--"],
	],
	_OUTFITS.LAWBOT: [
		[0.1, 1.6, "You can't laugh in here! Order! ORDER!"],
		[1.9, 1.3, "My gavel!"],
		[3.9, 1.7, "Is it... c-c-cold in h-here?"],
		[5.7, 1.1, "Ob-j-j-jec--"],
	],
	_OUTFITS.MANAGER: [
		[0.1, 1.6, "Fine! I'll do it MYSELF!"],
		[2.3, 1.9, "See? Nothing to it!"],
		[5.0, 0.9, "...Oh."],
		[6.0, 1.3, "I think I've... been let go."],
	],
	_OUTFITS.BLANKET: [
		[0.1, 1.9, "I have read your joke again."],
		[2.2, 1.7, "The chicken... crossed the road..."],
		[4.0, 1.4, "...to get to the other--"],
		[5.5, 0.9, "Pfft."],
		[6.5, 1.0, "No. NO. I am NOT going to--"],
		[7.6, 0.8, "Pffffft!"],
		[8.5, 1.7, "HA! HAHA! HAHAHAHAAA!"],
	],
	_OUTFITS.SWEEP: [
		[0.1, 1.9, "Look at that floor. Not ONE speck."],
		[2.2, 1.6, "So smooth. So shiny. So..."],
		[4.0, 1.6, "...SLIPPERYYYYYY!"],
		[6.2, 1.6, "NOT THE BUCKETS!"],
		[8.4, 1.4, "I alphabetized those!"],
	],
	_OUTFITS.LOCKOUT: [
		[0.1, 1.9, "You can't catch me in HERE!"],
		[6.5, 1.6, "Ha! ...Ha."],
		[8.4, 1.1, "Hello?"],
		[9.8, 1.5, "It's locked."],
	],
	_OUTFITS.PRESSURE: [
		[0.1, 1.9, "I'm fine. I am PERFECTLY calm."],
		[2.2, 1.6, "I never, EVER lose my..."],
		[4.0, 1.5, "...TEMPERRRRRRR!"],
		[9.3, 1.5, "Ahh. I feel so much better."],
	],
	_OUTFITS.MASTERMIND: [
		[0.1, 1.8, "I know EXACTLY how this ends."],
		[2.0, 1.7, "You trip. I laugh. And then..."],
		[3.9, 1.6, "...why does it smell like butter?"],
		[6.1, 1.6, "The CORN! I forgot about the CORN!"],
		[8.0, 2.0, "I DIDN'T THINK OF THAAAAT!"],
	],
}
# The Groundbreaker's times.
const _OPENS := 1.5
const _DROPS := 3.6
const _LANDS := 4.15
const _BALL_FROM := 6.35
const _BALL_HITS := 7.1
# The Metronome's times.
const _SWINGS := 2.2
const _WHIRLS := 6.4
const _STOPS := 7.4
const _LAST_TICK := 8.05
# The Critic's times: the first flowers, his two bows, and when he can't stop anymore.
const _FLOWERS := 0.9
const _BOW := 2.7
const _BOWS_AGAIN := 4.5
const _ENCORE := 6.6
# The Night Auditor's times: when the first sheep jumps, how far apart they are, when he is fast
# asleep, and when the clock comes down and goes off.
const _FENCE_UP := 1.6
const _FLOCK := 1.35
const _HOP := 1.25
const _ASLEEP := 5.6
const _CLOCK_FROM := 6.6
const _CLOCK_RINGS := 7.5
# The Abominable Lawbot's times: when the gavel breaks and when the top of it lands on his head,
# when the ice covers him, and when it cracks.
const _BREAKS := 1.7
const _BONKS := 3.3
const _FREEZES := 6.3
const _CRACKS := 7.7
# The Branch Manager's times: when he is up on the limb, when it is cut through, when it notices,
# and when it lands. Then how high the limb is, and how far from the cut he stands.
const _CLIMBS := 1.8
const _CUT := 4.7
const _LETS_GO := 7.3
const _THUDS := 7.95
const _LIMB_UP := 11.0
const _LIMB_OUT := 4.6
# The Mastermind's times: when the cobs have rolled up to his feet, when the first one pops, when it
# all shoots up, when he is only a twinkle in the sky, and when he comes back down. Then how high
# the popcorn carries him before that.
const _CORN := "res://assets/buildings/boss/mastermind_%s.glb"
const _ROLLED := 2.6
const _POPS := 5.0
const _SHOOTS := 8.0
const _TWINKLES := 8.95
const _RETURNS := 10.15
const _HILL := 13.0
const _GRAINS := 460
const _LOOSE := 120

var _who := ""
var _cog: Node3D
var _spot := Vector3.ZERO
var _toward := Vector3.BACK
var _side := Vector3.RIGHT
var _tall := 5.0
var _time := 0.0
var _said: Dictionary = {}
var _hole: Node3D
var _ball: Node3D
var _notes: Array[Dictionary] = []
var _swung := 0.0
var _lean := 0.0
## How far the Critic bows, and how long what flies around stays on the floor.
var _dip := 0.0
var _life := 2.1
var _thrown := 0
var _flock: Array[Node3D] = []
var _snores: Array[Node3D] = []
var _fence: Node3D
var _alarm: Node3D
var _gavel: Node3D
var _top: Node3D
var _grip: Node3D
var _bark: Node3D
var _block: Node3D
var _limb: Node3D
var _rest: Node3D
var _blade: Node3D
## How high over the floor he is, and how far from where he stood.
var _high := 0.0
var _drift := Vector3.ZERO
var _cobs: Array[Node3D] = []
var _corn: MultiMeshInstance3D
var _twinkle: MeshInstance3D
# The Wet Blanket's times: when the first laugh gets out, when the second one does, and when he gives up.
const _DAMP := "res://assets/buildings/boss/damp_%s.glb"
const _SNORTS := 5.5
const _HOLDS := 6.4
const _SLIPS := 7.6
const _GIVES_UP := 8.5
var _swell := Vector3.ONE
# The Pressure Point's times: when he starts to swell, when his top comes off, when he is empty and
# comes down, when he is flat on the floor, and when the hat starts to come back.
const _WARMS := 2.0
const _BLOWS := 5.3
const _EMPTY := 8.3
const _FLAT := 8.7
const _HAT_BACK := 10.3
const _STEAM := "res://assets/cog_nation/steam_%s.ogg"
const _GAUGES := preload("res://scenes/cogs/boiler_gauge.gd")
var _topper: Node3D
# The Clean Sweep's times: when his feet leave the floor, when he starts to slide, when he is out of
# the door, and when one hand comes back for what he touched on the way.
const _SLIPPED := 3.9
const _SLIDES := 4.5
const _SWEPT_OUT := 9.6
const _HAND := 10.7
const _HAND_GONE := 12.5
## The way he goes around the room, through the towers, from the middle of it.
const _LANE: Array[Vector3] = [Vector3(23.5, 0.0, -14.5), Vector3(27.0, 0.0, -2.0), Vector3(24.5, 0.0, 13.0), Vector3(20.0, 0.0, 26.0), Vector3(0.0, 0.0, 29.0), Vector3(-22.0, 0.0, 26.0), Vector3(-24.5, 0.0, 13.0), Vector3(-27.0, 0.0, -2.0), Vector3(-23.5, 0.0, -14.5), Vector3(-9.0, 0.0, -25.0), Vector3(0.0, 0.0, -42.0)]
## The towers in the order he meets them, and which place on the way each one is.
const _BOWLED: Array = [[4, 0], [5, 1], [6, 2], [7, 3], [3, 5], [2, 6], [1, 7], [0, 8]]
const _SWEPT := "res://assets/cog_nation/sweep_%s.%s"
# The Lockout's times: when he runs, when he is inside, when the doors start to slam, when they start
# to lock, when he tries the cat flap, and when it all starts to swell.
const _RUNS := 1.5
const _INSIDE := 3.2
const _SLAMS := 3.3
const _CLICKS := 5.1
const _TRIES := 8.5
const _SWELLS := 11.0
## How far in front of his vault the burst is.
const _VAULT_BURST := 9.0
const _LOCKS := "res://assets/cog_nation/lock_%s.%s"
var _ring: Node3D
var _ahead := Vector3.BACK
var _tank: Node3D
var _bag: Node3D
var _hand: Node3D
var _spun := 0.0
var _room_at := Vector3.ZERO
var _puffed := 0.0


static func has(outfit: String) -> bool:
	return _BOOM_AT.has(outfit)


## How long the whole last act takes. The server waits this long as well.
static func seconds(outfit: String) -> float:
	return float(_BOOM_AT[outfit]) + _AFTER


## spot is the floor where he stands, and toward is the side the Toons are on.
func setup(outfit: String, cog: Node3D, spot: Vector3, toward: Vector3, tall: float) -> void:
	_who = outfit
	_cog = cog
	_spot = spot
	_toward = Vector3(toward.x, 0.0, toward.z).normalized()
	_side = _toward.cross(Vector3.UP)
	_tall = tall
	global_position = spot
	if outfit == _OUTFITS.GROUNDBREAKER:
		_hole = _prop(_CRACK)
		_ball = _prop(_BALL)
	elif outfit == _OUTFITS.AUDITOR:
		_fence = _prop(_NIGHT % "fence")
		_alarm = _prop(_NIGHT % "clock")
		for _index: int in 3:
			_flock.append(_prop(_NIGHT % "sheep"))
		for _index: int in 4:
			_snores.append(_prop(_NIGHT % "z"))
		get_tree().call_group("night_show", "lights_up")
	elif outfit == _OUTFITS.LAWBOT:
		_gavel = _prop(_ICY % "gavel")
		_top = _prop(_ICY % "gavel_top")
		_grip = _prop(_ICY % "gavel_grip")
		_bark = _prop(_ICY % "bark")
		_block = _LAB.shell(tall)
		_block.visible = false
		add_child(_block)
		get_tree().call_group("snow_show", "calm")
	elif outfit == _OUTFITS.MANAGER:
		_limb = _prop(_WOOD % "limb_cut")
		_rest = _prop(_WOOD % "limb_left")
		_blade = _prop(_WOOD % "saw")
	elif outfit == _OUTFITS.MASTERMIND:
		get_tree().call_group("tank_show", "unplug")
		for _index: int in 7:
			_cobs.append(_prop(_CORN % "cob"))
		_make_corn()
	elif outfit == _OUTFITS.SWEEP:
		_tank = _prop(_SWEPT % ["vacuum", "glb"])
		_bag = _tank.find_child("Bag", true, false) as Node3D
		_hand = _prop(_SWEPT % ["glove_b", "glb"])
		get_tree().call_group("dust_show", "calm")
		var depot := get_tree().get_first_node_in_group("dust_show") as Node3D
		_room_at = depot.global_position if depot != null else spot
	elif outfit == _OUTFITS.LOCKOUT:
		_ring = _prop(_LOCKS % ["loop", "glb"])
		get_tree().call_group("lock_show", "calm")
		var vault := _vault()
		if vault != null:
			vault.set("held", true)
			_ahead = vault.call("ahead")
			_room_at = vault.call("mouth", 0.0)
	elif outfit == _OUTFITS.PRESSURE:
		_topper = _prop("res://assets/cog_nation/steam_hat.glb")
		get_tree().call_group("steam_show", "calm")
	elif outfit == _OUTFITS.BLANKET:
		get_tree().call_group("damp_show", "calm")
	elif outfit == _OUTFITS.CRITIC:
		_life = 7.0
		for _index: int in 16:
			_notes.append({"node": _prop(_ROSE), "age": -1.0, "speed": Vector3.ZERO, "at": Vector3.ZERO})
	else:
		for index: int in 14:
			var note := _prop(_NOTE)
			_paint(note, Color.from_hsv(fmod(index * 0.27, 1.0), 0.75, 1.0))
			_notes.append({"node": note, "age": -1.0, "speed": Vector3.ZERO, "at": Vector3.ZERO})


## Works out this moment. Gives back where the defeat clip is, and where the sparks, the smoke
## and the gears around him are. Those two are not the same while he hangs in the air.
func play(elapsed: float, delta: float) -> Vector2:
	_time = elapsed
	for line: Array in _LINES[_who]:
		if elapsed >= float(line[0]) and _first(String(line[2])):
			_cog.set_meta("chat_line", line[2])
			_cog.set_meta("chat_until", Time.get_ticks_msec() + int(float(line[1]) * 1000.0))
			ToonSpeech.cog(String(line[2]))
	var boom := float(_BOOM_AT[_who])
	if elapsed >= boom:
		if _first("boom"):
			_sound(_SFX + ("SZ_MM_cymbal.ogg" if _who == _OUTFITS.METRONOME else "MG_cannon_hit_dirt.ogg"))
			if _who == _OUTFITS.AUDITOR:
				_alarm.visible = false
			elif _who == _OUTFITS.LAWBOT:
				_top.visible = false
				_grip.visible = false
				_LAB.shatter(_cog, _block, _tall)
			elif _who == _OUTFITS.MANAGER:
				_limb.visible = false
				_blade.visible = false
				_puff(80)
			elif _who == _OUTFITS.MASTERMIND:
				_sound(_HIT + "AA_drop_bigweight.ogg")
				_sound(_CORN.replace("%s.glb", "popping.ogg"), 2.0)
			elif _who == _OUTFITS.SWEEP:
				_tank.visible = false
				_hand.visible = false
				_sound(_SWEPT % ["cushion", "ogg"], 2.0, 0.7)
				get_tree().call_group("dust_show", "blast", _spot + Vector3.UP * 2.0, 40, 3.0, Vector3.UP * 1.6)
			elif _who == _OUTFITS.LOCKOUT:
				_sound(_LOCKS % ["slam", "ogg"], 3.0, 0.7)
				_sound(_LOCKS % ["pop", "ogg"], 3.0, 0.8)
				var vault := _vault()
				if vault != null:
					vault.call("swell", Vector3.ONE)
					for index: int in 7:
						vault.call("swing", index, true)
					vault.call("blast", vault.call("mouth", 6.0, 6.0), 46, 3.6, _ahead * 1.5 + Vector3.UP * 0.5)
			elif _who == _OUTFITS.PRESSURE:
				_topper.visible = false
				get_tree().call_group("steam_show", "blast", _spot + Vector3.UP, 30, 2.4, Vector3.UP * 1.6)
			elif _who == _OUTFITS.BLANKET:
				_sound("res://assets/effects/fireworks/firework_explosion_02.ogg", 2.0)
				get_tree().call_group("damp_show", "splash", _spot + Vector3.UP * _tall * 0.5, 180, 15.0)
			elif _who != _OUTFITS.CRITIC:
				_scatter()
		if _who == _OUTFITS.CRITIC and elapsed >= _LIGHTS_OUT and _first("dark"):
			get_tree().call_group("theater_show", "blackout")
		if _who == _OUTFITS.LAWBOT:
			_toss_bark(elapsed)
		if _who == _OUTFITS.MASTERMIND:
			_pose_corn(elapsed)
		if _who == _OUTFITS.LOCKOUT:
			_roll_ring(elapsed - boom)
		_move_notes(delta)
		var after := _FINALE.BOOM + elapsed - boom
		return Vector2(after, after)
	if _who == _OUTFITS.GROUNDBREAKER:
		return _dig(elapsed)
	if _who == _OUTFITS.CRITIC:
		return _bow(elapsed, delta)
	if _who == _OUTFITS.AUDITOR:
		return _count_sheep(elapsed)
	if _who == _OUTFITS.LAWBOT:
		return _freeze(elapsed)
	if _who == _OUTFITS.MANAGER:
		return _saw_off(elapsed)
	if _who == _OUTFITS.MASTERMIND:
		return _pop_corn(elapsed)
	if _who == _OUTFITS.BLANKET:
		return _hold_it_in(elapsed)
	if _who == _OUTFITS.SWEEP:
		return _slip_out(elapsed)
	if _who == _OUTFITS.LOCKOUT:
		return _hide_away(elapsed)
	if _who == _OUTFITS.PRESSURE:
		return _blow_top(elapsed, delta)
	return _tick(elapsed, delta)


## Puts him where he belongs. Comes after the clip has set his pose.
func place() -> void:
	var body := _cog.get_node_or_null("LoseActor") as Node3D
	if body == null:
		return
	# The defeat takes the name away, and the speech bubble goes with it. He isn't done talking.
	if _time < float(_BOOM_AT[_who]):
		if _first("named"):
			_cog.call("_add_nametag")
	elif _first("unnamed"):
		_cog.call("_release_nametag")
	if not body.has_meta("home"):
		body.set_meta("home", body.position)
	var home: Vector3 = body.get_meta("home")
	var boom := float(_BOOM_AT[_who])
	if _time >= boom:
		_cog.remove_meta("tag_lift")
		_cog.remove_meta("tag_move")
		_cog.remove_meta("behind_doors")
		body.position = home
		if body.has_meta("size"):
			body.scale = body.get_meta("size")
		body.rotation.z = 0.0
		body.rotation.x = 0.0
		if _first("shown"):
			# The Clean Sweep is long gone by then, and The Lockout is not where he was.
			body.visible = not _who in [_OUTFITS.SWEEP, _OUTFITS.LOCKOUT]
		return
	if _who == _OUTFITS.GROUNDBREAKER:
		var fall := clampf((_time - _DROPS) / (_LANDS - _DROPS), 0.0, 1.0)
		var tremble := sin(_time * 55.0) * 0.05 * smoothstep(0.8, _OPENS, _time) * (1.0 - fall)
		body.position = home + Vector3(tremble, -fall * fall * _tall * 1.5, 0.0)
		body.visible = fall < 1.0
		return
	_cog.set_meta("tag_lift", _high)
	body.position = home + Vector3.UP * _high / maxf(_cog.global_basis.get_scale().y, 0.1) + _cog.global_basis.inverse() * _drift
	body.rotation.z = _lean
	body.rotation.x = _dip
	if _who == _OUTFITS.LOCKOUT:
		_cog.set_meta("tag_move", _drift)
		if not body.has_meta("faced"):
			body.set_meta("faced", body.rotation.y)
		body.rotation.y = float(body.get_meta("faced")) + _spun
		body.visible = _time < _SLAMS + 0.5
		# Behind his doors only his voice is left.
		_cog.set_meta("behind_doors", _time >= _SLAMS and Time.get_ticks_msec() >= int(_cog.get_meta("chat_until", 0)))
	if _who == _OUTFITS.SWEEP:
		if not body.has_meta("faced"):
			body.set_meta("faced", body.rotation.y)
		body.rotation.y = float(body.get_meta("faced")) + _spun
		body.visible = _time < _SWEPT_OUT
		var pack := body.find_child("SweepVacuum", true, false) as Node3D
		if pack != null:
			pack.visible = _time < _SLIPPED + 0.2
	if _who == _OUTFITS.PRESSURE:
		var hat := body.find_child("Hat", true, false) as Node3D
		if hat != null:
			hat.visible = _time < _BLOWS
		for works: Node in body.find_children(_GAUGES.NODE, "", true, false):
			works.set("cold", true)
			works.set("pressure", 2.0 + 9.0 * smoothstep(_WARMS, _BLOWS - 0.4, _time) if _time < _BLOWS else 0.0)
	if _who in [_OUTFITS.BLANKET, _OUTFITS.PRESSURE, _OUTFITS.LOCKOUT]:
		if not body.has_meta("size"):
			body.set_meta("size", body.scale)
		body.scale = (body.get_meta("size") as Vector3) * _swell


func is_for(cog: Node) -> bool:
	return cog == _cog


## When the Toons duck, measured the way the usual defeat does.
func duck_time() -> float:
	return _time - float(_BOOM_AT[_who]) + 1.5


# The Groundbreaker

func _dig(elapsed: float) -> Vector2:
	var open := smoothstep(_OPENS, _OPENS + 0.35, elapsed)
	_hole.visible = open > 0.0
	_hole.scale = Vector3(open, maxf(open, 0.01), open).max(Vector3.ONE * 0.01) * 0.62
	_hole.position = Vector3.UP * 0.04
	if elapsed >= 0.9 and _first("rumble"):
		_sound(_HIT + "AA_drop_boat_miss.ogg", -6.0)
	if elapsed >= _OPENS and _first("open"):
		_sound(_SFX + "MG_cannon_hit_dirt.ogg")
		_dirt(40)
	if elapsed >= _DROPS and _first("fall"):
		_sound(_SFX + "MG_sfx_vine_game_fall.ogg")
	if elapsed >= _LANDS and _first("land"):
		_sound(_HIT + "Toon_bodyfall_synergy.ogg")
		_dirt(24)
	var coming := clampf((elapsed - _BALL_FROM) / (_BALL_HITS - _BALL_FROM), 0.0, 1.0)
	_ball.visible = coming > 0.0 and elapsed < _BALL_HITS + 0.06
	# The model hangs from its rope, so the ball itself is a long way under this point.
	_ball.global_transform = Transform3D(_UPRIGHT, _spot + Vector3.UP * lerpf(48.0, 13.0, coming * coming))
	if elapsed >= _BALL_FROM - 0.45 and _first("whistle"):
		_sound(_HIT + "incoming_whistleALT.ogg")
	if elapsed >= _BALL_HITS and _first("hit"):
		_sound(_HIT + "AA_drop_bigweight.ogg")
		_dirt(50)
	if elapsed < _OPENS:
		return Vector2(elapsed, elapsed)
	if elapsed < _LANDS:
		# His arms and legs go in all directions while there is nothing under him.
		return Vector2(2.75 + sin((elapsed - _OPENS) * 13.0) * 0.4, 0.0)
	return Vector2(2.75, 0.0)


func _dirt(amount: int) -> void:
	var dirt := _GROUND.spray(get_parent(), _spot)
	dirt.amount = amount
	dirt.restart()


# The Metronome

func _tick(elapsed: float, delta: float) -> Vector2:
	_move_notes(delta)
	if elapsed < _SWINGS:
		return Vector2(minf(elapsed, 1.9), elapsed)
	if elapsed < _WHIRLS:
		# He is the arm of a metronome himself now, and it only gets quicker.
		var along := (elapsed - _SWINGS) / (_WHIRLS - _SWINGS)
		var before := floorf(_swung / PI + 0.5)
		_swung += delta * lerpf(3.4, 17.0, along * along)
		_lean = sin(_swung) * lerpf(0.16, 0.5, along)
		if floorf(_swung / PI + 0.5) > before:
			_sound(_SFX + "tick_counter.ogg", 2.0, 0.8 + along * 0.9)
			_throw_note(_spot + Vector3.UP * _tall + _side * signf(_lean) * 1.6, Vector3.UP * 5.0 + _side * signf(_lean) * 5.0 + _toward * randf_range(-1.0, 3.0))
		return Vector2(2.7 + sin(_swung) * 0.45, minf(elapsed - _SWINGS, 2.0))
	if elapsed < _STOPS:
		var into := (elapsed - _WHIRLS) / (_STOPS - _WHIRLS)
		_lean = lerpf(_lean, 0.0, minf(delta * 9.0, 1.0))
		if _first("whirl"):
			_sound(_HIT + "incoming_whistleALT.ogg")
		return Vector2(lerpf(3.4, 5.1, into), lerpf(3.4, 5.1, into))
	_lean = 0.0
	if elapsed >= _LAST_TICK and _first("last_tick"):
		_sound(_SFX + "tick_counter.ogg", 5.0, 0.6)
	return Vector2(5.1, 0.0)


func _scatter() -> void:
	for index: int in _notes.size():
		var way := _toward.rotated(Vector3.UP, index * TAU / _notes.size())
		_throw_note(_spot + Vector3.UP * _tall * 0.6, way * randf_range(5.0, 9.0) + Vector3.UP * randf_range(9.0, 14.0))
	# The arm on his head goes with him.
	var speakers := _cog.get_node_or_null("LoudSpeakers") as Node3D
	if speakers != null:
		speakers.visible = false


## Throws the note that has been lying around the longest.
func _throw_note(from: Vector3, speed: Vector3) -> void:
	if _notes.is_empty():
		return
	var row: Dictionary = _notes.pop_front()
	row["age"] = 0.0
	row["at"] = from
	row["speed"] = speed
	_notes.append(row)


func _move_notes(delta: float) -> void:
	for row: Dictionary in _notes:
		var note := row["node"] as Node3D
		if float(row["age"]) < 0.0:
			continue
		row["age"] = float(row["age"]) + delta
		row["speed"] = (row["speed"] as Vector3) + Vector3.DOWN * 13.0 * delta
		row["at"] = (row["at"] as Vector3) + (row["speed"] as Vector3) * delta
		var age := float(row["age"])
		var size := minf(age * 5.0, 1.0) * (1.0 - smoothstep(_life - 0.4, _life, age)) * (0.6 if _who != _OUTFITS.CRITIC else 1.0)
		note.visible = size > 0.01
		if (row["at"] as Vector3).y < _spot.y + 0.3 and (row["speed"] as Vector3).y < 0.0:
			# Each one hops on, a little lower every time.
			row["speed"] = (row["speed"] as Vector3) * Vector3(0.8, -0.6, 0.8)
			if _who == _OUTFITS.CRITIC:
				# A flower stays where it falls.
				row["speed"] = Vector3.ZERO
				row["at"] = Vector3((row["at"] as Vector3).x, _spot.y + 0.3, (row["at"] as Vector3).z)
				row["down"] = true
		if row.has("down"):
			row["speed"] = Vector3.ZERO
			note.global_transform = Transform3D(Basis(Vector3.UP, (row["at"] as Vector3).x * 3.0) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * maxf(size, 0.01)), row["at"])
			continue
		note.global_transform = Transform3D(Basis(Vector3.UP, atan2(_toward.x, _toward.z)) * Basis(Vector3.BACK, sin(age * 9.0) * 0.4) * Basis.from_scale(Vector3.ONE * maxf(size, 0.01)), row["at"])


# The Critic

func _bow(elapsed: float, delta: float) -> Vector2:
	_move_notes(delta)
	if _first("clap"):
		_sound(_SFX + "KART_Applause_2.ogg")
	if elapsed >= _BOWS_AGAIN - 0.3 and _first("clap_more"):
		_sound(_SFX + "KART_Applause_4.ogg")
	# The seats are on the right of the room.
	while _thrown < _notes.size() and elapsed >= _FLOWERS + _thrown * 0.3:
		_thrown += 1
		var from := _spot + Vector3(17.0, 5.0, randf_range(-4.0, 12.0))
		var to := _spot + _toward * randf_range(1.5, 5.0) + _side * randf_range(-3.5, 3.5)
		_throw_note(from, (to - from) / 1.35 + Vector3.UP * 13.0 * 0.5 * 1.35)
	var bow := smoothstep(_BOW, _BOW + 0.5, elapsed) - smoothstep(_BOW + 1.0, _BOW + 1.5, elapsed)
	bow += (smoothstep(_BOWS_AGAIN, _BOWS_AGAIN + 0.35, elapsed) - smoothstep(_BOWS_AGAIN + 1.3, _BOWS_AGAIN + 1.7, elapsed)) * 1.35
	if elapsed < _ENCORE:
		_dip = -bow * 0.5
		return Vector2(0.35 + sin(elapsed * 6.0) * 0.12, 0.0)
	# Up and down, faster and faster, until his springs give up.
	var into := elapsed - _ENCORE
	_dip = -absf(sin(into * into * 5.5)) * 0.6
	if _first("whirl"):
		_sound(_HIT + "incoming_whistleALT.ogg", -4.0)
	return Vector2(2.7 + sin(into * 16.0) * 0.4, minf(into, 2.0))


func _bow_shot() -> Array:
	var shake := _jolt(8.6, 0.5)
	if _time < 1.6:
		return _from(9.4 - _time * 0.5, -2.4, 3.2, Vector3.UP * _tall * 0.7, 62.0, shake)
	if _time < _BOW - 0.1:
		# Over to the seats, where it is coming from.
		return [_spot + Vector3(-6.0, _tall * 1.05, 2.0), _spot + Vector3(16.0, 3.0, 8.0), 66.0]
	if _time < _ENCORE:
		return _from(12.0 - (_time - _BOW) * 0.5, -3.0, 4.6, Vector3.UP * _tall * 0.5, 62.0, shake)
	if _time < 8.6:
		return _from(14.0, 1.8, 4.0, Vector3.UP * _tall * 0.62, 68.0, 0.05)
	return _from(13.0 + (_time - 8.6) * 0.6, -3.2, 3.8, Vector3.UP * 4.4, 76.0, shake)


# The Night Auditor

func _count_sheep(elapsed: float) -> Vector2:
	# The sheep's nose points to its own -X, and it jumps from one side of him to the other.
	var face := Basis(Vector3.UP, atan2(_toward.x, _toward.z))
	var across := face.x
	var line := _spot + _toward * 4.4
	var up := smoothstep(_FENCE_UP - 0.25, _FENCE_UP, elapsed) * (1.0 - smoothstep(6.0, 6.3, elapsed))
	_fence.visible = up > 0.01
	_fence.global_transform = Transform3D(face.scaled(Vector3(0.75, maxf(up, 0.01) * 0.75, 0.75)), line)
	if elapsed >= _FENCE_UP - 0.2 and _first("fence"):
		_sound(_SFX + "GUI_balloon_popup.ogg")
	for index: int in _flock.size():
		var since := elapsed - _FENCE_UP - 0.2 - index * _FLOCK
		var along := since / _HOP
		var sheep := _flock[index]
		sheep.visible = along > 0.0 and along < 1.0
		if not sheep.visible:
			continue
		if _first("baa%d" % index):
			_sound(_SFX + "MG_pairing_jumping_signal.ogg", -4.0, 1.0 - index * 0.14)
		var lean := lerpf(-0.45, 0.45, along)
		var size := minf(minf(along, 1.0 - along) * 9.0, 1.0) * 0.72
		sheep.global_transform = Transform3D((face * Basis(Vector3.BACK, lean)).scaled(Vector3.ONE * maxf(size, 0.01)), line + across * lerpf(6.5, -6.5, along) + Vector3.UP * (sin(along * PI) * 3.4))
	var sleepy := smoothstep(3.6, _ASLEEP, elapsed)
	var awake := elapsed >= _CLOCK_RINGS
	for index: int in _snores.size():
		var since := elapsed - 5.0 - index * 0.55
		var letter := _snores[index]
		letter.visible = since > 0.0 and since < 1.7 and not awake
		var size := minf(since * 1.6, 1.0) * (0.35 + 0.1 * index)
		letter.global_transform = Transform3D((face * Basis(Vector3.BACK, sin(since * 3.0) * 0.25)).scaled(Vector3.ONE * maxf(size, 0.01)), _spot + Vector3.UP * (_tall * 0.9 + since * 2.0) + _side * (1.4 + sin(since * 3.0) * 0.5) + _toward * 1.4)
	if elapsed >= _CLOCK_FROM and not _said.has("boom"):
		var fall := clampf((elapsed - _CLOCK_FROM) / 0.45, 0.0, 1.0)
		var shake := sin(elapsed * 44.0) * 0.1 if awake else 0.0
		var hop := absf(sin(elapsed * 21.0)) * 0.35 if awake else 0.0
		_alarm.visible = true
		_alarm.global_transform = Transform3D((face * Basis(Vector3.BACK, shake)).scaled(Vector3.ONE * 0.5), _spot + _side * 4.4 + _toward * 1.8 + Vector3.UP * (lerpf(20.0, 0.0, fall * fall) + hop))
		if fall >= 1.0 and _first("clock"):
			_sound(_HIT + "AA_drop_flowerpot.ogg")
	if awake:
		if _first("ring"):
			_sound(_SFX + "telephone_ring.ogg", 3.0, 1.35)
		_dip = 0.0
		_lean = sin(elapsed * 40.0) * 0.05
		# He goes in all directions at once.
		return Vector2(2.7 + sin((elapsed - _CLOCK_RINGS) * 19.0) * 0.55, minf(elapsed - _CLOCK_RINGS, 2.0))
	# He looks around for what he lost, then nods off on his feet, further forward each time.
	_dip = -sleepy * (0.34 + sin(elapsed * 3.2) * 0.07)
	_lean = sin(elapsed * 9.0) * 0.09 * (1.0 - smoothstep(1.0, 1.6, elapsed)) + sin(elapsed * 1.6) * 0.06 * (1.0 - sleepy * 0.5)
	return Vector2.ZERO


func _sheep_shot() -> Array:
	var shake := _jolt(9.0, 0.5) + _jolt(_CLOCK_FROM + 0.45, 0.2)
	if _time < 1.5:
		return _from(9.4 - _time * 0.5, -2.4, 3.4, Vector3.UP * _tall * 0.7, 62.0, shake)
	if _time < _ASLEEP - 0.3:
		return _from(17.0 - _time * 0.3, 1.0, 4.4, Vector3.UP * _tall * 0.52, 62.0, shake)
	if _time < _CLOCK_FROM - 0.1:
		return _from(12.5 - (_time - _ASLEEP) * 0.6, 2.4, 5.0, Vector3.UP * _tall * 0.72, 62.0, shake)
	if _time < 9.0:
		return _from(13.5, 2.6, 3.8, Vector3.UP * _tall * 0.58 + _side * 1.6, 68.0, shake + (0.06 if _time >= _CLOCK_RINGS else 0.0))
	return _from(13.0 + (_time - 9.0) * 0.6, -3.2, 3.8, Vector3.UP * 4.4, 76.0, shake)


# The Abominable Lawbot

func _freeze(elapsed: float) -> Vector2:
	var face := Basis(Vector3.UP, atan2(_toward.x, _toward.z))
	# Three bangs, each a little harder, and the third one breaks it.
	var fist := _spot + _side * 2.1 + _toward * 0.9 + Vector3.UP * _tall * 0.5
	var tip := -0.5
	for bang: float in [0.6, 1.15, _BREAKS]:
		var since := elapsed - bang
		if since > -0.4 and since < 0.4:
			tip = lerpf(-0.9, 1.8, smoothstep(-0.16, 0.0, since)) if since < 0.0 else lerpf(1.8, -0.5, smoothstep(0.1, 0.4, since))
		if since >= 0.0 and _first("bang%.1f" % bang):
			_sound("res://assets/cog_hq/audio/LB_gavel.ogg")
			get_tree().call_group("snow_show", "puff", _spot + _side * 2.1 + _toward * 5.0)
	var broken := elapsed >= _BREAKS
	_gavel.visible = not broken
	_gavel.global_transform = Transform3D(face * Basis(Vector3.RIGHT, tip), fist)
	_grip.visible = broken and elapsed < _FREEZES
	_grip.global_transform = Transform3D(face * Basis(Vector3.RIGHT, 0.1 + sin(elapsed * 30.0) * 0.06), fist)
	_top.visible = broken
	if broken and _first("break"):
		_sound(_HIT + "AA_sound_Opera_Singer_Cog_Glass.ogg")
		_sound(_HIT + "AA_drop_boat_miss.ogg", -4.0)
	var crown := _spot + Vector3.UP * (_tall + 1.0)
	var fly := clampf((elapsed - _BREAKS) / (_BONKS - _BREAKS), 0.0, 1.0)
	if fly < 1.0:
		# Up it goes, end over end, and he watches it come down.
		var from := fist + _toward * 3.6 + Vector3.DOWN * 2.6
		_top.global_transform = Transform3D(face * Basis(Vector3.RIGHT, fly * TAU * 3.0), from.lerp(crown, fly) + Vector3.UP * sin(fly * PI) * 7.0)
	else:
		var after := elapsed - _BONKS
		_top.global_transform = Transform3D(face * Basis(Vector3.BACK, 0.2 + sin(after * 9.0) * 0.3 * exp(-after * 2.0)), crown + Vector3.UP * absf(sin(after * 9.0)) * exp(-after * 4.0) * 1.4)
		if _first("bonk"):
			_sound(_HIT + "AA_drop_flowerpot.ogg")
	var cold := smoothstep(3.8, 5.8, elapsed)
	var up := smoothstep(_FREEZES, _FREEZES + 0.5, elapsed)
	_block.visible = up > 0.01
	_block.global_transform = Transform3D(face.scaled(Vector3(1.0, maxf(up, 0.01), 1.0)), _spot)
	if up > 0.0 and _first("ice"):
		_sound(_SFX + "ice_score_rise.ogg")
	if elapsed >= _CRACKS:
		if _first("crack"):
			_sound(_SFX + "ice_crate_bump.ogg", 3.0)
			for part: Node in _block.get_children():
				((part as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("cracked", 1.0)
		_block.rotation.z = sin(elapsed * 47.0) * 0.035 * smoothstep(_CRACKS, 9.0, elapsed)
	_dip = -cold * 0.12
	_lean = (sin(elapsed * 58.0) * 0.045 * cold + sin(elapsed * 5.0) * 0.03) * (1.0 - up)
	return Vector2.ZERO


## What was frozen inside the gavel: the bark with a piece of the blueprint on it.
func _toss_bark(elapsed: float) -> void:
	var since := elapsed - float(_BOOM_AT[_who])
	var along := clampf(since / 1.1, 0.0, 1.0)
	var to := _spot + _toward * 7.0 + _side * -2.4 + Vector3.UP * 1.7
	_bark.visible = true
	_bark.global_transform = Transform3D(Basis(Vector3.UP, atan2(_toward.x, _toward.z)) * Basis(Vector3.UP, along * TAU * 2.0), (_spot + Vector3.UP * _tall).lerp(to, along) + Vector3.UP * (sin(along * PI) * 6.0 + sin(elapsed * 2.4) * 0.12 * along))


func _freeze_shot() -> Array:
	var shake := _jolt(9.0, 0.5) + _jolt(_BREAKS, 0.3) + _jolt(_BONKS, 0.2)
	if _time < _BREAKS + 0.35:
		return _from(12.0 - _time * 0.5, -3.4, 3.4, Vector3.UP * _tall * 0.6 + _side, 62.0, shake)
	if _time < _BONKS + 0.5:
		return _from(15.0, 1.5, 3.0, Vector3.UP * _tall, 68.0, shake)
	if _time < _FREEZES - 0.1:
		return _from(9.4 - (_time - _BONKS) * 0.4, -1.8, 5.2, Vector3.UP * _tall * 0.78, 58.0, shake)
	if _time < 9.0:
		return _from(14.0 - (_time - _FREEZES) * 0.5, 2.0, 4.2, Vector3.UP * _tall * 0.6, 60.0, shake + (0.04 if _time >= _CRACKS else 0.0))
	return _from(14.0 + (_time - 9.0) * 0.6, -3.2, 3.8, Vector3.UP * 4.0, 72.0, shake)


# The Branch Manager

func _saw_off(elapsed: float) -> Vector2:
	if elapsed < _CLIMBS:
		_high = 0.0
		_dip = 0.0
		_lean = sin(elapsed * 3.0) * 0.03
		# He takes a good look at his own two hands.
		return Vector2(0.35 + sin(elapsed * 5.0) * 0.1, 0.0)
	var fall := clampf((elapsed - _LETS_GO) / (_THUDS - _LETS_GO), 0.0, 1.0)
	var since := maxf(elapsed - _THUDS, 0.0)
	var up := _LIMB_UP * (1.0 - fall * fall) + absf(sin(since * 12.0)) * exp(-since * 5.0) * 0.7
	var cut := elapsed >= _CUT
	var stroke := sin((elapsed - _CLIMBS) * TAU / 0.42)
	var shake := (stroke * 0.012 if not cut else 0.0) + sin(elapsed * 50.0) * 0.012 * smoothstep(_LETS_GO - 0.7, _LETS_GO, elapsed) * (1.0 - fall)
	# x runs away from the cut, and the limb's own thickness is under his feet.
	var line := Basis(_side, Vector3.UP, _side.cross(Vector3.UP))
	var start := _spot - _side * _LIMB_OUT
	_rest.visible = elapsed < _THUDS + 0.1
	_rest.global_transform = Transform3D(line, start + Vector3.UP * (_LIMB_UP - 1.0))
	_limb.visible = true
	_limb.global_transform = Transform3D(line * Basis(Vector3.BACK, shake - 0.1 * fall * (1.0 - fall) * 4.0), start + Vector3.UP * maxf(up - 1.0, 0.9) + _side * (0.12 if cut else 0.0))
	_blade.visible = true
	if not cut:
		var deep := (elapsed - _CLIMBS) / (_CUT - _CLIMBS)
		_blade.global_transform = Transform3D(Basis(-_side, _toward, _side.cross(_toward) * -1.0).orthonormalized().scaled(Vector3.ONE * 1.1), start + Vector3.UP * (_LIMB_UP + 0.5 - deep * 2.0) - _toward * (2.3 - stroke * 0.9))
		if _first("sawing%d" % floori((elapsed - _CLIMBS) / 1.45)):
			_sound(_WOOD.replace("%s.glb", "saw.ogg"), 3.0)
	else:
		# It is still on its way down when the Toons have already won.
		var gone := elapsed - _CUT
		_blade.visible = gone < 1.6
		_blade.global_transform = Transform3D((line * Basis(Vector3.BACK, gone * 7.0)).scaled(Vector3.ONE * 1.1), start + _toward * 2.0 + Vector3.UP * (_LIMB_UP - 1.0 - gone * gone * 16.0))
		if _first("crack"):
			_sound(_HIT + "AA_drop_flowerpot.ogg")
	if elapsed >= _LETS_GO - 0.25 and _first("creak"):
		_sound(_WOOD.replace("%s.glb", "creak.ogg"), 2.0)
	if elapsed >= _LETS_GO and _first("fall"):
		_sound(_SFX + "MG_sfx_vine_game_fall.ogg")
	if fall >= 1.0 and _first("thud"):
		_sound(_HIT + "AA_drop_bigweight.ogg")
		_puff(60)
	_high = maxf(up, 1.7 if since < 9.0 else 0.0)
	_lean = shake
	_dip = -0.22 * smoothstep(_CUT + 0.3, _CUT + 0.7, elapsed) * (1.0 - fall)
	if fall > 0.0 and fall < 1.0:
		return Vector2(2.75 + sin(elapsed * 22.0) * 0.4, 0.0)
	return Vector2(0.35 + (stroke * 0.12 if not cut else 0.0), 0.0) if fall <= 0.0 else Vector2(2.75, minf(since, 2.0))


func _puff(count: int) -> void:
	get_tree().call_group("timber_show", "burst", _spot + Vector3.UP * 1.5, count, 3.0)


func _saw_shot() -> Array:
	var shake := _jolt(9.4, 0.5) + _jolt(_THUDS, 0.35)
	if _time < _CLIMBS:
		return _from(9.4 - _time * 0.5, -2.4, 3.4, Vector3.UP * _tall * 0.7, 62.0, shake)
	if _time < _CUT + 0.2:
		return _from(17.0 - (_time - _CLIMBS) * 0.5, -3.0, _LIMB_UP + 2.6, Vector3.UP * (_LIMB_UP + 2.4) - _side * 1.6, 60.0, shake)
	if _time < _LETS_GO - 0.1:
		# Nothing at all happens for a moment.
		return _from(12.5 - (_time - _CUT) * 0.6, 1.4, _LIMB_UP + 4.0, Vector3.UP * (_LIMB_UP + _tall * 0.62), 56.0, shake)
	return _from(18.0 + maxf(_time - 9.4, 0.0) * 0.6, -3.4, 4.4, Vector3.UP * lerpf(9.0, 4.2, smoothstep(_LETS_GO, _THUDS, _time)), 70.0, shake)


# The Mastermind

func _make_corn() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = preload("res://scenes/battle/tank_show.gd").mesh_of("kernel")
	many.instance_count = _GRAINS + _LOOSE
	_corn = MultiMeshInstance3D.new()
	_corn.multimesh = many
	_corn.extra_cull_margin = 90.0
	_corn.visible = false
	add_child(_corn)
	var star := SphereMesh.new()
	star.radius = 1.0
	star.height = 2.0
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color(1.0, 0.98, 0.7)
	star.material = light
	_twinkle = MeshInstance3D.new()
	_twinkle.mesh = star
	_twinkle.visible = false
	add_child(_twinkle)


## Over the hole in the roof, which is in the middle of the room.
func _hole_way() -> Vector3:
	var tank := get_tree().get_first_node_in_group("tank_show") as Node3D
	return (tank.global_position - _spot).slide(Vector3.UP) if tank != null else Vector3.ZERO


func _pop_corn(elapsed: float) -> Vector2:
	_lean = 0.0
	_drift = Vector3.ZERO
	for index: int in _cobs.size():
		var cob := _cobs[index]
		var goes := 1.0 + index * 0.13
		var along := clampf((elapsed - goes) / (_ROLLED - 1.0), 0.0, 1.0)
		var turn := index * TAU / _cobs.size() + 0.4
		var to := _spot + Vector3(cos(turn), 0.0, sin(turn)) * (3.0 + (index % 2) * 0.8)
		var hot := smoothstep(4.0, _POPS, elapsed)
		cob.visible = along > 0.0 and elapsed < _POPS + index * 0.12
		var roll := (1.0 - pow(1.0 - along, 2.0))
		cob.global_transform = Transform3D((Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, roll * 14.0)).scaled(Vector3.ONE * 1.3), (to + Vector3(24.0, 0.0, 6.0)).lerp(to, roll) + Vector3.UP * (0.65 + absf(sin(elapsed * 31.0 + index)) * 0.4 * hot))
		if elapsed >= _POPS + index * 0.12 and _first("pop%d" % index):
			_sound(_CORN.replace("%s.glb", "pop.ogg"), 3.0, 0.8 + index * 0.08)
	if _first("roll"):
		_sound(_SFX + "ice_score_rise.ogg", -8.0)
	if elapsed >= 3.7 and _first("smoke"):
		get_tree().call_group("tank_show", "smoke", _spot + Vector3.UP * _tall * 0.86)
	if elapsed >= 4.6 and _first("smoke_more"):
		get_tree().call_group("tank_show", "smoke", _spot + Vector3.UP * _tall * 0.86)
	if elapsed >= _POPS + 0.4 and _first("popping"):
		_sound(_CORN.replace("%s.glb", "popping.ogg"), 4.0)
	if elapsed >= _SHOOTS and _first("shoot"):
		_sound(_SFX + "MG_cannon_hit_dirt.ogg")
		_sound(_HIT + "incoming_whistleALT.ogg")
	if elapsed >= _SHOOTS + 0.42 and _first("roof"):
		get_tree().call_group("tank_show", "roof")
	if elapsed >= _TWINKLES and _first("twinkle"):
		_sound(_SFX + "threeSparkles.ogg", 4.0)
	if elapsed >= _RETURNS - 0.5 and _first("return"):
		_sound(_HIT + "incoming_whistleALT.ogg", 3.0)
	_pose_corn(elapsed)
	var spark := clampf((elapsed - _TWINKLES) / 0.6, 0.0, 1.0)
	_twinkle.visible = spark > 0.0 and spark < 1.0
	_twinkle.global_transform = Transform3D(Basis(Vector3.BACK, spark * 2.0).scaled(Vector3(2.6, 0.45, 0.45).lerp(Vector3(0.45, 2.6, 0.45), absf(sin(spark * 9.0))) * maxf(sin(spark * PI), 0.01)), _spot + _hole_way() + Vector3(2.0, 30.2, 1.0))
	if elapsed < _POPS:
		_high = 0.0
		_dip = 0.12 * smoothstep(3.4, 3.8, elapsed) * (1.0 - smoothstep(4.6, _POPS, elapsed))
		return Vector2(0.35 + sin(elapsed * (5.0 + elapsed * 2.0)) * 0.1, 0.0)
	_dip = 0.0
	if elapsed < _SHOOTS:
		_high = _hill(elapsed) + absf(sin(elapsed * 17.0)) * 0.35
		_lean = sin(elapsed * 8.0) * 0.12
	elif elapsed < _RETURNS:
		var up := clampf((elapsed - _SHOOTS) / 0.85, 0.0, 1.0)
		_high = lerpf(_HILL, 74.0, up * up)
		_drift = _hole_way() * smoothstep(0.0, 0.45, up)
		_lean = up * 9.0
	else:
		var down := clampf((elapsed - _RETURNS) / (float(_BOOM_AT[_who]) - _RETURNS), 0.0, 1.0)
		_high = 74.0 * (1.0 - down)
		_drift = _hole_way() * (1.0 - down)
		_lean = PI * (1.0 - down * 0.7)
	return Vector2(2.75 + sin(elapsed * 22.0) * 0.4, 0.0)


func _hill(elapsed: float) -> float:
	return _HILL * pow(clampf((elapsed - _POPS) / (_SHOOTS - _POPS), 0.0, 1.0), 1.4)


## A mountain of popcorn that pushes up out of the floor and rolls down its own sides. What is loose
## jumps out of it. When he lands on it, it goes everywhere.
func _pose_corn(elapsed: float) -> void:
	var boom := float(_BOOM_AT[_who])
	var since := elapsed - _POPS
	_corn.visible = since > 0.0
	if since <= 0.0:
		return
	var after := maxf(elapsed - boom, 0.0)
	var sunk := smoothstep(_SHOOTS + 0.2, _SHOOTS + 1.1, elapsed)
	var top := lerpf(_hill(elapsed), 3.0, sunk) + 0.3
	var foot := lerpf(2.5, 9.5, clampf(since / (_SHOOTS - _POPS), 0.0, 1.0)) + sunk * 4.0
	for index: int in _GRAINS:
		var turn := index * 2.39996
		var part := fmod(index * 0.75488 + 1000.0 - since * 0.16 * (1.0 - sunk), 1.0)
		var wide := lerpf(foot, 1.3, pow(part, 0.75))
		var place := Vector3(cos(turn) * wide, top * part + 0.25, sin(turn) * wide)
		if after > 0.0:
			# Away it goes, and it stays where it falls.
			var way := Vector3(cos(turn), 0.0, sin(turn)) * (4.0 + fmod(index * 0.377, 1.0) * 13.0)
			var flies := minf(after, 0.55 + fmod(index * 0.231, 1.0) * 0.75)
			var ends := 0.55 + fmod(index * 0.231, 1.0) * 0.75
			place = place * Vector3(1.0, 1.0 - flies / ends, 1.0) + way * flies + Vector3.UP * (ends * 11.0 * (flies / ends) * (1.0 - flies / ends) * 2.0 + 0.2)
		var grown := clampf(since * 5.0 - index * 0.012, 0.01, 1.0)
		var spin := index * 1.7 + (after * 6.0 if after < 1.0 else 6.0)
		_corn.multimesh.set_instance_transform(index, _corn_at(Basis.from_euler(Vector3(spin, turn, index * 0.9)).scaled(Vector3.ONE * grown * (2.7 + fmod(index * 0.71, 1.0) * 1.2)), place))
	for index: int in _LOOSE:
		var clock := since * 1.1 - fmod(index * 0.75488, 1.0)
		var part := fmod(maxf(clock, 0.0), 1.0)
		var turn := index * 2.39996 + floorf(clock) * 1.3
		var fast := 5.0 + fmod(index * 0.37, 1.0) * 7.0
		# The big one goes straight up behind him.
		var shot := elapsed >= _SHOOTS and elapsed < _RETURNS
		var high := part * (1.0 - part) * 4.0 * (4.0 + fmod(index * 0.53, 1.0) * 7.0) + top * 0.6
		var place := Vector3(cos(turn), 0.0, sin(turn)) * fast * part + Vector3.UP * high
		if shot:
			part = clampf((elapsed - _SHOOTS) * 1.5 - fmod(index * 0.75488, 1.0) * 0.8, 0.0, 1.0)
			place = Vector3(cos(turn), 0.0, sin(turn)) * (1.4 + part * 2.5) + _hole_way() * part + Vector3.UP * lerpf(top, 60.0, part)
		var there := clock > 0.0 and after <= 0.0
		_corn.multimesh.set_instance_transform(_GRAINS + index, _corn_at(Basis.from_euler(Vector3(part * 9.0 + index, index, part * 7.0)).scaled(Vector3.ONE * (3.0 if there else 0.01)), place))


func _corn_at(turned: Basis, place: Vector3) -> Transform3D:
	return Transform3D(turned, _spot - _corn.global_position + place)


func _corn_shot() -> Array:
	var shake := _jolt(10.8, 0.6) + _jolt(_SHOOTS, 0.5) + 0.03 * smoothstep(_POPS, _SHOOTS, _time) * (1.0 if _time < _SHOOTS else 0.0)
	if _time < 3.6:
		return _from(13.5 - _time * 0.6, -3.0, 4.4, Vector3.UP * _tall * 0.62, 60.0, shake)
	if _time < _POPS + 0.3:
		return _from(11.0 - (_time - 3.6) * 0.5, 1.6, _tall * 0.6, Vector3.UP * _tall * 0.7, 52.0, shake)
	if _time < _SHOOTS + 0.12:
		return _from(21.0 + (_time - _POPS) * 0.8, -4.0, 5.0, Vector3.UP * lerpf(5.5, 12.5, smoothstep(_POPS, _SHOOTS, _time)), 68.0, shake)
	if _time < _RETURNS + 0.1:
		# From the floor, up through the roof.
		return _from(15.0, 0.0, 1.6, _hole_way() + Vector3.UP * 46.0, 62.0, shake)
	return _from(21.0 + maxf(_time - 10.8, 0.0) * 0.6, -3.4, 5.4, Vector3.UP * 5.6, 70.0, shake)


# The Wet Blanket

## He is as still as a wet sock. Then something in him starts to shake, and every laugh he holds
## in makes him rounder, until there is no more room.
func _hold_it_in(elapsed: float) -> Vector2:
	_high = 0.0
	_dip = 0.0
	var shake := smoothstep(4.4, 5.4, elapsed) * 0.4 + smoothstep(_HOLDS, _SLIPS, elapsed) * 0.6 + smoothstep(_GIVES_UP, 10.2, elapsed) * 1.6
	_lean = sin(elapsed * 41.0) * 0.035 * shake
	var full := smoothstep(_HOLDS, _GIVES_UP, elapsed) * 0.34 + smoothstep(_GIVES_UP, 10.2, elapsed) * 0.42
	for snort: float in [_SNORTS, _SLIPS]:
		var since := elapsed - snort
		if since >= 0.0 and _first("snort%.1f" % snort):
			_sound(_HIT + "AA_sound_bikehorn.ogg", -5.0, 1.5)
			get_tree().call_group("damp_show", "splash", _spot + Vector3.UP * _tall * 0.86 + _toward * 1.4, 40, 7.0)
		if since >= 0.0 and since < 0.5:
			_high += sin(since / 0.5 * PI) * 0.8
			full -= sin(since / 0.5 * PI) * 0.12
	if elapsed >= _GIVES_UP:
		_high += absf(sin((elapsed - _GIVES_UP) * 9.0)) * 0.9
		_dip = sin(elapsed * 13.0) * 0.1
		if _first("laugh"):
			_sound(_SFX + "ice_score_rise.ogg")
		# The water shakes out of him, first on one side and then on the other.
		for index: int in 4:
			if elapsed >= _GIVES_UP + index * 0.38 and _first("shake%d" % index):
				get_tree().call_group("damp_show", "splash", _spot + Vector3.UP * _tall * 0.6 + _side * (1.8 if index % 2 == 0 else -1.8), 50, 9.0)
	_swell = Vector3(1.0 + full, 1.0 + full * 0.16, 1.0 + full)
	return Vector2(0.3 + sin(elapsed * (4.0 + shake * 9.0)) * 0.12, 0.0)


func _laugh_shot() -> Array:
	var shake := _jolt(10.2, 0.6) + 0.03 * smoothstep(_GIVES_UP, 10.2, _time) * (1.0 if _time < 10.2 else 0.0)
	if _time < 2.1:
		return _from(12.5 - _time * 0.6, -3.0, 4.2, Vector3.UP * _tall * 0.64, 58.0, shake)
	if _time < _SNORTS - 0.1:
		# Slowly closer. Nothing moves but his mouth.
		return _from(11.0 - (_time - 2.1) * 0.9, 2.2, _tall * 0.36, Vector3.UP * _tall * 0.74, 48.0, shake)
	if _time < _HOLDS:
		return _from(8.4, 1.6, _tall * 0.42, Vector3.UP * _tall * 0.74, 48.0, shake + _jolt(_SNORTS, 0.15))
	if _time < _GIVES_UP:
		return _from(10.5, 2.6, 3.0, Vector3.UP * _tall * 0.62, 60.0, shake + _jolt(_SLIPS, 0.2))
	return _from(13.5 + (_time - _GIVES_UP) * 0.7, -2.8, 3.6, Vector3.UP * _tall * 0.56, 68.0, shake)


# The Clean Sweep

func _lane(part: float) -> Vector3:
	var points: Array[Vector3] = [_spot - _room_at]
	points.append_array(_LANE)
	var along := clampf(part, 0.0, 1.0) * (points.size() - 1)
	var index := mini(int(along), points.size() - 2)
	var before := points[maxi(index - 1, 0)]
	var after := points[mini(index + 2, points.size() - 1)]
	return points[index].cubic_interpolate(points[index + 1], before, after, along - index)


func _slip_out(elapsed: float) -> Vector2:
	_high = 0.0
	_drift = Vector3.ZERO
	_lean = 0.0
	_dip = 0.0
	_spun = 0.0
	if elapsed < _SLIPPED:
		# He can't stop looking at it, and bends down further and further.
		_dip = -0.12 * smoothstep(1.8, 3.6, elapsed)
		_drift = _side * sin(elapsed * 3.0) * 0.25 * smoothstep(2.6, _SLIPPED, elapsed)
		return Vector2(0.3 + sin(elapsed * 2.2) * 0.1, 0.0)
	if _first("slip"):
		_sound(_SWEPT % ["slide", "ogg"], 1.0, 1.25)
		_sound(_SFX + "MG_sfx_vine_game_fall.ogg", -3.0)
	var depot := get_tree().get_first_node_in_group("dust_show")
	# The vacuum comes off, lands on its feet, and goes on humming.
	var loose := elapsed - _SLIPPED - 0.2
	_tank.visible = loose >= 0.0
	var hop := maxf(1.0 - pow(loose * 2.2 - 1.0, 2.0), 0.0) * 3.0 if loose < 0.91 else 0.0
	var fat := smoothstep(_SWEPT_OUT, float(_BOOM_AT[_who]), elapsed)
	var hum := sin(elapsed * 47.0) * (0.01 + 0.05 * fat)
	_tank.global_transform = Transform3D(Basis(Vector3.UP, atan2(_side.x, _side.z) + sin(elapsed * 2.0) * 0.1).scaled(Vector3(1.0 + hum, 1.0 - hum, 1.0 + hum) * 1.5), _spot + Vector3.UP * (2.4 + hop + absf(sin(elapsed * 9.0)) * fat * 0.7))
	if _bag != null:
		_bag.scale = Vector3(1.0 + fat * 2.3, 1.0 + fat * 0.9, 1.0 + fat * 2.3)
	if fat > 0.02 and _first("hums"):
		_sound(_SWEPT % ["vacuum", "ogg"], 1.0, 1.1)
	if fat > 0.55 and _first("hums2"):
		_sound(_SWEPT % ["vacuum", "ogg"], 3.0, 1.5)
	var falls := clampf((elapsed - _SLIPPED) / (_SLIDES - _SLIPPED), 0.0, 1.0)
	_dip = lerpf(-0.12, 1.45, falls)
	_high = sin(falls * PI) * 2.6 + 0.9 * falls
	if elapsed >= _SLIDES and _first("bump"):
		_sound(_HIT + "Toon_bodyfall_synergy.ogg", 2.0)
	if elapsed < _SWEPT_OUT:
		var part := clampf((elapsed - _SLIDES) / (_SWEPT_OUT - _SLIDES), 0.0, 1.0)
		_drift = _lane(part) - (_spot - _room_at)
		_spun = part * TAU * 4.0
		if depot != null:
			for row: Array in _BOWLED:
				if part >= (int(row[1]) + 0.9) / float(_LANE.size()) and _first("tower%d" % int(row[0])):
					depot.call("topple", int(row[0]), _lane(part + 0.02) - _lane(part) + _lane(part) * 0.03)
			_puffed -= get_process_delta_time()
			if _puffed <= 0.0:
				_puffed = 0.07
				depot.call("cloud", _spot + _drift + Vector3.UP * 0.5, 0.8, Vector3.UP * 0.5, 0.8, 0.0, Color(0.8, 0.93, 1.0))
		if part > 0.4 and _first("again"):
			_sound(_SWEPT % ["slide", "ogg"], 0.0, 0.85)
		return Vector2(2.75 + sin(elapsed * 15.0) * 0.4, 0.0)
	if _first("out"):
		_sound(_SFX + "MG_cannon_hit_dirt.ogg", 3.0)
		_sound(_SWEPT % ["buckets", "ogg"], 0.0, 0.8)
		if depot != null:
			depot.call("blast", _room_at + Vector3(0.0, 3.0, -34.0), 24, 2.0, Vector3.BACK * 1.2)
	# It is quiet. Then one rubber hand comes around the door and wipes where he touched it.
	var out := smoothstep(_HAND, _HAND + 0.35, elapsed) * (1.0 - smoothstep(_HAND_GONE - 0.25, _HAND_GONE, elapsed))
	_hand.visible = out > 0.01
	var wipe := sin((elapsed - _HAND) * 15.0) * smoothstep(_HAND + 0.3, _HAND + 0.5, elapsed)
	_hand.global_transform = Transform3D((Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 1.0 + wipe * 0.25)).scaled(Vector3.ONE * 1.5), _room_at + Vector3(lerpf(2.6, 5.4, out), 6.0 + wipe * 0.8, -33.6))
	for index: int in 3:
		if elapsed >= _HAND + 0.45 + index * 0.42 and _first("wipe%d" % index):
			_sound("res://assets/audio/sfx/GUI_balloon_popup.ogg", -8.0, 2.0 + index * 0.1)
			_sound(_SWEPT % ["swish", "ogg"], -5.0, 1.7)
	return Vector2(0.3, 0.0)


func _slip_shot() -> Array:
	var boom := float(_BOOM_AT[_who])
	var shake := _jolt(_SLIDES, 0.4) + _jolt(_SWEPT_OUT, 0.6) + _jolt(boom, 0.6)
	if _time < _SLIPPED - 1.7:
		return _from(16.0 - _time * 0.5, 3.0, _tall * 0.5, Vector3.UP * _tall * 0.74, 54.0, shake)
	if _time < _SLIDES:
		return _from(18.0, -5.0, 3.0, Vector3.UP * _tall * 0.5, 62.0, shake)
	if _time < _SWEPT_OUT + 0.5:
		# From high up in a corner, turning after him.
		var at := _room_at + Vector3(sin(_time * 0.3) * 3.0, 15.0, 2.0)
		var look := _spot + _drift if _time < _SWEPT_OUT else _room_at + Vector3(0.0, 4.0, -34.0)
		return [at + Vector3(sin(_time * 63.0), sin(_time * 71.0), 0.0) * shake, look.lerp(_room_at, 0.1), 62.0]
	if _time < _HAND_GONE + 0.1:
		return [_room_at + Vector3(0.5, 6.4, -14.0 - (_time - _SWEPT_OUT) * 0.9), _room_at + Vector3(2.8, 5.6, -36.0), 52.0]
	return _from(17.0 + maxf(_time - boom, 0.0) * 0.8, 2.6, 4.4, Vector3.UP * 4.0, 66.0, shake)


# The Lockout

func _vault() -> Node3D:
	return get_tree().get_first_node_in_group("lock_show") as Node3D


## Where the burst is. Everybody else goes off right where they stand.
static func ends_at(outfit: String, stands: Vector3, tree: SceneTree) -> Vector3:
	var vault := tree.get_first_node_in_group("lock_show") as Node3D if outfit == _OUTFITS.LOCKOUT else null
	return stands if vault == null else vault.call("mouth", _VAULT_BURST)


func _hide_away(elapsed: float) -> Vector2:
	var vault := _vault()
	_high = 0.0
	_lean = 0.0
	_swell = Vector3.ONE
	if vault == null:
		return Vector2(minf(elapsed, 2.75), 0.0)
	var there := _room_at - _ahead * 4.0 - _spot
	var run := clampf((elapsed - _RUNS) / (_INSIDE - _RUNS), 0.0, 1.0)
	_drift = there * run
	_spun = _toward.signed_angle_to(Vector3(there.x, 0.0, there.z), Vector3.UP) * smoothstep(_RUNS - 0.45, _RUNS - 0.1, elapsed)
	for index: int in 7:
		if elapsed >= 0.5 + index * 0.07 and _first("open%d" % index):
			vault.call("swing", index, true)
			_sound(_LOCKS % ["creak", "ogg"], -5.0, 1.0 + index * 0.12)
		# The one that is the furthest in goes first.
		if elapsed >= _SLAMS + index * 0.22 and _first("slam%d" % index):
			vault.call("swing", 6 - index, false)
		if elapsed >= _SLAMS + 0.2 + index * 0.22 and _first("bang%d" % index):
			_sound(_LOCKS % ["slam", "ogg"], -4.0 + index, 1.5 - index * 0.11)
			if index == 6:
				vault.call("shake_lock")
				vault.call("blast", vault.call("mouth", 6.0, 1.0), 14, 1.4, _ahead * 0.9)
		if elapsed >= _CLICKS + index * 0.17 and _first("click%d" % index):
			_sound(_LOCKS % ["click", "ogg"], 2.0, 0.85 + index * 0.06)
	if elapsed < _INSIDE + 0.5:
		# Short legs, big steps, and he gets smaller the closer he is to his doors.
		var step := absf(sin((elapsed - _RUNS) * 15.0)) if run > 0.0 and run < 1.0 else 0.0
		_high = step * 1.1
		_lean = sin((elapsed - _RUNS) * 15.0) * 0.12 if step > 0.0 else 0.0
		_swell = Vector3.ONE * lerpf(1.0, 0.3, smoothstep(0.62, 1.0, run))
		for index: int in 5:
			if elapsed >= _RUNS + index * 0.33 and _first("step%d" % index):
				_sound(_HIT + "Toon_bodyfall_synergy.ogg", -9.0, 1.7)
				_sound(_LOCKS % ["jingle", "ogg"], -3.0, 1.1)
		return Vector2(2.75 + sin(elapsed * 17.0) * 0.4 if elapsed >= _RUNS else elapsed, 0.0)
	# What he says now comes out of the big door.
	_drift = _room_at + _ahead * 7.0 - _spot
	_high = -_tall * 0.25
	for index: int in 3:
		if elapsed >= _TRIES + index * 0.5 and _first("try%d" % index):
			vault.call("rattle_flap")
			_sound(_SFX + "GUI_knock_3.ogg", -2.0, 1.2)
			_sound(_LOCKS % ["click", "ogg"], -4.0, 1.3)
	var fat := smoothstep(_SWELLS, float(_BOOM_AT[_who]), elapsed)
	if fat > 0.0:
		if _first("swells"):
			_sound(_LOCKS % ["swell", "ogg"], 3.0)
		var shake := sin(elapsed * 57.0) * 0.02 * fat
		vault.call("swell", Vector3(1.0 + fat * 0.16 + shake, 1.0 + fat * 0.1 - shake, 1.0 + fat * 0.16 + shake))
	return Vector2(0.3, 0.0)


## The bow of his lock is all that is left. It rolls out, goes around and around, and falls over.
func _roll_ring(since: float) -> void:
	_ring.visible = since > 0.25
	var roll := clampf((since - 0.25) / 1.0, 0.0, 1.0)
	var spin := maxf(since - 1.25, 0.0)
	var flat := smoothstep(0.55, 1.25, spin)
	var at := _room_at + _ahead * lerpf(4.0, 12.0, 1.0 - (1.0 - roll) * (1.0 - roll))
	var side := _ahead.cross(Vector3.UP)
	# While it rolls it stands on its edge. Then it turns on one spot like a coin.
	var turn := Basis(Vector3.UP, atan2(side.x, side.z) + spin * (9.0 + spin * 9.0)) * Basis(Vector3.RIGHT, -flat * PI * 0.48)
	_ring.global_transform = Transform3D(turn * Basis(Vector3.BACK, -(roll * 9.0)).scaled(Vector3.ONE * 2.1), at + Vector3.UP * lerpf(1.5, 0.3, flat))
	if roll > 0.0 and _first("rolls"):
		_sound(_LOCKS % ["jingle", "ogg"], 0.0, 0.7)
	if spin > 1.2 and _first("falls"):
		_sound(_LOCKS % ["click", "ogg"], 2.0, 0.8)


func _vault_shot() -> Array:
	var boom := float(_BOOM_AT[_who])
	var shake := _jolt(_SLAMS + 1.52, 0.5) + _jolt(boom, 0.8) + 0.12 * smoothstep(_SWELLS, boom, _time) * (1.0 if _time < boom else 0.0)
	var wobble := Vector3(sin(_time * 63.0), sin(_time * 71.0), 0.0) * shake
	var side := _ahead.cross(Vector3.UP)
	if _time < _RUNS - 0.1:
		return _from(16.0 - _time * 0.5, -3.0, _tall * 0.55, Vector3.UP * _tall * 0.74, 54.0, shake)
	if _time < _TRIES - 0.3:
		# From the side of the battle, with the whole vault in it.
		return [_room_at + _ahead * 30.0 + side * 5.0 + Vector3.UP * 9.0 + wobble, _room_at + Vector3.UP * 8.6, 50.0]
	if _time < _SWELLS:
		return [_room_at + _ahead * 21.0 - side * 3.0 + Vector3.UP * 4.4 + wobble, _room_at + _ahead * 5.0 + Vector3.UP * 4.9, 66.0]
	if _time < boom + 0.9:
		return [_room_at + _ahead * 31.0 - side * 3.0 + Vector3.UP * 6.0 + wobble, _room_at + _ahead * 4.0 + Vector3.UP * 8.4, 56.0]
	return [_room_at + _ahead * 27.5 - side * 2.0 + Vector3.UP * 7.4 + wobble, _room_at + _ahead * 9.0 + Vector3.UP * 2.6, 64.0]


# The Pressure Point

func _blow_top(elapsed: float, delta: float) -> Vector2:
	var hot := smoothstep(_WARMS, _BLOWS, elapsed)
	_high = 0.0
	_drift = Vector3.ZERO
	_lean = 0.0
	_dip = 0.0
	_puffed -= delta
	if elapsed < _BLOWS:
		# He gets bigger and bigger, and shakes more and more.
		var shake := sin(elapsed * 61.0) * 0.035 * hot
		_swell = Vector3(1.0 + hot * 0.34 + shake, 1.0 + hot * 0.1 - shake, 1.0 + hot * 0.34 + shake)
		_high = absf(sin(elapsed * 23.0)) * 0.5 * hot * hot
		if elapsed >= _WARMS + 0.9 and _first("whistle"):
			_sound(_STEAM % "whistle", 2.0, 0.92)
		if hot > 0.05 and _puffed <= 0.0:
			_puffed = lerpf(0.4, 0.07, hot)
			get_tree().call_group("steam_show", "cloud", _spot + Vector3.UP * (_tall * 1.16 + 1.2), 0.9 + hot, Vector3.UP * 1.7, 0.9)
		return Vector2(0.3 + sin(elapsed * (3.0 + hot * 22.0)) * 0.12, 0.0)
	if _first("top"):
		_sound(_SFX + "MG_cannon_hit_dirt.ogg", 4.0)
		_sound(_STEAM % "hiss", 3.0)
		get_tree().call_group("steam_show", "blast", _spot + Vector3.UP * _tall, 34, 2.4, Vector3.UP * 2.6)
	# The hat leaves through the roof.
	var gone := elapsed - _BLOWS
	_topper.visible = gone < 1.3 or elapsed >= _HAT_BACK
	_topper.scale = Vector3.ONE * 1.3 * 1.3
	if elapsed < _HAT_BACK:
		_topper.global_position = _spot + Vector3.UP * (_tall + gone * 42.0)
		_topper.rotation = Vector3(gone * 6.0, 0.0, gone * 9.0)
	else:
		var back := clampf((elapsed - _HAT_BACK) / (float(_BOOM_AT[_who]) - _HAT_BACK), 0.0, 1.0)
		_topper.rotation = Vector3(0.0, elapsed * 3.0, sin(elapsed * 9.0) * 0.14)
		_topper.global_position = _spot + _drift + Vector3.UP * lerpf(40.0, 0.7, back * back)
		if _first("falls"):
			_sound(_HIT + "incoming_whistleALT.ogg")
	if elapsed < _EMPTY:
		# A balloon that somebody let go of.
		if _first("flat"):
			_sound(_STEAM % "flat", 4.0)
		var along := gone / (_EMPTY - _BLOWS)
		var far := sin(along * PI)
		var turn := along * along * TAU * 2.6 + 0.4
		_drift = (_side * sin(turn) * 7.5 - _toward * (1.0 - cos(turn)) * 3.2) * far
		_high = far * (6.5 + sin(elapsed * 9.0) * 1.8)
		_lean = sin(turn * 1.3) * 1.1 * far
		_dip = cos(turn) * 0.8 * far
		_swell = Vector3(1.34, 1.1, 1.34).lerp(Vector3(0.8, 0.72, 0.5), along)
		if _puffed <= 0.0:
			_puffed = 0.05
			get_tree().call_group("steam_show", "cloud", _spot + _drift + Vector3.UP * (_high + 3.0), lerpf(1.5, 0.6, along), Vector3.DOWN * 0.7, 0.8)
		return Vector2(2.75 + sin(elapsed * 15.0) * 0.4, 0.0)
	var down := smoothstep(_EMPTY, _FLAT, elapsed)
	if elapsed >= _FLAT - 0.1 and _first("plop"):
		_sound(_SFX + "TT_splash2.ogg", -3.0, 0.7)
		_sound(_HIT + "Toon_bodyfall_synergy.ogg")
	var wobble := exp(-maxf(elapsed - _FLAT, 0.0) * 4.0) * sin(maxf(elapsed - _FLAT, 0.0) * 20.0) * 0.07
	_swell = Vector3(0.8, 0.72, 0.5).lerp(Vector3(1.5 + wobble, 0.07 + absf(wobble) * 0.3, 1.5 + wobble), down)
	return Vector2(0.3, 0.0)


func _top_shot() -> Array:
	var shake := _jolt(_BLOWS, 0.7) + _jolt(11.4, 0.5) + 0.1 * smoothstep(_WARMS, _BLOWS, _time) * (1.0 if _time < _BLOWS else 0.0)
	if _time < _WARMS:
		return _from(17.0 - _time * 0.5, 3.4, _tall * 0.45, Vector3.UP * _tall * 0.72, 54.0, shake)
	if _time < _BLOWS - 1.2:
		return _from(14.5, -3.2, _tall * 0.55, Vector3.UP * _tall * 0.8, 54.0, shake)
	if _time < _BLOWS + 0.5:
		return _from(14.0, 2.6, 3.0, Vector3.UP * _tall * 0.8, 74.0, shake)
	if _time < _EMPTY:
		return _from(19.0, -2.0, 7.0, _drift * 0.5 + Vector3.UP * (4.0 + _high * 0.45), 72.0, shake)
	if _time < _HAT_BACK:
		return _from(15.0, 2.4, 7.0, Vector3.UP * 0.9, 54.0, shake)
	return _from(17.0 + maxf(_time - 11.4, 0.0) * 0.7, 2.6, 4.4, Vector3.UP * 4.0, 68.0, shake)


# The camera

## [camera, what it looks at, how wide]
func shot() -> Array:
	if _who == _OUTFITS.CRITIC:
		return _bow_shot()
	if _who == _OUTFITS.AUDITOR:
		return _sheep_shot()
	if _who == _OUTFITS.LAWBOT:
		return _freeze_shot()
	if _who == _OUTFITS.MANAGER:
		return _saw_shot()
	if _who == _OUTFITS.MASTERMIND:
		return _corn_shot()
	if _who == _OUTFITS.BLANKET:
		return _laugh_shot()
	if _who == _OUTFITS.PRESSURE:
		return _top_shot()
	if _who == _OUTFITS.SWEEP:
		return _slip_shot()
	if _who == _OUTFITS.LOCKOUT:
		return _vault_shot()
	return _dig_shot() if _who == _OUTFITS.GROUNDBREAKER else _tick_shot()


func _dig_shot() -> Array:
	var shake := 0.1 * smoothstep(0.7, _OPENS, _time) * (1.0 - smoothstep(_OPENS + 0.3, _OPENS + 0.8, _time))
	shake += _jolt(_BALL_HITS, 0.55) + _jolt(7.5, 0.5) + _jolt(_LANDS, 0.18)
	if _time < _OPENS + 0.5:
		return _from(9.4 - _time * 0.6, 2.4, 2.8, Vector3.UP * _tall * 0.66, 66.0, shake)
	if _time < _DROPS + 0.08:
		return _from(10.5, -3.2, 3.6, Vector3.UP * _tall * 0.52, 72.0, shake)
	if _time < _LANDS + 0.25:
		# Straight down after him.
		return _from(3.0, 0.0, 15.0, Vector3.ZERO, 58.0, shake)
	if _time < _BALL_FROM - 0.35:
		return _from(7.2 - (_time - _LANDS) * 0.4, 0.8, 4.6, Vector3.UP * 1.6, 60.0, shake)
	return _from(13.0 + maxf(_time - 7.5, 0.0) * 0.6, 3.6, 3.6, Vector3.UP * 4.2, 76.0, shake)


func _tick_shot() -> Array:
	var shake := _jolt(8.5, 0.5)
	var chest := Vector3.UP * _tall * 0.62
	if _time < _SWINGS:
		return _from(9.0 - _time * 0.5, -2.6, 1.7, Vector3.UP * _tall * 0.68, 66.0, shake)
	if _time < _WHIRLS:
		# It sways along with him, a little late.
		var sway := sin(_swung - 0.5) * 0.9
		return _from(9.6 - (_time - _SWINGS) * 0.35, sway, 3.0, chest + _side * sway * 0.4, 80.0, shake)
	if _time < _STOPS:
		return _from(10.5, 3.0, 2.2, chest, 72.0, 0.08)
	if _time < 8.5:
		# Closer and closer, while nothing at all happens.
		return _from(8.4 - (_time - _STOPS) * 2.0, 0.0, 3.6, Vector3.UP * _tall * 0.6, 60.0, shake)
	return _from(13.0 + (_time - 8.5) * 0.6, -3.2, 3.8, Vector3.UP * 4.4, 76.0, shake)


func _from(ahead: float, beside: float, up: float, look: Vector3, fov: float, shake: float) -> Array:
	var at := _spot + _toward * ahead + _side * beside + Vector3.UP * up
	at += Vector3(sin(_time * 63.0), sin(_time * 71.0), sin(_time * 57.0)) * shake
	return [at, _spot + look, fov]


func _jolt(when: float, how: float) -> float:
	return exp(-(_time - when) * 5.0) * how if _time >= when else 0.0


# Small helpers

func _first(id: String) -> bool:
	if _said.has(id):
		return false
	_said[id] = true
	return true


func _prop(path: String) -> Node3D:
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.visible = false
	add_child(node)
	return node


func _paint(node: Node3D, tint: Color) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for part: Node in node.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).material_overlay = null
		(part as MeshInstance3D).material_override = paint


func _sound(path: String, volume := 0.0, pitch := 1.0) -> void:
	var player := ToonAudio.effect_player()
	player.stream = load(path) as AudioStream
	player.volume_db = volume
	player.pitch_scale = pitch
	get_parent().add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
