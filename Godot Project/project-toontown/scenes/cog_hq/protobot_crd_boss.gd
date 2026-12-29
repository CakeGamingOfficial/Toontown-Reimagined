extends Node3D

## The Chief Research Director, moved joint by joint. play() starts a move from
## any point in it, so every player's game can show the same moment, and beat
## says when something in that move happens (the arm turns dangerous, the fists
## land, the gadget leaves the hand). The boss faces this node's +Z.
##
## A move is a list of keys: a time, then where each joint is by then, in
## degrees. Joints left out go back to rest. A name ending in "+" moves the part
## instead of turning it. "CraneL>" and "CraneR>" give a spot for the crane's
## wrist to reach: the angle round the boss (0 is ahead, 90 is the boss's left,
## which is the viewer's right), how far out, and how high.

const _LIGHT := preload("res://scenes/chars/painted_light.gd")
signal beat(move: String, what: String)
signal finished(move: String)

const SIZE := 1.8
const _MODEL := preload("res://assets/cogs/bosses/protobot_crd.glb")
const _GADGET := preload("res://assets/cogs/bosses/protobot_gadget.glb")
const _DOT := preload("res://assets/battle/particles/soft-dot.png")
const _SFX := "res://assets/cogs/bosses/audio/"
const _BATTLE := "res://assets/audio/battle/"

