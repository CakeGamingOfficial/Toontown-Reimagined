class_name CogMoves
extends RefCounted
## What the original Cogs' attacks throw around: number storms, flying words, ink, flames
## and rain. The rows read just like the ones in proto_moves.gd, and gag_movie.gd plays
## both. The times are the ones in MovieSuitAttacks. The pictures are our own.
##
## Besides what proto_moves.gd lists, a row here can have
## lift      how high the hit toon floats over time
## wobble    [from, until, how far] it shakes from side to side
## squash    how tall the hit toon is over time, as it melts and pops back up
## erase     when the head, body and legs vanish, and when all of it is back
## and a stage spot can have
## hand      the joint a shot or beam starts from, in place of the head
## mesh      "tape", the red band wound around a toon

const _R := "joint_Rhold"
const _L := "joint_Lhold"
const _W := Color(1, 1, 1, 1)
const _BLACK := Color(0.05, 0.05, 0.07)
const _MAROON := Color(0.95, 0.35, 0.32)
const _BLUE := Color(0.55, 0.75, 1.0)
const _YELLOW := Color(1.0, 0.92, 0.3)

## How long each Cog clip runs, for the longest body that has it.
const _CLIPS := {
	"phone": 5.88, "throw-object": 4.54, "throw-paper": 4.54, "effort": 5.75, "finger-wag": 4.96, "magic1": 3.25,
	"magic2": 3.71, "magic3": 3.96, "speak": 7.04, "cigar-smoke": 6.58, "glower": 2.75, "pencil-sharpener": 4.96,
	"pen-squirt": 4.75, "stomp": 5.12, "song-and-dance": 6.0, "pickpocket": 4.17, "quick-jump": 5.79, "smile": 3.83,
	"roll-o-dex": 6.25, "hold-eraser": 4.21, "rubber-stamp": 4.67, "shredder": 5.54, "golf-club-swing": 6.96,
	"watercooler": 4.83, "hold-pencil": 4.17,
}

