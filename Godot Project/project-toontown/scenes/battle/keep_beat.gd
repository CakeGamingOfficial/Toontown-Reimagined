extends RefCounted

## The Metronome's two moves. The server runs the rules on the fight's own Cog rows, the way
## groundwork.gd does, so everyone sees the same numbers.
##
## Keep the beat: he remembers the last gag track each Toon used. The same track two rounds
## in a row does half damage to him.
##
## Double time: at half health he speeds up. Every third round he plays a loud note that hits
## every Toon instead of his own attack, and he counts it in at the end of the round before.
## Enough damage in that round makes him miss the beat, and so does luring or freezing him.
##
## A Cog row keeps "jokes" (the last track of each Toon, by id), "double", "count" (rounds
## until the note, and 1 is this round) and "need" (the damage that stops it).

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const _SCALE := preload("res://scenes/buildings/boss_scale.gd")
const HALF := 0.5
const EVERY := 3
## The first note comes sooner, so a Toon always sees one.
const FIRST := 2
## What the note does to each Toon is this and one more for every Toon in the fight.
const NOTE_DAMAGE := 11
## How much damage each Toon has to do to make him miss the beat.
const NEED_EACH := 16
## The names that come up at the top of the screen, like those of his other attacks.
const DOUBLE_NAME := "Double Time!"
const COUNT_NAME := "Count In!"
const LOUD_NAME := "Loud Note!"
const OFF_NAME := "Off the Beat!"
const DOUBLE_SECONDS := 4.6
const COUNT_SECONDS := 3.6
const LOUD_SECONDS := 4.6
const OFF_SECONDS := 3.6
const HIT_AT := 2.1
const PLUM := Color(0.62, 0.3, 0.72)
const RED := Color(0.95, 0.25, 0.2)
const KINDS: Array[String] = ["double", "count_in", "loud", "off_beat"]
const _SPEAKER := "res://assets/buildings/boss/loud_speaker.glb"
const _NOTE := "res://assets/buildings/boss/loud_note.glb"
## Where the two speakers stand: this far to each side of him, and this far behind him.
const _SPEAKER_SIDE := 6.5
const _SPEAKER_BACK := 6.0