const MOVES := {
	"talk": {"for": 4.0, "loop": true, "keys": [
		[0.0, {"ArmL": Vector3(-20, 0, -48), "ForeL": Vector3(-58, 0, -22), "Head": Vector3(0, 8, 3)}],
		[1.0, {"ArmL": Vector3(-34, 0, -40), "ForeL": Vector3(-74, 0, 10), "HandL": Vector3(0, 60, 0), "Head": Vector3(-4, -6, -3), "Torso": Vector3(2, 5, 0)}],
		[2.0, {"ArmL": Vector3(-16, 0, -30), "ArmR": Vector3(-20, 0, 50), "ForeR": Vector3(-60, 0, 24), "Head": Vector3(3, -12, 4)}],
		[3.0, {"ArmL": Vector3(-26, 0, -58), "ForeL": Vector3(-56, 0, -30), "ArmR": Vector3(-26, 0, 58), "ForeR": Vector3(-56, 0, 30), "Head": Vector3(-6, 0, 0), "Torso": Vector3(-3, 0, 0)}],
		[4.0, {"ArmL": Vector3(-20, 0, -48), "ForeL": Vector3(-58, 0, -22), "Head": Vector3(0, 8, 3)}]]},
	"laugh": {"for": 2.6, "keys": [
		[0.35, {"Torso": Vector3(-9, 0, 0), "Head": Vector3(-20, 0, 0), "Jaw": Vector3(20, 0, 0), "ArmL": Vector3(-6, 0, -44), "ForeL": Vector3(-96, 0, 46), "ArmR": Vector3(-6, 0, 44), "ForeR": Vector3(-96, 0, -46), "BrowLeft+": Vector3(0, 0.2, 0), "BrowRight+": Vector3(0, 0.2, 0)}],
		[2.0, {"Torso": Vector3(-9, 0, 0), "Head": Vector3(-20, 0, 0), "Jaw": Vector3(20, 0, 0), "ArmL": Vector3(-6, 0, -44), "ForeL": Vector3(-96, 0, 46), "ArmR": Vector3(-6, 0, 44), "ForeR": Vector3(-96, 0, -46), "BrowLeft+": Vector3(0, 0.2, 0), "BrowRight+": Vector3(0, 0.2, 0)}],
		[2.6, {}]], "shake": [0.35, 2.1, 9.0, 4.0], "sound": [[0.2, _SFX + "Boss_COG_VO_murmur.ogg"]]},
	"point": {"for": 2.4, "keys": [
		[0.3, {"Torso": Vector3(-7, -16, 0), "ArmL": Vector3(-70, 0, -60), "ForeL": Vector3(-95, 0, 20), "Head": Vector3(-6, 10, 0)}],
		[0.55, {"Torso": Vector3(12, 14, 0), "ArmL": Vector3(-84, 0, 6), "ForeL": Vector3(-6, 0, 0), "HandL": Vector3(0, 90, 0), "FingerL2": Vector3(-88, 0, 0), "FingerL3": Vector3(-88, 0, 0), "Head": Vector3(6, -10, 0), "Jaw": Vector3(15, 0, 0), "BrowLeft": Vector3(0, 0, -28), "BrowLeft+": Vector3(0, -0.12, 0)}, "in"],
		[1.8, {"Torso": Vector3(12, 14, 0), "ArmL": Vector3(-84, 0, 6), "ForeL": Vector3(-6, 0, 0), "HandL": Vector3(0, 90, 0), "FingerL2": Vector3(-88, 0, 0), "FingerL3": Vector3(-88, 0, 0), "Head": Vector3(6, -10, 0), "Jaw": Vector3(8, 0, 0), "BrowLeft": Vector3(0, 0, -28), "BrowLeft+": Vector3(0, -0.12, 0)}],
		[2.4, {}]], "beats": [[0.55, "point"]], "sound": [[0.45, _SFX + "Boss_COG_VO_question.ogg"]]},
	"sweep": {"for": 4.2, "keys": [
		[0.7, {"Torso": Vector3(8, -58, 0), "Head": Vector3(6, 34, 0), "CraneR>": Vector3(-72, 6.0, 7.0), "Prongs": Vector3(24, 0, 0), "Jaw": Vector3(6, 0, 0), "Base+": Vector3(0, 0, -0.8)}],
		[1.25, {"Torso": Vector3(30, -78, 0), "Head": Vector3(-8, 46, 0), "CraneR>": Vector3(-92, 7.2, 1.9), "Prongs": Vector3(24, 0, 0), "Base+": Vector3(0, 0, 3.4)}, "in"],
		[2.45, {"Torso": Vector3(30, 78, 0), "Head": Vector3(-8, -30, 0), "CraneR>": Vector3(92, 7.2, 1.9), "Prongs": Vector3(24, 0, 0), "Jaw": Vector3(14, 0, 0), "Base+": Vector3(0, 0, 3.4)}, "flat"],
		[3.0, {"Torso": Vector3(8, 40, 0), "CraneR>": Vector3(80, 6.0, 7.0), "Base+": Vector3(0, 0, 2.0)}],
		[4.2, {}]], "beats": [[0.0, "ready"], [1.25, "hot"], [2.45, "safe"]], "sound": [[0.1, _SFX + "CHQ_VP_raise_up.ogg"], [1.25, _SFX + "CHQ_VP_swipe.ogg"]]},
	"gadget": {"for": 3.8, "keys": [
		[0.6, {"Torso": Vector3(20, 26, -8), "Head": Vector3(16, -8, 0), "ArmR": Vector3(-42, 0, 6), "ForeR": Vector3(-14, 0, 0), "FingersR": Vector3(20, 0, 0)}],
		[1.2, {"Torso": Vector3(-3, -6, 0), "Head": Vector3(8, 14, 4), "ArmR": Vector3(-44, 0, 2), "ForeR": Vector3(-86, 0, -26), "ArmL": Vector3(-46, 0, -6), "ForeL": Vector3(-78, 0, 36)}],
		[2.2, {"Torso": Vector3(-3, -6, 0), "Head": Vector3(8, 14, -4), "ArmR": Vector3(-44, 0, 2), "ForeR": Vector3(-86, 0, -26), "ArmL": Vector3(-46, 0, -6), "ForeL": Vector3(-78, 0, 36), "Jaw": Vector3(8, 0, 0)}],
		[2.55, {"Torso": Vector3(-10, 30, 0), "ArmR": Vector3(24, 0, 26), "ForeR": Vector3(-50, 0, 0), "Head": Vector3(-4, -18, 0)}],
		[2.85, {"Torso": Vector3(14, -14, 0), "ArmR": Vector3(-78, 0, 8), "ForeR": Vector3(-8, 0, 0), "FingersR": Vector3(24, 0, 0), "Head": Vector3(0, 10, 0), "Jaw": Vector3(14, 0, 0)}, "in"],
		[3.8, {}]], "beats": [[0.6, "take"], [2.8, "throw"]], "sound": [[0.5, _SFX + "CHQ_VP_door_open.ogg"], [2.75, _BATTLE + "TL_rake_throw_only.ogg"]]},
	"shock": {"for": 3.4, "keys": [
		[0.7, {"Torso": Vector3(-12, 0, 0), "Head": Vector3(-14, 0, 0), "ArmL": Vector3(-164, 0, -16), "ForeL": Vector3(-30, 0, 12), "ArmR": Vector3(-164, 0, 16), "ForeR": Vector3(-30, 0, -12), "Jaw": Vector3(16, 0, 0)}],
		[1.05, {"Torso": Vector3(-14, 0, 0), "Head": Vector3(-16, 0, 0), "ArmL": Vector3(-168, 0, -16), "ForeL": Vector3(-34, 0, 12), "ArmR": Vector3(-168, 0, 16), "ForeR": Vector3(-34, 0, -12), "Jaw": Vector3(16, 0, 0)}],
		[1.25, {"Torso": Vector3(16, 0, 0), "Head": Vector3(12, 0, 0), "ArmL": Vector3(-48, 0, -2), "ForeL": Vector3(-30, 0, 4), "ArmR": Vector3(-48, 0, 2), "ForeR": Vector3(-30, 0, -4)}, "in"],
		[2.5, {"Torso": Vector3(14, 0, 0), "Head": Vector3(4, 0, 0), "ArmL": Vector3(-48, 0, -2), "ForeL": Vector3(-30, 0, 4), "ArmR": Vector3(-48, 0, 2), "ForeR": Vector3(-30, 0, -4), "Jaw": Vector3(10, 0, 0)}],
		[3.4, {}]], "shake": [1.25, 2.4, 26.0, 1.2], "beats": [[0.0, "warn"], [1.25, "slam"], [2.4, "safe"]], "sound": [[0.3, _SFX + "Boss_COG_VO_grunt.ogg"], [1.22, _SFX + "CHQ_SOS_cage_land.ogg"]]},
	"erase": {"for": 4.0, "keys": [
		[0.7, {"Torso": Vector3(6, -12, 0), "Head": Vector3(-6, -16, 0), "CraneL>": Vector3(-34, 6.4, 11.0)}],
		[1.0, {"Torso": Vector3(8, -10, 0), "Head": Vector3(-4, -14, 0), "CraneL>": Vector3(-6, 7.2, 10.2)}],
		[1.3, {"Torso": Vector3(8, -18, 0), "Head": Vector3(-4, -22, 0), "CraneL>": Vector3(-44, 7.2, 9.4)}],
		[1.6, {"Torso": Vector3(8, -10, 0), "Head": Vector3(0, -14, 0), "CraneL>": Vector3(-6, 7.2, 8.6)}],
		[1.9, {"Torso": Vector3(8, -18, 0), "Head": Vector3(0, -22, 0), "CraneL>": Vector3(-44, 7.2, 7.8)}],
		[2.2, {"Torso": Vector3(8, -10, 0), "Head": Vector3(4, -14, 0), "CraneL>": Vector3(-6, 7.2, 7.0)}],
		[2.9, {"Torso": Vector3(-4, 0, 0), "Head": Vector3(-6, 6, 8), "Jaw": Vector3(10, 0, 0), "CraneL>": Vector3(-50, 6.0, 11.0)}],
		[4.0, {}]], "beats": [[0.0, "ready"], [2.2, "gone"]], "sound": [[0.9, _BATTLE + "TL_presentation.ogg"]]},
	"shield": {"for": 2.0, "keys": [
		[0.45, {"Torso": Vector3(10, 0, 0), "Head": Vector3(14, 0, 0), "ArmL": Vector3(-56, 0, 20), "ForeL": Vector3(-88, 0, 34), "ArmR": Vector3(-56, 0, -20), "ForeR": Vector3(-88, 0, -34)}],
		[0.8, {"Torso": Vector3(-9, 0, 0), "Head": Vector3(-10, 0, 0), "ArmL": Vector3(-20, 0, -92), "ForeL": Vector3(-20, 0, -20), "ArmR": Vector3(-20, 0, 92), "ForeR": Vector3(-20, 0, 20), "Jaw": Vector3(12, 0, 0)}, "in"],
		[1.3, {"Torso": Vector3(-9, 0, 0), "Head": Vector3(-10, 0, 0), "ArmL": Vector3(-20, 0, -92), "ForeL": Vector3(-20, 0, -20), "ArmR": Vector3(-20, 0, 92), "ForeR": Vector3(-20, 0, 20)}],
		[2.0, {}]], "beats": [[0.8, "up"]], "sound": [[0.7, _SFX + "CHQ_VP_spin.ogg"]]},
	"angry": {"for": 2.8, "keys": [
		[0.4, {"Torso": Vector3(8, 0, 0), "Head": Vector3(12, 0, 0), "ArmL": Vector3(-30, 0, -40), "ForeL": Vector3(-112, 0, 20), "ArmR": Vector3(-30, 0, 40), "ForeR": Vector3(-112, 0, -20), "BrowLeft": Vector3(0, 0, -32), "BrowRight": Vector3(0, 0, 32), "BrowLeft+": Vector3(0, -0.18, 0), "BrowRight+": Vector3(0, -0.18, 0)}],
		[1.2, {"Torso": Vector3(-8, 0, 0), "Head": Vector3(-16, 0, 0), "ArmL": Vector3(-14, 0, -70), "ForeL": Vector3(-100, 0, 0), "ArmR": Vector3(-14, 0, 70), "ForeR": Vector3(-100, 0, 0), "Jaw": Vector3(20, 0, 0), "BrowLeft": Vector3(0, 0, -32), "BrowRight": Vector3(0, 0, 32), "BrowLeft+": Vector3(0, -0.18, 0), "BrowRight+": Vector3(0, -0.18, 0)}],
		[2.2, {"Torso": Vector3(-8, 0, 0), "Head": Vector3(-16, 0, 0), "ArmL": Vector3(-14, 0, -70), "ForeL": Vector3(-100, 0, 0), "ArmR": Vector3(-14, 0, 70), "ForeR": Vector3(-100, 0, 0), "Jaw": Vector3(20, 0, 0), "BrowLeft": Vector3(0, 0, -32), "BrowRight": Vector3(0, 0, 32), "BrowLeft+": Vector3(0, -0.18, 0), "BrowRight+": Vector3(0, -0.18, 0)}],
		[2.8, {}]], "shake": [0.4, 2.3, 22.0, 2.2], "beats": [[0.9, "steam"]], "sound": [[0.8, _SFX + "AA_sound_aoogah.ogg"]]},
	"dizzy": {"for": 4.0, "loop": true, "enter": 0.7, "keys": [
		[0.0, {"Torso": Vector3(13, 0, 7), "Head": Vector3(22, 0, 16), "Jaw": Vector3(17, 0, 0), "BrowLeft": Vector3(0, 0, 18), "BrowRight": Vector3(0, 0, -18), "BrowLeft+": Vector3(0, 0.2, 0), "BrowRight+": Vector3(0, 0.15, 0), "EyeLeft": Vector3(22, -18, 0), "ArmL": Vector3(-14, 0, -10), "ForeL": Vector3(-14, 0, 0), "ArmR": Vector3(-14, 0, 10), "ForeR": Vector3(-14, 0, 0), "CraneL": Vector3(38, 0, 236), "TipL": Vector3(-60, 0, 46), "CraneR": Vector3(38, 0, 124), "TipR": Vector3(-60, 0, -46)}],
		[2.0, {"Torso": Vector3(13, 0, -7), "Head": Vector3(22, 0, -16), "Jaw": Vector3(12, 0, 0), "BrowLeft": Vector3(0, 0, 18), "BrowRight": Vector3(0, 0, -18), "BrowLeft+": Vector3(0, 0.2, 0), "BrowRight+": Vector3(0, 0.15, 0), "EyeLeft": Vector3(-14, 20, 0), "ArmL": Vector3(-20, 0, -4), "ForeL": Vector3(-14, 0, 0), "ArmR": Vector3(-20, 0, 4), "ForeR": Vector3(-14, 0, 0), "CraneL": Vector3(46, 0, 230), "TipL": Vector3(-52, 0, 46), "CraneR": Vector3(46, 0, 130), "TipR": Vector3(-52, 0, -46)}],
		[4.0, {"Torso": Vector3(13, 0, 7), "Head": Vector3(22, 0, 16), "Jaw": Vector3(17, 0, 0), "BrowLeft": Vector3(0, 0, 18), "BrowRight": Vector3(0, 0, -18), "BrowLeft+": Vector3(0, 0.2, 0), "BrowRight+": Vector3(0, 0.15, 0), "EyeLeft": Vector3(22, -18, 0), "ArmL": Vector3(-14, 0, -10), "ForeL": Vector3(-14, 0, 0), "ArmR": Vector3(-14, 0, 10), "ForeR": Vector3(-14, 0, 0), "CraneL": Vector3(38, 0, 236), "TipL": Vector3(-60, 0, 46), "CraneR": Vector3(38, 0, 124), "TipR": Vector3(-60, 0, -46)}]],
		"sound": [[0.0, _SFX + "CHQ_VP_reeling_backwards.ogg"]]},
	"recover": {"for": 1.4, "keys": [
		[0.3, {"Head": Vector3(8, -26, 0), "Torso": Vector3(4, 0, 0)}], [0.5, {"Head": Vector3(6, 26, 0)}], [0.7, {"Head": Vector3(4, -22, 0)}], [0.9, {"Head": Vector3(0, 18, 0)}], [1.4, {}]],
		"sound": [[0.1, _SFX + "Boss_COG_VO_question.ogg"]]},
	"fall": {"for": 8.0, "stay": true, "keys": [
		[0.5, {"Torso": Vector3(10, 0, 0), "Head": Vector3(24, 0, 0), "BrowLeft+": Vector3(0, 0.25, 0), "BrowRight+": Vector3(0, 0.25, 0), "EyeLeft": Vector3(26, 0, 0)}],
		[1.5, {"Torso": Vector3(10, 0, 0), "Head": Vector3(30, 0, 0), "BrowLeft+": Vector3(0, 0.3, 0), "BrowRight+": Vector3(0, 0.3, 0), "EyeLeft": Vector3(30, 0, 0), "Jaw": Vector3(6, 0, 0)}],
		[1.9, {"Head": Vector3(-6, 0, 0), "BrowLeft": Vector3(0, 0, 22), "BrowRight": Vector3(0, 0, -22), "BrowLeft+": Vector3(0, 0.4, 0), "BrowRight+": Vector3(0, 0.35, 0), "Jaw": Vector3(4, 0, 0)}],
		[2.7, {"Head": Vector3(-6, 0, 0), "BrowLeft": Vector3(0, 0, 22), "BrowRight": Vector3(0, 0, -22), "BrowLeft+": Vector3(0, 0.4, 0), "BrowRight+": Vector3(0, 0.35, 0), "Jaw": Vector3(4, 0, 0), "ArmL": Vector3(-20, 0, -40), "ForeL": Vector3(-60, 0, -50), "ArmR": Vector3(-20, 0, 40), "ForeR": Vector3(-60, 0, 50)}],
		[3.0, {"Head": Vector3(-24, 0, 0), "Jaw": Vector3(22, 0, 0), "ArmL": Vector3(-10, 0, -158), "ForeL": Vector3(0, 0, 0), "ArmR": Vector3(-10, 0, 158), "ForeR": Vector3(0, 0, 0), "CraneL": Vector3(0, 0, 188), "TipL": Vector3(0, 0, 0), "CraneR": Vector3(0, 0, 172), "TipR": Vector3(0, 0, 0), "BrowLeft+": Vector3(0, 0.4, 0), "BrowRight+": Vector3(0, 0.35, 0)}, "in"],
		[3.6, {"Head": Vector3(-24, 0, 0), "Jaw": Vector3(22, 0, 0), "ArmL": Vector3(-10, 0, -158), "ForeL": Vector3(0, 0, 0), "ArmR": Vector3(-10, 0, 158), "ForeR": Vector3(0, 0, 0), "CraneL": Vector3(0, 0, 188), "TipL": Vector3(0, 0, 0), "CraneR": Vector3(0, 0, 172), "TipR": Vector3(0, 0, 0), "BrowLeft+": Vector3(0, 0.4, 0), "BrowRight+": Vector3(0, 0.35, 0)}],
		[4.0, {"Head": Vector3(-24, 0, -8), "Jaw": Vector3(10, 0, 0), "ArmL": Vector3(-10, 0, -128), "ForeL": Vector3(0, 0, 0), "ArmR": Vector3(-10, 0, 176), "ForeR": Vector3(0, 0, 0), "CraneL": Vector3(0, 0, 203), "TipL": Vector3(0, 0, 0), "CraneR": Vector3(0, 0, 181), "TipR": Vector3(0, 0, 0), "BrowLeft+": Vector3(0, 0.4, 0), "BrowRight+": Vector3(0, 0.35, 0)}],
		[4.4, {"Head": Vector3(-24, 0, 8), "Jaw": Vector3(22, 0, 0), "ArmL": Vector3(-10, 0, -176), "ForeL": Vector3(0, 0, 0), "ArmR": Vector3(-10, 0, 128), "ForeR": Vector3(0, 0, 0), "CraneL": Vector3(0, 0, 179), "TipL": Vector3(0, 0, 0), "CraneR": Vector3(0, 0, 157), "TipR": Vector3(0, 0, 0), "BrowLeft+": Vector3(0, 0.4, 0), "BrowRight+": Vector3(0, 0.35, 0)}],
		[4.8, {"Head": Vector3(-24, 0, -8), "Jaw": Vector3(10, 0, 0), "ArmL": Vector3(-10, 0, -128), "ForeL": Vector3(0, 0, 0), "ArmR": Vector3(-10, 0, 176), "ForeR": Vector3(0, 0, 0), "CraneL": Vector3(0, 0, 203), "TipL": Vector3(0, 0, 0), "CraneR": Vector3(0, 0, 181), "TipR": Vector3(0, 0, 0), "BrowLeft+": Vector3(0, 0.4, 0), "BrowRight+": Vector3(0, 0.35, 0)}],
		[5.2, {"Head": Vector3(-24, 0, 8), "Jaw": Vector3(22, 0, 0), "ArmL": Vector3(-10, 0, -176), "ForeL": Vector3(0, 0, 0), "ArmR": Vector3(-10, 0, 128), "ForeR": Vector3(0, 0, 0), "CraneL": Vector3(0, 0, 179), "TipL": Vector3(0, 0, 0), "CraneR": Vector3(0, 0, 157), "TipR": Vector3(0, 0, 0), "BrowLeft+": Vector3(0, 0.4, 0), "BrowRight+": Vector3(0, 0.35, 0)}],
		[5.6, {"Head": Vector3(-24, 0, -8), "Jaw": Vector3(10, 0, 0), "ArmL": Vector3(-10, 0, -128), "ForeL": Vector3(0, 0, 0), "ArmR": Vector3(-10, 0, 176), "ForeR": Vector3(0, 0, 0), "CraneL": Vector3(0, 0, 203), "TipL": Vector3(0, 0, 0), "CraneR": Vector3(0, 0, 181), "TipR": Vector3(0, 0, 0), "BrowLeft+": Vector3(0, 0.4, 0), "BrowRight+": Vector3(0, 0.35, 0)}],
		[6.0, {"Head": Vector3(-24, 0, 8), "Jaw": Vector3(22, 0, 0), "ArmL": Vector3(-10, 0, -176), "ForeL": Vector3(0, 0, 0), "ArmR": Vector3(-10, 0, 128), "ForeR": Vector3(0, 0, 0), "CraneL": Vector3(0, 0, 179), "TipL": Vector3(0, 0, 0), "CraneR": Vector3(0, 0, 157), "TipR": Vector3(0, 0, 0), "BrowLeft+": Vector3(0, 0.4, 0), "BrowRight+": Vector3(0, 0.35, 0)}],
		[6.4, {"Head": Vector3(-24, 0, -8), "Jaw": Vector3(10, 0, 0), "ArmL": Vector3(-10, 0, -128), "ForeL": Vector3(0, 0, 0), "ArmR": Vector3(-10, 0, 176), "ForeR": Vector3(0, 0, 0), "CraneL": Vector3(0, 0, 203), "TipL": Vector3(0, 0, 0), "CraneR": Vector3(0, 0, 181), "TipR": Vector3(0, 0, 0), "BrowLeft+": Vector3(0, 0.4, 0), "BrowRight+": Vector3(0, 0.35, 0)}]],
		"beats": [[0.2, "open"], [1.12, "plop"], [3.0, "drop"], [3.46, "splash"], [6.6, "sunk"], [7.0, "shut"]], "sound": [[0.2, _BATTLE + "TL_trap_door.ogg"], [0.6, _SFX + "CHQ_VP_collapse.ogg"], [2.9, _BATTLE + "incoming_whistleALT.ogg"], [1.1, "res://assets/audio/sfx/TT_splash1.ogg"], [3.42, "res://assets/audio/sfx/MG_cannon_splash.ogg"], [4.0, _BATTLE + "TL_quicksand.ogg"]]},
}
## The bench goes at this point in the fall, and the boss notices, then follows.
## Each drops freely to the acid, then sinks at its own pace.
const _BENCH_GOES := 0.75
const _BOSS_GOES := 2.85
const _GROUPS := {"Prongs": ["Prong1", "Prong2", "Prong3"], "FingersR": ["FingerR1", "FingerR2", "FingerR3"]}
const _UPPER := 4.6
const _LOWER := 4.3
const _BLEND := 0.25