const _ROWS := {
	"Audit!": {"cards": [
		{"on": "cog", "file": "num-1", "tint": _W, "at": Vector3(-0.3, 0.62, -1.2), "speed": 8.0, "life": 0.9, "count": 5, "size": 1.25, "start": 2.1, "dur": 1.9, "spread": 14.0},
		{"on": "cog", "file": "num-2", "tint": _W, "at": Vector3(-0.3, 0.62, -1.2), "speed": 8.0, "life": 0.9, "count": 5, "size": 1.25, "start": 2.2, "dur": 2.0, "spread": 14.0},
		{"on": "cog", "file": "num-3", "tint": _W, "at": Vector3(-0.3, 0.62, -1.2), "speed": 8.0, "life": 0.9, "count": 5, "size": 1.25, "start": 2.3, "dur": 2.1, "spread": 14.0},
		{"on": "cog", "file": "num-4", "tint": _W, "at": Vector3(-0.3, 0.62, -1.2), "speed": 8.0, "life": 0.9, "count": 5, "size": 1.25, "start": 2.4, "dur": 2.2, "spread": 14.0},
		{"on": "cog", "file": "num-times", "tint": _YELLOW, "at": Vector3(-0.3, 0.62, -1.2), "speed": 8.0, "life": 0.9, "count": 5, "size": 1.25, "start": 2.5, "dur": 2.3, "spread": 14.0},
	]},
	"Calculate!": {"cues": [[1.9, "SA_audit.ogg"]], "cards": [
		{"on": "cog", "file": "num-1", "tint": _W, "at": Vector3(-0.3, 0.62, -1.2), "speed": 8.0, "life": 0.9, "count": 6, "size": 1.25, "start": 2.1, "dur": 1.9, "spread": 14.0},
		{"on": "cog", "file": "num-plus", "tint": _YELLOW, "at": Vector3(-0.3, 0.62, -1.2), "speed": 8.0, "life": 0.9, "count": 6, "size": 1.25, "start": 2.2, "dur": 2.0, "spread": 14.0},
		{"on": "cog", "file": "num-5", "tint": _W, "at": Vector3(-0.3, 0.62, -1.2), "speed": 8.0, "life": 0.9, "count": 6, "size": 1.25, "start": 2.3, "dur": 2.1, "spread": 14.0},
		{"on": "cog", "file": "num-6", "tint": _W, "at": Vector3(-0.3, 0.62, -1.2), "speed": 8.0, "life": 0.9, "count": 6, "size": 1.25, "start": 2.5, "dur": 2.3, "spread": 14.0},
	]},
	"Tabulate!": {"cues": [[1.9, "SA_audit.ogg"]], "cards": [
		{"on": "cog", "file": "num-times", "tint": _YELLOW, "at": Vector3(-0.3, 0.62, -1.2), "speed": 8.0, "life": 0.9, "count": 6, "size": 1.25, "start": 2.1, "dur": 1.9, "spread": 14.0},
		{"on": "cog", "file": "num-2", "tint": _W, "at": Vector3(-0.3, 0.62, -1.2), "speed": 8.0, "life": 0.9, "count": 6, "size": 1.25, "start": 2.2, "dur": 2.0, "spread": 14.0},
		{"on": "cog", "file": "num-3", "tint": _W, "at": Vector3(-0.3, 0.62, -1.2), "speed": 8.0, "life": 0.9, "count": 6, "size": 1.25, "start": 2.3, "dur": 2.1, "spread": 14.0},
		{"on": "cog", "file": "num-4", "tint": _W, "at": Vector3(-0.3, 0.62, -1.2), "speed": 8.0, "life": 0.9, "count": 6, "size": 1.25, "start": 2.5, "dur": 2.3, "spread": 14.0},
	]},
	# A handful of numbers, some of them dropped, and then the throw.
	"Crunch!": {
		"cues": [[3.0, "SA_powertie_throw.ogg"], [3.9, "SA_audit.ogg"]],
		"stage": [
			{"card": "num-3", "on": "hand", "hand": _R, "at": Vector3(-0.3, 0.1, 0.1), "from": 0.9, "until": 3.1, "size": 0.9, "grow": [[0.9, 0.01], [1.5, 1.0]]},
			{"card": "num-5", "on": "hand", "hand": _R, "at": Vector3(0.25, 0.35, 0.0), "from": 0.9, "until": 3.1, "size": 0.9, "grow": [[0.9, 0.01], [1.5, 1.0]]},
			{"card": "num-6", "on": "hand", "hand": _R, "at": Vector3(0.1, -0.25, 0.2), "from": 0.9, "until": 3.1, "size": 0.9, "grow": [[0.9, 0.01], [1.5, 1.0]]},
		],
		"cards": [
			{"on": "cog", "file": "num-1", "tint": _W, "at": Vector3(-0.9, 0.5, -0.8), "speed": 1.2, "life": 0.9, "count": 5, "size": 0.6, "start": 1.1, "dur": 2.0, "spread": 60.0, "gravity": -6.0},
			{"on": "cog", "file": "num-2", "tint": _W, "at": Vector3(0, 0.7, -1.4), "speed": 8.0, "life": 1.1, "count": 9, "size": 1.35, "start": 3.05, "dur": 1.5, "spread": 18.0},
			{"on": "cog", "file": "num-4", "tint": _YELLOW, "at": Vector3(0, 0.7, -1.4), "speed": 8.0, "life": 1.1, "count": 9, "size": 1.35, "start": 3.15, "dur": 1.6, "spread": 18.0},
			{"on": "cog", "file": "num-6", "tint": _W, "at": Vector3(0, 0.7, -1.4), "speed": 8.0, "life": 1.1, "count": 9, "size": 1.35, "start": 3.3, "dur": 1.5, "spread": 18.0},
		],
	},
	"Pound Key!": {"cards": [{"on": "cog", "file": "pound-key", "tint": _W, "at": Vector3(-0.2, 0.82, -1.0), "speed": 8.0, "life": 0.95, "count": 11, "size": 1.3, "start": 2.1, "dur": 1.55, "spread": 14.0}]},
	"Shred!": {
		"hit": ["conked", 4.44], "dodge": ["sidestep-left", 2.44],
		"cards": [
			{"on": "cog", "file": "paper-strip", "tint": _W, "at": Vector3(0.3, 0.55, -1.8), "speed": 9.0, "life": 1.0, "count": 60, "size": 0.8, "start": 3.5, "dur": 1.9, "spread": 14.0},
			{"on": "toon", "file": "paper-strip", "tint": _W, "at": Vector3(0, 3.4, 0), "speed": 2.0, "life": 1.2, "count": 26, "size": 0.7, "start": 4.4, "dur": 1.2, "spread": 120.0, "gravity": -4.0},
		],
	},
	"Fill With Lead!": {
		"hit": ["conked", 3.46], "dodge": ["sidestep-left", 1.86],
		"cues": [[1.5, "SA_shred.ogg"]],
		"cards": [
			{"on": "cog", "file": "soft-dot", "tint": _BLACK, "at": Vector3(0.2, 0.6, -1.4), "speed": 8.0, "life": 0.9, "count": 70, "size": 0.3, "start": 2.5, "dur": 1.9, "spread": 9.0},
			{"on": "toon", "file": "soft-dot", "tint": _BLACK, "at": Vector3(0, 3.2, 0), "speed": 1.6, "life": 0.6, "count": 40, "size": 0.32, "start": 3.5, "dur": 1.0, "spread": 180.0},
			{"on": "toon", "file": "soft-dot", "tint": _BLACK, "at": Vector3(0, 2.0, 0), "speed": 1.6, "life": 0.6, "count": 40, "size": 0.32, "start": 4.2, "dur": 1.0, "spread": 180.0},
			{"on": "toon", "file": "soft-dot", "tint": _BLACK, "at": Vector3(0, 0.8, 0), "speed": 1.6, "life": 0.6, "count": 40, "size": 0.32, "start": 4.9, "dur": 1.0, "spread": 180.0},
		],
		"tint": [Color(0.12, 0.12, 0.14), [[3.5, 0.0], [5.2, 0.92], [7.0, 0.92], [7.5, 0.0]]],
	},
	"Fountain Pen!": {
		"stage": [
			{"prop": "glare-beam", "on": "beam", "hand": _R, "from": 1.6, "until": 2.05, "size": 0.9, "color": Color(0.03, 0.03, 0.08, 0.95), "aim": Vector3(0, 3.0, 0.3), "grow": [[1.6, 0.3], [1.7, 1.0], [1.95, 1.0], [2.05, 0.1]]},
			{"card": "ink-splat", "on": "head", "at": Vector3(0, 0.1, 1.1), "from": 1.8, "until": 2.5, "size": 2.2, "tint": Color(0.04, 0.04, 0.1), "grow": [[1.8, 0.2], [1.95, 1.0], [2.3, 1.05], [2.5, 0.4]], "hit": true},
		],
		"cards": [
			{"on": "toon", "file": "soft-dot", "tint": Color(0.04, 0.04, 0.1), "at": Vector3(0, 3.0, 0), "speed": 4.0, "life": 0.6, "count": 30, "size": 0.28, "start": 1.8, "dur": 0.4, "spread": 180.0, "gravity": -9.0},
		],
		"tint": [Color(0.08, 0.08, 0.14), [[1.8, 0.0], [1.95, 0.85], [4.6, 0.85], [5.2, 0.0]]],
	},
	"Rub Out!": {
		"cards": [
			{"on": "toon", "file": "puff", "tint": Color(1.0, 0.8, 0.85), "at": Vector3(0, 3.2, 0), "speed": 1.2, "life": 0.6, "count": 14, "size": 1.1, "start": 2.2, "dur": 0.6, "spread": 180.0},
			{"on": "toon", "file": "puff", "tint": Color(1.0, 0.8, 0.85), "at": Vector3(0, 2.0, 0), "speed": 1.2, "life": 0.6, "count": 14, "size": 1.1, "start": 2.7, "dur": 0.6, "spread": 180.0},
			{"on": "toon", "file": "puff", "tint": Color(1.0, 0.8, 0.85), "at": Vector3(0, 0.8, 0), "speed": 1.2, "life": 0.6, "count": 14, "size": 1.1, "start": 3.2, "dur": 0.6, "spread": 180.0},
			{"on": "toon", "file": "star", "tint": _YELLOW, "at": Vector3(0, 2.0, 0), "speed": 5.0, "life": 0.6, "count": 18, "size": 0.45, "start": 4.6, "dur": 0.3, "spread": 180.0},
		],
		"erase": [2.3, 2.8, 3.3, 4.6],
	},
	"Finger Wag!": {"cards": [{"on": "cog", "file": "word-blah", "tint": Color(0.92, 0.55, 1.0), "at": Vector3(-0.3, 0.78, -1.4), "speed": 8.0, "life": 1.1, "count": 9, "size": 1.3, "start": 1.3, "dur": 2.0, "spread": 12.0}]},
	"Write Off!": {"stage": [{"card": "checkmark", "on": "shot", "hand": _L, "from": 3.0, "until": 3.5, "size": 2.0, "tint": Color(1.0, 0.25, 0.2)}],
		"cards": [{"on": "toon", "file": "star", "tint": Color(1.0, 0.45, 0.4), "at": Vector3(0, 2.6, 0), "speed": 5.0, "life": 0.5, "count": 16, "size": 0.4, "start": 3.45, "dur": 0.25, "spread": 180.0}]},
	"Rubber Stamp!": {"stage": [{"card": "word-cancelled", "on": "shot", "hand": _R, "from": 3.1, "until": 3.5, "size": 2.8, "tint": Color(1.0, 0.3, 0.25)}],
		"shake": [2.35, 2.7, 0.12],
		"cards": [{"on": "toon", "file": "star", "tint": Color(1.0, 0.45, 0.4), "at": Vector3(0, 2.6, 0), "speed": 5.0, "life": 0.5, "count": 16, "size": 0.4, "start": 3.45, "dur": 0.25, "spread": 180.0}]},
	"Razzle Dazzle!": {"cards": [
		{"on": "cog", "file": "star", "tint": _YELLOW, "at": Vector3(-0.8, 0.8, -1.4), "speed": 7.0, "life": 1.0, "count": 26, "size": 0.6, "start": 1.5, "dur": 2.0, "spread": 16.0},
		{"on": "cog", "file": "star", "tint": Color(1.0, 0.6, 0.85), "at": Vector3(-0.8, 0.8, -1.4), "speed": 7.0, "life": 1.0, "count": 18, "size": 0.45, "start": 1.6, "dur": 2.0, "spread": 20.0},
		{"on": "toon", "file": "star", "tint": _W, "at": Vector3(0, 3.0, 0), "speed": 3.0, "life": 0.6, "count": 18, "size": 0.4, "start": 2.6, "dur": 1.0, "spread": 180.0},
	]},
	"Synergy!": {
		"cards": [
			{"on": "cog", "file": "buzzwords-syn", "tint": _YELLOW, "at": Vector3(0, 0.8, -1.4), "speed": 8.0, "life": 1.2, "count": 4, "size": 1.5, "start": 0.9, "dur": 1.6, "spread": 8.0},
			{"on": "cog", "file": "soft-dot", "tint": Color(0.45, 0.85, 1.0), "at": Vector3(0, 0.12, -1.2), "speed": 10.0, "life": 1.0, "count": 90, "size": 0.45, "start": 1.0, "dur": 1.9, "spread": 60.0},
			{"on": "cog", "file": "soft-dot", "tint": Color(1.0, 0.9, 0.35), "at": Vector3(0, 0.9, -0.4), "speed": 2.5, "life": 1.1, "count": 60, "size": 0.4, "start": 0.8, "dur": 1.9, "spread": 70.0, "gravity": -7.0},
		],
		"stage": [{"prop": "tank-wave", "on": "path", "from": 1.0, "until": 2.4, "size": 1.0, "wide": 1.6, "rise": 0.1, "color": Color(0.4, 0.8, 1.0, 0.5), "along": [[1.0, 0.1], [2.0, 1.0], [2.4, 1.25]]}],
	},
	"Tee Off!": {
		"hit": ["conked", 4.85], "dodge": ["duck", 2.61],
		"cues": [[4.1, "SA_tee_off.ogg"]],
		"cards": [{"on": "toon", "file": "star", "tint": _YELLOW, "at": Vector3(0, 3.2, 0), "speed": 5.0, "life": 0.6, "count": 18, "size": 0.45, "start": 4.85, "dur": 0.3, "spread": 180.0}],
	},
	"Double Talk!": {
		"hit": ["duck", 3.5], "dodge": ["duck", 3.3],
		"splices": [{"clip": "duck", "delay": 0.01, "start": 0.4, "play": 1.05}, {"clip": "cringe", "delay": 0.0, "start": 0.8, "play": 0.0}],
		"cards": [
			{"on": "cog", "file": "word-double", "tint": Color(0.5, 1.0, 0.5), "at": Vector3(-0.8, 0.86, -1.4), "speed": 8.0, "life": 1.1, "count": 6, "size": 1.4, "start": 3.0, "dur": 1.9, "spread": 8.0},
			{"on": "cog", "file": "word-good", "tint": Color(0.5, 1.0, 0.5), "at": Vector3(0.8, 0.86, -1.4), "speed": 8.0, "life": 1.1, "count": 6, "size": 1.4, "start": 3.1, "dur": 1.9, "spread": 8.0},
		],
	},
	"Hot Air!": {
		"hit": ["cringe", 3.6], "dodge": ["sidestep-left", 2.0],
		"splices": [{"clip": "cringe", "delay": 0.01, "start": 0.7, "play": 0.62}, {"clip": "slip-forward", "delay": 0.01, "start": 0.4, "play": 1.2}, {"clip": "slip-forward", "delay": 0.01, "start": 1.0, "play": 0.0}],
		"cards": [
			{"on": "cog", "file": "flame", "tint": _W, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.0, "count": 34, "size": 0.9, "start": 1.3, "dur": 2.3, "spread": 10.0},
			{"on": "toon", "file": "flame", "tint": _W, "at": Vector3(0, 0.4, 0), "speed": 2.6, "life": 0.7, "count": 26, "size": 1.3, "start": 3.2, "dur": 2.6, "spread": 35.0},
			{"on": "toon", "file": "soft-dot", "tint": Color(1.0, 0.8, 0.2), "at": Vector3(0, 1.0, 0), "speed": 5.0, "life": 0.9, "count": 30, "size": 0.2, "start": 4.0, "dur": 1.8, "spread": 40.0},
		],
		"tint": [Color(0.07, 0.06, 0.06), [[3.8, 0.0], [4.0, 0.92], [7.0, 0.92], [7.5, 0.0]]],
	},
	"Fired!": {
		"splices": [{"clip": "cringe", "delay": 0.01, "start": 0.7, "play": 0.62}, {"clip": "slip-forward", "delay": 0.0, "start": 0.4, "play": 1.2}, {"clip": "slip-forward", "delay": 0.01, "start": 1.2, "play": 0.0}],
		"cards": [
			{"on": "toon", "file": "flame", "tint": _W, "at": Vector3(0, 0.4, 0), "speed": 3.0, "life": 0.7, "count": 34, "size": 1.5, "start": 1.0, "dur": 1.9, "spread": 35.0},
			{"on": "toon", "file": "soft-dot", "tint": Color(1.0, 0.8, 0.2), "at": Vector3(0, 1.0, 0), "speed": 5.0, "life": 0.9, "count": 30, "size": 0.2, "start": 1.8, "dur": 1.1, "spread": 40.0},
			{"on": "toon", "file": "puff", "tint": Color(0.35, 0.35, 0.37), "at": Vector3(0, 2.4, 0), "speed": 1.4, "life": 1.2, "count": 8, "size": 1.0, "start": 2.9, "dur": 1.6, "spread": 30.0},
		],
		"tint": [Color(0.07, 0.06, 0.06), [[1.8, 0.0], [2.0, 0.92], [5.2, 0.92], [5.6, 0.0]]],
	},
	"Filibuster!": {
		"hit": ["cringe", 2.45], "dodge": ["sidestep-left", 1.7],
		"splices": [{"clip": "cringe", "delay": 0.0, "start": 0.3, "play": 0.8}, {"clip": "cringe", "delay": 0.0, "start": 0.3, "play": 0.8}, {"clip": "cringe", "delay": 0.0, "start": 0.3, "play": 0.8}, {"clip": "cringe", "delay": 0.0, "start": 0.3, "play": 0.0}],
		"cards": [
			{"on": "cog", "file": "word-cut", "tint": _MAROON, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 1.3, "dur": 1.15, "spread": 10.0},
			{"on": "cog", "file": "word-fiscal", "tint": _MAROON, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 2.1, "dur": 1.15, "spread": 10.0},
			{"on": "cog", "file": "word-impeach", "tint": _MAROON, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 2.9, "dur": 1.15, "spread": 10.0},
			{"on": "cog", "file": "word-incentive", "tint": _MAROON, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 3.7, "dur": 1.15, "spread": 10.0},
		],
	},
	"Jargon!": {
		"hit": ["conked", 2.2], "dodge": ["duck", 1.5],
		"cards": [
			{"on": "cog", "file": "word-brow", "tint": _MAROON, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 1.1, "dur": 1.6, "spread": 10.0},
			{"on": "cog", "file": "word-deep", "tint": _W, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 2.3, "dur": 1.6, "spread": 10.0},
			{"on": "cog", "file": "word-hoop", "tint": _MAROON, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 3.5, "dur": 1.6, "spread": 10.0},
			{"on": "cog", "file": "word-ipo", "tint": _W, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 4.7, "dur": 1.0, "spread": 10.0},
		],
	},
	"Mumbo Jumbo!": {"cards": [
		{"on": "cog", "file": "word-boiler", "tint": _MAROON, "at": Vector3(-0.3, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 6, "size": 1.4, "start": 2.5, "dur": 2.0, "spread": 10.0},
		{"on": "cog", "file": "word-creative", "tint": _MAROON, "at": Vector3(0.3, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 6, "size": 1.4, "start": 2.6, "dur": 2.0, "spread": 10.0},
		{"on": "toon", "file": "word-deben", "tint": _MAROON, "at": Vector3(0, 2.4, 0), "speed": 1.6, "life": 0.9, "count": 4, "size": 1.3, "start": 3.3, "dur": 1.7, "spread": 180.0},
		{"on": "toon", "file": "word-high", "tint": _W, "at": Vector3(0, 2.4, 0), "speed": 1.6, "life": 0.9, "count": 4, "size": 1.2, "start": 3.4, "dur": 1.7, "spread": 180.0},
		{"on": "toon", "file": "word-iron", "tint": _MAROON, "at": Vector3(0, 2.4, 0), "speed": 1.6, "life": 0.9, "count": 4, "size": 1.3, "start": 3.5, "dur": 1.7, "spread": 180.0},
	]},
	"Legalese!": {
		"cards": [
			{"on": "cog", "file": "legalese-hc", "tint": _MAROON, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 1.3, "dur": 1.15, "spread": 10.0},
			{"on": "cog", "file": "legalese-qpq", "tint": _MAROON, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 2.1, "dur": 1.15, "spread": 10.0},
			{"on": "cog", "file": "legalese-vd", "tint": _MAROON, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 2.9, "dur": 1.15, "spread": 10.0},
		],
	},
	"Schmooze!": {
		"cards": [
			{"on": "cog", "file": "schmooze-genius", "tint": _BLUE, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 1.3, "dur": 1.0, "spread": 10.0},
			{"on": "cog", "file": "schmooze-instant", "tint": _BLUE, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 2.1, "dur": 1.0, "spread": 10.0},
			{"on": "cog", "file": "schmooze-master", "tint": _BLUE, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 2.9, "dur": 1.0, "spread": 10.0},
			{"on": "cog", "file": "schmooze-viz", "tint": _BLUE, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 5, "size": 1.4, "start": 3.7, "dur": 1.0, "spread": 10.0},
		],
	},
	"Buzz Word!": {
		"cards": [
			{"on": "cog", "file": "buzzwords-crash", "tint": _YELLOW, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 4, "size": 1.4, "start": 4.0, "dur": 2.0, "spread": 14.0},
			{"on": "cog", "file": "buzzwords-inc", "tint": _W, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 4, "size": 1.4, "start": 4.1, "dur": 2.0, "spread": 14.0},
			{"on": "cog", "file": "buzzwords-main", "tint": _YELLOW, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 4, "size": 1.4, "start": 4.2, "dur": 2.0, "spread": 14.0},
			{"on": "cog", "file": "buzzwords-over", "tint": _W, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 4, "size": 1.4, "start": 4.3, "dur": 2.0, "spread": 14.0},
			{"on": "cog", "file": "buzzwords-syn", "tint": _YELLOW, "at": Vector3(0, 0.84, -1.4), "speed": 8.0, "life": 1.1, "count": 4, "size": 1.4, "start": 4.4, "dur": 2.0, "spread": 14.0},
		],
	},
	# A rain cloud melts the Toon into a puddle.
	"Liquidate!": {
		"span": 9.0, "hit": ["cringe", 3.5], "dodge": ["sidestep-left", 2.45],
		"squash": [[3.6, 1.0], [5.6, 0.06], [7.4, 0.06], [7.7, 1.3], [7.9, 0.85], [8.1, 1.0]],
		"storm": [0.2, 2.4, [["raindrop", _W, 0.0, 2.1, 0.45, 46], ["raindrop", Color(0.8, 0.9, 1.0), 0.1, 2.0, 0.35, 30]]],
		"stage": [{"prop": "quicksand", "on": "toon", "at": Vector3(0, 0.05, 0), "from": 2.8, "until": 8.5, "size": 1.7, "color": Color(0.2, 0.45, 1.0, 0.8), "grow": [[2.8, 0.01], [4.5, 1.0], [7.7, 1.0], [8.5, 0.01]], "hit": true}],
	},
	"Withdrawal!": {
		"cards": [
			{"on": "cog", "file": "soft-dot", "tint": Color(0.1, 0.05, 0.16), "at": Vector3(0, 0.5, -1.0), "speed": 7.0, "life": 1.2, "count": 80, "size": 0.45, "start": 0.05, "dur": 3.4, "spread": 24.0},
			{"on": "toon", "file": "soft-dot", "tint": Color(0.1, 0.05, 0.16), "at": Vector3(0, 2.0, 0), "speed": 2.5, "life": 0.9, "count": 40, "size": 0.4, "start": 1.2, "dur": 2.2, "spread": 180.0},
		],
		"tint": [Color(0.06, 0.05, 0.09), [[1.4, 0.0], [1.6, 0.92], [4.5, 0.92], [4.9, 0.0]]],
	},
	"Guilt Trip!": {
		"cards": [{"on": "cog", "file": "soft-dot", "tint": Color(1.0, 0.25, 0.25), "at": Vector3(0, 0.1, -1.5), "speed": 9.0, "life": 1.0, "count": 90, "size": 0.5, "start": 0.6, "dur": 1.4, "spread": 55.0}],
		"stage": [
			{"prop": "tank-wave", "on": "path", "from": 0.9, "until": 2.4, "size": 1.0, "wide": 2.0, "rise": 0.1, "color": Color(1.0, 0.2, 0.2, 0.6), "along": [[0.9, 0.15], [1.9, 1.0], [2.4, 1.3]]},
			{"prop": "tank-wave", "on": "path", "from": 1.1, "until": 2.6, "size": 0.7, "wide": 1.6, "rise": 0.1, "color": Color(1.0, 0.75, 0.75, 0.45), "along": [[1.1, 0.15], [2.1, 1.0], [2.6, 1.3]]},
		],
		"shake": [1.3, 2.3, 0.15],
	},
	"Power Trip!": {
		"cues": [[1.0, "SA_guilt_trip.ogg"]],
		"cards": [{"on": "cog", "file": "soft-dot", "tint": Color(0.55, 0.25, 1.0), "at": Vector3(0, 0.1, -1.5), "speed": 9.0, "life": 1.0, "count": 90, "size": 0.5, "start": 0.6, "dur": 1.6, "spread": 55.0}],
		"stage": [
			{"prop": "tank-wave", "on": "path", "from": 1.2, "until": 2.7, "size": 1.0, "wide": 2.0, "rise": 0.1, "color": Color(0.4, 0.1, 0.9, 0.65), "along": [[1.2, 0.15], [2.2, 1.0], [2.7, 1.3]]},
			{"prop": "tank-wave", "on": "path", "from": 1.4, "until": 2.9, "size": 0.7, "wide": 1.6, "rise": 0.1, "color": Color(0.75, 0.55, 1.0, 0.5), "along": [[1.4, 0.15], [2.4, 1.0], [2.9, 1.3]]},
		],
		"shake": [1.6, 2.6, 0.15],
	},
	"Paradigm Shift!": {
		"hit": ["think", 1.95], "dodge": ["jump", 0.95],
		"splices": [{"clip": "think", "delay": 0.0, "start": 2.06, "play": 1.9, "source": 0.66}, {"clip": "slip-backward", "delay": 0.01, "start": 0.5, "play": 0.0}],
		"cards": [
			{"on": "cog", "file": "soft-dot", "tint": Color(0.4, 0.95, 1.0), "at": Vector3(0, 0.45, -1.4), "speed": 8.0, "life": 1.1, "count": 80, "size": 0.45, "start": 1.0, "dur": 1.9, "spread": 26.0},
			{"on": "toon", "file": "soft-dot", "tint": Color(0.75, 0.6, 1.0), "at": Vector3(0, 0.1, 0), "speed": 5.0, "life": 0.9, "count": 60, "size": 0.4, "start": 1.6, "dur": 3.1, "spread": 14.0},
		],
		"lift": [[2.2, 0.0], [3.3, 3.0], [4.3, 3.0], [4.45, 0.0]], "wobble": [3.3, 4.3, 0.3],
	},
	# Nothing flies in these three. The ground does the work.
	"Quake!": {
		"cues": [[1.75, "SA_tremor.ogg"]], "shake": [1.7, 4.2, 0.45],
		"cards": [{"on": "cog", "file": "puff", "tint": Color(0.8, 0.72, 0.6), "at": Vector3(0, 0.05, 0), "speed": 5.0, "life": 0.9, "count": 26, "size": 1.2, "start": 1.7, "dur": 0.7, "spread": 85.0},
			{"on": "toon", "file": "puff", "tint": Color(0.8, 0.72, 0.6), "at": Vector3(0, 0.2, 0), "speed": 2.0, "life": 0.8, "count": 10, "size": 0.9, "start": 1.8, "dur": 2.0, "spread": 80.0}],
	},
	"Shake!": {
		"cues": [[0.9, "SA_tremor.ogg"]], "shake": [1.0, 3.2, 0.3],
		"cards": [{"on": "cog", "file": "puff", "tint": Color(0.8, 0.72, 0.6), "at": Vector3(0, 0.05, 0), "speed": 4.0, "life": 0.8, "count": 18, "size": 1.0, "start": 1.0, "dur": 0.6, "spread": 85.0},
			{"on": "toon", "file": "puff", "tint": Color(0.8, 0.72, 0.6), "at": Vector3(0, 0.2, 0), "speed": 2.0, "life": 0.8, "count": 8, "size": 0.8, "start": 1.1, "dur": 1.6, "spread": 80.0}],
	},
	"Tremor!": {
		"shake": [1.0, 3.4, 0.36],
		"cards": [{"on": "cog", "file": "puff", "tint": Color(0.8, 0.72, 0.6), "at": Vector3(0, 0.05, 0), "speed": 4.0, "life": 0.8, "count": 20, "size": 1.0, "start": 1.0, "dur": 0.7, "spread": 85.0},
			{"on": "toon", "file": "puff", "tint": Color(0.8, 0.72, 0.6), "at": Vector3(0, 0.2, 0), "speed": 2.0, "life": 0.8, "count": 8, "size": 0.8, "start": 1.1, "dur": 1.8, "spread": 80.0}],
	},
	"Red Tape!": {"stage": [
		{"mesh": "tape", "on": "toon", "at": Vector3(0, 0.7, 0), "from": 3.45, "until": 7.0, "size": 1.0, "grow": [[3.45, 0.2], [3.65, 1.0], [6.7, 1.0], [7.0, 0.05]], "hit": true},
		{"mesh": "tape", "on": "toon", "at": Vector3(0, 1.35, 0), "from": 3.55, "until": 7.0, "size": 1.0, "grow": [[3.55, 0.2], [3.75, 1.0], [6.7, 1.0], [7.0, 0.05]], "hit": true},
		{"mesh": "tape", "on": "toon", "at": Vector3(0, 2.0, 0), "from": 3.65, "until": 7.0, "size": 0.9, "grow": [[3.65, 0.2], [3.85, 1.0], [6.7, 1.0], [7.0, 0.05]], "hit": true},
	]},
	"Rolodex!": {"cards": [
		{"on": "cog", "file": "index-card", "tint": _W, "at": Vector3(0.5, 0.62, -1.0), "speed": 1.6, "life": 0.9, "count": 12, "size": 0.5, "start": 2.6, "dur": 1.9, "spread": 50.0, "gravity": -7.0},
		{"on": "cog", "file": "index-card", "tint": _W, "at": Vector3(0.4, 0.66, -1.2), "speed": 8.0, "life": 0.8, "count": 26, "size": 0.65, "start": 3.1, "dur": 1.4, "spread": 9.0},
		{"on": "toon", "file": "index-card", "tint": _W, "at": Vector3(0, 3.0, 0), "speed": 3.0, "life": 0.9, "count": 16, "size": 0.5, "start": 3.9, "dur": 0.8, "spread": 150.0, "gravity": -7.0},
	]},
	"Watercooler!": {
		"hit": ["cringe", 3.33], "dodge": ["sidestep-left", 2.4],
		"stage": [{"prop": "glare-beam", "on": "beam", "hand": _L, "from": 3.1, "until": 3.75, "size": 2.0, "color": Color(0.55, 0.8, 1.0, 0.75), "aim": Vector3(0, 2.8, 0.2), "grow": [[3.1, 0.3], [3.2, 1.0], [3.6, 1.0], [3.75, 0.1]]}],
		"cards": [
			{"on": "cog", "file": "raindrop", "tint": _W, "at": Vector3(0.6, 0.5, -1.2), "speed": 8.0, "life": 0.55, "count": 24, "size": 0.35, "start": 3.1, "dur": 0.6, "spread": 6.0},
			{"on": "toon", "file": "raindrop", "tint": _W, "at": Vector3(0, 2.8, 0), "speed": 5.0, "life": 0.8, "count": 34, "size": 0.4, "start": 3.25, "dur": 0.6, "spread": 100.0, "gravity": -11.0},
		],
		"tint": [Color(0.6, 0.8, 1.0), [[3.25, 0.0], [3.4, 0.5], [4.6, 0.0]]],
	},
	"Evil Eye!": {"hit": ["duck", 2.44], "dodge": ["duck", 1.64],
		"splices": [{"clip": "duck", "delay": 0.01, "start": 0.01, "play": 1.4}, {"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.0}],
		"cards": [{"on": "toon", "file": "star", "tint": Color(1.0, 0.6, 0.9), "at": Vector3(0, 2.6, 0), "speed": 4.0, "life": 0.5, "count": 14, "size": 0.4, "start": 3.9, "dur": 0.25, "spread": 180.0}]},
	"Glower Power!": {"cards": [{"on": "toon", "file": "star", "tint": _W, "at": Vector3(0, 2.6, 0), "speed": 4.0, "life": 0.45, "count": 16, "size": 0.35, "start": 1.5, "dur": 0.35, "spread": 180.0}]},
	# A whole flock, from four to seven of them in the original.
	"Pecking Order!": {
		"splices": [{"clip": "cringe", "delay": 0.01, "start": 0.14, "play": 0.21}, {"clip": "cringe", "delay": 0.01, "start": 0.14, "play": 0.13}, {"clip": "cringe", "delay": 0.01, "start": 0.43, "play": 0.0}],
		"stage": [
			{"prop": "bird", "on": "shot", "hand": _R, "aim": Vector3(1.6, 3.0, 0), "from": 3.2, "until": 4.3, "size": 9.0, "grow": [[3.2, 0.05], [3.35, 1.0]]},
			{"prop": "bird", "on": "shot", "hand": _R, "aim": Vector3(-1.5, 3.6, 0), "from": 3.25, "until": 4.35, "size": 9.0, "grow": [[3.25, 0.05], [3.4, 1.0]]},
			{"prop": "bird", "on": "shot", "hand": _R, "aim": Vector3(0.8, 1.8, 0), "from": 3.3, "until": 4.4, "size": 9.0, "grow": [[3.3, 0.05], [3.45, 1.0]]},
			{"prop": "bird", "on": "shot", "hand": _R, "aim": Vector3(-0.9, 2.2, 0), "from": 3.35, "until": 4.45, "size": 9.0, "grow": [[3.35, 0.05], [3.5, 1.0]]},
			{"prop": "bird", "on": "shot", "hand": _R, "aim": Vector3(0.1, 4.0, 0), "from": 3.4, "until": 4.5, "size": 9.0, "grow": [[3.4, 0.05], [3.55, 1.0]]},
		],
	},
	"Throw Book!": {"hit": ["conked", 3.4], "dodge": ["sidestep-left", 2.7], "flight": [3.03, 0.4], "tumble": 1.4, "cues": [[2.9, "SA_powertie_throw.ogg"], [3.4, "SA_canned_impact_only.ogg", true]],
		"cards": [{"on": "toon", "file": "star", "tint": _YELLOW, "at": Vector3(0, 3.0, 0), "speed": 5.0, "life": 0.5, "count": 16, "size": 0.4, "start": 3.4, "dur": 0.25, "spread": 180.0}]},
	"Cigar Smoke!": {"hit": ["cringe", 4.4], "dodge": ["duck", 3.6],
		"cards": [
			{"on": "cog", "file": "puff", "tint": Color(0.75, 0.75, 0.78), "at": Vector3(0, 0.82, -1.3), "speed": 6.0, "life": 1.4, "count": 20, "size": 1.2, "start": 3.2, "dur": 2.0, "spread": 14.0},
			{"on": "toon", "file": "puff", "tint": Color(0.6, 0.6, 0.63), "at": Vector3(0, 2.8, 0), "speed": 1.0, "life": 1.1, "count": 10, "size": 1.3, "start": 4.4, "dur": 1.6, "spread": 180.0},
		]},
	"Song And Dance!": {"hit": ["cringe", 3.0], "dodge": ["duck", 2.2], "cues": [[1.0, "SA_razzle_dazzle.ogg"]],
		"cards": [
			{"on": "cog", "file": "music-note", "tint": _YELLOW, "at": Vector3(0, 0.85, -1.2), "speed": 7.0, "life": 1.3, "count": 14, "size": 0.9, "start": 1.0, "dur": 3.6, "spread": 20.0},
			{"on": "cog", "file": "music-note", "tint": _BLUE, "at": Vector3(0, 0.85, -1.2), "speed": 7.0, "life": 1.3, "count": 12, "size": 0.8, "start": 1.3, "dur": 3.6, "spread": 24.0},
		]},
	"Flood The Market!": {"hit": ["slip-backward", 2.0], "dodge": ["jump", 1.2], "cues": [[1.0, "SA_glower_power.ogg"]],
		"cards": [
			{"on": "cog", "file": "dollar", "tint": _W, "at": Vector3(0, 0.4, -1.4), "speed": 9.0, "life": 0.9, "count": 60, "size": 0.7, "start": 1.1, "dur": 1.6, "spread": 25.0},
			{"on": "toon", "file": "dollar", "tint": _W, "at": Vector3(0, 0.6, 0), "speed": 4.5, "life": 1.1, "count": 30, "size": 0.6, "start": 2.0, "dur": 1.2, "spread": 70.0, "gravity": -8.0},
		]},
	"Pick Pocket!": {"cards": [{"on": "toon", "file": "dollar", "tint": _W, "at": Vector3(0, 1.8, 0), "speed": 3.0, "life": 0.9, "count": 8, "size": 0.45, "start": 0.6, "dur": 0.4, "spread": 90.0, "gravity": -7.0}]},
	"Hang Up!": {"cards": [{"on": "toon", "file": "star", "tint": _YELLOW, "at": Vector3(0, 3.0, 0), "speed": 4.0, "life": 0.5, "count": 14, "size": 0.4, "start": 5.5, "dur": 0.3, "spread": 180.0}]},
}


## Buzz Word comes sooner from the short, round Cogs.
static func row(title: String, body := "c") -> Dictionary:
	var move: Dictionary = _ROWS.get(title, {})
	if title != "Buzz Word!" or body != "b":
		return move
	var early := move.duplicate(true)
	for card: Dictionary in early["cards"]:
		card["start"] = float(card["start"]) - 2.7
	return early


static func has(title: String) -> bool:
	return _ROWS.has(title)


static func clip_seconds(anim: String) -> float:
	return float(_CLIPS.get(anim, 0.0))