static func is_keeper(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.METRONOME


static func keeper(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_keeper(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


# The rules

## The track this Toon used on him last, or -1.
static func heard(cog: Dictionary, toon_id: int) -> int:
	return int((cog.get("jokes", {}) as Dictionary).get(str(toon_id), -1))


static func is_old(cog: Dictionary, track: int, toon_id: int) -> bool:
	return track >= 0 and is_keeper(cog) and heard(cog, toon_id) == track


## What is left of a Toon's hit on him.
static func cut(cog: Dictionary, damage: int, track: int, toon_id: int) -> int:
	if damage <= 0 or not is_old(cog, track, toon_id):
		return damage
	return maxi(ceili(float(damage) * HALF), 1)


static func _held(boss: Dictionary) -> bool:
	return bool(boss.get("lured", false)) or int(boss.get("frozen", 0)) > 0


## Whether this is the round of the loud note, so he does not use his own attack.
static func plays(cog: Dictionary) -> bool:
	return is_keeper(cog) and bool(cog.get("double", false)) and int(cog.get("count", 0)) == 1


## Whether the Toons did enough damage this round to stop the note.
static func missed_beat(cog: Dictionary) -> bool:
	return int(cog.get("was", 0)) - int(cog.get("hp", 0)) >= int(cog.get("need", 1))


static func note_damage(cog: Dictionary, toons: int) -> int:
	return _SCALE.hit(cog, NOTE_DAMAGE + clampi(toons, 1, 4))


static func _standing(fight: Dictionary) -> int:
	var count := 0
	for toon: Dictionary in fight.get("toons", []):
		if int(toon.get("hp", 0)) > 0 and not bool(toon.get("running", false)):
			count += 1
	return count


static func end_round(fight: Dictionary, beats: Array) -> void:
	var boss := keeper(fight)
	if boss.is_empty():
		return
	_remember(fight, boss)
	if _standing(fight) == 0:
		return
	if not bool(boss.get("double", false)):
		if int(boss["hp"]) * 2 <= int(boss.get("max_hp", 1)) and not _held(boss):
			_speed_up(boss, beats)
		return
	var count := int(boss.get("count", EVERY))
	if count <= 1:
		# He played it, missed it, or was lured at the time.
		boss["count"] = EVERY
		return
	if count == 2 and _held(boss):
		return
	boss["count"] = count - 1
	if count == 2:
		_count_in(fight, boss, beats)


static func _remember(fight: Dictionary, boss: Dictionary) -> void:
	var jokes: Dictionary = (boss.get("jokes", {}) as Dictionary).duplicate()
	for pick: Dictionary in fight.get("choices", []):
		var track := int(pick.get("track", -1))
		if track >= 0 and track < ToonLoadout.TRACK_COUNT:
			jokes[str(int(pick.get("id", 0)))] = track
	boss["jokes"] = jokes


static func _beat(boss: Dictionary, kind: String, move: String, text: String, said: String) -> Dictionary:
	return {
		"text": text, "attack": move, "kind": kind, "cog": int(boss.get("id", 0)), "toon": 0,
		"hit": true, "damage": 0, "said": _SCENES.any_line(boss, said),
	}


static func _speed_up(boss: Dictionary, beats: Array) -> void:
	boss["double"] = true
	boss["count"] = FIRST
	var beat := _beat(boss, "double", DOUBLE_NAME, "%s switched to double time!" % String(boss.get("name", "The Metronome")), "speeds")
	beat["banner"] = "He's speeding up!"
	beats.append(beat)


static func _count_in(fight: Dictionary, boss: Dictionary, beats: Array) -> void:
	boss["need"] = _SCALE.need(boss, NEED_EACH * maxi(_standing(fight), 1))
	var beat := _beat(boss, "count_in", COUNT_NAME, "%s is counting in a loud note!" % String(boss.get("name", "The Metronome")), "counts")
	beat["banner"] = "A loud note is coming next round!"
	beats.append(beat)


## The beat of the round he plays in. street_fights.gd adds the Toons it hits.
static func play(boss: Dictionary) -> Dictionary:
	if missed_beat(boss):
		var off := _beat(boss, "off_beat", OFF_NAME, "%s missed the beat!" % String(boss.get("name", "The Metronome")), "misses")
		off["banner"] = "You threw him off the beat!"
		return off
	return _beat(boss, "loud", LOUD_NAME, "", "plays")


# The words

## me is the Toon who reads it.
static func notice(fight: Dictionary, me: int) -> String:
	var boss := keeper(fight)
	if boss.is_empty():
		return ""
	if plays(boss):
		if _held(boss):
			return "He can't play his loud note now!"
		return "Do %d damage together to stop his loud note!" % int(boss.get("need", 1))
	var track := heard(boss, me)
	if track < 0:
		return "Don't use the same track twice in a row!"
	return "He remembers %s! Use another track!" % ToonLoadout.TRACK_NAMES[track]


static func notice_look(fight: Dictionary) -> Dictionary:
	return {"kind": "loud"} if plays(keeper(fight)) else {"kind": "jokes"}


## What he says as a round starts.
static func line(cog: Dictionary, round_number: int) -> String:
	if int(cog.get("hp", 0)) <= 0 or _held(cog):
		return ""
	var what := "ready" if plays(cog) else ("bored" if not (cog.get("jokes", {}) as Dictionary).is_empty() and round_number % 2 == 0 else "")
	if what == "":
		return ""
	var lines: Array = _SCENES.of(cog)[what]
	return String(lines[(round_number + int(cog.get("id", 0))) % lines.size()])


# How it looks

static func arm_of(cog: Node3D) -> Node3D:
	return cog.find_child("TickingArm", true, false) as Node3D


## His arm goes faster, and two speakers stand behind him from the half of the fight on.
## ahead points at the Toons, and at is his place in the line.
static func show_tempo(cog: Node3D, fast: bool, at: Vector3, ahead: Vector3) -> void:
	if bool(cog.get_meta("in_tempo", false)) == fast:
		return
	cog.set_meta("in_tempo", fast)
	var arm := arm_of(cog)
	if arm != null:
		arm.set("fast", fast)
	var old := cog.get_node_or_null("LoudSpeakers") as Node3D
	if old != null:
		old.name = "SpeakersGone"
		var sink := old.create_tween()
		sink.tween_property(old, "scale", Vector3(1.0, 0.02, 1.0), 0.4)
		sink.tween_callback(old.queue_free)
	if not fast:
		return
	var pair := Node3D.new()
	pair.name = "LoudSpeakers"
	pair.top_level = true
	cog.add_child(pair)
	var front := Vector3(ahead.x, 0.0, ahead.z).normalized()
	pair.global_transform = Transform3D(Basis(Vector3.UP, atan2(front.x, front.z)), at - front * _SPEAKER_BACK)
	for side: float in [-1.0, 1.0]:
		var speaker := (load(_SPEAKER) as PackedScene).instantiate() as Node3D
		pair.add_child(speaker)
		speaker.position = Vector3(side * _SPEAKER_SIDE, 0.0, 0.0)
		speaker.rotation.y = -side * 0.2
		speaker.scale = Vector3(1.0, 0.02, 1.0)
		var rise := speaker.create_tween()
		rise.tween_property(speaker, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.25 + maxf(side, 0.0) * 0.3)


## The speakers jump with the sound. how is from 0 to 1.
static func thump(cog: Node3D, how: float) -> void:
	var pair := cog.get_node_or_null("LoudSpeakers") as Node3D
	if pair != null:
		pair.scale = Vector3(1.0 + how * 0.12, 1.0 - how * 0.1, 1.0 + how * 0.12)


## The loud note on its way: rings of sound that grow as they go, with music notes in them.
static func make_wave(host: Node, from: Vector3, to: Vector3) -> Node3D:
	var wave := Node3D.new()
	wave.name = "LoudWave"
	host.add_child(wave)
	wave.look_at_from_position(from, to, Vector3.UP)
	wave.set_meta("far", from.distance_to(to))
	for index: int in 4:
		var ring := MeshInstance3D.new()
		var shape := TorusMesh.new()
		shape.inner_radius = 0.9
		shape.outer_radius = 1.0
		shape.rings = 40
		shape.ring_segments = 8
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color(1.0, 0.86, 0.35) if index % 2 == 0 else Color(0.92, 0.5, 1.0)
		shape.material = paint
		ring.mesh = shape
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.rotation.x = PI * 0.5
		wave.add_child(ring)
	for _index: int in 6:
		var note := (load(_NOTE) as PackedScene).instantiate() as Node3D
		wave.add_child(note)
	return wave


static func move_wave(wave: Node3D, since: float) -> void:
	var far := float(wave.get_meta("far", 20.0))
	for index: int in 4:
		var ring := wave.get_child(index) as MeshInstance3D
		var along := (since - index * 0.16) / 0.75
		ring.visible = along > 0.0 and along < 1.6
		ring.position = Vector3(0.0, 0.0, -far * along)
		ring.scale = Vector3.ONE * (1.2 + maxf(along, 0.0) * 5.0)
		((ring.mesh as TorusMesh).material as StandardMaterial3D).albedo_color.a = clampf((1.6 - along) * 1.6, 0.0, 0.8)
	for index: int in 6:
		var note := wave.get_child(4 + index) as Node3D
		var along := (since - index * 0.09) / 0.8
		var around := index * TAU / 6.0 + since * 1.5
		var wide := 0.8 + maxf(along, 0.0) * 3.4
		note.visible = along > 0.0 and along < 1.5
		note.position = Vector3(cos(around) * wide, sin(around) * wide * 0.55, -far * along)
		note.rotation = Vector3(0.0, PI + sin(since * 9.0 + index) * 0.5, sin(since * 11.0 + index * 2.0) * 0.4)
		note.scale = Vector3.ONE * (0.55 + 0.1 * (index % 3)) * clampf((1.5 - along) * 4.0, 0.01, 1.0)
