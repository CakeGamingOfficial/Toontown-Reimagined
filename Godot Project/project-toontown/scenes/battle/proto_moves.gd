class_name ProtoMoves
extends RefCounted
## The Protobots' own attacks. gag_movie.gd plays them from these rows.
##
## span      how long the attack runs
## hit/dodge the toon's clip and when it starts
## splices   the hit clip cut into pieces, in gag_movie's row format
## cues      [delay, sound], plus true when it only plays on a hit
## props     held in a hand, [prop, joint, position, turn, size, thrown]
## flight    when a thrown prop leaves the hand and how long it flies
## tumble    turns a second for a thrown prop
## cards     flat particles. on is "cog" or "toon"
## stage     a prop placed by itself. on is "toon", "head", "beam", "path", "shot" or "print"
##           a beam goes to the chest, or to "aim" (side, up, toward the Cog) from the
##           toon's feet. "wave" is [how far, how fast, where in the swing] it sweeps.
##           "dance" is [across, up, how fast] a card wanders. "print" is a picture
##           drawn on the floor that gets up at "flip" and bonks the toon.
## cross     [from, until] the toon looks at the end of its own nose
## tint      a color the toon turns, and how strongly over time
## shake     [from, until, strength] for the camera

const _R := "joint_Rhold"
const _L := "joint_Lhold"
const _W := Color(1, 1, 1, 1)

## What every v3.0 Cog fights with on its last life. Read like a row of attack_tables.json.
const LASER := {"base": 7, "attacks": [
	{"name": "Laser Focus!", "key": "LaserFocus", "anim": "glower", "group": false, "hp": [12, 15, 19, 22, 26], "acc": [65, 70, 75, 80, 85], "freq": [30, 30, 30, 30, 30]},
	{"name": "Point Taken!", "key": "PointTaken", "anim": "finger-wag", "group": false, "hp": [10, 13, 16, 19, 22], "acc": [65, 70, 75, 80, 85], "freq": [25, 25, 25, 25, 25]},
	{"name": "Laser Printer!", "key": "LaserPrinter", "anim": "pen-squirt", "group": false, "hp": [11, 14, 17, 20, 24], "acc": [65, 70, 75, 80, 85], "freq": [25, 25, 25, 25, 25]},
	{"name": "Light Show!", "key": "LightShow", "anim": "magic2", "group": true, "hp": [10, 12, 15, 17, 20], "acc": [50, 55, 60, 65, 70], "freq": [20, 20, 20, 20, 20]},
]}
const _BEAM := Color(0.15, 0.55, 1.0, 0.45)
const _CORE := Color(0.92, 0.99, 1.0, 0.95)
const _RED := Color(1.0, 0.1, 0.08, 0.9)

