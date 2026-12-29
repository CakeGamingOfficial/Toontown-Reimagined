extends Node

## The sounds of a round. enterPlayback works out when each one starts from the
## recording: the club, the ball rattling into the cup, and the crowd holding
## its breath. handleBallHitNonGrass adds a knock for every wall.

const _FOLDER := "res://assets/minigolf/audio/"
const _HIT := "Golf_Hit_Ball"
const _IN := "Golf_Ball_Goes_In_Start"
const _RATTLE := "Golf_Ball_Goes_In_Loop"
const _REST := "Golf_Ball_Rest_In_Cup"
const _BUILD_UP := "Golf_Crowd_Buildup"
const _CHEER := "Golf_Crowd_Applause"
const _GROAN := "Golf_Crowd_Miss"
const _NAMES: PackedStringArray = [
	_HIT, _IN, _RATTLE, _REST, _BUILD_UP, _CHEER, _GROAN,
	"Golf_Hole_In_One", "Golf_Sad_Noise_Kicked_Off_Hole",
	"Golf_Hit_Barrier_1", "Golf_Hit_Barrier_2", "Golf_Hit_Barrier_3",
]
## One for each kind of thing golf_ball_roll.gd can bump.
const _KNOCKS := {
	MiniGolfRules.ROLL.HARD: "Golf_Hit_Barrier_3",
	MiniGolfRules.ROLL.BLOCK: "Golf_Hit_Barrier_2",
	MiniGolfRules.ROLL.MILL: "Golf_Hit_Barrier_1",
}
const _MUSIC := "GZ_PlayGolf"
const _MUSIC_VOLUME := 0.9

var _players: Dictionary = {}
var _shot := -1
var _planned := false
## Sounds still to come: when, which, how far in to start, and when to stop.
var _plan: Array[Dictionary] = []


func _ready() -> void:
	for sound: String in _NAMES:
		_players[sound] = _player(sound)
	var music := _player(_MUSIC)
	var tune := music.stream.duplicate() as AudioStreamOggVorbis
	tune.loop = true
	music.stream = tune
	music.volume_db = linear_to_db(_MUSIC_VOLUME)
	if AudioServer.get_bus_index("Music") >= 0:
		music.bus = "Music"
	music.play()


func _player(sound: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(_FOLDER + sound + ".ogg") as AudioStream
	add_child(player)
	return player


func play(sound: String, from := 0.0) -> void:
	(_players[sound] as AudioStreamPlayer).play(maxf(from, 0.0))


func _length(sound: String) -> float:
	return (_players[sound] as AudioStreamPlayer).stream.get_length()


## age is how long the swing has been going, or -1 when nobody is swinging.
func follow(age: float, shot_number: int, shot: Dictionary) -> void:
	if age < 0.0:
		return
	if shot_number != _shot:
		_shot = shot_number
		_planned = false
		_plan.clear()
		_add(MiniGolfRules.ROLL.CONTACT, _HIT)
	if not _planned and not shot.is_empty():
		_planned = true
		_plan_shot(shot)
	for index: int in range(_plan.size() - 1, -1, -1):
		var next := _plan[index]
		if age < float(next["at"]):
			continue
		_plan.remove_at(index)
		var player: AudioStreamPlayer = _players[next["sound"]]
		if bool(next["stop"]):
			player.stop()
		elif not (bool(next["once"]) and player.playing):
			player.play(maxf(float(next["from"]), 0.0))


func _add(at: float, sound: String, from := 0.0, once := false, stop := false) -> void:
	_plan.append({"at": at, "sound": sound, "from": from, "once": once, "stop": stop})


func _plan_shot(shot: Dictionary) -> void:
	var contact := MiniGolfRules.ROLL.CONTACT
	var bumps: PackedFloat32Array = shot["bumps"]
	for index: int in range(0, bumps.size() - 1, 2):
		var kind := int(bumps[index + 1])
		if _KNOCKS.has(kind):
			_add(contact + bumps[index], _KNOCKS[kind], 0.0, true)
	var sunk := bool(shot["in"])
	var first := float(shot["first"])
	if sunk:
		_plan_rattle(contact + first, contact + float(shot["time"]))
	if not sunk and first <= 0.0:
		return
	var gasp := _length(_BUILD_UP)
	var start := contact + first - gasp
	_add(maxf(start, 0.0), _BUILD_UP, maxf(-start, 0.0))
	_add(maxf(start, 0.0) + gasp - maxf(-start, 0.0), _CHEER if sunk else _GROAN)


## The ball drops, rolls round the cup for as long as it takes, and settles.
func _plan_rattle(first: float, end: float) -> void:
	var rest := end - _length(_REST)
	if first >= rest:
		_add(first, _REST, _length(_REST) - (end - first))
		return
	var drop := _length(_IN)
	if drop >= rest - first:
		_add(first, _IN, drop - (rest - first))
		_add(rest, _REST)
		return
	_add(first, _IN)
	var again := first + drop
	while again < rest:
		_add(again, _RATTLE)
		again += maxf(_length(_RATTLE), 0.1)
	_add(rest, _RATTLE, 0.0, false, true)
	_add(rest, _REST)