var _model: Node3D
var _parts: Dictionary = {}
var _rest: Dictionary = {}
var _home: Dictionary = {}
var _move := ""
var _at := 0.0
var _age := 0.0
var _blend := 1.0
var _from: Dictionary = {}
var _from_at: Dictionary = {}
var _told := -1.0
var _speech := 0.0
var _jolt := 0.0
var _yaw_from := 0.0
var _yaw_to := 0.0
var _yaw_age := 1.0
var _yaw_for := 1.0
var _roll := 0.0
var _last_base := Vector3.ZERO
var _spun := 0.0
var _tag_at := Vector3.INF
var _head_box := AABB()
var _body: AnimatableBody3D
var _toy: Node3D
var _halo: Node3D
var _steam: CPUParticles3D
var _dust: CPUParticles3D
var _sparks: CPUParticles3D


func _ready() -> void:
	_model = _MODEL.instantiate() as Node3D
	_LIGHT.use(_model)
	_model.scale = Vector3.ONE * SIZE
	add_child(_model)
	for item: Node in _model.find_children("*", "Node3D", true, false):
		var part := item as Node3D
		_parts[String(part.name)] = part
		_rest[String(part.name)] = part.quaternion
		_home[String(part.name)] = part.position
	_make_solid()
	_make_extras()


