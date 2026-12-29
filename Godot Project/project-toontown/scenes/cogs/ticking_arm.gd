extends Node3D

## The arm of a metronome. It swings to one side, ticks, and swings to the other. The boss
## has one on his head, and a giant one stands on the roof of his studio.

const _TICK := "res://assets/audio/sfx/tick_counter.ogg"
const REACH := 0.44
## Swings in a second, and how many when he is in double time.
const SLOW := 1.15
const FAST := 2.6

var fast := false
## Runs wild after he has missed the beat.
var wild := false
## How many seconds one swing takes, for an arm that keeps its own time.
var seconds := 0.0
## The way the arm points out of its dial. The boss's head has +Z there, and a shop -Y.
var out := Vector3.BACK
var lean := 0.0

var _phase := 0.0
var _side := 1
var _voice: AudioStreamPlayer3D


## Gives the arm a tick that can only be heard close by.
func add_voice(far: float, volume: float) -> void:
	_voice = ToonAudio.effect_3d()
	_voice.stream = ToonAudio.stream(_TICK)
	_voice.max_distance = far
	_voice.unit_size = far * 0.25
	_voice.volume_db = volume
	add_child(_voice)


func _process(delta: float) -> void:
	var rate := 1.0 / seconds if seconds > 0.0 else (FAST if fast else SLOW)
	_phase = fposmod(_phase + delta * rate * PI, TAU)
	var turn := sin(_phase) * REACH
	if wild:
		turn = sin(_phase * 5.0) * 1.1 + sin(_phase * 13.0) * 0.4
	basis = Basis(Vector3.RIGHT, lean) * Basis(out, turn)
	var side := 1 if cos(_phase) > 0.0 else -1
	if side == _side:
		return
	_side = side
	if _voice != null and not wild:
		_voice.pitch_scale = 1.0 if side > 0 else 0.8
		_voice.play()