const MOVES := {
	# A v3.0 Cog on its last life
	"Laser Focus!": {
		"span": 5.4, "hit": ["slip-backward", 2.35], "dodge": ["sidestep-left", 1.5],
		"cues": [[0.9, "SA_glower_power.ogg"], [2.25, "res://assets/cog_hq/audio/LB_laser_beam_on_2.ogg"], [2.4, "SA_canned_impact_only.ogg", true]],
		"shake": [2.3, 2.9, 0.25],
		"stage": [
			{"prop": "glare-beam", "on": "beam", "from": 2.25, "until": 3.2, "size": 2.4, "color": _BEAM, "grow": [[2.25, 0.2], [2.4, 1.2], [2.9, 1.0], [3.2, 0.05]]},
			{"prop": "glare-beam", "on": "beam", "from": 2.25, "until": 3.2, "size": 0.9, "color": _CORE, "grow": [[2.25, 0.2], [2.4, 1.2], [2.9, 1.0], [3.2, 0.05]]},
		],
		"cards": [
			{"on": "cog", "file": "soft-dot", "tint": Color(0.45, 0.8, 1.0, 1.0), "at": Vector3(0, 0.92, -0.6), "speed": 1.4, "life": 0.5, "count": 46, "size": 0.4, "start": 0.7, "dur": 1.6, "spread": 180.0},
			{"on": "toon", "file": "", "tint": Color(0.6, 0.9, 1.0, 1.0), "at": Vector3(0, 2.4, 0), "speed": 6.0, "life": 0.6, "count": 50, "size": 0.45, "start": 2.35, "dur": 0.7, "spread": 180.0, "gravity": -4.0},
		],
		"tint": [Color(0.55, 0.85, 1.0), [[2.35, 0.0], [2.45, 0.85], [3.0, 0.7], [4.2, 0.0]]],
	},
	"Point Taken!": {
		"span": 6.0, "hit": ["conked", 3.35], "dodge": ["duck", 2.7],
		"cues": [[1.2, "SA_finger_wag.ogg"], [3.25, "res://assets/cog_hq/audio/LB_laser_beam_on_2.ogg"], [3.35, "SA_canned_impact_only.ogg", true]],
		"cross": [2.0, 3.35],
		"stage": [
			{"card": "soft-dot", "on": "head", "at": Vector3(0, 0.15, 1.15), "from": 1.1, "until": 3.3, "size": 1.0, "tint": Color(1.0, 0.05, 0.03), "dance": [0.9, 0.8, 5.0], "settle": 2.0},
			{"prop": "glare-beam", "on": "beam", "from": 3.25, "until": 3.75, "size": 1.5, "color": _RED, "aim": Vector3(0, 3.0, 0.3)},
			{"prop": "glare-beam", "on": "beam", "from": 3.25, "until": 3.75, "size": 0.6, "color": _CORE, "aim": Vector3(0, 3.0, 0.3)},
		],
		"cards": [{"on": "toon", "file": "", "tint": Color(1.0, 0.55, 0.3, 1.0), "at": Vector3(0, 3.0, 0), "speed": 5.0, "life": 0.5, "count": 34, "size": 0.4, "start": 3.35, "dur": 0.4, "spread": 180.0, "gravity": -5.0}],
		"tint": [Color(0.25, 0.2, 0.22), [[3.35, 0.0], [3.5, 0.75], [4.6, 0.75], [5.6, 0.0]]],
	},
	"Laser Printer!": {
		"span": 6.4, "hit": ["conked", 3.55], "dodge": ["sidestep-left", 2.7],
		"cues": [[1.3, "SA_fountain_pen.ogg"], [1.3, "res://assets/cog_hq/audio/LB_laser_beam_on_2.ogg"], [3.55, "SA_hardball_impact_only.ogg", true]],
		"stage": [
			{"card": "toon-print", "on": "print", "from": 1.3, "until": 5.2, "size": 1.0, "drawn": [[1.3, 0.0], [2.9, 1.0]], "flip": [[3.05, 0.0], [3.55, 84.0], [3.75, 70.0], [4.6, 70.0], [5.1, 0.0]]},
			{"prop": "glare-beam", "on": "beam", "from": 1.3, "until": 2.9, "size": 0.9, "color": _BEAM, "print": true, "wave": [1.1, 17.0, 0.0]},
			{"prop": "glare-beam", "on": "beam", "from": 1.3, "until": 2.9, "size": 0.35, "color": _CORE, "print": true, "wave": [1.1, 17.0, 0.0]},
		],
		"cards": [{"on": "toon", "file": "", "tint": Color(0.6, 0.9, 1.0, 1.0), "at": Vector3(0, 2.8, 0), "speed": 5.0, "life": 0.5, "count": 34, "size": 0.45, "start": 3.55, "dur": 0.4, "spread": 180.0}],
	},
	"Light Show!": {
		"span": 6.0, "hit": ["cringe", 2.6], "dodge": ["duck", 1.8],
		"splices": [
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.8},
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.0},
		],
		"cues": [[1.4, "SA_razzle_dazzle.ogg"], [1.6, "res://assets/cog_hq/audio/LB_laser_beam_on_2.ogg"]],
		"stage": [
			{"prop": "glare-beam", "on": "beam", "from": 1.5, "until": 4.0, "size": 1.2, "color": Color(0.1, 0.45, 1.0, 0.5), "aim": Vector3(0, 2.6, 0), "wave": [4.5, 4.2, 0.0]},
			{"prop": "glare-beam", "on": "beam", "from": 1.6, "until": 4.0, "size": 1.0, "color": Color(0.35, 1.0, 1.0, 0.5), "aim": Vector3(0, 3.4, 0), "wave": [4.5, 5.1, 2.1]},
			{"prop": "glare-beam", "on": "beam", "from": 1.7, "until": 4.0, "size": 0.8, "color": Color(0.95, 0.98, 1.0, 0.6), "aim": Vector3(0, 1.6, 0), "wave": [4.5, 6.0, 4.2]},
		],
		"cards": [
			{"on": "cog", "file": "soft-dot", "tint": Color(0.5, 0.85, 1.0, 0.9), "at": Vector3(0, 0.9, 0), "speed": 4.5, "life": 0.7, "count": 44, "size": 0.35, "start": 1.3, "dur": 2.6, "spread": 180.0},
			{"on": "toon", "file": "", "tint": Color(0.6, 0.95, 1.0, 1.0), "at": Vector3(0, 2.3, 0), "speed": 3.5, "life": 0.5, "count": 30, "size": 0.4, "start": 2.6, "dur": 1.4, "spread": 180.0},
		],
		"tint": [Color(0.4, 0.75, 1.0), [[2.6, 0.0], [2.7, 0.7], [2.95, 0.15], [3.2, 0.7], [3.45, 0.15], [3.7, 0.7], [4.6, 0.0]]],
	},
	# Rough Draft
	"Scribble!": {
		"span": 5.0, "hit": ["conked", 2.1], "dodge": ["duck", 0.6],
		"cues": [[1.6, "SA_fountain_pen.ogg"]],
		"props": [["pen", _R, Vector3.ZERO, Vector3.ZERO, Vector3(1.5, 1.5, 1.5), false]],
		"cards": [
			{"on": "cog", "file": "scribble", "tint": _W, "at": Vector3(0, 0.66, -2.2), "speed": 9.0, "life": 0.95, "count": 16, "size": 0.7, "start": 1.6, "dur": 0.8, "spread": 7.0},
			{"on": "toon", "file": "scribble", "tint": _W, "at": Vector3(0, 2.0, 0), "speed": 0.5, "life": 1.0, "count": 9, "size": 1.0, "start": 2.1, "dur": 1.6, "spread": 180.0},
		],
		"tint": [Color(0.45, 0.46, 0.5), [[2.1, 0.0], [2.4, 0.6], [3.7, 0.6], [4.6, 0.0]]],
	},
	"Paper Cut!": {
		"span": 5.2, "hit": ["cringe", 3.35], "dodge": ["sidestep-left", 2.7],
		"cues": [[2.9, "SA_pink_slip.ogg"]],
		"props": [["notebook-page", _R, Vector3(0.0, 0.3, -0.4), Vector3(0, 90, 0), Vector3(1.2, 1.2, 1.2), true]],
		"flight": [3.03, 0.4], "tumble": 2.5,
		"cards": [{"on": "toon", "file": "paper-strip", "tint": _W, "at": Vector3(0, 2.4, 0), "speed": 3.5, "life": 0.8, "count": 18, "size": 0.7, "start": 3.35, "dur": 0.35, "spread": 180.0, "gravity": -5.0}],
	},
	"Start Over!": {
		"span": 6.4, "hit": ["conked", 4.2], "dodge": ["sidestep-left", 3.3],
		"cues": [[3.4, "SA_shred.ogg"]],
		"props": [
			["shredder", _L, Vector3(0.0, -0.12, -0.34), Vector3(-90.0, -53.77, 0.0), Vector3(4.81, 4.81, 4.81), false],
			["shredder-paper", _R, Vector3(0.59, -0.31, 0.81), Vector3(79.224, 32.576, -179.449), Vector3.ONE, false],
		],
		"cards": [
			{"on": "cog", "file": "paper-strip", "tint": _W, "at": Vector3(0, 0.5, -1.8), "speed": 9.0, "life": 1.1, "count": 60, "size": 0.8, "start": 3.5, "dur": 1.5, "spread": 14.0},
			{"on": "toon", "file": "paper-strip", "tint": _W, "at": Vector3(0, 3.4, 0), "speed": 2.0, "life": 1.2, "count": 24, "size": 0.7, "start": 4.3, "dur": 1.0, "spread": 120.0, "gravity": -4.0},
		],
	},
	# Test Dummy
	"Air Bag!": {
		"span": 6.0, "hit": ["slip-backward", 3.0], "dodge": ["sidestep-left", 2.3],
		"cues": [[2.95, "SA_hardball_impact_only.ogg"], [3.0, "SA_hot_air.ogg"]],
		"stage": [{"prop": "air-bag", "on": "toon", "at": Vector3(0, 2.3, 1.5), "until": 5.0, "size": 1.0, "grow": [[2.85, 0.02], [3.0, 1.9], [3.15, 1.55], [4.2, 1.5], [4.9, 0.02]]}],
		"cards": [{"on": "toon", "file": "soft-dot", "tint": Color(1, 1, 1, 0.7), "at": Vector3(0, 2.2, 0), "speed": 5.0, "life": 0.7, "count": 30, "size": 0.35, "start": 2.95, "dur": 0.35, "spread": 180.0}],
	},
	"Fender Bender!": {
		"span": 5.8, "hit": ["conked", 3.5], "dodge": ["sidestep-left", 2.7],
		"cues": [[2.9, "SA_powertie_throw.ogg"], [3.5, "SA_canned_impact_only.ogg", true]],
		"props": [["bent-bumper", _R, Vector3(0.0, 0.2, -0.5), Vector3(0, 90, 0), Vector3(1.6, 1.6, 1.6), true]],
		"flight": [3.03, 0.5], "tumble": 1.4,
		"cards": [{"on": "toon", "file": "", "tint": Color(1.0, 0.8, 0.25, 1.0), "at": Vector3(0, 2.7, 0), "speed": 6.0, "life": 0.5, "count": 34, "size": 0.45, "start": 3.5, "dur": 0.35, "spread": 180.0, "gravity": -6.0}],
	},
	"Crash Test!": {
		"span": 5.4, "hit": ["slip-forward", 2.45], "dodge": ["jump", 1.9],
		"cues": [[2.35, "SA_canned_impact_only.ogg"], [2.35, "SA_tremor.ogg"]],
		"shake": [2.35, 3.3, 0.35],
		"cards": [
			{"on": "cog", "file": "soft-dot", "tint": Color(0.85, 0.76, 0.6, 0.8), "at": Vector3(0, 0.05, -0.6), "speed": 8.0, "life": 0.8, "count": 70, "size": 0.7, "start": 2.35, "dur": 0.4, "spread": 85.0, "dir": Vector3.UP, "gravity": -9.0},
			{"on": "toon", "file": "soft-dot", "tint": Color(0.85, 0.76, 0.6, 0.8), "at": Vector3(0, 0.3, 0), "speed": 3.0, "life": 0.7, "count": 20, "size": 0.45, "start": 2.45, "dur": 0.5, "spread": 85.0, "gravity": -4.0},
		],
	},
	# Beta Tester
	"Bug Report!": {
		"span": 6.2, "hit": ["cringe", 3.45], "dodge": ["sidestep-left", 2.7],
		"splices": [
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.8},
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.8},
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.0},
		],
		"cues": [[2.9, "SA_pink_slip.ogg"], [3.5, "SA_red_tape.ogg", true]],
		"props": [["robot-bug", _R, Vector3(0.0, 0.15, -0.45), Vector3(0, 90, 0), Vector3(1.3, 1.3, 1.3), true]],
		"flight": [3.03, 0.45],
		"stage": [{"prop": "robot-bug", "on": "head", "at": Vector3(0, 0.75, 0.1), "from": 3.48, "until": 5.3, "size": 1.3, "hop": 0.55, "hit": true}],
		"cards": [{"on": "toon", "file": "", "tint": Color(0.4, 1.0, 0.45, 1.0), "at": Vector3(0, 3.2, 0), "speed": 3.0, "life": 0.5, "count": 20, "size": 0.35, "start": 3.5, "dur": 1.6, "spread": 180.0}],
	},
	"Lag!": {
		"span": 6.4, "hit": ["cringe", 1.7], "dodge": ["sidestep-left", 0.8],
		# Stuck on one frame, with a small stutter each time it tries to go on.
		"splices": [
			{"clip": "cringe", "delay": 0.0, "start": 0.0, "play": 0.6},
			{"clip": "cringe", "delay": 0.0, "start": 0.6, "play": 1.0, "source": 0.001},
			{"clip": "cringe", "delay": 0.0, "start": 0.45, "play": 0.15},
			{"clip": "cringe", "delay": 0.0, "start": 0.6, "play": 0.9, "source": 0.001},
			{"clip": "cringe", "delay": 0.0, "start": 0.45, "play": 0.15},
			{"clip": "cringe", "delay": 0.0, "start": 0.6, "play": 0.0},
		],
		"cues": [[1.1, "SA_glower_power.ogg"]],
		"cards": [{"on": "cog", "file": "loading", "tint": _W, "at": Vector3(0, 0.82, -1.6), "speed": 11.0, "life": 0.85, "count": 6, "size": 0.9, "start": 1.0, "dur": 0.8, "spread": 3.0}],
		"stage": [{"card": "loading", "on": "head", "at": Vector3(0, 1.6, 0), "from": 1.8, "until": 4.7, "size": 1.5, "roll": 1.0, "hit": true}],
		"tint": [Color(0.5, 0.6, 0.85), [[1.7, 0.0], [1.9, 0.6], [4.4, 0.6], [4.8, 0.0]]],
	},
	"Patch Notes!": {
		"span": 6.8, "hit": ["cringe", 3.1], "dodge": ["duck", 2.3],
		"splices": [
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.8},
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.0},
		],
		"cues": [[2.1, "SA_jargon.ogg"]],
		"cards": [
			{"on": "cog", "file": "word-version", "tint": _W, "at": Vector3(0, 0.76, -1.8), "speed": 8.0, "life": 1.15, "count": 4, "size": 1.3, "start": 2.0, "dur": 1.0, "spread": 9.0},
			{"on": "cog", "file": "word-fixed", "tint": _W, "at": Vector3(0, 0.76, -1.8), "speed": 8.0, "life": 1.15, "count": 5, "size": 1.3, "start": 2.5, "dur": 2.0, "spread": 12.0},
			{"on": "cog", "file": "word-tweaked", "tint": _W, "at": Vector3(0, 0.76, -1.8), "speed": 8.0, "life": 1.15, "count": 5, "size": 1.4, "start": 2.8, "dur": 2.0, "spread": 12.0},
		],
	},
	"System Crash!": {
		"span": 7.8, "hit": ["cringe", 4.5], "dodge": ["sidestep-left", 3.3],
		"splices": [
			{"clip": "cringe", "delay": 0.01, "start": 0.4, "play": 0.8},
			{"clip": "duck", "delay": 0.01, "start": 1.6, "play": 0.0},
		],
		"cues": [[2.6, "SA_brainstorm.ogg"], [4.4, "SA_hardball_impact_only.ogg", true]],
		"storm": [1.2, 2.2, [
			["", Color(0.55, 0.85, 1.0, 1.0), 0.0, 2.2, 0.55, 46],
			["", Color(1.0, 0.95, 0.4, 1.0), 0.3, 1.9, 0.6, 30],
			["word-error", Color(1, 1, 1, 1), 0.4, 1.8, 1.3, 5],
		]],
		"tint": [Color(0.75, 0.9, 1.0), [[4.5, 0.0], [4.6, 0.7], [4.75, 0.0], [4.95, 0.7], [5.1, 0.0], [5.4, 0.6], [5.6, 0.0]]],
	},
	# Trial and Error
	"Mixed Signals!": {
		"span": 6.4, "hit": ["cringe", 2.6], "dodge": ["duck", 1.8],
		"splices": [
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.9},
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.0},
		],
		"cues": [[1.0, "SA_filibuster.ogg"], [1.6, "SA_razzle_dazzle.ogg"]],
		"cards": [
			{"on": "cog", "file": "music-note", "tint": Color(0.45, 1.0, 0.45, 1.0), "at": Vector3(-0.7, 0.9, -1.0), "speed": 7.0, "life": 1.4, "count": 13, "size": 0.9, "start": 1.1, "dur": 3.0, "spread": 24.0},
			{"on": "cog", "file": "music-note", "tint": Color(1.0, 0.4, 0.35, 1.0), "at": Vector3(0.7, 0.9, -1.0), "speed": 7.0, "life": 1.4, "count": 13, "size": 0.9, "start": 1.3, "dur": 3.0, "spread": 24.0},
			{"on": "toon", "file": "music-note", "tint": Color(1, 1, 0.5, 1), "at": Vector3(0, 3.6, 0), "speed": 2.0, "life": 0.9, "count": 7, "size": 0.6, "start": 2.6, "dur": 1.8, "spread": 70.0},
		],
	},
	"Error Message!": {
		"span": 6.6, "hit": ["conked", 3.1], "dodge": ["duck", 2.3],
		"cues": [[2.0, "SA_mumbo_jumbo.ogg"]],
		"cards": [
			{"on": "cog", "file": "word-error", "tint": _W, "at": Vector3(0, 0.86, -1.8), "speed": 8.0, "life": 1.15, "count": 6, "size": 1.5, "start": 2.0, "dur": 2.2, "spread": 10.0},
			{"on": "cog", "file": "red-x", "tint": _W, "at": Vector3(0, 0.86, -1.8), "speed": 8.0, "life": 1.15, "count": 9, "size": 0.9, "start": 2.2, "dur": 2.2, "spread": 14.0},
		],
	},
	"Second Opinion!": {
		"span": 4.8, "hit": ["cringe", 1.65], "dodge": ["sidestep-left", 0.7],
		"cues": [[1.1, "SA_glower_power.ogg"]],
		"stage": [
			{"prop": "glare-beam", "on": "beam", "at": Vector3(-0.55, 0.7, 0.6), "from": 1.25, "until": 2.5, "size": 2.0, "color": Color(0.35, 1.0, 0.35, 0.6)},
			{"prop": "glare-beam", "on": "beam", "at": Vector3(0.55, 0.7, 0.6), "from": 1.4, "until": 2.65, "size": 2.0, "color": Color(1.0, 0.25, 0.2, 0.6)},
		],
		"cards": [
			{"on": "toon", "file": "word-yes", "tint": _W, "at": Vector3(0, 3.8, 0), "speed": 1.6, "life": 1.1, "count": 3, "size": 1.1, "start": 1.8, "dur": 1.4, "spread": 60.0},
			{"on": "toon", "file": "word-no", "tint": _W, "at": Vector3(0, 3.8, 0), "speed": 1.6, "life": 1.1, "count": 3, "size": 1.1, "start": 2.1, "dur": 1.4, "spread": 60.0},
		],
	},
	"Back to the Drawing Board!": {
		"span": 6.2, "hit": ["slip-backward", 3.5], "dodge": ["sidestep-left", 2.6],
		"cues": [[2.9, "SA_powertie_throw.ogg"], [3.5, "SA_canned_impact_only.ogg", true]],
		"props": [["drawing-board", _R, Vector3(0.0, 0.3, -0.8), Vector3(0, 90, 0), Vector3(1.8, 1.8, 1.8), true]],
		"flight": [3.03, 0.5], "tumble": 1.0,
		"cards": [
			{"on": "toon", "file": "soft-dot", "tint": Color(0.75, 0.5, 0.25, 1.0), "at": Vector3(0, 2.4, 0), "speed": 6.0, "life": 0.8, "count": 34, "size": 0.35, "start": 3.5, "dur": 0.35, "spread": 180.0, "gravity": -9.0},
			{"on": "toon", "file": "word-oops", "tint": _W, "at": Vector3(0, 3.6, 0), "speed": 1.4, "life": 1.3, "count": 1, "size": 1.6, "start": 3.6, "dur": 0.4, "spread": 5.0},
		],
	},
	# Test Subject
	"Jitters!": {
		"span": 4.9, "hit": ["slip-forward", 1.3], "dodge": ["jump", 0.8],
		"cues": [[0.9, "SA_tremor.ogg"]],
		"shake": [0.9, 2.8, 0.3],
		"cards": [
			{"on": "cog", "file": "", "tint": Color(0.6, 0.95, 1.0, 1.0), "at": Vector3(0, 0.95, 0), "speed": 3.5, "life": 0.4, "count": 24, "size": 0.5, "start": 0.4, "dur": 2.6, "spread": 180.0},
			{"on": "cog", "file": "soft-dot", "tint": Color(0.85, 0.76, 0.6, 0.8), "at": Vector3(0, 0.03, -0.6), "speed": 8.0, "life": 0.8, "count": 60, "size": 0.7, "start": 1.0, "dur": 1.6, "spread": 85.0, "dir": Vector3.UP, "gravity": -9.0},
			{"on": "toon", "file": "soft-dot", "tint": Color(0.85, 0.76, 0.6, 0.8), "at": Vector3(0, 0.3, 0), "speed": 3.0, "life": 0.7, "count": 20, "size": 0.45, "start": 1.3, "dur": 1.2, "spread": 85.0, "gravity": -4.0},
		],
	},
	"Bad Reaction!": {
		"span": 6.6, "hit": ["cringe", 3.5], "dodge": ["sidestep-left", 2.7],
		"splices": [
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.8},
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.0},
		],
		"cues": [[2.9, "SA_powertie_throw.ogg"], [3.5, "SA_watercooler_spray_only.ogg", true]],
		"props": [["flask", _R, Vector3(0.0, 0.1, -0.35), Vector3(0, 90, 0), Vector3(1.4, 1.4, 1.4), true]],
		"flight": [3.03, 0.5], "tumble": 1.5,
		"cards": [
			{"on": "toon", "file": "bubble", "tint": Color(0.85, 0.5, 1.0, 1.0), "at": Vector3(0, 1.6, 0), "speed": 3.0, "life": 1.1, "count": 44, "size": 0.45, "start": 3.5, "dur": 1.8, "spread": 60.0},
			{"on": "toon", "file": "soft-dot", "tint": Color(0.7, 0.25, 0.95, 1.0), "at": Vector3(0, 2.4, 0), "speed": 5.0, "life": 0.7, "count": 40, "size": 0.25, "start": 3.5, "dur": 0.4, "spread": 180.0, "gravity": -8.0},
		],
		"tint": [Color(0.75, 0.4, 0.95), [[3.5, 0.0], [3.8, 0.75], [5.1, 0.75], [6.0, 0.0]]],
	},
	"Static Shock!": {
		"span": 5.4, "hit": ["cringe", 1.7], "dodge": ["sidestep-left", 0.9],
		"splices": [
			{"clip": "cringe", "delay": 0.0, "start": 0.3, "play": 0.45},
			{"clip": "cringe", "delay": 0.0, "start": 0.3, "play": 0.45},
			{"clip": "cringe", "delay": 0.0, "start": 0.3, "play": 0.0},
		],
		"cues": [[1.4, "SA_razzle_dazzle.ogg"]],
		"stage": [
			{"prop": "zap", "on": "beam", "at": Vector3(0.0, 2.4, 0.2), "from": 1.4, "until": 2.3, "size": 2.6, "flicker": true},
			{"prop": "static-hair", "on": "head", "at": Vector3(0, 0.55, 0), "from": 1.75, "until": 4.4, "size": 1.0, "grow": [[1.75, 0.02], [1.95, 1.5], [2.1, 1.2], [4.0, 1.2], [4.3, 0.02]], "hit": true},
		],
		"cards": [{"on": "toon", "file": "", "tint": Color(1.0, 0.95, 0.4, 1.0), "at": Vector3(0, 2.2, 0), "speed": 3.5, "life": 0.4, "count": 30, "size": 0.45, "start": 1.7, "dur": 2.2, "spread": 180.0}],
		"tint": [Color(1.0, 0.95, 0.45), [[1.7, 0.0], [1.75, 0.8], [1.95, 0.1], [2.1, 0.8], [2.3, 0.1], [2.5, 0.7], [2.8, 0.0]]],
	},
	"Unstable!": {
		"span": 6.4, "hit": ["slip-backward", 3.3], "dodge": ["sidestep-left", 2.4],
		"cues": [[1.0, "TL_dynamite.ogg"]],
		"shake": [3.2, 4.0, 0.45],
		"stage": [{"prop": "explosion", "on": "path", "from": 3.2, "until": 3.75, "size": 1.0, "grow": [[3.2, 0.2], [3.4, 0.9], [3.75, 1.1]], "along": [[3.2, 0.25], [3.75, 0.3]], "rise": 3.0}],
		"cards": [
			{"on": "cog", "file": "", "tint": Color(1.0, 0.8, 0.3, 1.0), "at": Vector3(0, 0.9, 0), "speed": 4.0, "life": 0.45, "count": 26, "size": 0.45, "start": 0.8, "dur": 2.4, "spread": 180.0},
			{"on": "cog", "file": "soft-dot", "tint": Color(0.35, 0.33, 0.35, 0.85), "at": Vector3(0, 0.5, -3.0), "speed": 7.0, "life": 1.1, "count": 50, "size": 1.0, "start": 3.25, "dur": 0.6, "spread": 180.0},
		],
		"tint": [Color(0.22, 0.2, 0.22), [[3.3, 0.0], [3.4, 0.75], [5.0, 0.75], [6.0, 0.0]]],
	},
	# Think Tank
	"Deep Thought!": {
		"span": 6.6, "hit": ["conked", 3.6], "dodge": ["duck", 2.8],
		"cues": [[2.0, "SA_mumbo_jumbo.ogg"], [3.6, "SA_canned_impact_only.ogg", true]],
		"cards": [
			{"on": "cog", "file": "thought-cloud", "tint": _W, "at": Vector3(0, 0.95, -1.6), "speed": 5.0, "life": 1.9, "count": 7, "size": 1.9, "start": 1.5, "dur": 2.2, "spread": 9.0, "gravity": -0.7},
			{"on": "toon", "file": "soft-dot", "tint": Color(0.9, 0.96, 1.0, 0.9), "at": Vector3(0, 2.8, 0), "speed": 4.5, "life": 0.6, "count": 34, "size": 0.4, "start": 3.6, "dur": 1.0, "spread": 180.0},
		],
	},
	"Sink Or Swim!": {
		"span": 6.4, "hit": ["slip-backward", 3.2], "dodge": ["jump", 2.6],
		"cues": [[2.0, "SA_liquidate.ogg"], [2.9, "firehose_spray.ogg"]],
		"stage": [{"prop": "tank-wave", "on": "path", "from": 2.1, "until": 4.1, "size": 1.0, "wide": 7.0, "grow": [[2.1, 0.05], [2.6, 2.3], [3.5, 2.3], [4.1, 0.05]], "along": [[2.1, 0.15], [3.3, 1.0], [4.1, 1.4]], "rise": 0.0}],
		"cards": [
			{"on": "cog", "file": "soft-dot", "tint": Color(0.45, 0.85, 0.95, 0.85), "at": Vector3(0, 0.95, -1.4), "speed": 7.0, "life": 0.9, "count": 60, "size": 0.35, "start": 1.6, "dur": 0.9, "spread": 40.0, "gravity": -12.0},
			{"on": "toon", "file": "soft-dot", "tint": Color(0.45, 0.85, 0.95, 0.9), "at": Vector3(0, 1.5, 0), "speed": 6.0, "life": 0.8, "count": 44, "size": 0.3, "start": 3.2, "dur": 0.7, "spread": 80.0, "gravity": -12.0},
		],
		"tint": [Color(0.35, 0.65, 0.9), [[3.2, 0.0], [3.4, 0.5], [4.8, 0.5], [5.8, 0.0]]],
	},
	"Brain Drain!": {
		"span": 5.6, "hit": ["cringe", 1.4], "dodge": ["duck", 0.4],
		"splices": [
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.9},
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.0},
		],
		"cues": [[1.3, "SA_withdrawl.ogg"]],
		"cards": [
			{"on": "toon", "file": "soft-dot", "tint": Color(1.0, 0.45, 0.45, 1.0), "at": Vector3(0, 2.8, 0), "speed": 9.0, "life": 1.0, "count": 20, "size": 0.3, "start": 1.4, "dur": 1.8, "spread": 6.0, "toward": true},
			{"on": "toon", "file": "soft-dot", "tint": Color(1.0, 0.9, 0.35, 1.0), "at": Vector3(0, 2.4, 0), "speed": 9.0, "life": 1.0, "count": 20, "size": 0.3, "start": 1.5, "dur": 1.8, "spread": 6.0, "toward": true},
			{"on": "toon", "file": "soft-dot", "tint": Color(0.4, 0.65, 1.0, 1.0), "at": Vector3(0, 2.0, 0), "speed": 9.0, "life": 1.0, "count": 20, "size": 0.3, "start": 1.6, "dur": 1.8, "spread": 6.0, "toward": true},
		],
		"tint": ["gray", [[1.4, 0.0], [3.0, 1.0], [4.3, 1.0], [5.2, 0.0]]],
	},
	"Tank Shell!": {
		"span": 6.2, "hit": ["slip-backward", 3.15], "dodge": ["sidestep-left", 2.2],
		"cues": [[1.5, "res://assets/audio/sfx/MG_cannon_fire_alt.ogg"], [3.15, "SA_canned_impact_only.ogg", true]],
		"stage": [{"prop": "seashell", "on": "shot", "at": Vector3(0, 2.6, 1.6), "from": 1.55, "until": 3.15, "size": 1.9, "tumble": 1.5}],
		"shake": [1.55, 1.9, 0.2],
		"cards": [
			{"on": "cog", "file": "soft-dot", "tint": Color(0.92, 0.92, 0.95, 0.9), "at": Vector3(0, 1.0, -1.7), "speed": 4.0, "life": 0.8, "count": 34, "size": 0.7, "start": 1.5, "dur": 0.3, "spread": 45.0},
			{"on": "toon", "file": "soft-dot", "tint": Color(1.0, 0.7, 0.72, 1.0), "at": Vector3(0, 2.4, 0), "speed": 6.0, "life": 0.8, "count": 34, "size": 0.32, "start": 3.15, "dur": 0.35, "spread": 180.0, "gravity": -9.0},
		],
	},
	# Classified
	"Need To Know!": {
		"span": 5.8, "hit": ["slip-backward", 2.8], "dodge": ["sidestep-left", 1.8],
		"cues": [[1.3, "SA_finger_wag.ogg"]],
		"cards": [
			{"on": "cog", "file": "word-blah", "tint": _W, "at": Vector3(0, 0.84, -1.8), "speed": 7.5, "life": 0.7, "count": 6, "size": 1.3, "start": 1.4, "dur": 2.0, "spread": 5.0, "leg": [0.0, 0.5]},
			{"on": "cog", "file": "ink-bar", "tint": _W, "at": Vector3(0, 0.84, -1.8), "speed": 7.0, "life": 0.7, "count": 7, "size": 1.5, "start": 2.0, "dur": 2.0, "spread": 5.0, "leg": [0.5, 1.0]},
		],
	},
	"Redacted!": {
		"span": 6.0, "hit": ["conked", 3.4], "dodge": ["sidestep-left", 1.9],
		"cues": [[1.3, "SA_rubber_stamp.ogg"], [3.4, "SA_canned_impact_only.ogg", true]],
		"props": [
			["pad", _L, Vector3(-0.65, 0.83, -0.04), Vector3(5.625, 4.456, -165.125), Vector3.ONE, false],
			["rubber-stamp", _R, Vector3(-0.64, -0.17, -0.03), Vector3.ZERO, Vector3.ONE, false],
		],
		"stage": [
			{"prop": "black-bar", "on": "shot", "at": Vector3(0, -1.5, 2.0), "from": 2.7, "until": 3.4, "size": 1.0},
			{"prop": "black-bar", "on": "head", "at": Vector3(0, 0.45, 0.85), "from": 3.4, "until": 5.4, "size": 1.0, "grow": [[3.4, 1.6], [3.6, 1.0], [5.0, 1.0], [5.4, 0.02]], "hit": true},
		],
	},
	"Cover Up!": {
		"span": 5.6, "hit": ["cringe", 2.0], "dodge": ["duck", 1.3],
		"splices": [
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.9},
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.0},
		],
		"cues": [[1.2, "SA_guilt_trip.ogg"]],
		"dark": [[1.2, 0.0], [1.9, 0.93], [3.9, 0.93], [4.8, 0.0]],
		"tint": [Color(0.12, 0.12, 0.2), [[1.4, 0.0], [2.0, 0.35], [3.9, 0.35], [4.8, 0.0]]],
	},
	"Top Secret!": {
		"span": 6.0, "hit": ["conked", 3.5], "dodge": ["sidestep-left", 2.7],
		"cues": [[2.9, "SA_powertie_throw.ogg"], [3.5, "SA_canned_impact_only.ogg", true]],
		"props": [["secret-folder", _R, Vector3(0.0, 0.3, -0.6), Vector3(0, 90, 0), Vector3(1.7, 1.7, 1.7), true]],
		"flight": [3.03, 0.5], "tumble": 1.2,
		"cards": [{"on": "toon", "file": "ink-bar", "tint": _W, "at": Vector3(0, 2.8, 0), "speed": 4.0, "life": 0.8, "count": 12, "size": 0.9, "start": 3.5, "dur": 0.4, "spread": 180.0, "gravity": -5.0}],
	},
	# The Mastermind, who is only met at the end of the Test Chamber
	"Mind Reader!": {
		"span": 5.6, "hit": ["cringe", 1.4], "dodge": ["duck", 0.4],
		"splices": [
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.9},
			{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.0},
		],
		"cues": [[1.2, "SA_mumbo_jumbo.ogg"]],
		"cards": [
			{"on": "toon", "file": "thought-cloud", "tint": _W, "at": Vector3(0, 3.4, 0), "speed": 7.0, "life": 1.2, "count": 7, "size": 1.3, "start": 1.4, "dur": 2.0, "spread": 5.0, "toward": true},
			{"on": "toon", "file": "soft-dot", "tint": Color(0.8, 0.5, 1.0, 1.0), "at": Vector3(0, 3.0, 0), "speed": 9.0, "life": 1.0, "count": 26, "size": 0.3, "start": 1.4, "dur": 2.0, "spread": 8.0, "toward": true},
		],
		"tint": ["gray", [[1.4, 0.0], [2.6, 0.9], [4.2, 0.9], [5.2, 0.0]]],
	},
	"Thought Experiment!": {
		"span": 6.4, "hit": ["conked", 3.5], "dodge": ["sidestep-left", 2.7],
		"cues": [[2.9, "SA_powertie_throw.ogg"], [3.5, "SA_canned_impact_only.ogg", true]],
		"props": [["test-tube", _R, Vector3(0.0, 0.3, -0.5), Vector3(0, 90, 0), Vector3(2.2, 2.2, 2.2), true]],
		"flight": [3.03, 0.5], "tumble": 1.8,
		"cards": [
			{"on": "toon", "file": "soft-dot", "tint": Color(0.45, 1.0, 0.5, 1.0), "at": Vector3(0, 2.8, 0), "speed": 6.0, "life": 0.8, "count": 44, "size": 0.35, "start": 3.5, "dur": 0.4, "spread": 180.0, "gravity": -9.0},
			{"on": "toon", "file": "bubble", "tint": _W, "at": Vector3(0, 1.2, 0), "speed": 2.5, "life": 1.3, "count": 14, "size": 0.45, "start": 3.7, "dur": 1.4, "spread": 40.0},
		],
		"tint": [Color(0.45, 0.95, 0.4), [[3.5, 0.0], [3.7, 0.8], [5.0, 0.8], [6.0, 0.0]]],
	},
	"Bad Idea!": {
		"span": 6.2, "hit": ["slip-backward", 3.2], "dodge": ["sidestep-left", 2.3],
		"cues": [[1.3, "SA_finger_wag.ogg"], [3.15, "TL_dynamite.ogg"]],
		"shake": [3.2, 3.9, 0.35],
		"stage": [{"prop": "tnt", "on": "toon", "at": Vector3(0, 0.0, 1.8), "from": 1.7, "until": 3.2, "size": 1.0, "grow": [[1.7, 0.02], [2.0, 1.3], [2.15, 1.0], [2.9, 1.0], [3.2, 1.35]]}],
		"cards": [
			{"on": "toon", "file": "soft-dot", "tint": Color(0.35, 0.33, 0.35, 0.85), "at": Vector3(0, 1.5, 0), "speed": 6.0, "life": 1.1, "count": 44, "size": 0.9, "start": 3.2, "dur": 0.5, "spread": 180.0},
			{"on": "toon", "file": "", "tint": Color(1.0, 0.75, 0.25, 1.0), "at": Vector3(0, 1.8, 0), "speed": 8.0, "life": 0.5, "count": 40, "size": 0.5, "start": 3.2, "dur": 0.3, "spread": 180.0, "gravity": -6.0},
		],
		"tint": [Color(0.22, 0.2, 0.22), [[3.2, 0.0], [3.3, 0.75], [4.8, 0.75], [5.8, 0.0]]],
	},
	"Mind Over Matter!": {
		"span": 6.4, "hit": ["conked", 3.2], "dodge": ["duck", 2.4],
		"cues": [[1.0, "SA_glower_power.ogg"], [3.2, "SA_canned_impact_only.ogg", true]],
		"shake": [3.2, 3.8, 0.3],
		"stage": [{"prop": "safe", "on": "shot", "at": Vector3(0, 3.0, 2.0), "from": 1.9, "until": 3.2, "size": 0.75, "tumble": 0.7}],
		"cards": [
			{"on": "cog", "file": "soft-dot", "tint": Color(0.75, 0.45, 1.0, 0.9), "at": Vector3(0, 0.95, 0), "speed": 4.0, "life": 0.7, "count": 50, "size": 0.45, "start": 0.9, "dur": 1.8, "spread": 180.0},
			{"on": "toon", "file": "soft-dot", "tint": Color(0.75, 0.45, 1.0, 0.9), "at": Vector3(0, 2.8, 0), "speed": 5.0, "life": 0.7, "count": 30, "size": 0.35, "start": 3.2, "dur": 0.5, "spread": 180.0},
		],
	},
}


static func has(title: String) -> bool:
	return MOVES.has(title)


static func row(title: String) -> Dictionary:
	return MOVES.get(title, {})