## Starts a move. since is how long ago it started for everyone else.
func play(move: String, since: float = 0.0) -> float:
	if not MOVES.has(move):
		return 0.0
	if _move == "fall":
		_put_back()
	_from.clear()
	_from_at.clear()
	for part: String in _parts:
		_from[part] = (_parts[part] as Node3D).quaternion
		_from_at[part] = (_parts[part] as Node3D).position
	_move = move
	_at = since
	_told = since if since > 0.2 else -1.0
	_blend = clampf(since / _enter_time(), 0.0, 1.0)
	_halo.visible = move == "dizzy"
	if move != "gadget":
		_toy.visible = false
	return float(MOVES[move]["for"])


## Ends a move that loops, or cuts one short.
func rest() -> void:
	if _move == "":
		return
	var was := _move
	play("recover" if was == "dizzy" else was)
	if was != "dizzy":
		_move = ""
		_halo.visible = false
		_toy.visible = false


func moving() -> String:
	return _move


## Works the jaw for this long, over whatever else is going on.
func speak(seconds: float) -> void:
	_speech = seconds


## A flask has landed. The boss flinches without losing its place.
func flinch() -> void:
	_jolt = 1.0
	_sound(_SFX + "Boss_COG_VO_grunt.ogg")


## Rolls the bench round to look at a spot in the room.
func turn_to(spot: Vector3, seconds: float = 1.0) -> void:
	var gap := spot - global_position
	_yaw_from = rotation.y
	_yaw_to = _yaw_from + wrapf(atan2(gap.x, gap.z) - _yaw_from, -PI, PI)
	_yaw_age = 0.0
	_yaw_for = maxf(seconds, 0.01)


## The middle of the grab, for the sweep to hit with.
func grab_point() -> Vector3:
	return (_parts["Grab"] as Node3D).global_transform * Vector3(0, -1.0, 0)


## Where the gadget leaves the hand.
## Just above his head, wherever he is holding it. It trails a little, so
## talking does not shake his name.
func tag_point() -> Vector3:
	return _tag_at if _tag_at != Vector3.INF else _over_head()


func _over_head() -> Vector3:
	var head := _parts.get("Head") as Node3D
	if head == null:
		return global_position + Vector3.UP * 23.0
	if _head_box.size == Vector3.ZERO:
		var back := head.global_transform.affine_inverse()
		for node: Node in [head] + head.find_children("*", "MeshInstance3D", true, false):
			var shape := node as MeshInstance3D
			if shape == null:
				continue
			var box := (back * shape.global_transform) * shape.get_aabb()
			_head_box = box if _head_box.size == Vector3.ZERO else _head_box.merge(box)
	var held := head.global_transform * _head_box
	return Vector3(held.get_center().x, held.end.y + 0.1, held.get_center().z)


func hand_point() -> Vector3:
	return (_parts["HandR"] as Node3D).global_transform * Vector3(0, -1.0, 0)


func _process(delta: float) -> void:
	_age += delta
	_speech = maxf(0.0, _speech - delta)
	_jolt = move_toward(_jolt, 0.0, delta * 2.2)
	if _yaw_age < 1.0:
		_yaw_age = minf(1.0, _yaw_age + delta / _yaw_for)
		rotation.y = lerpf(_yaw_from, _yaw_to, smoothstep(0.0, 1.0, _yaw_age))
	if _move != "":
		_at += delta
		_tell()
	_blend = minf(1.0, _blend + delta / _enter_time())
	_pose()
	var over := _over_head()
	_tag_at = over if _tag_at.distance_to(over) > 12.0 else _tag_at.lerp(over, 1.0 - exp(-7.0 * delta))
	_spin(delta)
	_dress(delta)
	if _move == "":
		return
	var row: Dictionary = MOVES[_move]
	if bool(row.get("loop", false)):
		if _at >= float(row["for"]):
			_at -= float(row["for"])
			_told = _at
	elif _at >= float(row["for"]) and not bool(row.get("stay", false)):
		var done := _move
		_move = ""
		finished.emit(done)


func _enter_time() -> float:
	return float((MOVES.get(_move, {}) as Dictionary).get("enter", _BLEND))


## Sends out the beats and sounds passed since the last frame.
func _tell() -> void:
	var row: Dictionary = MOVES[_move]
	var was := _told
	_told = _at
	for cue: Array in row.get("sound", []):
		if float(cue[0]) > was and float(cue[0]) <= _at:
			_sound(String(cue[1]))
	for cue: Array in row.get("beats", []):
		if float(cue[0]) > was and float(cue[0]) <= _at:
			_on_beat(_move, String(cue[1]))
			beat.emit(_move, String(cue[1]))


func _on_beat(move: String, what: String) -> void:
	match what:
		"take":
			_toy.visible = true
		"throw":
			_toy.visible = false
		"slam":
			_jolt = 1.0
			_sparks.restart()
		"steam":
			_steam.restart()
		"gone":
			_dust.restart()
	if move == "dizzy":
		_halo.visible = true


# Posing


func _pose() -> void:
	var turns: Dictionary = {}
	var slides: Dictionary = {}
	var reach: Dictionary = {}
	if _move != "":
		_read_keys(turns, slides, reach)
	var calm := 0.35 if _move != "" and _move != "talk" else 1.0
	var sway := _sway(calm)
	for part: String in _parts:
		if part.begins_with("Wheel"):
			continue
		var node := _parts[part] as Node3D
		var turn: Quaternion = turns.get(part, _rest[part])
		if sway.has(part):
			turn = turn * Quaternion.from_euler(sway[part])
		var spot: Vector3 = (_home[part] as Vector3) + (slides.get(part, Vector3.ZERO) as Vector3)
		if _blend < 1.0 and _from.has(part) and not part.begins_with("Gear"):
			var the_ease := smoothstep(0.0, 1.0, _blend)
			turn = (_from[part] as Quaternion).slerp(turn, the_ease)
			spot = (_from_at[part] as Vector3).lerp(spot, the_ease)
		node.quaternion = turn
		node.position = spot
	_model.position = (slides.get("Base", Vector3.ZERO) as Vector3) * SIZE
	for side: String in reach:
		_reach(side, reach[side][0], float(reach[side][1]))
	if _move == "fall":
		_fall()


## Fills in every joint for this moment of the move.
func _read_keys(turns: Dictionary, slides: Dictionary, reach: Dictionary) -> void:
	var keys: Array = MOVES[_move]["keys"]
	var before: Array = [0.0, {}]
	var after: Array = keys[keys.size() - 1]
	for key: Array in keys:
		if float(key[0]) > _at:
			after = key
			break
		before = key
	var span := float(after[0]) - float(before[0])
	var along := clampf((_at - float(before[0])) / span, 0.0, 1.0) if span > 0.0 else 1.0
	match String(after[2]) if after.size() > 2 else "":
		"in":
			along = along * along
		"flat":
			along = lerpf(along, smoothstep(0.0, 1.0, along), 0.35)
		_:
			along = smoothstep(0.0, 1.0, along)
	var a: Dictionary = before[1]
	var b: Dictionary = after[1]
	var names: Dictionary = {}
	names.merge(a)
	names.merge(b)
	for wanted: String in names:
		if wanted.ends_with(">"):
			var spot: Vector3 = a.get(wanted, b.get(wanted))
			var spot_b: Vector3 = b.get(wanted, spot)
			reach[wanted.trim_suffix(">")] = [spot.lerp(spot_b, along), lerpf(1.0 if a.has(wanted) else 0.0, 1.0 if b.has(wanted) else 0.0, along)]
		elif wanted.ends_with("+"):
			slides[wanted.trim_suffix("+")] = (a.get(wanted, Vector3.ZERO) as Vector3).lerp(b.get(wanted, Vector3.ZERO), along)
		elif _GROUPS.has(wanted):
			# How far the prongs open, on top of where they rest.
			var open := (a.get(wanted, Vector3.ZERO) as Vector3).lerp(b.get(wanted, Vector3.ZERO), along)
			for part: String in _GROUPS[wanted]:
				turns[part] = (_rest[part] as Quaternion) * Quaternion(Vector3.RIGHT, -deg_to_rad(open.x))
		else:
			turns[wanted] = _turned(wanted, a).slerp(_turned(wanted, b), along)
			# Half a turn apart, a slerp would go the short way through the coat.
			if (wanted == "Torso" or wanted == "Head") and a.has(wanted) and b.has(wanted):
				var mid := (a[wanted] as Vector3).lerp(b[wanted], along)
				turns[wanted] = _from_degrees(mid)


func _turned(part: String, key: Dictionary) -> Quaternion:
	return _from_degrees(key[part]) if key.has(part) else _rest[part] as Quaternion


func _from_degrees(turn: Vector3) -> Quaternion:
	return Quaternion.from_euler(Vector3(deg_to_rad(turn.x), deg_to_rad(turn.y), deg_to_rad(turn.z)))


## The small movement that never stops: breathing, looking round, the jaw.
func _sway(calm: float) -> Dictionary:
	var shake := 0.0
	var row: Dictionary = MOVES.get(_move, {})
	if row.has("shake"):
		var s: Array = row["shake"]
		if _at >= float(s[0]) and _at < float(s[1]):
			shake = sin(_at * float(s[2])) * deg_to_rad(float(s[3]))
	var hit := sin(_jolt * 26.0) * _jolt * 0.12
	var jaw := absf(sin(_age * 9.0) * sin(_age * 5.3 + 1.0)) * 0.36 if _speech > 0.0 else 0.0
	return {
		"Torso": Vector3(sin(_age * 1.1) * 0.015 * calm + shake - _jolt * 0.14, sin(_age * 0.35) * 0.1 * calm, hit),
		"Head": Vector3(sin(_age * 1.1 + 0.6) * 0.03 * calm + shake - _jolt * 0.2, sin(_age * 0.47) * 0.2 * calm, sin(_age * 0.3) * 0.04 * calm + hit),
		"Jaw": Vector3(jaw + _jolt * 0.2, 0, 0),
		"ArmL": Vector3(sin(_age * 1.1 + 0.4) * 0.05 * calm, 0, 0),
		"ArmR": Vector3(sin(_age * 1.1 + 1.0) * 0.05 * calm, 0, 0),
		"CraneL": Vector3(sin(_age * 0.8) * 0.05, 0, sin(_age * 0.55) * 0.06) * calm,
		"CraneR": Vector3(sin(_age * 0.8 + 1.5) * 0.05, 0, sin(_age * 0.55 + 2.0) * 0.06) * calm,
		"TipL": Vector3(0, 0, sin(_age * 0.7 + 0.8) * 0.09) * calm,
		"TipR": Vector3(0, 0, sin(_age * 0.7 + 2.4) * 0.09) * calm,
		"EyeLeft": Vector3(0, sin(_age * 0.47 + 0.5) * 0.25 * calm, 0),
	}


## Bends a crane so its wrist gets to a spot, the elbow staying high and outside.
func _reach(crane: String, spot: Vector3, weight: float) -> void:
	var side := crane.right(1)
	var upper := _parts["Crane" + side] as Node3D
	var tip := _parts["Tip" + side] as Node3D
	var torso := _parts["Torso"] as Node3D
	var around := deg_to_rad(spot.x)
	var goal := torso.transform.affine_inverse() * Vector3(sin(around) * spot.y, spot.z, cos(around) * spot.y)
	var gap := goal - upper.position
	var far := clampf(gap.length(), 1.0, _UPPER + _LOWER - 0.02)
	var ahead := gap.normalized()
	var pole := Vector3(0.45 if side == "R" else -0.45, 1.0, 0.0)
	var lift := (pole - ahead * pole.dot(ahead)).normalized()
	var bend := acos(clampf((_UPPER * _UPPER + far * far - _LOWER * _LOWER) / (2.0 * _UPPER * far), -1.0, 1.0))
	var elbow := ahead * cos(bend) + lift * sin(bend)
	var fore := (ahead * far - elbow * _UPPER).normalized()
	var hinge := lift.cross(ahead).normalized()
	var upper_basis := Basis(hinge, -elbow, hinge.cross(-elbow)).orthonormalized()
	var fore_basis := Basis(hinge, -fore, hinge.cross(-fore)).orthonormalized()
	upper.quaternion = upper.quaternion.slerp(upper_basis.get_rotation_quaternion(), weight)
	tip.quaternion = tip.quaternion.slerp((upper_basis.inverse() * fore_basis).get_rotation_quaternion(), weight)


## The bench drops out from under the coat, the boss hangs there, then goes too.
func _fall() -> void:
	var bench := maxf(0.0, _at - _BENCH_GOES)
	var drop := _sunk(bench, 3.35, 5.0)
	(_parts["Bench"] as Node3D).position = (_home["Bench"] as Vector3) - Vector3(0, drop, 0)
	(_parts["Bench"] as Node3D).rotation = Vector3(bench * 0.5, 0, bench * 0.35)
	for index: int in 4:
		var wheel := _parts["Wheel%d" % (index + 1)] as Node3D
		var way := Vector3(-1.0 if index % 2 == 0 else 1.0, 0, 0.7 if index < 2 else -0.7)
		wheel.position = (_home["Wheel%d" % (index + 1)] as Vector3) - Vector3(0, drop, 0) + way * bench * 1.2
	var boss := maxf(0.0, _at - _BOSS_GOES)
	(_parts["Torso"] as Node3D).position.y -= _sunk(boss, 8.6, 4.2)
	_model.visible = _at < 7.2


## How far something has dropped: free until it meets the acid, then slowly.
func _sunk(seconds: float, clear: float, rate: float) -> float:
	var hit := sqrt(clear / 24.0)
	if seconds < hit:
		return 24.0 * seconds * seconds
	var under := seconds - hit
	return clear + 1.6 * (1.0 - exp(-under * 9.0)) + rate * under - sin(minf(under * 3.4, PI)) * 1.1


func _put_back() -> void:
	_model.visible = true
	for part: String in _parts:
		(_parts[part] as Node3D).quaternion = _rest[part]
		(_parts[part] as Node3D).position = _home[part]


## Gears always turn. The wheels turn as the bench rolls.
func _spin(delta: float) -> void:
	var hurry := 5.0 if _move == "angry" else 0.25 if _move == "dizzy" else 1.0
	_spun += delta * hurry
	for row: Array in [["GearBig", 0.8], ["GearSmall", -1.3], ["GearBack", 1.1]]:
		(_parts[row[0]] as Node3D).rotation = Vector3(0, 0, _spun * float(row[1]))
	_roll += (_model.position.z - _last_base.z) / (0.62 * SIZE)
	_last_base = _model.position
	if _yaw_age < 1.0:
		_roll += delta * 3.0
	if _move != "fall":
		for index: int in 4:
			(_parts["Wheel%d" % (index + 1)] as Node3D).rotation.x = _roll
	_body.position = _model.position
	_body.process_mode = Node.PROCESS_MODE_DISABLED if _move == "fall" else Node.PROCESS_MODE_INHERIT


# The rest of the boss


## Toons bump into the bench instead of walking through it.
func _make_solid() -> void:
	_body = AnimatableBody3D.new()
	_body.name = "Solid"
	_body.sync_to_physics = false
	_body.collision_layer = 1
	_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(9.3, 9.0, 5.2) * SIZE
	shape.shape = box
	shape.position.y = 4.5 * SIZE
	_body.add_child(shape)
	add_child(_body)


func _make_extras() -> void:
	_toy = _GADGET.instantiate() as Node3D
	_LIGHT.use(_toy)
	_toy.visible = false
	_toy.position = Vector3(0, -2.5, 0)
	_toy.scale = Vector3.ONE * 1.6
	(_parts["HandR"] as Node3D).add_child(_toy)
	# What a dizzy inventor sees: spare parts going round.
	_halo = Node3D.new()
	_halo.position = Vector3(0, 4.7, 0)
	_halo.visible = false
	(_parts["Head"] as Node3D).add_child(_halo)
	for index: int in 5:
		var source := _parts[["GearSmall", "GearBig", "GearBack"][index % 3]] as MeshInstance3D
		var piece := MeshInstance3D.new()
		piece.mesh = source.mesh
		piece.scale = Vector3.ONE * 0.9
		piece.position = Vector3(cos(TAU * index / 5.0), 0.0, sin(TAU * index / 5.0)) * 2.3
		_halo.add_child(piece)
	_steam = _puffs(Color(0.95, 0.97, 1.0, 1.0), 90, 1.5, Vector3(0, 1, 0), 6.0)
	_steam.position = Vector3(0, 3.6, 0)
	_steam.explosiveness = 0.1
	_steam.scale_amount_min = 0.7
	_steam.scale_amount_max = 1.5
	(_parts["Head"] as Node3D).add_child(_steam)
	_dust = _puffs(Color(1.0, 0.7, 0.72, 0.85), 40, 0.9, Vector3(0, -1, 0), 2.0)
	(_parts["Pencil"] as Node3D).add_child(_dust)
	_dust.position = Vector3(0, -3.0, 0)
	_sparks = _puffs(Color(1.0, 0.92, 0.35, 1.0), 110, 0.6, Vector3(0, 1, 0), 13.0)
	_sparks.position = Vector3(0, 4.7, 1.6)
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_sparks.emission_box_extents = Vector3(4.2, 0.1, 1.0)
	_sparks.explosiveness = 0.85
	_sparks.scale_amount_min = 0.3
	_sparks.scale_amount_max = 0.6
	_model.add_child(_sparks)


func _puffs(color: Color, amount: int, life: float, way: Vector3, speed: float) -> CPUParticles3D:
	var puffs := CPUParticles3D.new()
	puffs.emitting = false
	puffs.one_shot = true
	puffs.amount = amount
	puffs.lifetime = life
	puffs.explosiveness = 0.55
	puffs.direction = way
	puffs.spread = 65.0
	puffs.gravity = Vector3.ZERO
	puffs.initial_velocity_min = speed * 0.5
	puffs.initial_velocity_max = speed
	puffs.scale_amount_min = 0.4
	puffs.scale_amount_max = 0.8
	puffs.color = color
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	puffs.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = _DOT
	quad.material = paint
	puffs.mesh = quad
	return puffs


func _dress(delta: float) -> void:
	if _halo.visible:
		_halo.rotation.y += delta * 2.6
		for index: int in _halo.get_child_count():
			var piece := _halo.get_child(index) as Node3D
			piece.rotation = Vector3(_age * 2.0 + float(index), -_halo.rotation.y, 0)
			piece.position.y = sin(_age * 3.0 + float(index) * 1.3) * 0.25
	if _toy.visible:
		var key := _toy.find_child("Key", true, false) as Node3D
		if key != null:
			key.rotation.z = _age * 9.0


func _sound(path: String) -> void:
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var speaker := ToonAudio.effect_player()
	speaker.stream = stream
	speaker.volume_db = -4.0
	add_child(speaker)
	speaker.play()
	speaker.finished.connect(speaker.queue_free)
