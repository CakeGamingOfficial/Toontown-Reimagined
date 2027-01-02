class_name GagMovie
extends Node

## MovieThrow, MovieSquirt, MovieDrop, MovieTrap, MovieLure, MovieSound, and
## MovieHeal for a street battle. Props follow the original intervals. The
## camera cuts are MovieCamera's open shot, then the close shot.

const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _PACKED := preload("res://scenes/boot/packed_file.gd")
const _SCRAPS := preload("res://scenes/battle/cog_scraps.gd")
const _FAREWELL := preload("res://scenes/battle/boss_farewell.gd")
const _FINALE := preload("res://scenes/battle/cog_finale.gd")
const _PROPS := "res://assets/battle/props/"
const _CAMERA := preload("res://scenes/battle/battle_camera.gd")
const _PROP_POSE := preload("res://scenes/battle/prop_pose.gdshader")
const _GAG_PAINT := preload("res://scenes/battle/gag_paint.gd")
const _CLASSIC_PROP_FINISH := preload("res://scenes/battle/cog_classic_prop_finish.gd")
const _RAY := preload("res://scenes/battle/gag_ray.gdshader")
const _WAVE := preload("res://scenes/battle/gag_wave.gdshader")
const _TOON_MOVES := preload("res://scenes/battle/toon_moves.gd")
const _SFX := "res://assets/audio/battle/"
const _PORTAL := preload("res://scenes/playgrounds/teleport_portal.gd")
const _HEIGHT := 4.88
# Panda Z-up into Godot Y-up. Storm-cloud bolts are cards in local X/Z, so this stands them up.
const _Z_UP := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
# MovieUtil.SPRAY_LEN. The spray mesh runs along local +Y, from the nozzle out.
const _SPRAY_LEN := 1.5
const _SPRAY_SCALE: Array[float] = [0.2, 0.3, 0.1, 0.6, 0.8, 1.0, 2.0]
# MovieUtil.SUIT_LOSE_DURATION. The lose-mod plays after the hit react.
const LOSE_SECONDS := 8.25
## A v3.0 Cog is drawn back in and says its line before anyone else goes.
const LASER_SECONDS := 2.8
## MovieTrap.createCartoonExplosionTrack. dust-chan is 40 frames at 24 fps.
const DUST_SECONDS := 39.0 / 24.0
## MovieFire. The button press and the cannon that launches the cog run together.
const _LAB := preload("res://scenes/battle/prototypes.gd")
const _MINI := preload("res://scenes/battle/mini_boss.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const _GROUND := preload("res://scenes/battle/groundwork.gd")
const _SPOT := preload("res://scenes/battle/spotlight.gd")
const _BEAT := preload("res://scenes/battle/keep_beat.gd")
const _CROWD := preload("res://scenes/battle/tough_crowd.gd")
const _NIGHT := preload("res://scenes/battle/night_audit.gd")
const _SNAP := preload("res://scenes/battle/cold_snap.gd")
const _SNOW := preload("res://scenes/battle/snow_show.gd")
const _MANAGE := preload("res://scenes/battle/middle_manager.gd")
const _THINK := preload("res://scenes/battle/think_tank.gd")
const _WET := preload("res://scenes/battle/wet_blanket.gd")
const _HEAT := preload("res://scenes/battle/under_pressure.gd")
const _DUST := preload("res://scenes/battle/dust_up.gd")
const _LOCK := preload("res://scenes/battle/lockdown.gd")
const _LOCK_KIT := preload("res://scenes/cogs/lock_kit.gd")
const _KIT := preload("res://scenes/cogs/sweep_kit.gd")
const _DRIP := preload("res://scenes/battle/damp_show.gd")
const _TIMBER := preload("res://scenes/battle/timber_show.gd")
const _COUNTING := preload("res://scenes/battle/night_show.gd")
const _THEATER := preload("res://scenes/battle/theater_show.gd")
const FIRE_SECONDS := 10.5
## The boom and the launch share this time. The duck starts here.
const _FIRE_BOOM := 7.25
const _GAGS: Array = [
	["feather", "megaphone", "lipstick", "cane", "", "cubes", "ladder"],
	["banana", "rake", "marbles", "quicksand", "trapdoor", "tnt", "traintrack"],
	["fishing-pole", "magnet", "fishing-pole", "magnet", "fishing-pole", "hypno-goggles", "slideshow"],
	["bikehorn", "whistle", "bugle", "aoogah", "elephant", "fog_horn", "singing"],
	["tart", "fruitpie-slice", "creampie-slice", "fruitpie", "creampie", "birthday-cake", "wedding-cake"],
	["squirting-flower", "glass", "water-gun", "bottle", "firehose", "stormcloud", "geyser"],
	["flowerpot", "sandbag", "anvil", "weight", "safe", "piano", "ship"],
]
const _HEAL_SFX: PackedStringArray = [
	"AA_heal_tickle.ogg", "AA_heal_telljoke.ogg", "AA_heal_smooch.ogg", "AA_heal_happydance.ogg",
	"AA_heal_pixiedust.ogg", "AA_heal_juggle.ogg", "AA_heal_High_Dive.ogg",
]
const _TRAP_SFX: PackedStringArray = [
	"TL_banana.ogg", "TL_rake_throw_only.ogg", "TL_marbles.ogg", "TL_quicksand.ogg",
	"TL_trap_door.ogg", "TL_dynamite.ogg", "TL_train_track_appear.ogg",
]
const _SOUND_SFX: PackedStringArray = [
	"AA_sound_bikehorn.ogg", "AA_sound_whistle.ogg", "AA_sound_bugle.ogg", "AA_sound_aoogah.ogg",
	"AA_sound_elephant.ogg", "SZ_DD_foghorn.ogg", "AA_sound_Opera_Singer.ogg",
]
# MovieSound.appearSoundFiles. The bugle grows without a separate appear effect.
const _SOUND_APPEAR: PackedStringArray = [
	"MG_tag_1.ogg", "LB_receive_evidence.ogg", "", "TL_step_on_rake.ogg",
	"toonbldg_grow.ogg", "mailbox_full_wobble.ogg", "mailbox_full_wobble.ogg",
]
# INSTRUMENT_SCALE_MODIFIER is 0.5, applied to each instrument's resting size.
const _SOUND_SIZE: PackedFloat32Array = [0.325, 0.1, 0.2, 0.25, 0.15, 0.15, 1.1]
const _HEAL_DELAY: PackedFloat32Array = [1.0, 2.0, 2.0, 0.2, 2.0, 0.7, 0.6]
const _SQUIRT_HIT: PackedStringArray = [
	"AA_squirt_flowersquirt.ogg", "AA_squirt_glasswater.ogg", "AA_squirt_neonwatergun.ogg", "AA_squirt_seltzer.ogg",
	"firehose_spray.ogg", "AA_throw_stormcloud.ogg", "AA_squirt_Geyser.ogg",
]
const _SQUIRT_MISS: PackedStringArray = [
	"AA_squirt_flowersquirt_miss.ogg", "AA_squirt_glasswater_miss.ogg", "AA_squirt_neonwatergun_miss.ogg", "AA_squirt_seltzer_miss.ogg",
	"firehose_spray.ogg", "AA_throw_stormcloud_miss.ogg", "AA_squirt_Geyser.ogg",
]
const _DROP_HIT: PackedStringArray = [
	"AA_drop_flowerpot.ogg", "AA_drop_sandbag.ogg", "AA_drop_anvil.ogg", "AA_drop_bigweight.ogg",
	"AA_drop_safe.ogg", "AA_drop_piano.ogg", "AA_drop_boat.ogg",
]
const _DROP_MISS: PackedStringArray = [
	"AA_drop_flowerpot_miss.ogg", "AA_drop_sandbag_miss.ogg", "AA_drop_anvil_miss.ogg", "AA_drop_bigweight_miss.ogg",
	"AA_drop_safe_miss.ogg", "AA_drop_piano_miss.ogg", "AA_drop_boat_miss.ogg",
]
const _SQUIRT_CLIP: PackedStringArray = ["pushbutton", "spit", "water-gun", "hold-bottle", "firehose", "pushbutton", "pushbutton"]
const _HEAL_CLIP: PackedStringArray = ["tickle", "sound", "smooch", "happy-dance", "sprinkle-dust", "juggle", "climb"]
const _LURE_DOLLAR: PackedStringArray = ["1dollar", "", "5dollar", "", "10dollar", "", ""]
# MovieUtil.largeSuits. Their reach slides 0.9 back while the clip plays.
const _LARGE_SUITS: PackedStringArray = [
	"f", "cc", "gh", "tw", "bf", "sc", "ds", "hh", "cr", "tbc", "bs", "sd",
	"le", "bw", "nc", "mb", "ls", "rb", "ms", "tf", "m", "mh",
]

const _DROP_FALL: Array[float] = [0.5, 0.1667, 0.0417, 0.4583, 0.4583, 0.4583, 0.0833]
# MovieTrap distances, in front of the cog. Panda +Y is the cog's forward.
const _TRAP_REACH: Array[float] = [2.6, 4.5, 3.7, 2.6, 2.6, 5.1, 2.6]
# MovieUtil.getSuitRakeOffset. Added to the rake's distance, in suit space.
const _RAKE_OFFSET := {
	"gh": 1.4, "f": 1.0, "cc": 0.7, "tw": 1.3, "bf": 1.0, "sc": 0.8,
	"ym": 0.1, "mm": 0.05, "tm": 0.07, "lr": 0.07, "nd": 0.07, "pp": 0.04,
	"bc": 0.36, "b": 0.41, "dt": 0.31, "ac": 0.39, "ds": 0.41,
	"hh": 0.8, "cr": 2.1, "tbc": 1.4, "bs": 0.4, "sd": 1.02,
	"le": 1.3, "bw": 1.4, "nc": 0.6, "mb": 1.85, "ls": 1.4,
	"rb": 1.6, "ms": 0.7, "tf": 0.75, "m": 0.9, "mh": 1.3,
	"rd": 0.7, "td": 0.41, "bt": 1.4, "te": 0.4, "ts": 1.02, "tk": 2.1, "cl": 1.6, "mt": 1.6,
}
const _ATTACK_HELD := {
	"Pound Key!": ["phone", "receiver"],
	"Hang Up!": ["phone", "receiver"],
	"Audit!": ["calculator"],
	"Calculate!": ["calculator"],
	"Tabulate!": ["calculator"],
	"Shred!": ["shredder", "shredder-paper"],
	"Fountain Pen!": ["pen"],
	"Rub Out!": ["pad", "pencil"],
	"Write Off!": ["pad", "pencil"],
	"Fill With Lead!": ["pencil", "sharpener"],
	"Rubber Stamp!": ["rubber-stamp", "pad"],
	"Razzle Dazzle!": ["smile"],
	"Tee Off!": ["golf-club"],
	"Rolodex!": ["rollodex"],
	"Evil Eye!": ["evil-eye"],
	"Watercooler!": ["watercooler"],
	"Cigar Smoke!": ["cigar"],
	"Glower Power!": ["dagger", "dagger"],
	"Side Effects!": ["test-tube"],
}
const _ATTACK_THROWN := {
	"Clip On Tie!": "clip-on-tie",
	"Canned!": "can",
	"Pink Slip!": "pink-slip",
	"Sacked!": "sandbag",
	"Half Windsor!": "half-windsor",
	"Play Hardball!": "baseball",
	"Power Tie!": "power-tie",
	"Pick Pocket!": "1dollar",
	"Red Tape!": "redtape",
	"Bounce Check!": "bounced-check",
	"Crunch!": "calculator",
	"Market Crash!": "newspaper",
	"Bite!": "teeth",
	"Chomp!": "teeth",
	"Eviction Notice!": "shredder-paper",
	"Restraining Order!": "shredder-paper",
	"Pecking Order!": "bird",
	"Throw Book!": "lawbook",
	"Tee Off!": "golf-ball",
	"Nibble!": "teeth",
	"Cheesed Off!": "cheese",
}
const _HEAL_TIME: Array[float] = [3.2, 3.6, 3.4, 6.4, 4.6, 7.7, 9.0]
## MovieNPCSOS teleportIn (hole plus jump, then the wave) and teleportOut (bow or curtsy, then the 3.4s teleport).
const SOS_IN := 3.8
const SOS_OUT := 5.4
## MoviePetSOS. Arrival is a one second wait, the hole opening, reappear, then the hole closing.
## Leaving is a one second wait, intoDig, dig beside the opening hole, disappear, then the hole closing.
const _PET_HOLE := 10.0 / 24.0
const _PET_REAPPEAR := 32.0 / 24.0
const _PET_TO_DIG := 26.0 / 24.0
const _PET_DIG := 11.0 / 24.0
const _PET_DISAPPEAR := 32.0 / 24.0
const _PET_IN := 1.0 + _PET_HOLE + _PET_REAPPEAR + _PET_HOLE
const _PET_WAIT := 0.5
const _PET_CHAT := 2.0
const _PET_OUT := 1.0 + _PET_TO_DIG + _PET_DIG + _PET_DISAPPEAR + _PET_HOLE
const _PET_TRICK_SFX: Array[String] = ["jump", "beg", "play_dead", "rollover", "backflip", "heal_dance", "speak_v1"]
const _SOS_SMOOCH := 3.4
const _SOS_SPRINKLE := 4.6
const _SHOTS: Dictionary = {
	"throw_close": {"rel": true, "x": 3.0, "y": 8.0, "z": 0.66, "chest": true},
	"three_right": {"rel": true, "x": 5.2, "y": 5.45, "z": 0.66, "chest": true},
	"three_left": {"rel": true, "x": -5.2, "y": 5.45, "z": 0.66, "chest": true},
	"three_wide": {"rel": true, "x": 7.2, "y": 8.45, "z": 0.66, "chest": true},
	"behind": {"rel": true, "x": 5.0, "y": -7.0, "z": 1.0, "chest": true},
	"behind_high_right": {"rel": true, "x": 4.0, "y": -7.0, "z": 5.0, "plus_height": true},
	"group_low": {"rel": false, "x": 15.0, "y": 0.0, "z": 3.0},
	"suit_behind": {"rel": false, "x": 12.37, "y": 11.5, "z": 8.16, "flip": true},
	"toon_group": {"rel": false, "x": 10.0, "y": 0.0, "z": 10.0},
	"gadget_hit": {"rel": false, "x": 14.5, "y": 1.0, "z": 5.0, "look": 4.0, "along": 1.0},
	# From the Toons' side, facing the whole row of Cogs.
	"cog_row": {"rel": false, "x": 3.0, "y": -9.5, "z": 6.0, "look": 4.6, "along": 5.0},
	# Far enough back for the Club President, his ball and the Cog it lands on.
	# The Clean Sweep is a long one, with a hat and a speech bubble on top of that.
	"depot": {"rel": false, "x": 3.0, "y": -14.5, "z": 6.4, "look": 7.4, "along": 5.0},
	"locks": {"rel": false, "x": 2.0, "y": -15.0, "z": 5.0, "look": 7.6, "along": 5.0},
	"tee": {"rel": false, "x": -4.0, "y": -14.0, "z": 7.5, "look": 5.6, "along": 5.0},
	# A Lab Warden is twice as tall as the Cogs he upgrades.
	"bench": {"rel": false, "x": -13.0, "y": -17.0, "z": 10.5, "look": 7.2, "along": 5.0},
	# Past the Cogs to the row of Toons, for the wrecking ball.
	"ball_toons": {"rel": false, "x": 5.5, "y": 6.5, "z": 7.0, "look": 3.4, "along": -6.0},
	# The Toons flinch from a Short Fuse, high enough in the picture to stay clear of the notice.
	"burst": {"rel": false, "x": 5.5, "y": 6.5, "z": 6.0, "look": 0.6, "along": -6.0},
	# Past the Night Auditor, close enough to read the bill that comes down on a Toon.
	"past_due": {"rel": false, "x": 6.5, "y": 0.5, "z": 5.5, "look": 4.6, "along": -7.0},
	# From beside the Cogs, so the whole line of Toons gets the blizzard in the face.
	"snowed": {"rel": false, "x": 12.0, "y": 0.5, "z": 7.0, "look": 3.2, "along": -6.5},
	# From high behind the Toons, with the whole tree in the picture.
	"felled": {"rel": false, "x": -3.0, "y": -21.0, "z": 9.0, "look": 5.5, "along": 2.0},
	# All of the Mastermind, from behind the Toons.
	"thinker": {"rel": false, "x": -4.0, "y": -15.5, "z": 6.0, "look": 7.4, "along": 5.0},
	# The Toons from in front of the Cogs, with room over them for what he thinks they will do.
	"thoughts": {"rel": false, "x": 6.5, "y": 0.6, "z": 5.0, "look": 5.4, "along": -6.5, "cut": true},
	# The Office Clerk with his form beside him.
	"clerk_form": {"rel": true, "x": 2.5, "y": -14.0, "z": 0.85, "chest": true},
	"gadget_self": {"rel": true, "x": 3.4, "y": 6.5, "z": 1.1, "chest": true},
}

var _spawned: Array[Node] = []
var _prop_sources: Dictionary = {}
var _traps: Dictionary = {}
var _sprung: Array = []
var _fired: Dictionary = {}
var _attach: Dictionary = {}
var _party: Array = []
var _make_owner := 0
var _toon_moves: _TOON_MOVES
var _chording := false
var _sos_busy := false
## Finds the Toons themselves while an SOS Toon stands in for the one who called.
var _sos_real: Callable
var _sos_dna: Dictionary = {}
## The chosen SOS Toons whose movements are still being read.
var _sos_moving: Array[ToonStyle] = []
## The SOS Toons who were chosen but aren't here yet, and what they wear. See expect_guests.
var _sos_cards: Array[int] = []
var _sos_wanted: Dictionary[String, bool] = {}
var _sos_held: Dictionary[String, Resource] = {}
## Files that are still being read. One that isn't wanted anymore stays here until it can be let go.
var _sos_reading: Array[String] = []
var _aiming := false
var _aim_time := 0.0
## A mini-boss starts its last scene, so nothing should be left standing in front of it.
signal farewell_began
## A mini-boss that is being defeated films that itself.
var _farewell: _FAREWELL
## The Critic is giving a score, up at his desk.
var _scoring := false
var _reviewing := false
var _aim_open := 3.0
var _aim_open_name := "group_low"
var _aim_close_name := "group_low"
var _aim_open_on := "battle"
## Off for somebody who only walks past.
var shakes := true
var _aim_close_on := "battle"
var _aim_flip := 1.0
var _aim_actor: ToonActor
var _aim_cog: Node3D
var _lineup: Callable
var _line: Callable
var _dodges: Dictionary = {}
var _death_player: AudioStreamPlayer
## Sounds already read from the disk, so the next one starts on time.
static var _heard: Dictionary = {}
var _scraps: _SCRAPS


func set_lineup(toons: Callable, cogs := Callable()) -> void:
	_lineup = toons
	_line = cogs


func _ready() -> void:
	var path := _PROPS + "attachments.json"
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		_attach = parsed


## The server holds the movie for this long. Playback uses the same numbers,
## so a client cannot finish after the round has already moved on.
static func seconds(kind: String, track: int, level: int, died: bool, attack := "", hit := true) -> float:
	if kind == "run":
		# BattleBase.TOON_RUN_T. The hole closes, then the toon is gone.
		return 3.3
	if kind == "fire":
		return FIRE_SECONDS
	if kind == "prototype":
		return _LAB.SECONDS
	if kind == "savings":
		return _MINI.SECONDS
	if kind == "denied":
		return _MINI.DENY_SECONDS
	if kind == "mulligan":
		return _MINI.SWING_SECONDS
	if kind == "upgraded":
		return _MINI.UPGRADE_SECONDS
	if kind == "dig":
		return _GROUND.DIG_SECONDS
	if kind == "ball_in":
		return _GROUND.BALL_IN_SECONDS
	if kind == "wreck":
		return _GROUND.WRECK_SECONDS + (5.6 if died else 0.0)
	if kind == "burst":
		return _SPOT.BURST_SECONDS
	if kind == "double":
		return _BEAT.DOUBLE_SECONDS
	if kind == "count_in":
		return _BEAT.COUNT_SECONDS
	if kind == "loud":
		return _BEAT.LOUD_SECONDS + (5.6 if died else 0.0)
	if kind == "off_beat":
		return _BEAT.OFF_SECONDS
	if kind == "score":
		return _CROWD.SCORE_SECONDS
	if kind == "review":
		return _CROWD.REVIEW_SECONDS
	if kind == "wind_up":
		return _CROWD.WIND_SECONDS
	if kind == "verdict":
		return _CROWD.VERDICT_SECONDS + (5.6 if died else 0.0)
	if kind == "overruled":
		return _CROWD.OVERRULED_SECONDS
	if kind == "bill":
		return _NIGHT.BILL_SECONDS
	if kind == "past_due":
		return _NIGHT.PAST_DUE_SECONDS + (5.6 if died else 0.0)
	if kind == "lights_out":
		return _NIGHT.DARK_SECONDS
	if kind == "lights_on":
		return _NIGHT.LIGHT_SECONDS
	if kind == "ice_over":
		return _SNAP.ICE_SECONDS
	if kind == "cold_snap":
		return _SNAP.SNAP_SECONDS
	if kind == "breath":
		return _SNAP.BREATH_SECONDS
	if kind == "blizzard":
		return _SNAP.BLIZZARD_SECONDS + (5.6 if died else 0.0)
	match kind:
		"soak":
			return _WET.SOAK_SECONDS
		"rain_check":
			return _WET.RAIN_SECONDS
		"leak":
			return _WET.LEAK_SECONDS
		"run_bath":
			return _WET.FILL_SECONDS
		"cold_shower":
			return _WET.POUR_SECONDS + (5.6 if died else 0.0)
		"washed_up":
			return _WET.TIP_SECONDS
		"dust_up":
			return _DUST.DUST_SECONDS
		"swept_up":
			return _DUST.SWEPT_SECONDS
		"clean_sweep":
			return _DUST.CLEAN_SECONDS + (5.6 if died else 0.0)
		"spring_clean":
			return _DUST.SPRING_SECONDS
		"achoo":
			return _DUST.ACHOO_SECONDS
		"lock_up", "under_lock":
			return _LOCK.LOCK_SECONDS
		"lost_keys":
			return _LOCK.LOST_SECONDS
		"dead_bolt":
			return _LOCK.BOLT_SECONDS
		"heat_up":
			return _HEAT.HEAT_SECONDS
		"let_off":
			return _HEAT.BLOW_SECONDS + (5.6 if died else 0.0)
		"crack_up":
			return _HEAT.CRACK_SECONDS
		"pipe_burst":
			return _HEAT.BURST_SECONDS
	if kind == "memo":
		return _MANAGE.NOTE_SECONDS
	if kind == "cuts":
		return _MANAGE.CUTS_SECONDS
	if kind == "saw":
		return _MANAGE.SAW_SECONDS
	if kind == "timber":
		return _MANAGE.TIMBER_SECONDS + (5.6 if died else 0.0)
	if kind == "trial_cut":
		return _MANAGE.DROP_SECONDS
	match kind:
		"called":
			return _THINK.CALL_SECONDS
		"harvest":
			return _THINK.HARVEST_SECONDS
		"ripe":
			return _THINK.RIPE_SECONDS
		"plug_in":
			return _THINK.PLUG_SECONDS
		"mind_read":
			return _THINK.ALL_SECONDS
		"lightning":
			return _THINK.STORM_SECONDS + (5.6 if died else 0.0)
		"short_out":
			return _THINK.FUSE_SECONDS
	if kind == "pet":
		return pet_seconds(level, true)
	if kind == "call":
		return 2.5
	if kind == "lured":
		return 1.3
	if kind == "cog":
		var length := maxf(_cog_length(attack, "a"), maxf(_cog_length(attack, "b"), _cog_length(attack, "c")))
		return length + (5.6 if died else 0.0)
	if kind != "gag":
		return 2.2
	return maxf(_gag_length(track, level, attack), _reaction_end(track, level, attack, hit))


## The suit clips run at 24 frames a second.
const _REACT_FOR := {
	"pie-small": 54.0 / 24.0, "squirt-small": 95.0 / 24.0, "soak": 164.0 / 24.0, "drop-react": 71.0 / 24.0,
	"flatten": 144.0 / 24.0, "rake-react": 74.0 / 24.0, "slip-backward": 105.0 / 24.0, "sidestep-left": 122.0 / 24.0,
}


## When the last frame of the suit's reaction plays. The original movies wait for the
## whole clip, so the next gag or the lose track never cuts a reaction short.
static func _reaction_end(track: int, level: int, attack: String, hit: bool) -> float:
	var step: float = _REACT_FOR["sidestep-left"]
	if attack == "spring":
		if level == 0 or level == 2:
			return float(_REACT_FOR["slip-backward"])
		if level == 1:
			return float(_REACT_FOR["rake-react"])
		return 0.9 + float(_REACT_FOR["flatten"]) if level >= 6 else 0.0
	match track:
		2:
			return 0.0 if hit else (2.3 if level >= 5 else 3.7) + step
		3:
			return _sound_react(level) + float(_REACT_FOR["squirt-small"]) if hit else 0.0
		4:
			return 3.0 + float(_REACT_FOR["pie-small"]) if hit else 2.45 + step
		5:
			if level >= 6:
				return 0.48 + (2.9 + 1.75 + float(_REACT_FOR["slip-backward"]) - 15.0 / 24.0 if hit else 1.8 + step)
			if level == 5:
				return 2.9 + float(_REACT_FOR["soak"]) if hit else 1.8 + step
			if level <= 0:
				return 2.7 + float(_REACT_FOR["squirt-small"]) if hit else 2.5 + step
			var when := _squirt_when(level)
			return float(when["spray"]) + 0.1 + float(_REACT_FOR["squirt-small"]) if hit else float(when["dodge"]) + step
		6:
			return 4.3 + (float(_REACT_FOR["flatten" if level >= 3 else "drop-react"]) if hit else step)
	return 0.0


static func _sound_react(level: int) -> float:
	return 5.8 if level >= 6 else 2.8


## One toon's gag lasts as long as its slowest cog. A group gag can hit one and miss another.
## How long the Cogs beaten in these beats take to fall apart. A mini-boss makes more of it.
static func lose_seconds(the_party: Array) -> float:
	var length := LOSE_SECONDS
	for item: Variant in the_party:
		var outfit := String((item as Dictionary).get("farewell", "")) if item is Dictionary else ""
		if _FAREWELL.has(outfit):
			length = maxf(length, _FAREWELL.seconds(outfit))
	return length


static func party_seconds(the_party: Array) -> float:
	var span := 0.0
	for item: Variant in the_party:
		if item is Dictionary:
			var row: Dictionary = item
			span = maxf(span, seconds("gag", int(row.get("track", 0)), int(row.get("level", 0)), false, String(row.get("attack", "")), bool(row.get("hit", false))))
	return span


func _span(track: int, level: int, marks: Array, attack := "") -> float:
	var span := 0.0
	for mark: Variant in marks:
		span = maxf(span, seconds("gag", track, level, false, attack, bool((mark as Dictionary).get("hit", false))))
	return span if not marks.is_empty() else seconds("gag", track, level, false, attack)


static func _gag_length(track: int, level: int, attack: String) -> float:
	if track == 4:
		return 4.8
	if track == 5:
		if level <= 0:
			return 4.6
		if level == 1:
			return 5.4
		if level == 2:
			return 4.2
		if level == 3:
			return 4.4
		if level == 4:
			return 6.2
		if level == 5:
			return 7.2
		# MovieSquirt geyser. The spout holds, then the hole closes after the cog lands.
		if level >= 6:
			return 6.0
		return 5.2
	if track == 6:
		return 6.6
	if track == 1:
		# The lure's follow-up beat is the trap going off, not another toss.
		if attack == "spring":
			if level == 3 or level == 4:
				return 5.8
			if level == 5:
				return 4.4
			if level == 6:
				return 4.6
			return 4.2
		return 5.2 if level <= 2 or level == 5 else 4.6
	if track == 2:
		if level == 1 or level == 3:
			return 7.2
		if level == 5:
			return 6.0
		# MovieLure presentation runs 7.1s. The dollar cast runs through the reach.
		if level == 6:
			return 7.1
		return 7.0
	if track == 3:
		return 8.0 if level >= 6 else 5.0
	if track == 0:
		return _HEAL_TIME[clampi(level, 0, _HEAL_TIME.size() - 1)]
	return 2.2


## Restock smooches once per Toon. Toons Hit and Cogs Miss sprinkle once per target.
static func sos_seconds(track: int, count: int) -> float:
	var body := _SOS_SMOOCH if track == 7 else _SOS_SPRINKLE
	return SOS_IN + body * float(maxi(count, 0)) + SOS_OUT


## Trick lengths follow the exported clip frame counts. A balk is the sad pose.
static func pet_seconds(trick: int, hit: bool) -> float:
	return _PET_IN + _PET_WAIT + _pet_body(trick, hit) + _PET_CHAT + _PET_OUT


static func _pet_body(trick: int, hit: bool) -> float:
	var total := 0.0
	for step in _pet_steps(trick, hit):
		total += float((step as Dictionary).get("seconds", 0.0))
	return total


static func _pet_steps(trick: int, hit: bool) -> Array:
	if not hit:
		return [{"clip": "sad", "seconds": 1.0}]
	if trick <= 0:
		return [{"clip": "jump", "seconds": 2.0, "hop": true}]
	if trick == 1:
		return [
			{"clip": "toBeg", "seconds": 26.0 / 24.0},
			{"clip": "beg", "seconds": 28.0 / 12.0},
			{"clip": "fromBeg", "seconds": 42.0 / 24.0},
		]
	if trick == 2:
		return [
			{"clip": "playDead", "seconds": 168.0 / 12.0},
			{"clip": "fromPlayDead", "seconds": 30.0 / 24.0},
		]
	if trick == 3:
		return [
			{"clip": "rollover", "seconds": 48.0 / 12.0},
			{"clip": "rollover", "seconds": 48.0 / 12.0, "reverse": true},
		]
	if trick == 4:
		return [{"clip": "backflip", "seconds": 59.0 / 12.0}]
	if trick == 5:
		return [{"clip": "dance", "seconds": 89.0 / 12.0}]
	return [{"clip": "speak", "seconds": 18.0 / 24.0, "start": 10}]


## Movie groups one track into a single interval. Heal stays a sequence. Trap and
## lure start together. Sound staggers a second per level. Throw and squirt
## stagger half a second on one cog and a second between cogs. Drop uses 0.8s.
static func joins_chorus(beat: Dictionary) -> bool:
	if String(beat.get("kind", "")) != "gag":
		return false
	var track := int(beat.get("track", -1))
	return track >= 1 and track <= 6


static func same_chorus(lead: Dictionary, nxt: Dictionary) -> bool:
	return joins_chorus(lead) and joins_chorus(nxt) and int(lead.get("track", -1)) == int(nxt.get("track", -2))


## One party is one toon's gag, including every cog a group gag hits. Two different traps that go
## off together are two parties, so each keeps its own time.
static func split_parties(beats: Array) -> Array:
	var parties: Array = []
	var current: Array = []
	var toon := -999999
	var trap := -1
	for item in beats:
		if not (item is Dictionary):
			continue
		var beat: Dictionary = item
		var who := int(beat.get("toon", 0))
		var sprung := int(beat.get("level", 0)) if String(beat.get("attack", "")) == "spring" else -1
		if current.is_empty() or (who == toon and sprung == trap):
			current.append(beat)
			toon = who
			trap = sprung
		else:
			parties.append(current)
			current = [beat]
			toon = who
			trap = sprung
	if not current.is_empty():
		parties.append(current)
	return parties


## How long the overlapping track movie runs, before the lose track.
static func chorus_seconds(beats: Array) -> float:
	var parties := split_parties(beats)
	var delays := chorus_delays(parties)
	var span := 0.0
	for index in parties.size():
		var the_party: Array = parties[index]
		if the_party.is_empty():
			continue
		span = maxf(span, float(delays[index]) + party_seconds(the_party))
	return span


static func chorus_delays(parties: Array) -> PackedFloat32Array:
	var delays := PackedFloat32Array()
	delays.resize(parties.size())
	if parties.is_empty():
		return delays
	var first: Array = parties[0]
	if first.is_empty():
		return delays
	var lead: Dictionary = first[0]
	var track := int(lead.get("track", -1))
	# MovieTrap and MovieLure put every toon in one Parallel.
	if track == 1 or track == 2:
		return delays
	# MovieSound steps a second later for each higher level. The same level starts together.
	if track == 3:
		return _level_delays(parties, 1.0)
	if track == 4 or track == 5 or track == 6:
		return _aimed_delays(parties, track)
	return delays


static func _level_delays(parties: Array, gap: float) -> PackedFloat32Array:
	var delays := PackedFloat32Array()
	delays.resize(parties.size())
	var levels: Array[int] = []
	var rows: Array = []
	for the_party in parties:
		rows = the_party
		if rows.is_empty():
			continue
		var gag_level := int((rows[0] as Dictionary).get("level", 0))
		if not levels.has(gag_level):
			levels.append(gag_level)
	levels.sort()
	var at := {}
	var cursor := 0.0
	for level in levels:
		at[level] = cursor
		cursor += gap
	for index in parties.size():
		rows = parties[index]
		if rows.is_empty():
			continue
		delays[index] = float(at.get(int((rows[0] as Dictionary).get("level", 0)), 0.0))
	return delays


static func _aimed_delays(parties: Array, track: int) -> PackedFloat32Array:
	var delays := PackedFloat32Array()
	delays.resize(parties.size())
	# BattleBase.TOON_THROW_DELAY / TOON_SQUIRT_DELAY are 0.5. TOON_DROP_DELAY is 0.8.
	var per := 0.8 if track == 6 else 0.5
	var gap := 1.0
	# Wedding cakes and Toon-up ships play after the single-target gags. Geysers stay in the suit list.
	var defer_group := track == 4 or track == 6
	var buckets := {}
	var order: Array[int] = []
	var groups: Array[int] = []
	for index in parties.size():
		var rows: Array = parties[index]
		if rows.is_empty():
			continue
		var row: Dictionary = rows[0]
		var level := int(row.get("level", 0))
		if defer_group and ToonLoadout.affects_group(track, level):
			groups.append(index)
			continue
		var cog := int(row.get("cog", 0))
		if not buckets.has(cog):
			buckets[cog] = []
			order.append(cog)
		(buckets[cog] as Array).append(index)
	var ranked: Array = []
	for index in order.size():
		var cog := order[index]
		ranked.append({"cog": cog, "n": (buckets[cog] as Array).size(), "i": index})
	# Fewer toons on a cog go first, matching MovieThrow's suit sort.
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["n"]) == int(b["n"]):
			return int(a["i"]) < int(b["i"])
		return int(a["n"]) < int(b["n"])
	)
	var suit_at := 0.0
	var singles_end := 0.0
	for item in ranked:
		var rank: Dictionary = item
		var members: Array = (buckets[int(rank["cog"])] as Array).duplicate()
		members.sort_custom(func(a: int, b: int) -> bool:
			var left: Dictionary = (parties[a] as Array)[0]
			var right: Dictionary = (parties[b] as Array)[0]
			var left_level := int(left.get("level", 0))
			var right_level := int(right.get("level", 0))
			if left_level == right_level:
				return a < b
			return left_level < right_level
		)
		var inner := 0.0
		for party_index in members:
			delays[party_index] = suit_at + inner
			var length := party_seconds(parties[party_index])
			singles_end = maxf(singles_end, delays[party_index] + length)
			inner += per
		suit_at += gap
	if track == 6:
		var extra := 0.0
		for group_index in groups:
			delays[group_index] = singles_end + extra
			extra += gap
	else:
		for group_index in groups:
			delays[group_index] = singles_end
	return delays


## MovieSuitAttacks.getToonTrack. The extra 1.4s is the reaction after the hit.
static func _cog_length(title: String, body: String) -> float:
	# The original waits for the Cog to finish its move and the Toon to get back up.
	var react := _attack_react(title, body)
	var hit := float(react["hit_t"]) + _react_len(title, true, String(react["hit"]))
	var dodge := float(react["dodge_t"]) + _react_len(title, false, String(react["dodge"]))
	return maxf(maxf(3.8, _attack_span(title, body)), maxf(CogMoves.clip_seconds(_anim_of(title)), maxf(hit, dodge)))


static func _react_len(title: String, hit: bool, clip: String) -> float:
	var rows := _attack_splices(title, hit)
	if rows.is_empty():
		return _clip_len(clip)
	var total := 0.0
	for row: Dictionary in rows:
		var the_play := float(row.get("play", 0.0))
		total += float(row.get("delay", 0.0)) + (the_play if the_play > 0.0 else maxf(_clip_len(String(row["clip"])) - float(row.get("start", 0.0)), 0.05))
	return total


static var _anims: Dictionary = {}


## The clip the Cog plays for an attack. Every Cog that knows it uses the same one.
static func _anim_of(title: String) -> String:
	if _anims.is_empty():
		var tables: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cogs/attack_tables.json"))
		tables = tables.get("attacks", tables)
		for table: Variant in tables.values() + [ProtoMoves.LASER]:
			if table is Dictionary:
				for attack: Dictionary in (table as Dictionary).get("attacks", []):
					_anims[String(attack["name"])] = String(attack.get("anim", ""))
	return String(_anims.get(title, ""))


## The rows of an attack, from the Protobots' table or the other Cogs'.
static func _move_row(title: String, body := "c") -> Dictionary:
	return ProtoMoves.row(title) if ProtoMoves.has(title) else CogMoves.row(title, body)


## How long the spliced react, the cloud, and the scale bounce need.
static func _attack_span(title: String, body: String) -> float:
	match title:
		"Downsize!":
			return 8.4
		"Freeze Assets!":
			return 7.2
		"Legalese!":
			return 5.8
		"Re-Org!":
			return 7.6
		"Schmooze!":
			return 9.0
		"Spin!":
			return 7.2
		"Head Shrink!":
			return 8.8
		"Brain Storm!":
			return 7.8
		"Buzz Word!":
			return 5.6 if body == "b" else 7.2
		"Demotion!":
			return 7.4
		"Cheesed Off!":
			return 5.4
		"Side Effects!":
			return 5.8
		"Rat Race!":
			return 7.2
		_:
			return float(_move_row(title, body).get("span", 0.0))


static func _clip_len(clip: String) -> float:
	match clip:
		"cringe":
			return 2.25
		"juggle":
			return 8.17
		"lose":
			return 6.79
		"struggle":
			return 4.0
		"think":
			return 3.54
		"duck":
			return 3.71
		"conked":
			return 4.17
		"sidestep-right":
			return 4.38
		"sidestep-left":
			return 3.58
		"slip-backward":
			return 2.75
		"slip-forward":
			return 2.25
		_:
			return 1.0


## One row is clip, delay, start, play. play 0 runs to the end of the clip.
## source stretches the frames across play. rev plays backward.
static func _attack_splices(title: String, hit: bool) -> Array:
	if hit:
		match title:
			"Downsize!":
				return [
					{"clip": "juggle", "delay": 0.01, "start": 0.87, "play": 0.5},
					{"clip": "lose", "delay": 0.01, "start": 2.17, "play": 0.93},
					{"clip": "lose", "delay": 0.01, "start": 3.1, "play": 0.93, "rev": true},
					{"clip": "struggle", "delay": 0.01, "start": 0.8, "play": 1.8},
					{"clip": "sidestep-right", "delay": 0.01, "start": 2.97, "play": 1.49},
				]
			"Freeze Assets!", "Brain Storm!":
				return [
					{"clip": "cringe", "delay": 0.01, "start": 0.4, "play": 0.8},
					{"clip": "duck", "delay": 0.01, "start": 1.6, "play": 0.0},
				]
			"Legalese!":
				return [
					{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.8},
					{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.8},
					{"clip": "cringe", "delay": 0.01, "start": 0.3, "play": 0.0},
				]
			"Re-Org!":
				return [
					{"clip": "juggle", "delay": 0.52, "start": 0.01, "play": 1.48},
					{"clip": "think", "delay": 0.01, "start": 2.28, "play": 0.0},
				]
			"Schmooze!":
				return [
					{"clip": "conked", "delay": 0.01, "start": 0.3, "play": 0.71},
					{"clip": "conked", "delay": 0.01, "start": 0.3, "play": 0.71},
					{"clip": "conked", "delay": 0.01, "start": 0.3, "play": 0.71},
					{"clip": "conked", "delay": 0.01, "start": 0.3, "play": 0.0},
				]
			"Spin!", "Rat Race!":
				return [
					{"clip": "duck", "delay": 0.01, "start": 0.01, "play": 1.1},
					{"clip": "think", "delay": 0.0, "start": 2.26, "play": 1.1, "source": 0.66},
					{"clip": "think", "delay": 0.0, "start": 2.26, "play": 1.1, "source": 0.66},
				]
			"Head Shrink!":
				return [
					{"clip": "cringe", "delay": 0.01, "start": 0.65, "play": 0.2},
					{"clip": "cringe", "delay": 0.0, "start": 0.85, "play": 1.0, "source": 0.64},
					{"clip": "cringe", "delay": 0.4, "start": 1.49, "play": 0.0},
					{"clip": "conked", "delay": 0.01, "start": 3.6, "play": 1.6, "rev": true},
					{"clip": "conked", "delay": 0.01, "start": 3.1, "play": 0.4},
				]
			"Demotion!":
				return [
					{"clip": "cringe", "delay": 0.01, "start": 0.0, "play": 0.5},
					{"clip": "cringe", "delay": 0.0, "start": 0.5, "play": 0.5, "source": 0.4},
					{"clip": "cringe", "delay": 0.0, "start": 0.9, "play": 0.5, "source": 0.3},
					{"clip": "cringe", "delay": 0.0, "start": 1.2, "play": 0.6, "source": 0.3},
					{"clip": "cringe", "delay": 2.6, "start": 1.5, "play": 0.0},
				]
			"Buzz Word!":
				return [{"clip": "cringe", "delay": 0.0, "start": 0.0, "play": 0.0}]
			_:
				return _move_row(title).get("splices", [])
	match title:
		"Schmooze!":
			return [
				{"clip": "duck", "delay": 0.01, "start": 0.2, "play": 2.7},
				{"clip": "duck", "delay": 0.01, "start": 1.22, "play": 1.28},
				{"clip": "duck", "delay": 0.01, "start": 3.16, "play": 0.0},
			]
		"Demotion!":
			return [{"clip": "duck", "delay": 0.0, "start": 0.8, "play": 0.0}]
		"Buzz Word!":
			return [{"clip": "duck", "delay": 0.0, "start": 1.4, "play": 0.0}]
		_:
			return []


static func _pose_spliced(actor: ToonActor, rows: Array, elapsed: float) -> void:
	var cursor := 0.0
	var clip := ""
	var at := 0.0
	for item in rows:
		var row: Dictionary = item
		var the_name := String(row.get("clip", "cringe"))
		var delay := float(row.get("delay", 0.0))
		var start := float(row.get("start", 0.0))
		var the_play := float(row.get("play", 0.0))
		if the_play <= 0.0:
			the_play = maxf(_clip_len(the_name) - start, 0.05)
		var begin := cursor + delay
		cursor = begin + the_play
		if elapsed < begin:
			break
		clip = the_name
		var along := clampf((elapsed - begin) / the_play, 0.0, 1.0)
		if bool(row.get("rev", false)):
			at = start - along * the_play
		else:
			at = start + along * float(row.get("source", the_play))
		if elapsed < cursor:
			break
	if clip == "":
		return
	actor.pose_action(clip, maxf(at, 0.0))
	actor.set_meta("battle_clip", clip)


static func _react(hit: String, hit_t: float, dodge: String, dodge_t: float) -> Dictionary:
	return {"hit": hit, "hit_t": hit_t, "dodge": dodge, "dodge_t": dodge_t}


static func _attack_react(title: String, body: String) -> Dictionary:
	var heavy := body == "a" or body == "b"
	if _move_row(title).has("hit"):
		var move := _move_row(title)
		return _react(String(move["hit"][0]), float(move["hit"][1]), String(move["dodge"][0]), float(move["dodge"][1]))
	if title == "Clip On Tie!" or title == "Power Tie!":
		return _react("conked", (3.3 if heavy else 2.61), "sidestep-left", (3.1 if heavy else 2.34))
	if title == "Finger Wag!":
		var wag := 2.0
		if body == "a":
			wag = 1.7
		elif body == "b":
			wag = 1.8
		return _react("slip-backward", 2.7, "sidestep-left", wag)
	if title == "Rolodex!":
		var cards := 3.5
		if body == "a":
			cards = 3.8
		elif body == "b":
			cards = 4.0
		return _react("conked", cards, "sidestep-left", 2.5)
	if title == "Bounce Check!":
		if body == "a":
			return _react("conked", 5.1, "sidestep-left", 4.3)
		return _react("conked", 4.4, "sidestep-left", 3.6)
	if title == "Play Hardball!":
		if body == "b":
			return _react("conked", 3.46, "sidestep-left", 2.56)
		return _react("conked", 2.76, "sidestep-left", 1.86)
	if title == "Canned!":
		if body == "c":
			return _react("struggle", 3.93, "sidestep-left", 3.1)
		return _react("struggle", 4.63, "sidestep-left", 3.6)
	if title == "Half Windsor!":
		return _react("conked", 3.4, "sidestep-left", 2.4)
	if title == "Head Shrink!":
		return _react("cringe", 2.1, "sidestep-left", 1.4)
	if title == "Brain Storm!":
		return _react("cringe", 4.5, "sidestep-left", 3.3)
	if title == "Buzz Word!":
		if body == "b":
			return _react("cringe", 2.5, "duck", 1.8)
		return _react("cringe", 4.5, "duck", 3.8)
	if title == "Demotion!":
		return _react("cringe", 1.0, "duck", 0.01)
	if title == "Downsize!":
		return _react("juggle", 2.3, "sidestep-left", 0.6)
	if title == "Freeze Assets!":
		return _react("cringe", 3.5, "sidestep-left", 2.3)
	if title == "Legalese!":
		return _react("cringe", 1.9, "sidestep-left", 1.1)
	if title == "Re-Org!":
		return _react("juggle", 1.7, "duck", 0.01)
	if title == "Schmooze!":
		var praise := 1.8
		var duck_at := 1.1
		if body == "b":
			praise = 2.5
			duck_at = 1.8
		elif body == "c":
			praise = 2.7
			duck_at = 0.9
		return _react("conked", praise, "duck", duck_at)
	if title == "Spin!" or title == "Rat Race!":
		return _react("duck", 1.7, "sidestep-left", 0.91)
	if title == "Sacked!":
		return _react("struggle", 3.88, "sidestep-left", 3.0)
	var known := {
		"Pound Key!": _react("cringe", 2.7, "sidestep-left", 1.9),
		"Write Off!": _react("slip-forward", 3.4, "sidestep-left", 2.4),
		"Rubber Stamp!": _react("conked", 3.4, "sidestep-left", 1.9),
		"Razzle Dazzle!": _react("cringe", 2.6, "sidestep-left", 1.9),
		"Fountain Pen!": _react("conked", 1.81, "duck", 0.11),
		"Rub Out!": _react("conked", 2.2, "jump", 2.0),
		"Pick Pocket!": _react("cringe", 0.6, "sidestep-left", 0.01),
		"Hang Up!": _react("slip-backward", 5.5, "jump", 4.7),
		"Red Tape!": _react("struggle", 3.4, "jump", 2.8),
		"Audit!": _react("conked", 3.2, "duck", 0.9),
		"Calculate!": _react("conked", 3.2, "sidestep-left", 1.8),
		"Tabulate!": _react("conked", 3.2, "sidestep-left", 1.8),
		"Eviction Notice!": _react("conked", 3.4, "jump", 2.8),
		"Withdrawal!": _react("cringe", 1.2, "duck", 0.2),
		"Mumbo Jumbo!": _react("cringe", 3.2, "sidestep-left", 2.2),
		"Quake!": _react("slip-forward", 1.8, "jump", 1.1),
		"Shake!": _react("slip-forward", 1.1, "jump", 0.7),
		"Tremor!": _react("slip-forward", 1.1, "jump", 0.7),
		"Synergy!": _react("slip-forward", 1.7, "jump", 0.91),
		"Power Trip!": _react("slip-forward", 1.8, "jump", 1.29),
		"Guilt Trip!": _react("slip-forward", 1.5, "jump", 0.86),
		"Paradigm Shift!": _react("slip-backward", 1.95, "jump", 0.95),
		"Pink Slip!": _react("cringe", 2.81, "jump", 2.8),
		"Crunch!": _react("cringe", 4.7, "sidestep-left", 3.6),
		"Market Crash!": _react("cringe", 3.8, "sidestep-left", 2.4),
		"Glower Power!": _react("cringe", 1.6, "sidestep-left", 0.7),
		"Fired!": _react("cringe", 1.5, "sidestep-left", 0.3),
		"Restraining Order!": _react("cringe", 3.4, "sidestep-left", 2.8),
		"Pecking Order!": _react("cringe", 4.2, "sidestep-left", 2.8),
		"Bite!": _react("cringe", 3.2, "sidestep-left", 2.9),
		"Chomp!": _react("cringe", 3.2, "sidestep-left", 2.75),
		"Nibble!": _react("cringe", 3.2, "sidestep-left", 2.75),
		"Cheesed Off!": _react("conked", 3.5, "sidestep-left", 2.7),
		"Side Effects!": _react("cringe", 2.2, "sidestep-left", 1.3),
	}
	if known.has(title):
		return known[title]
	return _react("cringe", 2.4, "sidestep-left", 2.4)


## MovieSuitAttacks throw release and flight time. The release includes the prop's appear.
func _throw_flight(title: String, body: String, missed: bool) -> Vector2:
	var heavy := body != "c"
	match title:
		"Clip On Tie!", "Power Tie!":
			var delay := 2.17 if heavy else 1.45
			return Vector2(1.0 + delay, 0.8 if missed else 0.4)
		"Half Windsor!":
			return Vector2(3.17, 0.8 if missed else 0.4)
		"Pink Slip!", "Red Tape!", "Eviction Notice!", "Restraining Order!":
			return Vector2(3.03, 0.5)
		"Canned!":
			return Vector2(3.13 if heavy else 2.43, 1.5)
		"Sacked!":
			return Vector2(2.98, 0.9)
		"Market Crash!":
			return Vector2(2.42, 1.5)
		"Bite!", "Chomp!", "Nibble!":
			return Vector2(3.03, 0.4)
		"Cheesed Off!":
			return Vector2(3.03, 0.5)
		"Play Hardball!":
			return Vector2(3.09 if body == "b" else 2.39, 0.5)
		"Bounce Check!":
			return Vector2(2.5 if body == "a" else 1.8, 0.5)
		"Pecking Order!":
			return Vector2(3.2, 1.1)
		"Tee Off!":
			return Vector2(4.35, 0.5)
		_:
			var toss: Array = _move_row(title).get("flight", [])
			if toss.size() == 2:
				return Vector2(float(toss[0]), float(toss[1]))
			return Vector2(1.4, 0.75 if missed else 0.5)


## When a prop shows up in an attack, how long it takes to grow, and when it starts to
## shrink away. A negative last number means it stays. These are the appearDelay,
## scaleUpTime and remainDelay of each attack in MovieSuitAttacks.
func _prop_clock(title: String, index: int, prop_name: String, leaves: float) -> Vector3:
	match title:
		"Pound Key!", "Hang Up!":
			return Vector3(0.3, 0.5, 5.3)
		"Shred!", "Start Over!":
			return Vector3(2.4, 0.2, 4.1) if prop_name == "shredder-paper" else Vector3(1.0, 0.5, 4.5)
		"Fountain Pen!", "Scribble!":
			return Vector3(0.01, 0.5, 2.16)
		"Fill With Lead!":
			return Vector3(0.7, 0.2, 4.1) if prop_name == "pencil" else Vector3(1.3, 0.5, 4.1)
		"Rub Out!":
			return Vector3(0.5, 0.5, 3.57)
		"Write Off!":
			return Vector3(0.5, 0.5, 3.57 if prop_name == "pad" else 3.8)
		"Rubber Stamp!", "Redacted!":
			return Vector3(0.0, 0.5, 3.7 if prop_name == "pad" else 3.9)
		"Razzle Dazzle!", "Clip On Tie!", "Half Windsor!", "Power Tie!":
			return Vector3(0.5, 0.5, -1.0)
		"Tee Off!":
			return Vector3(1.7, 0.5, -1.0) if prop_name == "golf-ball" else Vector3(0.5, 0.5, 6.2)
		"Rolodex!":
			return Vector3(0.0, 0.5, 5.2)
		"Audit!", "Calculate!", "Tabulate!", "Crunch!":
			return Vector3(0.0, 0.5, 5.77)
		"Watercooler!":
			return Vector3(1.01, 0.5, 3.72)
		"Evil Eye!":
			return Vector3(1.06, 0.63, -1.0)
		"Glower Power!":
			return Vector3(_dart_flight(title, index).x - 0.1, 0.1, -1.0)
		"Sacked!":
			return Vector3(0.85, 0.2, -1.0)
		"Pick Pocket!":
			return Vector3(0.6, 0.5, 1.65)
		"Market Crash!":
			return Vector3(0.6, 0.5, -1.0)
		"Bounce Check!":
			return Vector3(0.0, 0.0, -1.0)
		"Pecking Order!":
			return Vector3(3.2, 0.15, -1.0)
	return Vector3(0.8 if leaves > 1.5 else 0.5, 0.5, -1.0)


## What a thrown prop does once it has hit, from the same attacks in MovieSuitAttacks. All
## the others are taken away as they land. A step is how long it takes, how far it moves
## back toward the Cog, and how far up. "grow" is how much bigger it gets on the way there.
const _AFTER_HIT := {
	"Canned!": {"grow": Vector3(5.6, 5.6, 4.6), "over": 0.35, "tip": 180.0, "hold": 1.2, "shrink": 0.2},
	"Sacked!": {"grow": Vector3(2.3, 1.0, 0.9), "over": -0.35, "tip": 0.0, "hold": 0.9, "shrink": 0.2},
	"Play Hardball!": {"path": [[0.5, 3.0, -2.0], [0.4, 5.0, -0.2], [0.3, 6.0, -2.2], [0.1, 7.0, -1.4], [0.1, 8.0, -2.2], [0.1, 8.5, -1.8], [0.1, 9.0, -2.2]], "hold": 0.4, "shrink": 0.3},
	"Pink Slip!": {"path": [[0.2, -4.0, 1.4], [0.8, -5.0, -2.3]], "hold": 0.1, "shrink": 0.3},
	"Market Crash!": {"grow": Vector3(2.0, 2.0, 2.0), "path": [[0.6, 0.0, 0.0], [0.4, -1.8, -1.0]], "hold": 0.0, "shrink": 0.3},
	"Bite!": {"grow": Vector3(2.67, 2.67, 2.67), "path": [[0.4, 3.2, -0.4], [0.3, 4.7, -1.0], [0.2, 4.7, -1.0], [0.1, -0.2, 0.3]], "swell": [0.9, 1.75], "hold": 0.4, "shrink": 0.3},
	"Nibble!": {"grow": Vector3(2.0, 2.0, 2.0), "path": [[0.4, 3.2, -0.4], [0.3, 4.7, -1.0], [0.2, 4.7, -1.0], [0.1, -0.2, 0.3]], "swell": [0.9, 1.4], "hold": 0.4, "shrink": 0.3},
	"Chomp!": {"grow": Vector3(2.0, 2.0, 2.0), "path": [[0.4, 3.2, -0.4], [0.3, 4.7, -1.0], [0.2, 4.7, -1.0], [0.1, 0.0, 3.0], [0.1, -1.2, -0.4], [0.1, -0.7, -1.2]], "swell": [0.9, 1.67], "hold": 0.4, "shrink": 0.3},
}


func _after_hit(prop: Node3D, title: String, since: float, spot: Vector3, toward: Vector3) -> void:
	var rule: Dictionary = _AFTER_HIT.get(title, {})
	if rule.is_empty():
		prop.visible = false
		return
	var at := spot
	var left := since
	for step: Array in rule.get("path", []):
		var goal := spot + toward * float(step[1]) + Vector3.UP * float(step[2])
		if left < float(step[0]):
			at = at.lerp(goal, left / float(step[0]))
			left = -1.0
			break
		left -= float(step[0])
		at = goal
	prop.global_position = at
	var size: Vector3 = (prop.get_meta("grown") as Vector3) * (rule.get("grow", Vector3.ONE) as Vector3)
	if rule.has("swell"):
		var swell: Array = rule["swell"]
		size *= lerpf(1.0, float(swell[1]), clampf((since - float(swell[0])) / 0.2, 0.0, 1.0))
	var fading := left - float(rule["hold"])
	if fading > 0.0:
		var fade := float(rule["shrink"])
		prop.visible = fading < fade
		size *= maxf(1.0 - fading / maxf(fade, 0.01), 0.01)
	prop.scale = size


## The eye and the knives fly straight at the Toon instead of being thrown: when each
## one leaves, and how long it takes.
func _dart_flight(title: String, index: int) -> Vector2:
	match title:
		"Evil Eye!":
			return Vector2(2.81, 1.1)
		"Glower Power!":
			return Vector2(1.2 + floorf(index * 0.5) * 0.11, 0.3)
	return Vector2.ZERO


func _dart(prop: Node3D, target: Vector3, flown: float, miss: bool) -> void:
	if not prop.has_meta("from"):
		prop.set_meta("from", prop.global_position)
		prop.scale = prop.get_meta("grow")
		prop.reparent(self)
	var start: Vector3 = prop.get_meta("from")
	var finish := start + (target - start) * 1.5 if miss else target
	prop.global_position = start.lerp(finish, clampf(flown, 0.0, 1.0))


## One row is [delay, file]. Hit-only cues are left out of a miss.
func _attack_cues(title: String, body: String, hit: bool) -> Array:
	var tie := (2.17 if body != "c" else 1.45) + 1.0
	var check := 2.5 if body == "a" else 1.8
	match title:
		"Pound Key!", "Hang Up!":
			return [[1.3, "SA_hangup.ogg"]]
		"Shred!":
			return [[3.4, "SA_shred.ogg"]]
		"Clip On Tie!":
			return [[tie, "SA_powertie_throw.ogg"]]
		"Power Tie!":
			if hit:
				return [[2.3, "SA_powertie_throw.ogg"], [2.9, "SA_powertie_impact.ogg"]]
			return [[2.3, "SA_powertie_throw.ogg"]]
		"Fountain Pen!":
			return [[1.6, "SA_fountain_pen.ogg"]]
		"Rub Out!":
			return [[1.7, "SA_rubout.ogg"]]
		"Finger Wag!":
			return [[1.3, "SA_finger_wag.ogg"]]
		"Write Off!":
			return [[2.3, "SA_writeoff_pen_only.ogg"], [3.2, "SA_writeoff_ding_only.ogg"]]
		"Rubber Stamp!":
			return [[1.3, "SA_rubber_stamp.ogg"]]
		"Razzle Dazzle!":
			return [[1.6, "SA_razzle_dazzle.ogg"]]
		"Synergy!":
			if hit:
				return [[0.9, "SA_synergy.ogg"], [2.2, "Toon_bodyfall_synergy.ogg"]]
			return [[0.9, "SA_synergy.ogg"]]
		"Tee Off!":
			return [[4.1, "SA_tee_off.ogg"]]
		"Brain Storm!":
			return [[2.6, "SA_brainstorm.ogg"]]
		"Buzz Word!":
			return [[3.9, "SA_buzz_word.ogg"]]
		"Demotion!":
			return [[1.2, "SA_demotion.ogg"]]
		"Canned!":
			if hit:
				return [[2.6, "SA_canned_tossup_only.ogg"], [3.93 if body == "c" else 4.63, "SA_canned_impact_only.ogg"]]
			return [[2.6, "SA_canned_tossup_only.ogg"]]
		"Pink Slip!":
			return [[2.9, "SA_pink_slip.ogg"]]
		"Glower Power!":
			return [[1.1, "SA_glower_power.ogg"]]
		"Head Shrink!":
			if hit:
				return [[2.1, "SA_head_shrink_only.ogg"], [5.8, "SA_head_grow_back_only.ogg"]]
			return []
		"Rolodex!":
			return [[2.8, "SA_rolodex.ogg"]]
		"Evil Eye!":
			return [[1.3, "SA_evil_eye.ogg"]]
		"Play Hardball!":
			if hit:
				return [[2.8, "SA_hardball_impact_only.ogg"]]
			return [[3.1, "SA_hardball.ogg"]]
		"Double Talk!":
			return [[2.5, "SA_filibuster.ogg"]]
		"Hot Air!":
			return [[1.6, "SA_hot_air.ogg"]]
		"Pick Pocket!":
			if hit:
				return [[0.2, "SA_pick_pocket.ogg"]]
			return []
		"Filibuster!":
			return [[1.1, "SA_filibuster.ogg"]]
		"Tremor!":
			return [[0.9, "SA_tremor.ogg"]]
		"Red Tape!":
			return [[2.9, "SA_red_tape.ogg"]]
		"Paradigm Shift!":
			if hit:
				return [[2.1, "SA_paradigm_shift.ogg"]]
			return []
		"Bounce Check!":
			return [[check + 0.5, "SA_pink_slip.ogg"], [check + 1.5, "SA_pink_slip.ogg"]]
		"Watercooler!":
			return [[1.1, "SA_watercooler_appear_only.ogg"], [2.97, "SA_watercooler_spray_only.ogg"]]
		"Fired!":
			return [[1.0, "SA_hot_air.ogg"]]
		"Audit!":
			return [[1.9, "SA_audit.ogg"]]
		"Liquidate!":
			return [[2.0, "SA_liquidate.ogg"]]
		"Withdrawal!":
			return [[1.4, "SA_withdrawl.ogg"]]
		"Jargon!":
			return [[2.1, "SA_jargon.ogg"]]
		"Mumbo Jumbo!":
			return [[2.5, "SA_mumbo_jumbo.ogg"]]
		"Guilt Trip!":
			return [[1.1, "SA_guilt_trip.ogg"]]
		"Cheesed Off!":
			if hit:
				return [[2.9, "SA_powertie_throw.ogg"], [3.5, "SA_canned_impact_only.ogg"]]
			return [[2.9, "SA_powertie_throw.ogg"]]
		"Side Effects!":
			return [[1.5, "SA_watercooler_spray_only.ogg"]]
		"Rat Race!":
			if hit:
				return [[2.1, "SA_paradigm_shift.ogg"]]
			return []
		_:
			var heard: Array = _move_row(title).get("cues", [])
			return heard.filter(func(cue: Array) -> bool: return hit or cue.size() < 3)


func has_aim() -> bool:
	return _aiming


func end_aim() -> void:
	_aiming = false
	_aim_actor = null
	_aim_cog = null


func aim_camera(camera: Camera3D, basis: Dictionary, delta: float) -> void:
	if not _aiming or camera == null:
		return
	if _farewell != null and is_instance_valid(_farewell):
		var last := _farewell.shot()
		_CAMERA.cut(camera, last[0], last[1], last[2])
		return
	if _scoring and _live(_aim_cog):
		var here := _score_shot()
		_CAMERA.cut(camera, here[0], here[1], here[2])
		return
	if _reviewing and _aim_time < _aim_open and _live(_aim_cog):
		var there := _review_shot()
		_CAMERA.cut(camera, there[0], there[1], there[2])
		return
	var the_name := _aim_close_name if _aim_time >= _aim_open else _aim_open_name
	var on := _aim_close_on if _aim_time >= _aim_open else _aim_open_on
	var shot: Dictionary = _SHOTS.get(the_name, _SHOTS["group_low"])
	var origin: Vector3 = basis.get("origin", Vector3.ZERO)
	var forward: Vector3 = basis.get("forward", Vector3(0, 0, 1))
	var right: Vector3 = basis.get("right", Vector3.RIGHT)
	var anchor := origin
	var height := 3.5
	if on == "toon" and _live(_aim_actor):
		anchor = _aim_actor.global_position
		height = 3.5
	elif on == "cog" and _live(_aim_cog):
		anchor = _aim_cog.global_position
		height = maxf(float(_aim_cog.get("height")), _HEIGHT)
	elif on == "cog":
		anchor = origin + forward * 5.0
		height = _HEIGHT
	var rise := float(shot.get("z", 3.0))
	if bool(shot.get("chest", false)):
		rise *= height
	elif bool(shot.get("plus_height", false)):
		rise += height
	var side := float(shot.get("x", 0.0))
	if bool(shot.get("flip", false)):
		side *= _aim_flip
	var ahead := float(shot.get("y", 0.0))
	var pos := anchor + right * side + forward * ahead + Vector3.UP * rise
	var look := origin + Vector3.UP * float(shot.get("look", 2.0)) + forward * float(shot.get("along", 0.0))
	if bool(shot.get("rel", false)):
		look = anchor + Vector3.UP * (height * 0.66)
	if pos.distance_squared_to(look) < 0.36:
		pos = look - forward * 6.0 + Vector3.UP * 2.0
	if bool(shot.get("cut", false)):
		# On the way there it would go right through the Cogs.
		_CAMERA.cut(camera, pos, look, 80.0)
		return
	_CAMERA.glide(camera, pos, look, 80.0, delta)


func clear_traps() -> void:
	for key in _traps.keys():
		var record: Dictionary = _traps[key]
		var node: Node = record.get("node")
		if node != null and is_instance_valid(node):
			node.queue_free()
	_traps.clear()
	_clear_spawned()


func party() -> Array:
	return _party


## A player can leave in the middle of a move. Their Toon stays until that move is over.
static var _now: GagMovie
var _cast: Dictionary = {}
var _kept: Array[Node3D] = []


static func holds(actor: Node3D) -> bool:
	return is_instance_valid(_now) and _now.is_inside_tree() and _now._cast.has(actor.get_instance_id())


## Takes a Toon whose player is gone, and frees it after the move.
static func keep(actor: Node3D) -> void:
	var movie := _now
	var stand := actor.get_parent()
	if stand != movie:
		var at := actor.transform
		if stand is Node3D:
			at = (stand as Node3D).transform * at
		if stand != null:
			stand.remove_child(actor)
		movie.add_child(actor)
		actor.global_transform = at
	if not movie._kept.has(actor):
		movie._kept.append(actor)


func play(beats: Array, actor_of: Callable, cog_of: Callable, still: Callable, contact: Callable) -> void:
	_now = self
	_cast.clear()
	var seen := func(peer: int) -> ToonActor:
		var actor: ToonActor = actor_of.call(peer)
		if actor != null:
			_cast[actor.get_instance_id()] = true
		return actor
	await _play_beats(beats, seen, cog_of, still, contact)
	_cast.clear()
	for actor: Node3D in _kept:
		if is_instance_valid(actor):
			actor.queue_free()
	_kept.clear()


func _play_beats(beats: Array, actor_of: Callable, cog_of: Callable, still: Callable, contact: Callable) -> void:
	_fired.clear()
	_party = beats
	if beats.is_empty():
		return
	var lead: Dictionary = beats[0]
	var kind := String(lead.get("kind", ""))
	if kind == "sos":
		await _play_sos_special(lead, actor_of, cog_of, still)
		return
	if not _sos_busy and _party_has_npc(beats):
		await _play_sos_gag(beats, actor_of, cog_of, still, contact)
		return
	var parties := split_parties(beats)
	if kind == "gag" and parties.size() > 1 and joins_chorus(lead):
		await _play_chorus(beats, parties, actor_of, cog_of, still, contact)
		return
	var actor: ToonActor = actor_of.call(int(lead.get("toon", 0)))
	var marks := _marks(beats, cog_of)
	_begin_camera(lead, actor, marks)
	await _attack_one(lead, beats, actor, marks, actor_of, still, contact)
	_clear_spawned()
	if kind == "gag" or kind == "wreck":
		await _cog_death(marks, still)
		_finish_revives(marks)
	# Gone by now if that player left during the move.
	_rest(actor if is_instance_valid(actor) else null, marks)
	await _watch_laser(beats, cog_of, still)


func _party_has_npc(beats: Array) -> bool:
	for item in beats:
		if item is Dictionary and int((item as Dictionary).get("npc", 0)) != 0:
			return true
	return false


## MovieNPCSOS.doNPCTeleports, then the gag, then the bow and teleport out.
## The caller stays in neutral. The card's Toon is the one who throws.
func _play_sos_gag(beats: Array, actor_of: Callable, cog_of: Callable, still: Callable, contact: Callable) -> void:
	await _guests_dressed(still)
	var order: Array[int] = []
	var cards := {}
	for item in beats:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		var npc_id := int(row.get("npc", 0))
		var who := int(row.get("toon", 0))
		if npc_id == 0 or cards.has(who):
			continue
		cards[who] = npc_id
		order.append(who)
	var guests: Array = []
	_sos_busy = true
	_sos_real = actor_of
	var facings := {}
	for who in order:
		var caller: ToonActor = actor_of.call(who)
		_sos_neutral(caller)
		_sos_view(caller)
		var guest := _sos_summon(int(cards[who]), caller)
		guests.append(guest)
		if guest != null:
			# Says hello to the Toons, and turns to the Cogs for the gag.
			facings[guest] = guest.global_basis
			_sos_turn_about(guest)
		if guest != null and still.call():
			await _sos_arrive(guest, "Hi %s! Glad to help!" % _sos_caller(beats, who), still)
	var wrapped := func(peer: int) -> ToonActor:
		var index := order.find(peer)
		if index >= 0 and index < guests.size() and guests[index] is ToonActor:
			return guests[index]
		return actor_of.call(peer)
	for guest: Variant in facings:
		if is_instance_valid(guest):
			(guest as ToonActor).global_basis = facings[guest]
	if still.call():
		await _play_beats(beats, wrapped, cog_of, still, contact)
	for guest in guests:
		if guest is ToonActor and is_instance_valid(guest) and still.call():
			_sos_view(guest)
			_sos_turn_about(guest)
			await _sos_leave(guest, still)
		_sos_free(guest)
	_sos_busy = false


func _play_sos_special(lead: Dictionary, actor_of: Callable, cog_of: Callable, still: Callable) -> void:
	await _guests_dressed(still)
	var who := int(lead.get("toon", 0))
	var caller: ToonActor = actor_of.call(who)
	_sos_neutral(caller)
	_sos_view(caller)
	var guest := _sos_summon(int(lead.get("npc", 0)), caller)
	if guest != null:
		if pet_stage != Vector3.INF and Vector2(pet_stage.x - caller.global_position.x, pet_stage.z - caller.global_position.z).length() < 14.0:
			# These three stand in the middle of the battle.
			guest.global_position = Vector3(pet_stage.x, caller.global_position.y, pet_stage.z)
		_sos_turn_about(guest)
	if guest == null:
		await _wait(sos_seconds(int(lead.get("track", 7)), int(lead.get("count", 0))), still)
		return
	var greeting := "Hi %s! Glad to help!" % String(lead.get("caller", "Toon"))
	if still.call():
		await _sos_arrive(guest, greeting, still)
	var track := int(lead.get("track", 7))
	var roster: Array = lead.get("roster", [])
	var aim := String(lead.get("aim", "toon"))
	var home := guest.global_transform
	for raw in roster:
		if not still.call():
			break
		if track == 7:
			var patient: ToonActor = actor_of.call(int(raw))
			if patient == null:
				await _wait(_SOS_SMOOCH, still)
			else:
				var fake: Array = [{"hit": true, "toon_id": int(raw), "toon": int(raw)}]
				await _heal(guest, "lipstick", 2, fake, actor_of, still, func() -> void:
					pass)
		else:
			await _sos_sprinkle(guest, _sos_mark(int(raw), aim, actor_of, cog_of), still)
		_clear_spawned()
	if is_instance_valid(guest):
		guest.global_transform = home
	if still.call():
		await _sos_leave(guest, still)
	_sos_free(guest)


## MovieCamera.chooseNPCEnterShot and chooseNPCExitShot.
func _sos_view(actor: ToonActor) -> void:
	_aiming = true
	_aim_time = 0.0
	_aim_actor = actor
	_aim_cog = null
	_scoring = false
	_reviewing = false
	_assign_shot(true, "toon_group", "battle")
	_assign_shot(false, "toon_group", "battle")


func _sos_turn_about(guest: ToonActor) -> void:
	guest.global_basis = guest.global_basis.rotated(Vector3.UP, PI)


func _sos_caller(beats: Array, who: int) -> String:
	for item in beats:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if int(row.get("toon", 0)) == who and String(row.get("caller", "")) != "":
			return String(row.get("caller", "Toon"))
	return "Toon"


func _sos_neutral(caller: ToonActor) -> void:
	if caller == null:
		return
	caller.release_pose()
	caller.set_locomotion(0.0, false, false, 0.0)


## Every SOS card that is chosen right now, by any Toon in the battle. Their outfits are read in the
## background and held until they arrive. One that is no longer on the list is let go.
func expect_guests(cards: Array[int]) -> void:
	if cards != _sos_cards:
		_sos_cards = cards.duplicate()
		_sort_guest_files()
		_sos_moving.clear()
		for card: int in cards:
			var style := _sos_style(card)
			if style != null:
				_sos_moving.append(style)
	step_guests()


## Picks up what has been read since the last frame.
func step_guests() -> void:
	for index: int in range(_sos_moving.size() - 1, -1, -1):
		if ToonActor.read_moves(_sos_moving[index]):
			_sos_moving.remove_at(index)
	for index: int in range(_sos_reading.size() - 1, -1, -1):
		var path := _sos_reading[index]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_sos_reading.remove_at(index)
		if _sos_wanted.has(path):
			_sos_held[path] = _AHEAD.take(path)
		elif status == ResourceLoader.THREAD_LOAD_LOADED:
			_AHEAD.take(path)


## An SOS Toon's outfit and body.
func _guest_files(card: int) -> PackedStringArray:
	var files := _LOOKS.files(str(card))
	var style := _sos_style(card)
	if style != null:
		files.append_array(ToonActor.near_files(style))
	return files


func _sort_guest_files() -> void:
	_sos_wanted.clear()
	for card: int in _sos_cards:
		for path: String in _guest_files(card):
			_sos_wanted[path] = true
	for path: String in _sos_held.keys():
		if not _sos_wanted.has(path):
			_sos_held.erase(path)
	for path: String in _sos_wanted:
		if _sos_held.has(path) or _sos_reading.has(path):
			continue
		if ResourceLoader.has_cached(path):
			_sos_held[path] = load(path)
			continue
		_AHEAD.ask(path)
		_sos_reading.append(path)


## A card that was chosen at the last moment may still be reading. Waiting takes no longer than
## loading it here would, and the game doesn't freeze.
func _guests_dressed(still: Callable) -> void:
	var until := Time.get_ticks_msec() + 600
	var reading := func(path: String) -> bool: return _sos_wanted.has(path)
	while (_sos_reading.any(reading) or not _sos_moving.is_empty()) and Time.get_ticks_msec() < until and is_inside_tree() and still.call():
		await get_tree().process_frame
		step_guests()


## A battle that is left early lets go of the outfits that were read for it.
func _exit_tree() -> void:
	_sos_cards.clear()
	_sos_wanted.clear()
	_sos_held.clear()
	for path: String in _sos_reading:
		_AHEAD.take(path)
	_sos_reading.clear()


func _sos_summon(npc_id: int, caller: ToonActor) -> ToonActor:
	var style := _sos_style(npc_id)
	if style == null or caller == null:
		return null
	var host := caller.get_parent()
	if host == null:
		host = self
	var npc := ToonActor.new()
	npc.name = "SosToon%d" % npc_id
	host.add_child(npc)
	# MovieNPCSOS.offset. In front of the Toon who called, on the side of the Cogs.
	npc.global_position = caller.global_position + _forward(caller) * 4.0
	npc.global_basis = caller.global_basis
	npc.follows_ground = false
	# These stay in memory until the Toon has them on.
	var ready_clothes: Array[Resource] = []
	for path: String in _guest_files(npc_id):
		ready_clothes.append(_sos_held[path] if _sos_held.has(path) else _AHEAD.take(path))
		_sos_reading.erase(path)
	_LOOKS.show(npc, style, str(npc_id))
	_sos_cards.erase(npc_id)
	_sort_guest_files()
	npc.set_meta("sos_gender", style.gender)
	var card_name := String(_sos_card(npc_id).get("name", "SOS Toon"))
	npc.set_meta("sos_name", card_name)
	var tree := get_tree()
	if tree != null:
		for board in tree.get_nodes_in_group("nametag_boards"):
			if board.has_method("add"):
				board.call("add", npc, card_name, "npc")
				break
	return npc


func _sos_card(npc_id: int) -> Dictionary:
	var path := "res://scenes/shticker/sos_toons.json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Array):
		return {}
	for item in parsed:
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == npc_id:
			return item
	return {}


func _sos_style(npc_id: int) -> ToonStyle:
	if npc_id == 0:
		return null
	if _sos_dna.is_empty():
		var path := "res://scenes/shticker/sos_dna.json"
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				_sos_dna = parsed
	var dna: Variant = _sos_dna.get(str(npc_id), [])
	if typeof(dna) != TYPE_ARRAY or (dna as Array).size() < 14:
		return null
	var row: Array = dna
	var style := ToonStyle.new()
	style.head = String(row[0])
	style.torso = String(row[1])
	style.legs = String(row[2])
	style.gender = String(row[3])
	style.arm_color = int(row[4])
	style.glove_color = int(row[5])
	style.leg_color = int(row[6])
	style.head_color = int(row[7])
	style.top_tex = int(row[8])
	style.top_color = int(row[9])
	style.bot_tex = int(row[12])
	style.bot_color = int(row[13])
	return style


func _sos_arrive(npc: ToonActor, greeting: String, still: Callable) -> void:
	var portal := _PORTAL.new() as Node3D
	portal.name = "SosHole"
	portal.call("setup")
	npc.add_child(portal)
	portal.transform = Transform3D.IDENTITY
	var gate := {"hole": portal}
	npc.visible = false
	await _run(SOS_IN, still, func(elapsed: float) -> void:
		if not is_instance_valid(npc):
			return
		if elapsed < 1.8:
			_sos_pop(npc, gate.get("hole"), elapsed)
			return
		var hole: Variant = gate.get("hole")
		if hole is Node and is_instance_valid(hole):
			(hole as Node).queue_free()
			gate["hole"] = null
		npc.visible = true
		npc.set_hole_clip(false, 0.0)
		npc.pose_action("wave", elapsed - 1.8)
		if String(npc.get_meta("chat_line", "")) != greeting:
			npc.set_meta("chat_line", greeting)
			npc.set_meta("chat_until", Time.get_ticks_msec() + 8000)
			ToonSpeech.npc(npc, greeting)
	)
	var leftover: Variant = gate.get("hole")
	if leftover is Node and is_instance_valid(leftover):
		(leftover as Node).queue_free()
	if is_instance_valid(npc):
		npc.visible = true
		npc.end_action("wave")
		npc.set_meta("chat_line", "")


func _sos_pop(npc: ToonActor, portal: Variant, elapsed: float) -> void:
	if portal is Node and is_instance_valid(portal):
		var hole_time := 3.4
		if elapsed < 0.3:
			hole_time = lerpf(3.4, 3.1, elapsed / 0.3)
		elif elapsed < 0.9:
			hole_time = 3.1
		else:
			hole_time = lerpf(3.1, 3.4, clampf((elapsed - 0.9) / 0.3, 0.0, 1.0))
		(portal as Node).call("pose_at", hole_time)
	if elapsed < 0.3:
		npc.visible = false
		return
	npc.visible = true
	npc.pose_action("jump", 0.45 + (elapsed - 0.3))


func _sos_leave(npc: ToonActor, still: Callable) -> void:
	if not is_instance_valid(npc):
		return
	var bow := "bow" if String(npc.get_meta("sos_gender", "m")) == "m" else "curtsy"
	await _run(2.0, still, func(elapsed: float) -> void:
		if is_instance_valid(npc):
			npc.pose_action(bow, elapsed)
	)
	if not is_instance_valid(npc):
		return
	npc.end_action(bow)
	npc.set_meta("chat_line", "See you later!")
	npc.set_meta("chat_until", Time.get_ticks_msec() + 5000)
	ToonSpeech.npc(npc, "See you later!")
	await _sos_drop(npc, still)
	if is_instance_valid(npc):
		npc.set_meta("chat_line", "")


func _sos_drop(npc: ToonActor, still: Callable) -> void:
	var portal := _PORTAL.new() as Node3D
	portal.name = "SosHole"
	portal.call("setup")
	var hand := npc.find_child("def_joint_right_hold", true, false) as Node3D
	if hand == null:
		npc.add_child(portal)
	else:
		hand.add_child(portal)
	portal.transform = Transform3D.IDENTITY
	portal.call("pose_at", 0.0)
	npc.set_look_enabled(false)
	var gate := {"sound": false, "drop": false}
	await _run(3.4, still, func(elapsed: float) -> void:
		if not is_instance_valid(npc):
			return
		npc.set_hole_clip(true, npc.global_position.y)
		npc.pose_action("teleport", elapsed)
		if is_instance_valid(portal):
			portal.call("pose_at", elapsed)
		if elapsed >= 0.5 and not bool(gate["sound"]):
			gate["sound"] = true
			_run_sound()
		if elapsed >= 1.708 and not bool(gate["drop"]):
			gate["drop"] = true
			if is_instance_valid(portal):
				portal.reparent(npc, false)
				portal.transform = Transform3D.IDENTITY
	)
	if is_instance_valid(portal):
		portal.queue_free()
	if is_instance_valid(npc):
		npc.set_hole_clip(false, 0.0)
		npc.visible = false


func _sos_sprinkle(npc: ToonActor, target: Node3D, still: Callable) -> void:
	if not is_instance_valid(npc):
		await _wait(_SOS_SPRINKLE, still)
		return
	if target != null:
		_face_toon(npc, target.global_position)
	# The same pixie dust as the Toon-Up.
	var show := _begin_show(npc, 0, 4, [])
	var friends: Array = [target] if target != null else []
	await _run(_SOS_SPRINKLE, still, func(elapsed: float) -> void:
		if not is_instance_valid(npc):
			return
		npc.pose_action("sprinkle-dust", elapsed)
		if target == null or not is_instance_valid(target):
			return
		_toon_moves.step(show, elapsed, null, [], friends)
		_once("sos-pixie", elapsed, 2.0, "AA_heal_pixiedust.ogg", npc.get_instance_id())
	)
	if is_instance_valid(npc):
		_toon_moves.finish(show)
		npc.end_action("sprinkle-dust")


func _sos_mark(id: int, aim: String, actor_of: Callable, cog_of: Callable) -> Node3D:
	if aim == "cog":
		var cog: Variant = cog_of.call(id)
		if cog is Node3D:
			return cog
		return null
	return actor_of.call(id)


func _sos_free(guest: Variant) -> void:
	if not (guest is Node) or not is_instance_valid(guest):
		return
	var tree := get_tree()
	if tree != null:
		for board in tree.get_nodes_in_group("nametag_boards"):
			if board.has_method("release"):
				board.call("release", guest)
	(guest as Node).queue_free()


func _attack_one(lead: Dictionary, beats: Array, actor: ToonActor, marks: Array, actor_of: Callable, still: Callable, contact: Callable) -> void:
	var kind := String(lead.get("kind", ""))
	var track := int(lead.get("track", -1))
	var level := int(lead.get("level", 0))
	if kind == "cog":
		await _suit(beats, actor_of, marks, still, contact)
	elif kind == "gag" and actor != null and track == 4:
		await _throw(actor, _prop_name(track, level), level, marks, still, contact)
	elif kind == "gag" and actor != null and track == 5 and level == 0:
		await _flower(actor, marks, still, contact)
	elif kind == "gag" and actor != null and track == 5 and level >= 5:
		await _sky_squirt(actor, _prop_name(track, level), level, marks, still, contact)
	elif kind == "gag" and actor != null and track == 5:
		await _squirt(actor, _prop_name(track, level), level, marks, still, contact)
	elif kind == "gag" and actor != null and track == 6:
		await _drop(actor, _prop_name(track, level), level, marks, still, contact)
	elif kind == "gag" and actor != null and track == 1 and String(lead.get("attack", "")) == "spring":
		await _spring_show(level, marks, still, contact)
	elif kind == "gag" and actor != null and track == 1:
		await _trap(actor, _prop_name(track, level), level, marks, still, contact)
	elif kind == "gag" and actor != null and track == 2:
		await _lure(actor, _prop_name(track, level), level, marks, still, contact)
	elif kind == "gag" and actor != null and track == 3:
		await _sound(actor, _prop_name(track, level), level, marks, still, contact)
	elif kind == "gag" and actor != null and track == 0:
		await _heal(actor, _prop_name(track, level), level, beats, actor_of, still, contact)
	elif kind == "fire":
		await _fire(actor, marks, still, contact)
	elif kind == "prototype":
		await _prototype(lead, actor, _first_cog(marks), actor_of, still, contact)
	elif kind == "mulligan":
		await _mulligan(lead, _first_cog(marks), still, contact)
	elif kind == "upgraded":
		await _upgraded(lead, _first_cog(marks), still, contact)
	elif kind == "denied":
		await _denied(lead, _first_cog(marks), still, contact)
	elif kind == "dig":
		await _dig_in(lead, _first_cog(marks), still, contact)
	elif kind == "ball_in":
		await _ball_in(lead, _first_cog(marks), still, contact)
	elif kind == "wreck":
		await _wreck(lead, _first_cog(marks), actor_of, still, contact)
	elif kind == "burst":
		await _burst(lead, _first_cog(marks), actor_of, still, contact)
	elif kind == "double":
		await _double_time(lead, _first_cog(marks), still, contact)
	elif kind == "count_in":
		await _count_in(lead, _first_cog(marks), still, contact)
	elif kind == "loud":
		await _loud_note(lead, _first_cog(marks), actor_of, still, contact)
	elif kind == "off_beat":
		await _off_beat(lead, _first_cog(marks), still, contact)
	elif kind == "score":
		await _score(lead, _first_cog(marks), still, contact)
	elif kind == "review":
		await _review(lead, _first_cog(marks), actor_of.call(int(lead.get("toon", 0))), still, contact)
	elif kind == "wind_up":
		await _wind_up(lead, _first_cog(marks), still, contact)
	elif kind == "verdict":
		await _verdict(lead, _first_cog(marks), actor_of, still, contact)
	elif kind == "overruled":
		await _overruled(lead, _first_cog(marks), still, contact)
	elif kind == "bill":
		await _hand_bill(lead, _first_cog(marks), actor_of.call(int(lead.get("toon", 0))), still, contact)
	elif kind == "past_due":
		await _past_due(lead, _first_cog(marks), actor_of.call(int(lead.get("toon", 0))), still, contact)
	elif kind == "lights_out":
		await _lights_out(lead, _first_cog(marks), still, contact)
	elif kind == "lights_on":
		await _lights_on(lead, _first_cog(marks), still, contact)
	elif kind == "ice_over":
		await _ice_over(lead, _first_cog(marks), still, contact)
	elif kind == "cold_snap":
		await _cold_snap(lead, _first_cog(marks), still, contact)
	elif kind == "breath":
		await _deep_breath(lead, _first_cog(marks), still, contact)
	elif kind == "blizzard":
		await _blizzard(lead, _first_cog(marks), actor_of, still, contact)
	elif kind == "soak":
		await _soak(lead, _first_cog(marks), still, contact)
	elif kind == "rain_check":
		await _rain_check(lead, _first_cog(marks), still, contact)
	elif kind == "leak":
		await _spring_leak(lead, _first_cog(marks), still, contact)
	elif kind == "run_bath":
		await _run_bath(lead, _first_cog(marks), still, contact)
	elif kind == "cold_shower":
		await _cold_shower(lead, _first_cog(marks), actor_of, still, contact)
	elif kind == "washed_up":
		await _washed_up(lead, _first_cog(marks), still, contact)
	elif kind == "dust_up":
		await _dust_up(lead, _first_cog(marks), still, contact)
	elif kind == "swept_up":
		await _swept_up(lead, _first_cog(marks), still, contact)
	elif kind == "clean_sweep":
		await _clean_sweep(lead, _first_cog(marks), actor_of, still, contact)
	elif kind == "spring_clean":
		await _spring_clean(lead, _first_cog(marks), still, contact)
	elif kind == "achoo":
		await _achoo(lead, _first_cog(marks), still, contact)
	elif kind in ["lock_up", "under_lock"]:
		await _lock_up(lead, _first_cog(marks), still, contact)
	elif kind == "lost_keys":
		await _lost_keys(lead, _first_cog(marks), still, contact)
	elif kind == "dead_bolt":
		await _dead_bolt(lead, _first_cog(marks), still, contact)
	elif kind == "heat_up":
		await _heat_up(lead, _first_cog(marks), still, contact)
	elif kind == "let_off":
		await _let_off(lead, _first_cog(marks), actor_of, still, contact)
	elif kind == "crack_up":
		await _crack_up(lead, _first_cog(marks), still, contact)
	elif kind == "pipe_burst":
		await _pipe_burst(lead, _first_cog(marks), still, contact)
	elif kind == "memo":
		await _stick_note(lead, _first_cog(marks), still, contact)
	elif kind == "cuts":
		await _budget_cuts(lead, _first_cog(marks), still, contact)
	elif kind == "saw":
		await _send_saw(lead, _first_cog(marks), still, contact)
	elif kind == "timber":
		await _timber(lead, _first_cog(marks), actor_of, still, contact)
	elif kind == "trial_cut":
		await _trial_cut(lead, _first_cog(marks), still, contact)
	elif kind == "called":
		await _call_it(lead, _first_cog(marks), still, contact)
	elif kind == "harvest":
		await _harvest(lead, _first_cog(marks), still, contact)
	elif kind == "ripe":
		await _ripen(lead, _first_cog(marks), still, contact)
	elif kind == "plug_in":
		await _plug_in(lead, _first_cog(marks), still, contact)
	elif kind == "mind_read":
		await _read_minds(lead, _first_cog(marks), still, contact)
	elif kind == "lightning":
		await _lightning(lead, _first_cog(marks), actor_of, still, contact)
	elif kind == "short_out":
		await _short_out(lead, _first_cog(marks), still, contact)
	elif kind == "savings":
		await _savings(_first_cog(marks), still, contact)
	elif kind == "pet":
		await _play_pet(lead, actor, still, contact)
	elif kind == "call":
		contact.call()
		await _run(2.5, still, func(elapsed: float) -> void:
			if actor != null:
				actor.pose_action("wave", elapsed)
		)
		if actor != null:
			actor.end_action("wave")
	elif kind == "run":
		await _run_out(actor, still)
		if still.call():
			contact.call()
	else:
		await _wait(1.2, still)
		if still.call():
			contact.call()


## A ray is aimed like the water gun. The Overclock is a box with a button on it.
func _prototype(lead: Dictionary, actor: ToonActor, cog: Node3D, actor_of: Callable, still: Callable, contact: Callable) -> void:
	var which := clampi(int(lead.get("level", 0)), 0, _LAB.COUNT - 1)
	var works := bool(lead.get("hit", true))
	var ray := which != _LAB.OVERCLOCK
	var ink: Color = _LAB.INKS[which]
	var prop: Node3D = _LAB.prop(which)
	add_child(prop)
	var beam: MeshInstance3D = _LAB.beam(ink)
	add_child(beam)
	beam.visible = false
	var face := actor.global_basis if actor != null else Basis()
	if ray and actor != null and cog != null:
		_face_toon(actor, cog.global_position)
	var home := cog.scale if cog != null else Vector3.ONE
	var tall := 6.0
	if cog != null and cog.get("height") is float:
		tall = clampf(float(cog.get("height")), 4.0, 10.0)
	var clip := "water-gun" if ray else "pushbutton"
	var gate := {}
	await _run(_LAB.SECONDS, still, func(elapsed: float) -> void:
		var hand: Node3D = null
		if actor != null and is_instance_valid(actor):
			actor.pose_action(clip, elapsed)
			hand = _joint(actor, "def_joint_right_hold" if ray else "def_joint_left_hold")
		if is_instance_valid(prop):
			prop.visible = hand != null and elapsed < _LAB.SECONDS - 0.5
			if hand != null:
				prop.global_position = hand.global_position + Vector3(0, 0.5, 0)
				var way := Vector3.FORWARD
				var lens := get_viewport().get_camera_3d()
				if not ray and lens != null:
					# The dial and the red button face whoever is watching.
					way = (prop.global_position - lens.global_position) * Vector3(1, 0, 1)
					way = way.normalized() if way.length() > 0.1 else Vector3.FORWARD
				if ray and cog != null and is_instance_valid(cog):
					way = (cog.global_position + Vector3(0, tall * 0.5, 0) - prop.global_position).normalized()
				prop.global_basis = Basis.looking_at(way, Vector3.UP).scaled(Vector3.ONE * 0.72 * maxf(clampf(elapsed / 0.4, 0.0, 1.0), 0.01))
				if ray:
					prop.global_position = hand.global_position - prop.global_basis * _LAB.GRIPS[which]
		var on := ray and works and elapsed >= 2.0 and elapsed < 3.2 and cog != null and is_instance_valid(cog)
		beam.visible = on
		if on:
			_LAB.stretch(beam, _LAB.tip(prop), cog.global_position + Vector3(0, tall * 0.45, 0), 0.32 + 0.1 * sin(elapsed * 40.0))
		if ray:
			_once("lab-ray", elapsed, 1.9, "res://assets/cog_hq/audio/LB_laser_beam_on_2.ogg")
			if works and which == _LAB.SHRINK:
				_once("lab-shrink", elapsed, 2.3, "SA_head_shrink_only.ogg")
				if cog != null and is_instance_valid(cog) and elapsed >= 2.2:
					cog.scale = home * lerpf(1.0, _LAB.SHRUNK, smoothstep(2.2, 3.1, elapsed))
			elif works and which == _LAB.FREEZE and elapsed >= 2.8 and _latch(gate, "ice"):
				_sfx("AA_sound_Opera_Singer_Cog_Glass.ogg")
				if cog != null and is_instance_valid(cog):
					_LAB.ice(cog, true, tall)
					_prototype_sparks(cog.global_position + Vector3(0, tall * 0.5, 0), ink)
		else:
			_once("lab-click", elapsed, 2.1, "AA_drop_trigger_box.ogg")
			if elapsed >= 2.3 and _latch(gate, "boost"):
				_sfx("AA_heal_happydance.ogg")
				for peer: Variant in lead.get("roster", []):
					var friend: ToonActor = actor_of.call(int(peer))
					if friend != null:
						_prototype_sparks(friend.global_position + Vector3(0, 1.0, 0), ink)
		if elapsed >= 2.8 and _latch(gate, "hit"):
			contact.call()
	)
	for made: Node3D in [prop, beam]:
		if is_instance_valid(made):
			made.queue_free()
	if actor != null and is_instance_valid(actor):
		actor.end_action(clip)
		actor.global_basis = face
		actor.set_locomotion(0.0, false, false, 0.0)


## The Mint Supervisor spends his coins. The battle throws them when this makes contact.
func _savings(cog: Node3D, still: Callable, contact: Callable) -> void:
	var gate := {}
	if _live(cog):
		cog.set_meta("chat_line", _MINI.spend_line())
		cog.set_meta("chat_until", Time.get_ticks_msec() + int(_MINI.SECONDS * 1000.0))
		ToonSpeech.cog(_MINI.spend_line())
	await _run(_MINI.SECONDS, still, func(elapsed: float) -> void:
		if _live(cog):
			_react_one(cog, "magic1", elapsed)
		_once("savings-count", elapsed, 0.3, "res://assets/audio/sfx/tick_counter.ogg")
		_once("savings-heal", elapsed, _MINI.HEALED_AT, "AA_heal_happydance.ogg")
		if elapsed >= _MINI.SPENT_AT and _latch(gate, "spent"):
			contact.call()
	)


## The Office Clerk stamps a Gag track. The menu leaves that track out next round.
func _denied(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var gate := {}
	var form: Node3D = null
	var clip := "rubber-stamp"
	if _live(cog):
		cog.remove_meta("stamp_away")
		var said := String(lead.get("said", ""))
		cog.set_meta("chat_line", said)
		cog.set_meta("chat_until", Time.get_ticks_msec() + int(_MINI.DENY_SECONDS * 1000.0))
		ToonSpeech.cog(said)
		if "body" in cog and String(cog.get("body")) == "b":
			clip = "magic2"
		form = _MINI.show_form(cog, BattleMenu.icon_for(int(lead.get("denied", 0)), 4))
		_spawned.append(form)
	await _run(_MINI.DENY_SECONDS, still, func(elapsed: float) -> void:
		if _live(cog):
			_react_one(cog, clip, elapsed)
		_once("denied-stamp", elapsed, _MINI.STAMPED_AT, "SA_rubber_stamp.ogg")
		if elapsed >= _MINI.STAMPED_AT and _latch(gate, "stamped"):
			if is_instance_valid(form):
				_MINI.stamp_form(form)
			contact.call()
	)
	if is_instance_valid(form):
		form.queue_free()


## The Club President tees off, and the Cog the ball lands on gets back up.
func _mulligan(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var gate := {}
	var club: Node3D = null
	var ball: Node3D = null
	var clip := "magic1"
	var start := _MINI.SWING_FROM
	var spot: Array = lead.get("spot", [])
	var land := Vector3(float(spot[0]), float(spot[1]), float(spot[2])) if spot.size() >= 3 else Vector3.ZERO
	if _live(cog):
		var said := String(lead.get("said", ""))
		cog.set_meta("chat_line", said)
		cog.set_meta("chat_until", Time.get_ticks_msec() + int(_MINI.SWING_SECONDS * 1000.0))
		ToonSpeech.cog(said)
		cog.set_meta("swinging", true)
		_MINI.show_ball(cog, false)
		if "body" in cog and String(cog.get("body")) == "a":
			clip = "golf-club-swing"
			for row: Dictionary in _attack_rows("Tee Off!", "a", String(cog.get("cog_code"))):
				var shown := _make(String(row["prop"]))
				_seat(shown, cog, String(row["joint"]), row["pos"], row["hpr"], row["grow"])
				if String(row["prop"]) == "golf-ball":
					ball = shown
				else:
					club = shown
		else:
			# Only the tall body can swing a club. The others wave the floating ball away.
			start = -2.0
			var tall := clampf(float(cog.get("height")), 4.5, 9.0)
			ball = _make("golf-ball")
			_seat(ball, cog, "", Vector3(tall * 0.27, tall * 0.84, -tall * 0.06), Vector3.ZERO, Vector3.ONE * 1.5)
	var from := [Vector3.ZERO]
	await _run(_MINI.SWING_SECONDS, still, func(elapsed: float) -> void:
		if _live(cog):
			_react_one(cog, clip, maxf(elapsed + start, 0.0))
		if is_instance_valid(club):
			club.scale = (club.get_meta("grow") as Vector3) * clampf(elapsed / 0.4, 0.01, 1.0)
		if is_instance_valid(ball):
			ball.visible = elapsed >= 0.3 and elapsed < _MINI.LANDED_AT
			ball.scale = (ball.get_meta("grow") as Vector3) * clampf((elapsed - 0.3) / 0.3, 0.01, 1.0)
			if elapsed >= _MINI.SWUNG_AT:
				if _latch(gate, "swung"):
					from[0] = ball.global_position
				var along := clampf((elapsed - _MINI.SWUNG_AT) / (_MINI.LANDED_AT - _MINI.SWUNG_AT), 0.0, 1.0)
				ball.global_position = (from[0] as Vector3).lerp(land, along) + Vector3.UP * sin(along * PI) * 6.5
		_once("mulligan-swing", elapsed, _MINI.SWUNG_AT, "SA_tee_off.ogg")
		_once("mulligan-land", elapsed, _MINI.LANDED_AT, "res://assets/minigolf/audio/Golf_Ball_Goes_In_Start.ogg")
		if elapsed >= _MINI.LANDED_AT and _latch(gate, "landed"):
			_prototype_sparks(land + Vector3.UP * 3.0, Color(0.55, 1.0, 0.6))
			contact.call()
	)
	if is_instance_valid(cog):
		cog.remove_meta("swinging")


func _shout(cog: Node3D, said: String, length: float) -> void:
	if not _live(cog) or said == "":
		return
	cog.set_meta("chat_line", said)
	cog.set_meta("chat_until", Time.get_ticks_msec() + int(length * 1000.0))
	ToonSpeech.cog(said)


## Which way the wrecking ball swings: along the line of Toons.
func _along(cog: Node3D) -> Vector3:
	var ahead := _forward(cog)
	ahead.y = 0.0
	return Vector3.UP.cross(ahead.normalized()) if ahead.length() > 0.01 else Vector3.RIGHT


## The Groundbreaker winds up, and jumps down into his trench in a shower of dirt.
func _dig_in(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	_shout(cog, String(lead.get("said", "")), _GROUND.DIG_SECONDS)
	var gate := {}
	await _run(_GROUND.DIG_SECONDS, still, func(elapsed: float) -> void:
		if elapsed < _GROUND.DIG_AT:
			_react_one(cog, "effort", elapsed)
		else:
			_react_one(cog, "landing", elapsed - _GROUND.DIG_AT)
		if elapsed >= _GROUND.DIG_AT and _latch(gate, "dig"):
			_sfx("res://assets/audio/sfx/MG_cannon_hit_dirt.ogg")
			if _live(cog):
				_spawned.append(_GROUND.spray(self, cog.global_position))
			contact.call()
	)


## The Groundbreaker calls in the wrecking ball. The battle keeps it up from here on.
func _ball_in(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	_shout(cog, String(lead.get("said", "")), _GROUND.BALL_IN_SECONDS)
	contact.call()
	await _run(_GROUND.BALL_IN_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		_react_one(cog, "finger-wag", elapsed)
		_once("ball-chain", elapsed, 1.4, "AA_drop_trigger_box.ogg")
		_once("ball-land", elapsed, 2.55, "AA_drop_anvil_miss.ogg")
		var ball := cog.get_node_or_null("WreckingBall") as Node3D
		if ball != null:
			var side: Vector3 = ball.get_meta("side")
			ball.set_meta("swinging", true)
			_GROUND.lower(ball, _GROUND.rest(ball.get_meta("spot"), side), side, elapsed)
	)
	if _live(cog) and cog.has_node("WreckingBall"):
		cog.get_node("WreckingBall").remove_meta("swinging")


## The ball swings through the Toons, or through him.
func _wreck(lead: Dictionary, cog: Node3D, actor_of: Callable, still: Callable, contact: Callable) -> void:
	var victims: Array = lead.get("victims", [])
	var ball := cog.get_node_or_null("WreckingBall") as Node3D if _live(cog) else null
	_shout(cog, String(lead.get("said", "")), 3.4)
	var target := Vector3.ZERO
	var side := Vector3.RIGHT
	var home := Vector3.ZERO
	var toons: Array[ToonActor] = []
	for row: Dictionary in victims:
		var toon: ToonActor = actor_of.call(int(row.get("id", 0)))
		if toon != null:
			toons.append(toon)
			target += toon.global_position
			toon.set_meta("ball_hits", bool(row.get("hit", false)) and not bool(row.get("died", false)))
	if not toons.is_empty():
		target /= float(toons.size())
	elif _live(cog):
		target = cog.global_position
	if ball != null:
		side = ball.get_meta("side")
		home = _GROUND.rest(ball.get_meta("spot"), side)
		target.y = (ball.get_meta("spot") as Vector3).y
		ball.set_meta("swinging", true)
	var gate := {}
	await _run(_GROUND.WRECK_SECONDS, still, func(elapsed: float) -> void:
		if is_instance_valid(ball):
			_GROUND.swing(ball, home, target, not victims.is_empty(), side, elapsed)
		_once("wreck-swing", elapsed, 1.75, "incoming_whistleALT.ogg")
		_once("wreck-hit", elapsed, _GROUND.HIT_AT, "AA_drop_safe.ogg")
		if _live(cog):
			if not victims.is_empty():
				_react_one(cog, "finger-wag", elapsed)
			elif elapsed >= _GROUND.HIT_AT and int(lead.get("cog_hp", 1)) > 0:
				_react_one(cog, "slip-forward", elapsed - _GROUND.HIT_AT)
		if elapsed >= _GROUND.HIT_AT:
			for toon: ToonActor in toons:
				if is_instance_valid(toon) and bool(toon.get_meta("ball_hits", false)):
					toon.pose_action("slip-backward", elapsed - _GROUND.HIT_AT)
			if _latch(gate, "hit"):
				contact.call()
	)
	for toon: ToonActor in toons:
		if is_instance_valid(toon) and bool(toon.get_meta("ball_hits", false)):
			toon.end_action("slip-backward")
	if is_instance_valid(ball):
		ball.remove_meta("swinging")


## The Metronome speeds up, and his speakers come up out of the floor.
func _double_time(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	_shout(cog, String(lead.get("said", "")), _BEAT.DOUBLE_SECONDS)
	contact.call()
	await _run(_BEAT.DOUBLE_SECONDS, still, func(elapsed: float) -> void:
		_react_one(cog, "song-and-dance", elapsed)
		_once("double-up", elapsed, 0.35, "AA_drop_trigger_box.ogg")
		for index: int in 10:
			var when := 1.1 + index * maxf(0.42 - index * 0.025, 0.2)
			_once("double-tick-%d" % index, elapsed, when, "res://assets/audio/sfx/tick_counter.ogg")
	)


## He counts in the note that comes next round, with a stick on every beat.
func _count_in(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	_shout(cog, String(lead.get("said", "")), _BEAT.COUNT_SECONDS)
	contact.call()
	await _run(_BEAT.COUNT_SECONDS, still, func(elapsed: float) -> void:
		_react_one(cog, "finger-wag", elapsed)
		for index: int in 4:
			var when := 0.7 + index * 0.6
			_once("count-%d" % index, elapsed, when, "res://assets/audio/sfx/tick_counter.ogg")
			if index == 3:
				_once("count-drums", elapsed, when, "res://assets/audio/sfx/SZ_MM_cymbal.ogg")
		if _live(cog):
			_BEAT.thump(cog, exp(-fposmod(elapsed - 0.7, 0.6) * 9.0) if elapsed > 0.7 and elapsed < 3.1 else 0.0)
	)


## The loud note goes out over the Toons from him and his speakers.
func _loud_note(lead: Dictionary, cog: Node3D, actor_of: Callable, still: Callable, contact: Callable) -> void:
	_shout(cog, String(lead.get("said", "")), 2.4)
	var toons: Array[ToonActor] = []
	var target := Vector3.ZERO
	for row: Dictionary in lead.get("victims", []):
		var toon: ToonActor = actor_of.call(int(row.get("id", 0)))
		if toon != null:
			toons.append(toon)
			target += toon.global_position
			toon.set_meta("note_hits", bool(row.get("hit", false)) and not bool(row.get("died", false)))
	if not _live(cog) or toons.is_empty():
		contact.call()
		return
	target = target / float(toons.size()) + Vector3.UP * 2.4
	var wave := _BEAT.make_wave(self, cog.global_position + Vector3.UP * 5.6, target)
	_spawned.append(wave)
	var gate := {}
	await _run(_BEAT.LOUD_SECONDS, still, func(elapsed: float) -> void:
		_react_one(cog, "magic1", elapsed)
		_once("loud-note", elapsed, _BEAT.HIT_AT - 0.6, "SZ_DD_foghorn.ogg")
		_once("loud-cymbal", elapsed, _BEAT.HIT_AT - 0.6, "res://assets/audio/sfx/SZ_MM_cymbal.ogg")
		if is_instance_valid(wave):
			_BEAT.move_wave(wave, elapsed - (_BEAT.HIT_AT - 0.75))
		if _live(cog):
			var loud := clampf((elapsed - _BEAT.HIT_AT + 0.7) * 6.0, 0.0, 1.0) * clampf((_BEAT.HIT_AT + 1.2 - elapsed) * 2.0, 0.0, 1.0)
			_BEAT.thump(cog, loud * (0.6 + 0.4 * sin(elapsed * 46.0)))
		if elapsed < _BEAT.HIT_AT:
			return
		for toon: ToonActor in toons:
			if is_instance_valid(toon) and bool(toon.get_meta("note_hits", false)):
				toon.pose_action("cringe", elapsed - _BEAT.HIT_AT)
		if _latch(gate, "hit"):
			contact.call()
	)
	for toon: ToonActor in toons:
		if is_instance_valid(toon) and bool(toon.get_meta("note_hits", false)):
			toon.end_action("cringe")
	if _live(cog):
		_BEAT.thump(cog, 0.0)


## The spark that a beaten Short Fuse leaves behind fizzes, swells up and pops.
func _burst(lead: Dictionary, cog: Node3D, actor_of: Callable, still: Callable, contact: Callable) -> void:
	var toons: Array[ToonActor] = []
	for row: Dictionary in lead.get("victims", []):
		var toon: ToonActor = actor_of.call(int(row.get("id", 0)))
		if toon != null:
			toons.append(toon)
	var spot: Array = lead.get("at", [0.0, 0.0, 0.0])
	var at := cog.global_position if _live(cog) else Vector3(float(spot[0]), float(spot[1]), float(spot[2]))
	at += Vector3.UP * 2.6
	var ink := _SPOT.COLORS[_SPOT.SHORT_FUSE]
	var ball := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.albedo_color = ink
	shape.material = skin
	ball.mesh = shape
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	ball.global_position = at
	_spawned.append(ball)
	var gate := {}
	await _run(_SPOT.BURST_SECONDS, still, func(elapsed: float) -> void:
		_once("fuse-fizz", elapsed, 0.05, "res://assets/cog_hq/audio/LB_laser_beam_on_2.ogg")
		_once("fuse-pop", elapsed, _SPOT.BURST_AT, "SA_canned_impact_only.ogg")
		for step: int in 3:
			if elapsed >= 0.15 + step * 0.3 and _latch(gate, "spark%d" % step):
				_prototype_sparks(at, ink.lightened(0.3))
		if is_instance_valid(ball):
			var swell := clampf(elapsed / _SPOT.BURST_AT, 0.0, 1.0)
			var after := clampf((elapsed - _SPOT.BURST_AT) / 0.3, 0.0, 1.0)
			ball.scale = Vector3.ONE * (0.25 + swell * swell * 0.9 + sin(elapsed * 40.0) * 0.06 + after * 6.0)
			skin.albedo_color = Color(ink.lightened(0.35 + 0.3 * sin(elapsed * 40.0)), (1.0 - after) * 0.85)
			ball.visible = after < 1.0
		if elapsed < _SPOT.BURST_AT:
			return
		for toon: ToonActor in toons:
			if is_instance_valid(toon):
				toon.pose_action("cringe", elapsed - _SPOT.BURST_AT)
		if _latch(gate, "hit"):
			_prototype_sparks(at, ink)
			contact.call()
	)
	for toon: ToonActor in toons:
		if is_instance_valid(toon):
			toon.end_action("cringe")


## The Toons threw him off. His arm goes wild and he trips over his own feet.
func _off_beat(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	_shout(cog, String(lead.get("said", "")), _BEAT.OFF_SECONDS)
	contact.call()
	var arm := _BEAT.arm_of(cog) if _live(cog) else null
	if arm != null:
		arm.set("wild", true)
	await _run(_BEAT.OFF_SECONDS, still, func(elapsed: float) -> void:
		_react_one(cog, "slip-forward", elapsed)
		_once("off-horn", elapsed, 0.2, "res://assets/audio/sfx/MG_neg_buzzer.ogg")
		_once("off-crash", elapsed, 1.0, "res://assets/audio/sfx/SZ_MM_cymbal.ogg")
	)
	if is_instance_valid(arm):
		arm.set("wild", false)


## The Critic holds up his paddle, and the stars on the scoreboard follow.
func _score(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	if not _live(cog):
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), _CROWD.SCORE_SECONDS)
	_THEATER.hide_pen(cog, true)
	var paddle := _THEATER.take(self, "paddle_%d" % clampi(int(lead.get("rating", 1)), 1, 5), 0.95)
	_spawned.append(paddle)
	var gate := {}
	await _run(_CROWD.SCORE_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		# His arm goes up, stays there, and comes down again.
		var up := minf(elapsed * 1.5, 1.25) if elapsed < _CROWD.SCORE_SECONDS - 0.5 else maxf(1.25 - (elapsed - _CROWD.SCORE_SECONDS + 0.5) * 2.4, 0.0)
		_react_one(cog, "finger-wag", up)
		if elapsed > 0.3:
			_THEATER.hold(cog, paddle, 0.0, sin(elapsed * 5.0) * 0.07)
		_once("score-up", elapsed, 0.5, "SA_writeoff_ding_only.ogg")
		if elapsed >= _CROWD.STARS_AT and _latch(gate, "stars"):
			contact.call()
	)
	if is_instance_valid(paddle):
		paddle.queue_free()
	if _live(cog):
		_THEATER.hide_pen(cog, false)


## He scribbles something down, tears it off, and it sticks to a Toon.
func _review(lead: Dictionary, cog: Node3D, toon: ToonActor, still: Callable, contact: Callable) -> void:
	if not _live(cog) or toon == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 2.6)
	# He broke his good pen before the finale, so this is a spare. It goes away again after.
	if cog.has_meta("pen_away"):
		cog.remove_meta("pen_away")
	var sheet := _THEATER.take(self, "review", 0.8)
	_spawned.append(sheet)
	var gate := {}
	var from: Array[Vector3] = [Vector3.ZERO]
	var throws := _CROWD.STUCK_AT - 0.6
	await _run(_CROWD.REVIEW_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		_once("review-write", elapsed, 0.2, "SA_writeoff_pen_only.ogg")
		_once("review-throw", elapsed, throws, "AA_pie_throw_only.ogg")
		_once("review-stick", elapsed, _CROWD.STUCK_AT, "SA_rubber_stamp.ogg")
		if elapsed < 1.35:
			_react_one(cog, "speak", 1.2 + sin(elapsed * 13.0) * 0.16)
			_hold_sheet(cog, sheet)
		elif elapsed < throws:
			_react_one(cog, "throw-paper", elapsed - throws + 1.2)
			_THEATER.hide_pen(cog, true)
			_THEATER.hold(cog, sheet, 0.3, 0.0)
			from[0] = sheet.global_position
		elif elapsed < _CROWD.STUCK_AT and is_instance_valid(toon):
			_react_one(cog, "throw-paper", elapsed - throws + 1.2)
			var along := (elapsed - throws) / 0.6
			var to := toon.global_position + Vector3.UP * 1.8
			sheet.global_position = from[0].lerp(to, along) + Vector3.UP * sin(along * PI) * 1.6
			sheet.rotate_y(get_process_delta_time() * 16.0)
		else:
			_react_one(cog, "throw-paper", elapsed - throws + 1.2)
			sheet.visible = false
			if is_instance_valid(toon):
				toon.pose_action("cringe", elapsed - _CROWD.STUCK_AT)
			if _latch(gate, "stuck"):
				contact.call()
	)
	if is_instance_valid(sheet):
		sheet.queue_free()
	if is_instance_valid(toon):
		toon.end_action("cringe")
	if _live(cog):
		_THEATER.hide_pen(cog, false)


## The page is between his other hand and the nib of his pen.
func _hold_sheet(cog: Node3D, sheet: Node3D) -> void:
	var hand := cog.find_child("joint_Lhold", true, false) as Node3D
	var pen := cog.find_child("OutfitPen", true, false) as Node3D
	if hand == null or pen == null:
		return
	sheet.visible = true
	var nib := pen.global_transform * Vector3(0.0, 2.5, 0.0)
	var turn := Basis(Vector3.UP, cog.global_rotation.y + PI) * Basis(Vector3.RIGHT, -0.9)
	sheet.global_transform = Transform3D(turn.scaled(Vector3.ONE * 0.8), hand.global_position.lerp(nib, 0.55) - _forward(cog) * 0.3)


## He calls the room to order, and his gavel comes down out of the dark.
func _wind_up(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	_shout(cog, String(lead.get("said", "")), _CROWD.WIND_SECONDS)
	var gate := {}
	await _run(_CROWD.WIND_SECONDS, still, func(elapsed: float) -> void:
		_react_one(cog, "finger-wag", minf(elapsed, 2.2))
		for index: int in 3:
			_once("order-%d" % index, elapsed, 1.6 + index * 0.45, "res://assets/cog_hq/audio/LB_gavel.ogg")
		if elapsed >= 0.9 and _latch(gate, "comes"):
			contact.call()
	)


## The Final Verdict. The gavel comes down on every Toon.
func _verdict(lead: Dictionary, cog: Node3D, actor_of: Callable, still: Callable, contact: Callable) -> void:
	_shout(cog, String(lead.get("said", "")), 2.6)
	var hit: Array[ToonActor] = []
	for row: Dictionary in lead.get("victims", []):
		var toon: ToonActor = actor_of.call(int(row.get("id", 0)))
		if toon != null and bool(row.get("hit", false)) and not bool(row.get("died", false)):
			hit.append(toon)
	get_tree().call_group("theater_show", "swing_gavel")
	var gate := {}
	await _run(_CROWD.VERDICT_SECONDS, still, func(elapsed: float) -> void:
		var throws := elapsed - _CROWD.HIT_AT + 1.25
		if throws < 0.0:
			_react_one(cog, "speak", elapsed)
		else:
			_react_one(cog, "throw-object", throws)
		_once("verdict-fall", elapsed, _CROWD.HIT_AT - 0.5, "incoming_whistleALT.ogg")
		_once("verdict-hit", elapsed, _CROWD.HIT_AT, "AA_drop_safe.ogg")
		_once("verdict-bang", elapsed, _CROWD.HIT_AT, "res://assets/cog_hq/audio/LB_gavel.ogg")
		if elapsed < _CROWD.HIT_AT:
			return
		for toon: ToonActor in hit:
			if is_instance_valid(toon):
				toon.pose_action("slip-backward", elapsed - _CROWD.HIT_AT)
		if _latch(gate, "hit"):
			contact.call()
	)
	for toon: ToonActor in hit:
		if is_instance_valid(toon):
			toon.end_action("slip-backward")


## The Toons had the verdict thrown out, so he falls over his own feet.
func _overruled(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	_shout(cog, String(lead.get("said", "")), _CROWD.OVERRULED_SECONDS)
	contact.call()
	await _run(_CROWD.OVERRULED_SECONDS, still, func(elapsed: float) -> void:
		_react_one(cog, "slip-forward", elapsed)
		_once("overruled-horn", elapsed, 0.2, "res://assets/audio/sfx/MG_neg_buzzer.ogg")
	)


## The Night Auditor holds up a bill, and sends it over to a Toon.
func _hand_bill(lead: Dictionary, cog: Node3D, toon: ToonActor, still: Callable, contact: Callable) -> void:
	if not _live(cog) or toon == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 3.0)
	var bill := _COUNTING.take(self, "bill", 0.8)
	_spawned.append(bill)
	var gate := {}
	var from: Array[Vector3] = [cog.global_position + Vector3.UP * 5.0]
	var throws := _NIGHT.STUCK_AT - 0.7
	await _run(_NIGHT.BILL_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		_once("bill-count", elapsed, 0.1, "SA_audit.ogg")
		_once("bill-throw", elapsed, throws, "AA_pie_throw_only.ogg")
		_once("bill-stick", elapsed, _NIGHT.STUCK_AT, "SA_rubber_stamp.ogg")
		_react_one(cog, "throw-paper", elapsed - throws + 1.2 if elapsed > throws - 1.2 else 0.0)
		if elapsed < throws:
			_THEATER.hold(cog, bill, 0.0, sin(elapsed * 6.0) * 0.08)
			from[0] = bill.global_position
		elif elapsed < _NIGHT.STUCK_AT and is_instance_valid(toon):
			var along := (elapsed - throws) / 0.7
			bill.global_position = from[0].lerp(toon.global_position + Vector3.UP * 5.5, along) + Vector3.UP * sin(along * PI) * 1.6
			bill.rotate_y(get_process_delta_time() * 14.0)
		else:
			bill.visible = false
			if is_instance_valid(toon):
				toon.pose_action("cringe", elapsed - _NIGHT.STUCK_AT)
			if _latch(gate, "stuck"):
				contact.call()
	)
	if is_instance_valid(bill):
		bill.queue_free()
	if is_instance_valid(toon):
		toon.end_action("cringe")


## The bill was not paid. It comes back a lot bigger, and lands on the Toon.
func _past_due(lead: Dictionary, cog: Node3D, toon: ToonActor, still: Callable, contact: Callable) -> void:
	if not _live(cog) or toon == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 3.2)
	get_tree().call_group("night_show", "take_bill")
	var bill := _COUNTING.take(self, "bill", 1.0)
	_spawned.append(bill)
	bill.visible = true
	var row: Dictionary = (lead.get("victims", [{}]) as Array)[0]
	var lands := bool(row.get("hit", false))
	var hurt := lands and not bool(row.get("died", false))
	var ahead := _forward(cog)
	var spot := toon.global_position
	if not lands:
		spot += Vector3.UP.cross(ahead).normalized() * 5.0
	# Its words face the Cogs' side, where the camera is.
	var face := Basis(Vector3.UP, atan2(-ahead.x, -ahead.z))
	var gate := {}
	await _run(_NIGHT.PAST_DUE_SECONDS, still, func(elapsed: float) -> void:
		_react_one(cog, "finger-wag", elapsed)
		_once("due-grow", elapsed, 0.4, "SA_audit.ogg")
		_once("due-fall", elapsed, _NIGHT.HIT_AT - 0.75, "incoming_whistleALT.ogg")
		_once("due-hit", elapsed, _NIGHT.HIT_AT, "AA_drop_safe.ogg" if lands else "AA_drop_anvil_miss.ogg")
		_once("due-stamp", elapsed, _NIGHT.HIT_AT, "SA_rubber_stamp.ogg")
		if is_instance_valid(bill):
			var grown := smoothstep(0.0, 1.0, clampf(elapsed / 1.3, 0.0, 1.0))
			var fall := clampf((elapsed - _NIGHT.HIT_AT + 0.35) / 0.35, 0.0, 1.0)
			var gone := clampf((elapsed - 3.6) * 3.0, 0.0, 1.0)
			# It hangs there with its words showing, tips over, and slaps down flat.
			var tip := Basis(Vector3.RIGHT, PI * 0.5 * fall)
			var size := lerpf(0.6, 2.2, grown) * (1.0 - gone)
			bill.global_transform = Transform3D((face * tip).scaled(Vector3.ONE * maxf(size, 0.01)), spot + Vector3.UP * lerpf(5.5 + grown * 2.8, 0.25, fall * fall))
		if elapsed < _NIGHT.HIT_AT:
			return
		if hurt and is_instance_valid(toon):
			toon.pose_action("slip-backward", elapsed - _NIGHT.HIT_AT)
		if _latch(gate, "hit"):
			contact.call()
	)
	if is_instance_valid(bill):
		bill.queue_free()
	if hurt and is_instance_valid(toon):
		toon.end_action("slip-backward")


## A light switch comes down beside him on a cord, and he throws it.
func _lights_out(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	await _throw_switch(lead, cog, still, contact, false)


## The lights come back on by themselves, and he can't believe it.
func _lights_on(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	await _throw_switch(lead, cog, still, contact, true)


func _throw_switch(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable, on: bool) -> void:
	if not _live(cog):
		contact.call()
		return
	var length := _NIGHT.LIGHT_SECONDS if on else _NIGHT.DARK_SECONDS
	var turns := _NIGHT.LIT_AT if on else _NIGHT.SWITCHED_AT
	_shout(cog, String(lead.get("said", "")), length)
	var board: Node3D = _COUNTING.make_switch(self)
	_spawned.append(board)
	var ahead := _forward(cog)
	var side := Vector3.UP.cross(ahead).normalized()
	var home := cog.global_position + side * 4.2 + Vector3.UP * 5.4 + ahead * 0.8
	var face := Basis(Vector3.UP, atan2(ahead.x, ahead.z))
	var gate := {}
	await _run(length, still, func(elapsed: float) -> void:
		if on:
			_react_one(cog, "slip-forward" if elapsed > turns else "neutral", maxf(elapsed - turns, 0.0))
		else:
			_react_one(cog, "finger-wag" if elapsed < turns - 0.6 else "pickpocket", elapsed if elapsed < turns - 0.6 else elapsed - turns + 0.6)
		_once("switch-down", elapsed, 0.1, "AA_drop_trigger_box.ogg")
		_once("switch-throw", elapsed, turns, "res://assets/cog_hq/audio/CHQ_FACT_switch_pressed.ogg")
		if is_instance_valid(board):
			var drop := 1.0 - exp(-elapsed * 7.0) * cos(elapsed * 9.0) if not on else 1.0 - exp(-elapsed * 12.0)
			var leaves := clampf((elapsed - length + 0.8) / 0.6, 0.0, 1.0)
			board.global_transform = Transform3D(face * Basis(Vector3.BACK, sin(elapsed * 3.0) * 0.05), home + Vector3.UP * ((1.0 - drop) * 16.0 + leaves * leaves * 20.0))
			var thrown := smoothstep(turns - 0.12, turns, elapsed)
			_COUNTING.set_lever(board, thrown if on else 1.0 - thrown)
		if elapsed >= turns and _latch(gate, "switched"):
			contact.call()
	)
	if is_instance_valid(board):
		board.queue_free()


const _BANG := "res://assets/cog_hq/audio/LB_gavel.ogg"


func _cog_by_id(id: int) -> Node3D:
	for item: Variant in (_line.call() if _line.is_valid() else []):
		if _live(item) and int((item as Node).get_meta("do_id", 0)) == id:
			return item as Node3D
	return null


## He holds the ice gavel up, and brings it down at each of these times.
func _swing_gavel(cog: Node3D, gavel: Node3D, elapsed: float, bangs: Array) -> void:
	var tip := -0.25
	for bang: float in bangs:
		var since := elapsed - bang
		if since > -0.55 and since < 0.5:
			tip = lerpf(-0.6, 1.75, smoothstep(-0.18, 0.0, since)) if since < 0.0 else lerpf(1.75, -0.25, smoothstep(0.18, 0.5, since))
	_THEATER.hold(cog, gavel, tip, 0.0)
	gavel.scale = Vector3.ONE * float(gavel.get_meta("size")) * maxf(smoothstep(0.0, 0.35, elapsed), 0.01)


## Where the head of the gavel comes down.
func _bang_spot(cog: Node3D) -> Vector3:
	return _GROUND.floor_of(cog) + _forward(cog) * 4.2 + Vector3.UP * 0.4


## One bang of the gavel, and a Cog is covered in ice. Snowflakes carry the order over.
func _ice_over(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var on := _cog_by_id(int(lead.get("on", 0)))
	if not _live(cog):
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 3.4)
	var gavel := _SNOW.take(self, "gavel", 1.45)
	_spawned.append(gavel)
	var flakes: Array[Node3D] = []
	for index: int in 6:
		var flake := _SNOW.take(self, "flake", 1.0)
		_spawned.append(flake)
		flakes.append(flake)
	var bangs := _SNAP.ICED_AT - 0.75
	var from := _bang_spot(cog)
	var to := on.global_position + Vector3.UP * 3.2 if on != null else from
	var gate := {}
	await _run(_SNAP.ICE_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		_react_one(cog, "throw-object", maxf(elapsed - bangs + 1.05, 0.0) if elapsed < bangs + 1.2 else 0.0)
		_swing_gavel(cog, gavel, elapsed, [bangs])
		_once("ice-bang", elapsed, bangs, _BANG)
		_once("ice-grow", elapsed, _SNAP.ICED_AT, "res://assets/audio/sfx/ice_score_rise.ogg")
		if elapsed >= bangs and _latch(gate, "puff"):
			get_tree().call_group("snow_show", "puff", from)
		for index: int in flakes.size():
			var along := (elapsed - bangs - index * 0.05) / 0.55
			var flake := flakes[index]
			flake.visible = along > 0.0 and along < 1.0
			if flake.visible:
				var turn := TAU * float(index) / float(flakes.size()) + elapsed * 5.0
				var wide := sin(along * PI) * 1.6
				flake.global_transform = Transform3D(Basis(Vector3.UP, elapsed * 6.0 + index).scaled(Vector3.ONE * 0.9), from.lerp(to, along) + Vector3(cos(turn) * wide, sin(along * PI) * 2.0 + sin(turn) * wide, 0.0))
		if elapsed >= _SNAP.ICED_AT and _latch(gate, "iced"):
			contact.call()
	)
	for prop: Node3D in [gavel] + flakes:
		if is_instance_valid(prop):
			prop.queue_free()


## Three bangs of the gavel, and it snows in court.
func _cold_snap(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	if not _live(cog):
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), _SNAP.SNAP_SECONDS)
	var gavel := _SNOW.take(self, "gavel", 1.45)
	_spawned.append(gavel)
	var bangs := [1.1, 1.65, _SNAP.SNAPPED_AT]
	var gate := {}
	await _run(_SNAP.SNAP_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		_react_one(cog, "magic1" if elapsed > _SNAP.SNAPPED_AT + 0.3 else "neutral", maxf(elapsed - _SNAP.SNAPPED_AT - 0.3, 0.0))
		_swing_gavel(cog, gavel, elapsed, bangs)
		for index: int in bangs.size():
			_once("snap-bang-%d" % index, elapsed, bangs[index], _BANG)
			if elapsed >= bangs[index] and _latch(gate, "puff-%d" % index):
				get_tree().call_group("snow_show", "puff", _bang_spot(cog))
		_once("snap-wind", elapsed, _SNAP.SNAPPED_AT, "res://assets/audio/sfx/target_wind_fly_loop.ogg")
		if elapsed >= _SNAP.SNAPPED_AT and _latch(gate, "snapped"):
			contact.call()
	)
	if is_instance_valid(gavel):
		gavel.queue_free()


func _mouth(cog: Node3D) -> Vector3:
	var head := _joint(cog, "joint_head")
	var at := head.global_position if head != null else cog.global_position + Vector3.UP * 6.0
	return at + Vector3.UP * 0.5 + _forward(cog) * 1.5


## Every bit of snow around his face goes in, and he swells up like a balloon.
func _deep_breath(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	if not _live(cog):
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), _SNAP.BREATH_SECONDS)
	var size := cog.scale
	var gate := {}
	await _run(_SNAP.BREATH_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		var full := smoothstep(_SNAP.BREATH_AT, 2.7, elapsed) * (1.0 - smoothstep(_SNAP.BREATH_SECONDS - 0.35, _SNAP.BREATH_SECONDS - 0.05, elapsed))
		_react_one(cog, "speak", 0.4 + minf(elapsed, 1.0) * 0.5)
		cog.scale = size * Vector3(1.0 + full * 0.22, 1.0 + full * 0.05, 1.0 + full * 0.26)
		_once("breath-in", elapsed, _SNAP.BREATH_AT, "SA_head_shrink_only.ogg")
		if elapsed >= _SNAP.BREATH_AT and _latch(gate, "in"):
			get_tree().call_group("snow_show", "breathe_in", _mouth(cog))
			contact.call()
	)
	if _live(cog):
		cog.scale = size


## The breath comes out. The snow piles up on every Toon, and they shake it off.
func _blizzard(lead: Dictionary, cog: Node3D, actor_of: Callable, still: Callable, contact: Callable) -> void:
	_shout(cog, String(lead.get("said", "")), 1.6)
	var hit: Array[ToonActor] = []
	var piles: Array[Node3D] = []
	var target := Vector3.ZERO
	var count := 0
	for row: Dictionary in lead.get("victims", []):
		var toon: ToonActor = actor_of.call(int(row.get("id", 0)))
		if toon == null:
			continue
		target += toon.global_position
		count += 1
		if bool(row.get("hit", false)) and not bool(row.get("died", false)):
			hit.append(toon)
			var pile := _SNOW.take(self, "snowball", 1.0)
			_spawned.append(pile)
			piles.append(pile)
	if not _live(cog) or count == 0:
		contact.call()
		return
	target = target / float(count) + Vector3.UP * (2.2 if bool(lead.get("hit", false)) else 9.0)
	var size := cog.scale
	var blows := _SNAP.HIT_AT - 0.6
	var gate := {}
	await _run(_SNAP.BLIZZARD_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		var full := smoothstep(0.2, 1.2, elapsed) * (1.0 - smoothstep(blows, blows + 1.7, elapsed))
		cog.scale = size * Vector3(1.0 + full * 0.22, 1.0 + full * 0.05, 1.0 + full * 0.26)
		_react_one(cog, "speak", 0.9 + sin(elapsed * 19.0) * 0.04 if elapsed > 0.5 else 0.4 + elapsed)
		_once("blizzard-in", elapsed, 0.3, "SA_head_shrink_only.ogg")
		_once("blizzard-blow", elapsed, blows, "firehose_spray.ogg")
		if elapsed >= blows and _latch(gate, "blow"):
			get_tree().call_group("snow_show", "blow", _mouth(cog), target)
		if elapsed < _SNAP.HIT_AT:
			return
		var since := elapsed - _SNAP.HIT_AT
		for index: int in hit.size():
			var toon := hit[index]
			if not is_instance_valid(toon):
				continue
			toon.pose_action("cringe", since)
			var up := smoothstep(0.1, 0.45, since) * (1.0 - smoothstep(1.8, 2.05, since))
			var pile := piles[index]
			pile.visible = up > 0.02
			var shiver := sin(elapsed * 60.0) * 0.05 * up
			pile.global_transform = Transform3D(Basis(Vector3.UP, index * 1.7).scaled(Vector3(1.75, 1.0, 1.75) * maxf(up, 0.02)), toon.global_position + Vector3(shiver, 0.35, 0.0))
			if since >= 1.8 and _latch(gate, "off-%d" % index):
				get_tree().call_group("snow_show", "puff", toon.global_position + Vector3.UP, 30)
		if _latch(gate, "hit"):
			contact.call()
	)
	if _live(cog):
		cog.scale = size
	for toon: ToonActor in hit:
		if is_instance_valid(toon):
			toon.end_action("cringe")
	for pile: Node3D in piles:
		if is_instance_valid(pile):
			pile.queue_free()


func _deck() -> Node:
	return get_tree().get_first_node_in_group("timber_show")


## He holds the note up, and sticks it on a helper without even looking.
func _stick_note(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var on := _cog_by_id(int(lead.get("on", 0)))
	if not _live(cog) or on == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 3.6)
	var paper := _TIMBER.take(self, "note", 1.0)
	_spawned.append(paper)
	var tall := clampf(on.global_position.distance_to(_mouth(on)) * 0.95, 4.0, 10.0)
	var gate := {}
	await _run(_MANAGE.NOTE_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		_react_one(cog, "throw-paper", elapsed + 0.3 if elapsed < 2.4 else 0.0)
		var goes := _MANAGE.STUCK_AT - 0.65
		var along := clampf((elapsed - goes) / 0.65, 0.0, 1.0)
		if elapsed < goes:
			_THEATER.hold(cog, paper, 0.1, sin(elapsed * 9.0) * 0.12)
			paper.scale = Vector3.ONE * maxf(smoothstep(0.1, 0.35, elapsed), 0.01)
			paper.set_meta("from", paper.global_position)
		elif along < 1.0 and _live(on):
			var from: Vector3 = paper.get_meta("from", _mouth(cog))
			var to := on.global_transform * _TIMBER.note_at(tall)
			paper.global_transform = Transform3D(Basis(Vector3.UP, on.global_rotation.y + PI + along * TAU) * Basis(Vector3.RIGHT, sin(along * 12.0) * 0.5), from.lerp(to, along) + Vector3.UP * sin(along * PI) * 1.8)
		_once("note-throw", elapsed, goes, "SA_powertie_throw.ogg")
		_once("note-stick", elapsed, _MANAGE.STUCK_AT, "res://assets/audio/sfx/GUI_balloon_popup.ogg")
		if elapsed >= _MANAGE.STUCK_AT and _latch(gate, "stuck"):
			paper.visible = false
			contact.call()
		if elapsed >= _MANAGE.STUCK_AT and _live(on):
			_react_one(on, "glower", elapsed - _MANAGE.STUCK_AT)
	)
	_react_one(on, "", 0.0)
	if is_instance_valid(paper):
		paper.queue_free()


## Up comes the golden saw. From now on there are cuts.
func _budget_cuts(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	if not _live(cog):
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), _MANAGE.CUTS_SECONDS)
	var blade := _TIMBER.take(self, "saw", 1.1)
	_spawned.append(blade)
	var gate := {}
	await _run(_MANAGE.CUTS_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		_react_one(cog, "finger-wag", maxf(elapsed - 0.3, 0.0))
		_THEATER.hold(cog, blade, 0.15 + sin(elapsed * 6.0) * 0.12, sin(elapsed * 4.0) * 0.25)
		blade.scale = Vector3.ONE * 1.1 * maxf(smoothstep(0.6, 1.0, elapsed) * (1.0 + 0.25 * sin(clampf(elapsed - 0.8, 0.0, 0.4) / 0.4 * PI)), 0.01)
		_once("cuts-saw", elapsed, 0.8, "res://assets/audio/sfx/ice_score_rise.ogg")
		_once("cuts-try", elapsed, _MANAGE.CALLED_AT, "res://assets/buildings/boss/branch_saw.ogg")
		if elapsed >= _MANAGE.CALLED_AT and _latch(gate, "called"):
			contact.call()
	)
	if is_instance_valid(blade):
		blade.queue_free()


## A tree has grown beside the Cogs. He throws the saw at it, and the saw gets to work by itself.
func _send_saw(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var deck := _deck()
	if not _live(cog) or deck == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 3.8)
	var cuts := int(lead.get("cuts", 1))
	var blade: Node3D = deck.call("saw")
	blade.set_meta("size", 1.1)
	deck.set("busy", true)
	var goes := _MANAGE.SAWS_AT - 0.8
	var gate := {}
	await _run(_MANAGE.SAW_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(blade):
			return
		_react_one(cog, "throw-paper", elapsed + 0.3 if elapsed < 2.6 else 0.0)
		var up := clampf((elapsed - 0.2) / 0.6, 0.0, 1.0)
		deck.call("stand_tree", cuts, up * (1.0 + 0.25 * sin(up * PI)))
		if elapsed >= 0.2 and _latch(gate, "grow"):
			deck.call("burst", deck.call("tree_spot", cuts), 30, 1.6)
		_once("tree-grow", elapsed, 0.2, "res://assets/audio/sfx/GUI_balloon_popup.ogg")
		_once("saw-throw", elapsed, goes, "AA_pie_throw_only.ogg")
		if elapsed < goes:
			_THEATER.hold(cog, blade, -0.4 - elapsed * 0.4, 0.0)
			blade.set_meta("from", blade.global_position)
		elif elapsed < _MANAGE.SAWS_AT:
			var along := (elapsed - goes) / 0.8
			var end: Transform3D = deck.call("saw_place", cuts, 0.0)
			var from: Vector3 = blade.get_meta("from", _mouth(cog))
			blade.global_transform = Transform3D((end.basis.orthonormalized() * Basis(Vector3.BACK, (1.0 - along) * TAU * 3.0)).scaled(Vector3.ONE * lerpf(1.1, 1.25, along)), from.lerp(end.origin, along) + Vector3.UP * sin(along * PI) * 3.0)
		else:
			deck.call("cut_at", cuts, sin((elapsed - _MANAGE.SAWS_AT) * TAU / 0.48))
			_once("saw-cuts", elapsed, _MANAGE.SAWS_AT, "res://assets/buildings/boss/branch_saw.ogg")
			if _latch(gate, "stuck"):
				deck.call("burst", end_of(deck, cuts), 14, 0.4)
				contact.call()
	)
	if is_instance_valid(deck):
		deck.call("set_up", cuts)
		deck.set("busy", false)


func end_of(deck: Node, cuts: int) -> Vector3:
	return (deck.call("saw_place", cuts, -1.0) as Transform3D).origin


func _damp_room() -> Node3D:
	return get_tree().get_first_node_in_group("damp_show") as Node3D


## He swings his bucket, and the water lands on a picture of the gag track, which goes gray.
func _soak(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	if not _live(cog):
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 3.4)
	var bucket := _DRIP.take(self, "bucket_full")
	_spawned.append(bucket)
	var wet: Array = lead.get("damp", [])
	var signs: Array[Sprite3D] = []
	var ahead := _forward(cog)
	var side := ahead.cross(Vector3.UP)
	var from := _GROUND.floor_of(cog)
	for index: int in wet.size():
		var sign_of := Sprite3D.new()
		sign_of.texture = BattleMenu.icon_for(int(wet[index]), 3)
		sign_of.pixel_size = 2.6 / maxf(sign_of.texture.get_width(), 1.0)
		sign_of.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign_of.no_depth_test = true
		sign_of.render_priority = 4
		add_child(sign_of)
		_spawned.append(sign_of)
		signs.append(sign_of)
	var spot := func(index: int) -> Vector3:
		return from + ahead * 5.0 + side * (index - (wet.size() - 1) * 0.5) * 3.2 + Vector3.UP * 5.4
	var gate := {}
	await _run(_WET.SOAK_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		var throws := _WET.SOAKED_AT - 0.4
		_react_one(cog, "throw-object", maxf(elapsed - throws + 1.05, 0.0))
		var swing := smoothstep(throws - 0.35, throws + 0.12, elapsed) * (1.0 - smoothstep(throws + 0.5, throws + 0.9, elapsed))
		var up := maxf(smoothstep(0.0, 0.3, elapsed) * (1.0 - smoothstep(3.2, 3.5, elapsed)), 0.01)
		bucket.visible = true
		bucket.global_transform = Transform3D(Basis(side, -swing * 1.9).scaled(Vector3.ONE * up), from + ahead * (1.8 + swing * 1.4) - side * 1.6 + Vector3.UP * (3.0 + swing * 1.3))
		_once("soak-throw", elapsed, throws, "firehose_spray.ogg")
		_once("soak-land", elapsed, _WET.SOAKED_AT, "res://assets/audio/sfx/TT_splash2.ogg")
		for index: int in signs.size():
			var sign_of := signs[index]
			var grown := clampf((elapsed - 0.35) * 3.0, 0.0, 1.0)
			var droop := smoothstep(_WET.SOAKED_AT, _WET.SOAKED_AT + 0.9, elapsed)
			sign_of.visible = grown > 0.0
			sign_of.scale = Vector3(1.0, 1.0 - droop * 0.16, 1.0) * grown * (1.0 + sin(grown * PI) * 0.25)
			sign_of.global_position = (spot.call(index) as Vector3) + Vector3.DOWN * droop * 1.0 + Vector3.UP * sin(elapsed * 3.0) * 0.12
			sign_of.modulate = Color.WHITE.lerp(Color(0.42, 0.55, 0.72), droop)
			sign_of.modulate.a = 1.0 - smoothstep(3.4, 3.8, elapsed)
		if elapsed >= throws and _latch(gate, "water"):
			for index: int in signs.size():
				get_tree().call_group("damp_show", "arc", bucket.global_position, spot.call(index), 0.4)
		if elapsed >= _WET.SOAKED_AT and _latch(gate, "soaked"):
			for index: int in signs.size():
				get_tree().call_group("damp_show", "splash", spot.call(index), 34)
			contact.call()
	)
	for prop: Node3D in ([bucket] as Array[Node3D]) + (signs as Array):
		if is_instance_valid(prop):
			prop.queue_free()


## A cloud of his own comes over, and he stands under it with his arms out.
func _rain_check(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	if not _live(cog):
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 3.2)
	var cloud := _DRIP.take(self, "cloud")
	_spawned.append(cloud)
	var over := _head_top(cog) + Vector3.UP * 3.4
	var gate := {}
	await _run(_WET.RAIN_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		_react_one(cog, "magic1", elapsed * 0.8)
		var here := smoothstep(0.0, 0.7, elapsed)
		var gone := smoothstep(_WET.RAIN_SECONDS - 0.5, _WET.RAIN_SECONDS - 0.05, elapsed)
		cloud.visible = true
		cloud.global_transform = Transform3D(Basis.from_scale(Vector3(1.0, 1.0 + sin(elapsed * 9.0) * 0.05, 1.0) * 1.25 * maxf(here * (1.0 - gone), 0.01)), over + Vector3.RIGHT * (1.0 - here) * 9.0)
		if elapsed >= 0.7 and _latch(gate, "rain"):
			get_tree().call_group("damp_show", "shower", over + Vector3.DOWN * 0.8, 1.6, 2.1)
			_once("sip-rain", elapsed, 0.7, "firehose_spray.ogg")
		_once("sip-heal", elapsed, _WET.SIPS_AT, "res://assets/audio/sfx/ice_score_rise.ogg")
		if elapsed >= _WET.SIPS_AT and _latch(gate, "sip"):
			contact.call()
	)
	if is_instance_valid(cloud):
		cloud.queue_free()


func _head_top(cog: Node3D) -> Vector3:
	var head := _joint(cog, "joint_head")
	return head.global_position + Vector3.UP * 1.6 if head != null else cog.global_position + Vector3.UP * 8.0


## Three sighs, each longer than the one before, and the roof can't take it any more.
func _spring_leak(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	if not _live(cog):
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), _WET.LEAK_SECONDS)
	var gate := {}
	await _run(_WET.LEAK_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		_react_one(cog, "speak" if elapsed < _WET.LEAKS_AT else "magic1", elapsed if elapsed < _WET.LEAKS_AT else elapsed - _WET.LEAKS_AT)
		_once("leak-creak", elapsed, 0.7, "res://assets/buildings/boss/branch_creak.ogg")
		_once("leak-burst", elapsed, _WET.LEAKS_AT, "firehose_spray.ogg")
		_once("leak-splash", elapsed, _WET.LEAKS_AT + 0.35, "res://assets/audio/sfx/TT_splash2.ogg")
		if elapsed >= _WET.LEAKS_AT and _latch(gate, "leak"):
			contact.call()
	)


## He pulls a rope, and a whole bath comes down from the rafters on two more. Then somebody
## upstairs turns on the tap.
func _run_bath(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var room := _damp_room()
	if not _live(cog) or room == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), _WET.FILL_SECONDS)
	var gate := {}
	await _run(_WET.FILL_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		_react_one(cog, "finger-wag", elapsed)
		room.call("lower_bath", smoothstep(0.3, _WET.FILLS_AT, elapsed))
		_once("bath-down", elapsed, 0.3, "res://assets/buildings/boss/branch_creak.ogg")
		_once("bath-fill", elapsed, _WET.FILLS_AT, "firehose_spray.ogg")
		if elapsed >= _WET.FILLS_AT and _latch(gate, "fill"):
			room.call("tap", 2.2)
			contact.call()
	)


## The bath tips over, and everybody under it is cold and wet.
func _cold_shower(lead: Dictionary, cog: Node3D, actor_of: Callable, still: Callable, contact: Callable) -> void:
	var room := _damp_room()
	var hit: Array[ToonActor] = []
	var target := Vector3.ZERO
	var count := 0
	for row: Dictionary in lead.get("victims", []):
		var toon: ToonActor = actor_of.call(int(row.get("id", 0)))
		if toon == null:
			continue
		target += toon.global_position
		count += 1
		if bool(row.get("hit", false)) and not bool(row.get("died", false)):
			hit.append(toon)
	if not _live(cog) or room == null or count == 0:
		contact.call()
		return
	target /= float(count)
	if not bool(lead.get("hit", false)):
		# It pours down behind them.
		target += _forward(cog) * 11.0
	room.set("busy", true)
	_shout(cog, String(lead.get("said", "")), 2.4)
	var gate := {}
	await _run(_WET.POUR_SECONDS, still, func(elapsed: float) -> void:
		if not is_instance_valid(room):
			return
		_react_one(cog, "finger-wag" if elapsed < 2.4 else "", elapsed if elapsed < 2.4 else 0.0)
		room.call("move_bath", target, smoothstep(0.0, 0.8, elapsed), smoothstep(1.2, _WET.POURS_AT - 0.1, elapsed) * (1.0 - smoothstep(3.0, 3.6, elapsed)))
		_once("shower-creak", elapsed, 0.6, "res://assets/buildings/boss/branch_creak.ogg")
		_once("shower-pour", elapsed, _WET.POURS_AT - 0.35, "firehose_spray.ogg")
		_once("shower-land", elapsed, _WET.POURS_AT, "res://assets/audio/sfx/TT_splash2.ogg")
		if elapsed >= _WET.POURS_AT - 0.35 and _latch(gate, "pour"):
			room.call("pour", target, 1.2)
		if elapsed < _WET.POURS_AT:
			return
		if _latch(gate, "hit"):
			contact.call()
		var since := elapsed - _WET.POURS_AT
		for index: int in hit.size():
			var toon := hit[index]
			if not is_instance_valid(toon):
				continue
			toon.pose_action("cringe", since)
			if since >= 1.5 + index * 0.12 and _latch(gate, "drip-%d" % index):
				room.call("splash", toon.global_position + Vector3.UP * 2.4, 26)
	)
	for toon: ToonActor in hit:
		if is_instance_valid(toon):
			toon.end_action("cringe")
	if is_instance_valid(room):
		room.call("put_away")
		room.set("busy", false)


## The bath swings the wrong way on its ropes, and it all goes over him.
func _washed_up(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var room := _damp_room()
	if not _live(cog) or room == null:
		contact.call()
		return
	room.set("busy", true)
	var home := _GROUND.floor_of(cog)
	var gate := {}
	await _run(_WET.TIP_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(room):
			return
		room.call("move_bath", home, smoothstep(0.2, 1.1, elapsed), smoothstep(1.2, _WET.TIPS_AT - 0.1, elapsed) * (1.0 - smoothstep(2.9, 3.5, elapsed)))
		_once("tip-swing", elapsed, 0.2, "res://assets/audio/battle/incoming_whistleALT.ogg")
		_once("tip-pour", elapsed, _WET.TIPS_AT - 0.35, "firehose_spray.ogg")
		_once("tip-land", elapsed, _WET.TIPS_AT, "res://assets/audio/sfx/TT_splash2.ogg")
		if elapsed >= _WET.TIPS_AT - 0.35 and _latch(gate, "pour"):
			room.call("pour", home, 1.1)
		if elapsed < _WET.TIPS_AT:
			_react_one(cog, "glower", elapsed)
			return
		if _latch(gate, "hit"):
			contact.call()
		var since := elapsed - _WET.TIPS_AT
		_react_one(cog, "slip-backward", since)
		if since >= 1.4 and _latch(gate, "says"):
			_shout(cog, String(lead.get("said", "")), 1.9)
	)
	if is_instance_valid(room):
		room.call("put_away")
		room.set("busy", false)


func _vault() -> Node3D:
	return get_tree().get_first_node_in_group("lock_show") as Node3D


## He finds the right key for once, and something goes click.
func _lock_up(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var room := _vault()
	if not _live(cog) or room == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 2.9)
	var gate := {}
	await _run(_LOCK.LOCK_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(room):
			return
		_react_one(cog, "finger-wag", elapsed)
		_LOCK_KIT.tell(cog, "shake", clampf(sin(elapsed * 2.2), 0.0, 1.0))
		_once("lock-keys", elapsed, 0.2, room.JINGLE)
		if elapsed >= _LOCK.LOCKS_AT and _latch(gate, "shut"):
			contact.call()
			room.call("shake_lock")
	)
	_LOCK_KIT.tell(cog if is_instance_valid(cog) else null, "shake", 0.0)


## Left pocket. Right pocket. The pocket with the padlock on it. They were in his other hand.
func _lost_keys(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var room := _vault()
	if not _live(cog) or room == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 2.9)
	var gate := {}
	var full := cog.scale
	await _run(_LOCK.LOST_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(room):
			return
		var found := elapsed >= _LOCK.FINDS_AT
		_LOCK_KIT.tell(cog, "away", not found)
		_LOCK_KIT.tell(cog, "open", 1.0 if elapsed > 0.15 and elapsed < _LOCK.FINDS_AT + 0.6 else 0.0)
		_react_one(cog, "pickpocket" if not found else "glower", fmod(elapsed, 1.85) if not found else elapsed - _LOCK.FINDS_AT)
		_once("lost-pop", elapsed, 0.15, room.POP)
		for index: int in 6:
			# Every pat shakes all of him.
			if elapsed >= 0.5 + index * 0.5 and elapsed < _LOCK.FINDS_AT and _latch(gate, "pat%d" % index):
				_sfx("res://assets/audio/sfx/GUI_knock_3.ogg").volume_db = -9.0
				room.call("blast", cog.global_position + Vector3.UP * 4.2 + _forward(cog) * 1.4, 2, 0.5, _forward(cog) * 0.5)
		var pat := exp(-fmod(elapsed, 0.5) * 9.0) * 0.045 if not found else 0.0
		cog.scale = full * Vector3(1.0 + pat, 1.0 - pat, 1.0 + pat)
		if found and _latch(gate, "found"):
			contact.call()
			_sfx(room.JINGLE)
			_shout(cog, "Oh. They were in my other hand.", 1.8)
			_LOCK_KIT.tell(cog, "shake", 1.0)
	)
	_LOCK_KIT.tell(cog if is_instance_valid(cog) else null, "away", false)
	_LOCK_KIT.tell(cog if is_instance_valid(cog) else null, "open", 0.0)
	_LOCK_KIT.tell(cog if is_instance_valid(cog) else null, "shake", 0.0)
	if is_instance_valid(cog):
		cog.scale = full


## That's it. DEAD. BOLT.
func _dead_bolt(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var room := _vault()
	if not _live(cog) or room == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 4.4)
	var gate := {}
	var full := cog.scale
	var bolt := (load("res://assets/cog_nation/lock_bolt.glb") as PackedScene).instantiate() as Node3D
	room.add_child(bolt)
	bolt.visible = false
	await _run(_LOCK.BOLT_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(room) or not is_instance_valid(bolt):
			return
		_react_one(cog, "finger-wag" if elapsed < _LOCK.BOLTS_AT - 0.4 else "magic1", elapsed if elapsed < _LOCK.BOLTS_AT - 0.4 else elapsed - _LOCK.BOLTS_AT + 0.4)
		var angry := smoothstep(0.4, _LOCK.BOLTS_AT, elapsed) * (1.0 - smoothstep(_LOCK.BOLTS_AT, _LOCK.BOLTS_AT + 0.6, elapsed))
		var shake := sin(elapsed * 53.0) * 0.035 * angry
		cog.scale = full * Vector3(1.0 + shake, 1.0 - shake, 1.0 + shake)
		_LOCK_KIT.tell(cog, "shake", angry)
		_LOCK_KIT.tell(cog, "open", 1.0 if angry > 0.3 and fmod(elapsed, 0.24) < 0.12 else 0.0)
		_once("bolt-keys", elapsed, 0.4, room.JINGLE)
		_once("bolt-keys2", elapsed, 1.3, room.JINGLE)
		# One bolt as wide as the whole battle slides shut over them.
		var slide := clampf((elapsed - _LOCK.BOLTS_AT) / 0.28, 0.0, 1.0)
		var gone := smoothstep(_LOCK.BOLT_SECONDS - 0.9, _LOCK.BOLT_SECONDS - 0.4, elapsed)
		bolt.visible = elapsed >= _LOCK.BOLTS_AT - 0.1 and gone < 1.0
		bolt.scale = Vector3.ONE * 2.5
		bolt.position = Vector3(lerpf(-46.0, 0.0, slide * slide) + exp(-maxf(elapsed - _LOCK.BOLTS_AT - 0.28, 0.0) * 6.0) * sin(elapsed * 40.0) * 0.5 * slide, 18.5 + gone * 22.0, -13.6)
		if slide >= 1.0 and _latch(gate, "shut"):
			_sfx(room.SLAM)
			room.call("shake_lock")
			room.call("blast", room.to_global(bolt.position + Vector3.RIGHT * 9.0), 9, 1.3, Vector3.RIGHT * 0.6)
		if elapsed >= _LOCK.BOLTS_AT + 0.75 and _latch(gate, "locks"):
			contact.call()
	)
	if is_instance_valid(bolt):
		bolt.queue_free()
	_LOCK_KIT.tell(cog if is_instance_valid(cog) else null, "shake", 0.0)
	_LOCK_KIT.tell(cog if is_instance_valid(cog) else null, "open", 0.0)
	if is_instance_valid(cog):
		cog.scale = full


func _depot() -> Node3D:
	return get_tree().get_first_node_in_group("dust_show") as Node3D


## He shakes out his apron, and looks the other way.
func _dust_up(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var room := _depot()
	if not _live(cog) or room == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 2.5)
	var gate := {}
	await _run(_DUST.DUST_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(room):
			return
		_react_one(cog, "pickpocket", elapsed)
		_once("dust-swish", elapsed, 0.3, room.SWISH)
		for index: int in 3:
			if elapsed >= 0.35 + index * 0.25 and _latch(gate, "puff%d" % index):
				room.call("blast", cog.global_position + Vector3.UP * 4.0 + _forward(cog) * 1.5, 3, 0.7, Vector3.DOWN * 0.3 + _forward(cog) * 0.7)
		if elapsed >= _DUST.DUSTS_AT and _latch(gate, "down"):
			contact.call()
	)


## The broom goes all the way around and brings every pile to the middle. There is somebody in it.
func _swept_up(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var room := _depot()
	if not _live(cog) or room == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 3.4)
	var gate := {}
	var broom := _wide_broom(room)
	_KIT.tell(cog, "away", true)
	var heap: Vector3 = room.HEAP
	await _run(_DUST.SWEPT_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(room) or not is_instance_valid(broom):
			return
		_react_one(cog, "finger-wag" if elapsed < 2.4 else "magic1", elapsed if elapsed < 2.4 else elapsed - 2.4)
		for index: int in 4:
			_once("sweep%d" % index, elapsed, 0.35 + index * 0.42, room.SWISH)
		# One big circle around the piles, and every time a smaller one.
		var part := clampf((elapsed - 0.25) / (_DUST.SWEEPS_AT - 0.1), 0.0, 1.0)
		var turn := part * TAU * 1.5 + PI
		var wide := lerpf(9.5, 1.6, part * part)
		var way := Vector3(sin(turn), 0.0, cos(turn))
		broom.visible = elapsed > 0.2 and elapsed < _DUST.SWEEPS_AT + 0.9
		broom.position = heap + way * wide + Vector3.UP * (0.04 + maxf(elapsed - _DUST.SWEEPS_AT - 0.2, 0.0) * 22.0)
		broom.rotation.y = turn + PI
		if elapsed < _DUST.SWEEPS_AT:
			room.call("gather", smoothstep(0.15, 1.0, part), heap)
			if fmod(elapsed, 0.16) < 0.02:
				room.call("cloud", broom.global_position - way * 1.5 + Vector3.UP * 0.7, 0.9, -way * 0.4, 0.8)
			return
		if _latch(gate, "heap"):
			room.call("blast", room.to_global(heap) + Vector3.UP, 10, 1.3, Vector3.UP * 0.6)
			contact.call()
		# Whatever is in there wants to get out.
		var since := elapsed - _DUST.SWEEPS_AT
		var bump := maxf(sin(since * 8.5), 0.0) * 0.2 * smoothstep(0.5, 1.6, since)
		room.call("heap_up", heap, minf(since * 6.0, 1.45) + bump)
		_once("sweep-knock", elapsed, _DUST.SWEEPS_AT + 1.0, "res://assets/audio/sfx/GUI_knock_3.ogg")
	)
	if is_instance_valid(broom):
		broom.queue_free()
	if is_instance_valid(room):
		room.call("heap_up", heap, 0.0)
	_KIT.tell(cog if is_instance_valid(cog) else null, "away", false)


## All of the dust, all of the Toons, one broom.
func _clean_sweep(lead: Dictionary, cog: Node3D, actor_of: Callable, still: Callable, contact: Callable) -> void:
	var room := _depot()
	var hit: Array[ToonActor] = []
	for row: Dictionary in lead.get("victims", []):
		var toon: ToonActor = actor_of.call(int(row.get("id", 0)))
		if toon != null and bool(row.get("hit", false)) and not bool(row.get("died", false)):
			hit.append(toon)
	if not _live(cog) or room == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 2.6)
	var gate := {}
	var broom := _wide_broom(room)
	_KIT.tell(cog, "away", true)
	var from := Vector3(0.0, 0.0, -1.4)
	var lands := bool(lead.get("hit", false))
	await _run(_DUST.CLEAN_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(room) or not is_instance_valid(broom):
			return
		_react_one(cog, "finger-wag" if elapsed < 1.2 else "magic1", elapsed if elapsed < 1.2 else elapsed - 1.2)
		_once("clean-back", elapsed, 0.5, room.SWISH)
		_once("clean-go", elapsed, _DUST.CLEANS_AT - 0.15, room.SLIDE)
		_once("clean-swish", elapsed, _DUST.CLEANS_AT, room.SWISH)
		# Back, back, and then all the way.
		var back := sin(clampf(elapsed / _DUST.CLEANS_AT, 0.0, 1.0) * PI) * 1.6
		var push := clampf((elapsed - _DUST.CLEANS_AT) / 0.45, 0.0, 1.0)
		broom.visible = elapsed > 0.15 and elapsed < _DUST.CLEANS_AT + 1.1
		broom.position = from + Vector3(0.0, 0.04, push * push * 5.6 - back)
		broom.rotation.y = 0.0
		if elapsed < _DUST.CLEANS_AT:
			room.call("gather", smoothstep(0.2, 1.4, elapsed), from + Vector3(0.0, 0.0, 1.9))
			return
		if _latch(gate, "go"):
			room.call("heap_up", from, 0.0)
			room.call("wave", room.to_global(from + Vector3(0.0, 0.0, 1.6)), 15.0 if lands else 9.0)
		if elapsed < _DUST.CLEANS_AT + 0.35:
			return
		if _latch(gate, "hit"):
			contact.call()
		var since := elapsed - _DUST.CLEANS_AT - 0.35
		for index: int in hit.size():
			if not is_instance_valid(hit[index]):
				continue
			hit[index].pose_action("cringe", since)
			for puff: int in 3:
				# They cough some of it back up.
				if since >= 0.6 + puff * 0.5 + index * 0.1 and _latch(gate, "toon%d-%d" % [index, puff]):
					room.call("cloud", hit[index].global_position + Vector3.UP * 3.2, 0.55, Vector3.FORWARD * 0.9 + Vector3.UP * 0.4, 1.0)
	)
	for toon: ToonActor in hit:
		if is_instance_valid(toon):
			toon.end_action("cringe")
	if is_instance_valid(broom):
		broom.queue_free()
	_KIT.tell(cog if is_instance_valid(cog) else null, "away", false)


## He opens the vacuum the wrong way around.
func _spring_clean(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var room := _depot()
	if not _live(cog) or room == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 4.0)
	var gate := {}
	var full := cog.scale
	await _run(_DUST.SPRING_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(room):
			return
		_react_one(cog, "finger-wag" if elapsed < _DUST.SPRINGS_AT - 0.4 else "magic1", elapsed if elapsed < _DUST.SPRINGS_AT - 0.4 else elapsed - _DUST.SPRINGS_AT + 0.4)
		_once("spring-motor", elapsed, 0.8, room.MOTOR)
		var shake := sin(elapsed * 53.0) * 0.03 * smoothstep(1.0, _DUST.SPRINGS_AT, elapsed) * (1.0 - smoothstep(_DUST.SPRINGS_AT + 0.6, _DUST.SPRINGS_AT + 1.2, elapsed))
		cog.scale = full * Vector3(1.0 + shake, 1.0 - shake, 1.0 + shake)
		for index: int in 5:
			if elapsed >= 1.1 + index * 0.35 and _latch(gate, "puff%d" % index):
				room.call("cloud", cog.global_position + Vector3.UP * 7.0 - _forward(cog) * 2.0, 0.8 + index * 0.2, Vector3.UP, 1.0)
		if elapsed >= _DUST.SPRINGS_AT and _latch(gate, "open"):
			room.call("open_up", cog)
		if elapsed >= _DUST.SPRINGS_AT + 0.35 and _latch(gate, "fall"):
			contact.call()
	)
	if is_instance_valid(cog):
		cog.scale = full


## Dust in his mustache. Ah... AAH... CHOO!
func _achoo(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var room := _depot()
	if not _live(cog) or room == null:
		contact.call()
		return
	var gate := {}
	var full := cog.scale
	await _run(_DUST.ACHOO_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(room):
			return
		var since := elapsed - _DUST.SNEEZES_AT
		_react_one(cog, "glower" if since < 0.0 else "slip-backward", elapsed if since < 0.0 else since)
		_once("achoo", elapsed, _DUST.SNEEZES_AT - 1.24, room.SNEEZE)
		_once("achoo-thud", elapsed, _DUST.SNEEZES_AT + 0.5, "res://assets/audio/battle/Toon_bodyfall_synergy.ogg")
		# In, and in again, and out.
		var breath := 0.5 * smoothstep(0.7, 1.15, elapsed) + 0.5 * smoothstep(1.3, 1.85, elapsed)
		var out := exp(-maxf(since, 0.0) * 6.0) if since >= 0.0 else 0.0
		if since >= 0.0:
			breath = 0.0
		_KIT.tell(cog, "sneeze", breath - out * 0.8)
		cog.scale = full * Vector3(1.0 - breath * 0.05 + out * 0.16, 1.0 + breath * 0.1 - out * 0.2, 1.0 - breath * 0.05 + out * 0.16)
		if since >= 0.0 and _latch(gate, "choo"):
			contact.call()
			var mouth := _head_top(cog) + Vector3.DOWN * 2.6 + _forward(cog) * 1.6
			for index: int in 16:
				room.call("cloud", mouth + _forward(cog) * index * 0.25, randf_range(0.7, 1.5), _forward(cog) * randf_range(1.2, 2.6) + Vector3(randf_range(-0.6, 0.6), randf_range(-0.4, 0.5), 0.0), randf_range(0.8, 1.4))
		if since >= 1.3 and _latch(gate, "says"):
			_shout(cog, String(lead.get("said", "")), 2.0)
	)
	if is_instance_valid(cog):
		cog.scale = full
		_KIT.tell(cog, "sneeze", 0.0)


func _wide_broom(room: Node3D) -> Node3D:
	var broom := (load("res://assets/cog_nation/sweep_broom_wide.glb") as PackedScene).instantiate() as Node3D
	broom.visible = false
	room.add_child(broom)
	return broom


func _steam_room() -> Node3D:
	return get_tree().get_first_node_in_group("steam_show") as Node3D


## The top of his chimney.
func _stack(cog: Node3D) -> Vector3:
	var hat := cog.find_child("Hat", true, false) as Node3D
	return hat.global_transform * Vector3(0.0, 1.2, 0.0) if hat != null else _head_top(cog)


## The needle goes into the red, and he starts to rattle like a lid.
func _heat_up(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var room := _steam_room()
	if not _live(cog):
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 2.7)
	var gate := {}
	await _run(_HEAT.HEAT_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		_react_one(cog, "glower", elapsed)
		_once("heat-whistle", elapsed, 0.5, "res://assets/cog_nation/steam_whistle.ogg")
		if elapsed >= _HEAT.HEATS_AT and _latch(gate, "hot"):
			contact.call()
		for index: int in 7:
			if room != null and elapsed >= 0.6 + index * 0.28 and _latch(gate, "puff%d" % index):
				room.call("cloud", _stack(cog), 1.1 + index * 0.16, Vector3.UP * 1.2, 1.1)
	)


## All of it comes out at once: out of the hat, out of his ears, and over the floor.
func _let_off(lead: Dictionary, cog: Node3D, actor_of: Callable, still: Callable, contact: Callable) -> void:
	var room := _steam_room()
	var hit: Array[ToonActor] = []
	for row: Dictionary in lead.get("victims", []):
		var toon: ToonActor = actor_of.call(int(row.get("id", 0)))
		if toon != null and bool(row.get("hit", false)) and not bool(row.get("died", false)):
			hit.append(toon)
	if not _live(cog) or room == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 2.4)
	var gate := {}
	var lands := bool(lead.get("hit", false))
	await _run(_HEAT.BLOW_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(room):
			return
		if elapsed < _HEAT.BLOWS_AT - 0.3:
			_react_one(cog, "glower", elapsed)
		else:
			_react_one(cog, "magic1", elapsed - _HEAT.BLOWS_AT + 0.9)
		_once("blow-whistle", elapsed, 0.15, "res://assets/cog_nation/steam_whistle.ogg")
		_once("blow-bang", elapsed, _HEAT.BLOWS_AT - 0.2, "res://assets/audio/sfx/MG_cannon_hit_dirt.ogg")
		_once("blow-hiss", elapsed, _HEAT.BLOWS_AT - 0.1, "res://assets/cog_nation/steam_hiss.ogg")
		for index: int in 6:
			if elapsed >= 0.3 + index * 0.25 and _latch(gate, "puff%d" % index):
				room.call("cloud", _stack(cog), 1.2 + index * 0.25, Vector3.UP * 1.5, 0.9)
		if elapsed >= _HEAT.BLOWS_AT - 0.2 and _latch(gate, "blow"):
			room.call("blast", _stack(cog), 20, 2.0, Vector3.UP * (1.8 if lands else 3.0))
			if lands:
				room.call("wave", _GROUND.floor_of(cog), 27.0)
			else:
				room.call("blast", _stack(cog) + Vector3.UP * 5.0, 18, 2.6, _forward(cog) * 2.0)
		if elapsed < _HEAT.BLOWS_AT + 0.25:
			return
		if _latch(gate, "hit"):
			contact.call()
		var since := elapsed - _HEAT.BLOWS_AT - 0.25
		for index: int in hit.size():
			if not is_instance_valid(hit[index]):
				continue
			hit[index].pose_action("cringe", since)
			for puff: int in 3:
				# They go on steaming for a while, like a cup of tea.
				if since >= 0.5 + puff * 0.5 + index * 0.1 and _latch(gate, "toon%d-%d" % [index, puff]):
					room.call("cloud", hit[index].global_position + Vector3.UP * 3.6, 0.6, Vector3.UP * 1.1, 1.2)
	)
	for toon: ToonActor in hit:
		if is_instance_valid(toon):
			toon.end_action("cringe")


## Cold water, hot iron. CRACK! He stands there and rattles, and can't do a thing.
func _crack_up(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var room := _steam_room()
	if not _live(cog):
		contact.call()
		return
	var gate := {}
	var full := cog.scale
	await _run(_HEAT.CRACK_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog):
			return
		var since := maxf(elapsed - _HEAT.CRACKS_AT, 0.0)
		_react_one(cog, "glower" if since <= 0.0 else "slip-backward", elapsed if since <= 0.0 else since)
		_once("crack-hiss", elapsed, 0.1, "res://assets/cog_nation/steam_hiss.ogg")
		_once("crack-ice", elapsed, _HEAT.CRACKS_AT, "res://assets/audio/battle/AA_sound_Opera_Singer_Cog_Glass.ogg")
		_once("crack-thud", elapsed, _HEAT.CRACKS_AT + 0.45, "res://assets/audio/battle/Toon_bodyfall_synergy.ogg")
		# He shakes all over while it happens.
		var shake := sin(elapsed * 57.0) * 0.035 * (1.0 - smoothstep(_HEAT.CRACKS_AT, _HEAT.CRACKS_AT + 0.5, elapsed))
		cog.scale = full * Vector3(1.0 + shake, 1.0 - shake, 1.0 + shake)
		if elapsed >= _HEAT.CRACKS_AT and _latch(gate, "crack"):
			contact.call()
			if room != null:
				room.call("blast", _GROUND.floor_of(cog) + Vector3.UP * 6.0, 18, 1.8, Vector3.UP * 1.2)
		if since >= 1.3 and _latch(gate, "says"):
			_shout(cog, String(lead.get("said", "")), 2.0)
	)
	if is_instance_valid(cog):
		cog.scale = full


## He loses his temper, and the plumbing loses it with him.
func _pipe_burst(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var room := _steam_room()
	if not _live(cog) or room == null:
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 4.4)
	var gate := {}
	await _run(_HEAT.BURST_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(room):
			return
		_react_one(cog, "finger-wag" if elapsed < _HEAT.BURSTS_AT else "magic1", elapsed if elapsed < _HEAT.BURSTS_AT else elapsed - _HEAT.BURSTS_AT)
		_once("burst-creak", elapsed, 0.6, "res://assets/buildings/boss/branch_creak.ogg")
		_once("burst-whistle", elapsed, 0.9, "res://assets/cog_nation/steam_whistle.ogg")
		for index: int in 5:
			if elapsed >= 0.7 + index * 0.3 and _latch(gate, "puff%d" % index):
				room.call("cloud", _stack(cog), 1.2 + index * 0.25, Vector3.UP * 1.4, 1.0)
		if elapsed >= _HEAT.BURSTS_AT and _latch(gate, "burst"):
			room.call("burst_pipe")
			contact.call()
	)


## The saw comes through, and the tree comes down on everybody.
func _timber(lead: Dictionary, cog: Node3D, actor_of: Callable, still: Callable, contact: Callable) -> void:
	var deck := _deck()
	var hit: Array[ToonActor] = []
	var target := Vector3.ZERO
	var count := 0
	for row: Dictionary in lead.get("victims", []):
		var toon: ToonActor = actor_of.call(int(row.get("id", 0)))
		if toon == null:
			continue
		target += toon.global_position
		count += 1
		if bool(row.get("hit", false)) and not bool(row.get("died", false)):
			hit.append(toon)
	if not _live(cog) or deck == null or count == 0:
		contact.call()
		return
	target /= float(count)
	if not bool(lead.get("hit", false)):
		# It comes down behind them.
		target += _forward(cog) * 14.0
	var cuts := int(lead.get("cuts", 1))
	deck.set("busy", true)
	_shout(cog, String(lead.get("said", "")), 3.0)
	var gate := {}
	await _run(_MANAGE.TIMBER_SECONDS, still, func(elapsed: float) -> void:
		if not is_instance_valid(deck):
			return
		_react_one(cog, "finger-wag" if elapsed < 2.4 else "", elapsed if elapsed < 2.4 else 0.0)
		var blade: Node3D = deck.call("saw")
		if elapsed < _MANAGE.FALLS_AT:
			deck.call("cut_at", cuts, sin(elapsed * TAU / 0.24))
			deck.call("stand_tree", cuts, 1.0)
			(deck.call("tree") as Node3D).position += Vector3(sin(elapsed * 70.0), 0.0, sin(elapsed * 61.0)) * 0.05
			_once("timber-saw", elapsed, 0.0, "res://assets/buildings/boss/branch_saw.ogg")
		else:
			blade.visible = elapsed < _MANAGE.LANDS_AT
			var fall := clampf((elapsed - _MANAGE.FALLS_AT) / (_MANAGE.LANDS_AT - _MANAGE.FALLS_AT), 0.0, 1.0)
			var since := maxf(elapsed - _MANAGE.LANDS_AT, 0.0)
			deck.call("tip_tree", cuts, minf(pow(fall, 2.6), 1.0) - 0.07 * exp(-since * 6.0) * absf(sin(since * 11.0)), target)
			_once("timber-creak", elapsed, _MANAGE.FALLS_AT - 0.2, "res://assets/buildings/boss/branch_creak.ogg")
			if _latch(gate, "stump"):
				deck.call("stump", cuts)
		_once("timber-land", elapsed, _MANAGE.LANDS_AT, "AA_drop_bigweight.ogg")
		if elapsed < _MANAGE.LANDS_AT:
			return
		var after := elapsed - _MANAGE.LANDS_AT
		if _latch(gate, "leaves"):
			deck.call("burst", target + Vector3.UP * 1.5, 120, 5.0)
			contact.call()
		for toon: ToonActor in hit:
			if is_instance_valid(toon):
				toon.pose_action("cringe", after)
		# The tree is gone in one more puff of leaves.
		var gone := smoothstep(1.5, 1.8, after)
		var tree: Node3D = deck.call("tree")
		if gone > 0.0 and _latch(gate, "gone"):
			deck.call("burst", target + Vector3.UP, 70, 5.0)
		tree.visible = gone < 1.0
		if gone < 1.0 and gone > 0.0:
			tree.scale = Vector3.ONE * _TIMBER.TREE_SIZE * (1.0 - gone)
	)
	for toon: ToonActor in hit:
		if is_instance_valid(toon):
			toon.end_action("cringe")
	if is_instance_valid(deck):
		deck.call("set_up", 0)
		deck.set("busy", false)


## The saw jumps out of the tree, goes over the rail, and falls a very long way.
func _trial_cut(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var deck := _deck()
	if not _live(cog) or deck == null:
		contact.call()
		return
	var cuts := int(lead.get("cuts", 1))
	deck.set("busy", true)
	var gate := {}
	await _run(_MANAGE.DROP_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(deck):
			return
		var blade: Node3D = deck.call("saw")
		deck.call("stand_tree", cuts, 1.0 - smoothstep(4.3, 4.7, elapsed))
		if elapsed < _MANAGE.DROPS_AT:
			deck.call("cut_at", cuts, sin(elapsed * TAU / 0.24))
			_once("trial-saw", elapsed, 0.0, "res://assets/buildings/boss/branch_saw.ogg")
			return
		var since := elapsed - _MANAGE.DROPS_AT
		if _latch(gate, "off"):
			contact.call()
		var spot: Vector3 = deck.call("tree_spot", cuts)
		var out := (spot - cog.global_position).slide(Vector3.UP).normalized()
		blade.visible = since < 2.0
		blade.global_transform = Transform3D((Basis(out.cross(Vector3.UP), -since * 9.0) * Basis(Vector3.UP, atan2(out.x, out.z))).scaled(Vector3.ONE * 1.25), spot + Vector3.UP * (2.0 + since * 13.0 - since * since * 9.5) + out * since * 13.0)
		_once("trial-ping", elapsed, _MANAGE.DROPS_AT, "res://assets/audio/battle/AA_drop_boat_miss.ogg")
		_once("trial-fall", elapsed, _MANAGE.DROPS_AT + 0.5, "res://assets/audio/battle/incoming_whistleALT.ogg")
		_once("trial-land", elapsed, _MANAGE.DROPS_AT + 2.1, "res://assets/audio/battle/AA_drop_boat_cog.ogg")
		_react_one(cog, "glower", since)
		if since >= 1.9 and _latch(gate, "says"):
			_shout(cog, String(lead.get("said", "")), 1.9)
	)
	if is_instance_valid(deck):
		deck.call("set_up", 0)
		deck.set("busy", false)


func _tank() -> Node:
	return get_tree().get_first_node_in_group("tank_show")


## The Mastermind taps his forehead, points at a Toon, and what they were going to do comes up over
## them for everybody to see.
func _call_it(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	_shout(cog, String(lead.get("said", "")), 3.6)
	var gate := {}
	await _run(_THINK.CALL_SECONDS, still, func(elapsed: float) -> void:
		_react_one(cog, "finger-wag", elapsed)
		_once("call-think", elapsed, 0.3, "res://assets/audio/sfx/sparkly.ogg")
		_once("call-pop", elapsed, _THINK.CALLED_AT, "res://assets/audio/sfx/GUI_balloon_popup.ogg")
		if elapsed >= _THINK.CALLED_AT and _latch(gate, "called"):
			contact.call()
	)


## He throws his arms up, and the floor starts to shake. The tubes themselves come up after the round.
func _harvest(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	_shout(cog, String(lead.get("said", "")), 4.2)
	var tank := _tank()
	var gate := {}
	await _run(_THINK.HARVEST_SECONDS, still, func(elapsed: float) -> void:
		_react_one(cog, "magic1", elapsed)
		_once("harvest-pull", elapsed, _THINK.PULLED_AT - 0.2, "res://assets/audio/battle/AA_drop_boat_miss.ogg")
		if elapsed >= _THINK.PULLED_AT and _latch(gate, "pulled"):
			_sfx("res://assets/buildings/boss/mastermind_machine.ogg")
			contact.call()
		if elapsed >= _THINK.PULLED_AT and tank != null:
			tank.call("shake", cog.global_position if _live(cog) else Vector3.ZERO)
	)


## The glass opens in a cloud of steam, and out they step.
func _ripen(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var grown: Array[Node3D] = []
	for id: Variant in lead.get("ripe", []):
		var one := _cog_by_id(int(id))
		if one != null:
			grown.append(one)
	_shout(cog, String(lead.get("said", "")), 3.0)
	var gate := {}
	await _run(_THINK.RIPE_SECONDS, still, func(elapsed: float) -> void:
		_once("ripe-ding", elapsed, _THINK.RIPE_AT - 0.35, "res://assets/audio/sfx/MG_pairing_all_matched.ogg")
		if elapsed >= _THINK.RIPE_AT and _latch(gate, "ripe"):
			contact.call()
		for one: Node3D in grown:
			_react_one(one, "landing" if elapsed >= _THINK.RIPE_AT else "", maxf(elapsed - _THINK.RIPE_AT, 0.0))
	)
	for one: Node3D in grown:
		_react_one(one, "", 0.0)


## The big plug comes flying out of the wall and goes in between his shoulders.
func _plug_in(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var tank := _tank()
	if not _live(cog) or tank == null:
		contact.call()
		return
	tank.call("set_boss", cog)
	_shout(cog, String(lead.get("said", "")), 3.0)
	var gate := {}
	await _run(_THINK.PLUG_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(tank):
			return
		var goes := _THINK.PLUGGED_AT - 1.1
		_react_one(cog, "magic1" if elapsed < _THINK.PLUGGED_AT else "flail", elapsed if elapsed < _THINK.PLUGGED_AT else elapsed - _THINK.PLUGGED_AT)
		_once("plug-fly", elapsed, goes, "res://assets/audio/battle/incoming_whistleALT.ogg")
		tank.call("plug_in", clampf((elapsed - goes) / 1.1, 0.001, 1.0) if elapsed >= goes else 0.0)
		if elapsed >= _THINK.PLUGGED_AT and _latch(gate, "plugged"):
			_sfx("res://assets/buildings/boss/mastermind_zap.ogg")
			tank.call("sparks", _mouth(cog))
			contact.call()
		if elapsed >= _THINK.PLUGGED_AT and elapsed < _THINK.PLUGGED_AT + 1.4:
			tank.call("flash")
		if elapsed >= _THINK.PLUGGED_AT + 1.5 and _latch(gate, "says"):
			_shout(cog, String(lead.get("then", "")), 2.0)
	)
	_react_one(cog, "", 0.0)


## The lights go down, and a storm cloud and a thought come up over every single Toon.
func _read_minds(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	_shout(cog, String(lead.get("said", "")), 4.2)
	var gate := {}
	await _run(_THINK.ALL_SECONDS, still, func(elapsed: float) -> void:
		_react_one(cog, "magic1", elapsed)
		_once("minds-storm", elapsed, _THINK.CLOUDS_AT - 0.6, "SA_brainstorm.ogg")
		if elapsed >= _THINK.CLOUDS_AT and _latch(gate, "clouds"):
			_sfx("res://assets/buildings/boss/mastermind_thunder.ogg")
			contact.call()
	)


## Down it comes, on everyone who did what he thought.
func _lightning(lead: Dictionary, cog: Node3D, actor_of: Callable, still: Callable, contact: Callable) -> void:
	var tank := _tank()
	var hit: Array[ToonActor] = []
	var near: Array[ToonActor] = []
	for row: Dictionary in lead.get("victims", []):
		var toon: ToonActor = actor_of.call(int(row.get("id", 0)))
		if toon == null:
			continue
		near.append(toon)
		if bool(row.get("hit", false)) and not bool(row.get("died", false)):
			hit.append(toon)
	if tank == null or near.is_empty():
		contact.call()
		return
	_shout(cog, String(lead.get("said", "")), 2.6)
	var gate := {}
	await _run(_THINK.STORM_SECONDS, still, func(elapsed: float) -> void:
		if not is_instance_valid(tank):
			return
		_react_one(cog, "finger-wag" if elapsed < 3.0 else "", elapsed if elapsed < 3.0 else 0.0)
		_once("storm-roll", elapsed, 0.4, "res://assets/buildings/boss/mastermind_thunder.ogg")
		if elapsed < _THINK.STRUCK_AT:
			return
		if _latch(gate, "struck"):
			for toon: ToonActor in near:
				if is_instance_valid(toon):
					# When it misses, it comes down right behind them.
					tank.call("strike", toon, Vector3.ZERO if bool(lead.get("hit", false)) else _forward(cog) * 5.0)
			_sfx("res://assets/buildings/boss/mastermind_zap.ogg")
			_sfx("res://assets/buildings/boss/mastermind_thunder.ogg")
			contact.call()
		for toon: ToonActor in hit:
			if is_instance_valid(toon):
				toon.pose_action("cringe", elapsed - _THINK.STRUCK_AT)
	)
	for toon: ToonActor in hit:
		if is_instance_valid(toon):
			toon.end_action("cringe")


## Nobody did what he thought. His brain gets far too hot, and out goes the fuse.
func _short_out(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var tank := _tank()
	if not _live(cog) or tank == null:
		contact.call()
		return
	_shout(cog, String(lead.get("then", "")), 2.4)
	var gate := {}
	await _run(_THINK.FUSE_SECONDS, still, func(elapsed: float) -> void:
		if not _live(cog) or not is_instance_valid(tank):
			return
		if elapsed < _THINK.BLOWS_AT:
			_react_one(cog, "flail", elapsed)
			_once("fuse-hum", elapsed, 0.8, "res://assets/buildings/boss/mastermind_machine.ogg")
			return
		if _latch(gate, "blows"):
			_sfx("res://assets/buildings/boss/mastermind_zap.ogg")
			_sfx("AA_drop_bigweight.ogg")
			tank.call("sparks", _mouth(cog))
			tank.call("smoke", _mouth(cog) + Vector3.UP * 2.0)
			tank.call("flash")
			contact.call()
		_react_one(cog, "slip-backward", elapsed - _THINK.BLOWS_AT)
		if elapsed >= _THINK.BLOWS_AT + 1.4 and _latch(gate, "says"):
			_shout(cog, String(lead.get("said", "")), 2.0)
	)


## Where the camera is while he writes a review. It leaves room over his wig for what he says.
func _review_shot() -> Array:
	var ahead := _forward(_aim_cog)
	var side := Vector3.UP.cross(ahead)
	var face := _aim_cog.global_position + Vector3.UP * 7.4
	return [face + ahead * (24.0 - _aim_time * 0.6) - side * 5.0, face + Vector3.DOWN * 0.7, 50.0]


## Where the camera is while he gives a score: on him first, and on the scoreboard after that.
func _score_shot() -> Array:
	var ahead := _forward(_aim_cog)
	var face := _aim_cog.global_position + Vector3.UP * 7.4
	if _aim_time < _CROWD.STARS_AT - 0.1:
		var side := Vector3.UP.cross(ahead)
		return [face + ahead * (15.5 - _aim_time * 0.5) + side * 1.0 + Vector3.UP * 0.8, face + side * 0.8 + Vector3.UP * 1.9, 52.0]
	var board := get_tree().get_first_node_in_group("theater_show") as Node3D
	if board == null:
		return [face + ahead * 10.0, face, 46.0]
	return [board.to_global(Vector3(3.0, 15.0, -11.0)), board.to_global(Vector3(0.0, 21.6, -34.0)), 46.0]


## A Lab Warden finishes his upgrade. The battle changes the Cog when this makes contact.
func _upgraded(lead: Dictionary, cog: Node3D, still: Callable, contact: Callable) -> void:
	var gate := {}
	if _live(cog):
		var said := String(lead.get("said", ""))
		cog.set_meta("chat_line", said)
		cog.set_meta("chat_until", Time.get_ticks_msec() + int(_MINI.UPGRADE_SECONDS * 1000.0))
		ToonSpeech.cog(said)
	await _run(_MINI.UPGRADE_SECONDS, still, func(elapsed: float) -> void:
		if _live(cog):
			_react_one(cog, "magic1", elapsed)
		_once("upgrade-hum", elapsed, 0.6, "res://assets/cog_hq/audio/LB_laser_beam_on_2.ogg")
		_once("upgrade-done", elapsed, _MINI.UPGRADED_AT, "res://assets/cog_hq/audio/CHQ_FACT_door_unlock.ogg")
		if elapsed >= _MINI.UPGRADED_AT and _latch(gate, "made"):
			contact.call()
	)


func _prototype_sparks(at: Vector3, ink: Color) -> void:
	var puff: CPUParticles3D = _LAB.sparks(ink, 48, 9.0)
	add_child(puff)
	puff.global_position = at
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


## MoviePetSOS.__healJuggle. The doodle pops in, does the trick, and pops out.
func _play_pet(lead: Dictionary, actor: ToonActor, still: Callable, contact: Callable) -> void:
	var trick := int(lead.get("level", 0))
	var hit := bool(lead.get("hit", false))
	var length := pet_seconds(trick, hit)
	if actor == null:
		await _wait(length, still)
		if still.call():
			contact.call()
		return
	_sos_neutral(actor)
	var look := _pet_look(int(lead.get("toon", 0)))
	var pet := _pet_spawn(actor, look)
	if pet == null:
		await _wait(length, still)
		if still.call():
			contact.call()
		return
	var follower := _pet_follower(int(lead.get("toon", 0)))
	var shown := true
	if follower != null:
		shown = follower.visible
		follower.visible = false
		follower.set_meta("on_stage", true)
	var spot := pet.global_position
	# One that came along runs in from where it sits, and back again.
	var seat := Vector3.INF
	if follower != null and not bool(follower.get("away")) and follower.global_position.distance_to(spot) < 35.0:
		seat = follower.global_position
	var facing := pet.rotation.y
	var portal := _pet_hole(pet)
	var gate := {"sound": false, "said": false}
	await _run(_PET_IN, still, func(elapsed: float) -> void:
		if seat != Vector3.INF:
			_pet_run(pet, seat, spot, elapsed, facing)
		else:
			_pet_arrive(pet, portal, elapsed, gate)
	)
	if portal != null and is_instance_valid(portal):
		portal.visible = false
	if still.call():
		await _run(_PET_WAIT, still, func(_elapsed: float) -> void:
			if is_instance_valid(pet):
				pet.visible = true
				pet.call("hold_trick", "neutral", 0.0)
		)
	if still.call() and hit and trick >= 0 and trick < _PET_TRICK_SFX.size():
		_pet_sound(_PET_TRICK_SFX[trick])
	for step in _pet_steps(trick, hit):
		if not still.call() or not is_instance_valid(pet):
			break
		var row: Dictionary = step
		await _pet_step(pet, spot, row, still)
	if still.call() and not bool(gate["said"]):
		gate["said"] = true
		_pet_praise(actor, look, hit)
		contact.call()
	if still.call() and is_instance_valid(pet):
		await _run(_PET_CHAT, still, func(_elapsed: float) -> void:
			if is_instance_valid(pet):
				pet.call("hold_trick", "neutral", 0.0)
		)
	if still.call() and is_instance_valid(pet):
		if seat != Vector3.INF:
			await _run(_PET_OUT, still, func(elapsed: float) -> void:
				_pet_run(pet, spot, seat, elapsed, facing)
			)
		else:
			await _pet_leave(pet, still)
	if not bool(gate["said"]) and still.call():
		gate["said"] = true
		contact.call()
	_pet_drop(pet, portal, follower, shown, actor)


func _pet_run(pet: Node3D, from: Vector3, to: Vector3, elapsed: float, facing: float) -> void:
	if not is_instance_valid(pet):
		return
	pet.visible = true
	var way := to - from
	var need := clampf(Vector2(way.x, way.z).length() / 11.0, 0.4, 2.6)
	var along := minf(elapsed / need, 1.0)
	pet.global_position = from.lerp(to, along)
	if along < 1.0:
		pet.rotation.y = atan2(-way.x, -way.z)
		pet.call("hold_trick", "run", fposmod(elapsed, 10.0 / 24.0))
	else:
		pet.rotation.y = lerp_angle(pet.rotation.y, facing, 0.2)
		pet.call("hold_trick", "neutral", 0.0)


func _pet_step(pet: Node3D, spot: Vector3, row: Dictionary, still: Callable) -> void:
	var clip := String(row.get("clip", "neutral"))
	var reverse := bool(row.get("reverse", false))
	var start := int(row.get("start", 0))
	var hop := bool(row.get("hop", false))
	await _run(float(row.get("seconds", 1.0)), still, func(elapsed: float) -> void:
		if not is_instance_valid(pet):
			return
		pet.visible = true
		pet.call("hold_trick", clip, elapsed, reverse, start)
		var lift := 0.0
		if hop and elapsed >= 0.36 and elapsed <= 1.36:
			lift = sin((elapsed - 0.36) * PI) * 2.0
		pet.global_position = spot + Vector3(0.0, lift, 0.0)
	)


func _pet_look(peer: int) -> Dictionary:
	var fallback := {"dna": [-1, 0, 0, -1, 2, 0, 4, 0, 1], "name": "Smiley"}
	if peer == ToonNet.peer_id():
		var record: Dictionary = preload("res://scenes/pets/doodle_kennel.gd").current()
		var owned: Variant = record.get("dna", [])
		if owned is Array and (owned as Array).size() >= 9:
			return {"dna": owned, "name": String(record.get("name", ""))}
	var state := ToonNet.latest("toon:%d" % peer)
	var remote: Variant = state.get("pet_dna", [])
	if remote is Array and (remote as Array).size() >= 9:
		return {"dna": remote, "name": String(state.get("pet_name", ""))}
	return fallback


## The middle of the battle, which street_fight.gd knows.
var pet_stage := Vector3.INF


func _pet_spawn(caller: ToonActor, look: Dictionary) -> Node3D:
	var host := caller.get_parent()
	if host == null:
		return null
	var pet := preload("res://scenes/pets/doodle.gd").new() as Node3D
	pet.name = "BattleDoodle"
	host.add_child(pet)
	var dna: Array = look.get("dna", [])
	pet.call("show_pet", dna, String(look.get("name", "")))
	# MoviePetSOS stands it in the middle of the battle, facing the Toons.
	var ahead := _forward(caller)
	var middle := pet_stage
	middle.y = caller.global_position.y
	if pet_stage == Vector3.INF or middle.distance_to(caller.global_position) > 14.0:
		middle = caller.global_position + ahead * 5.0
	pet.global_position = middle
	# It stands up straight, even if its Toon is leaning.
	pet.global_basis = Basis(Vector3.UP, atan2(ahead.x, ahead.z)).scaled(Vector3.ONE * caller.global_basis.get_scale().y)
	pet.visible = false
	pet.call("hold_trick", "neutral", 0.0)
	return pet


func _pet_follower(peer: int) -> Node3D:
	var tree := get_tree()
	if tree == null:
		return null
	var label := "Doodle" if peer == ToonNet.peer_id() else "RemoteDoodle%d" % peer
	return tree.root.find_child(label, true, false) as Node3D


static func pet_in_seconds() -> float:
	return _PET_IN


func _pet_hole(pet: Node3D) -> Node:
	if pet == null:
		return null
	var portal := _PORTAL.new() as Node3D
	portal.name = "PetHole"
	portal.call("setup")
	pet.add_child(portal)
	# The hole channel is still in Panda's Z-up space. This basis stands it on the ground, one unit behind the pet.
	var upright := Basis()
	upright.x = Vector3(1.0, 0.0, 0.0)
	upright.y = Vector3(0.0, 0.0, -1.0)
	upright.z = Vector3(0.0, 1.0, 0.0)
	portal.transform = Transform3D(upright, Vector3(0.0, 0.0, 1.0))
	portal.scale = Vector3(0.75, 0.75, 0.75)
	portal.call("pose_at", 81.0 / 24.0)
	portal.visible = false
	return portal


func _pet_arrive(pet: Node3D, portal: Node, elapsed: float, gate: Dictionary) -> void:
	if not is_instance_valid(pet):
		return
	if elapsed < 1.0:
		pet.visible = true
		pet.call("hold_trick", "reappear", 0.0)
		if portal != null and is_instance_valid(portal):
			portal.visible = false
		return
	if not bool(gate["sound"]):
		gate["sound"] = true
		_pet_sound("teleport_reappear")
	var hole := elapsed - 1.0
	pet.visible = true
	if portal != null and is_instance_valid(portal):
		portal.visible = true
	if hole < _PET_HOLE:
		_pet_hole_span(portal, 81.0, 71.0, hole)
		pet.call("hold_trick", "reappear", 0.0)
	elif hole < _PET_HOLE + _PET_REAPPEAR:
		_pet_hole_span(portal, 71.0, 71.0, 0.0)
		pet.call("hold_trick", "reappear", hole - _PET_HOLE)
	else:
		_pet_hole_span(portal, 71.0, 81.0, hole - _PET_HOLE - _PET_REAPPEAR)
		pet.call("hold_trick", "reappear", _PET_REAPPEAR)


func _pet_leave(pet: Node3D, still: Callable) -> void:
	var portal := _pet_hole(pet)
	var gate := {"sound": false}
	await _run(_PET_OUT, still, func(elapsed: float) -> void:
		if not is_instance_valid(pet):
			return
		if elapsed < 1.0:
			pet.visible = true
			pet.call("hold_trick", "neutral", 0.0)
			if portal != null and is_instance_valid(portal):
				portal.visible = false
			return
		if not bool(gate["sound"]):
			gate["sound"] = true
			_pet_sound("teleport_disappear")
		var hole := elapsed - 1.0
		pet.visible = true
		if hole < _PET_TO_DIG:
			if portal != null and is_instance_valid(portal):
				portal.visible = false
			pet.call("hold_trick", "toDig", hole)
			return
		hole -= _PET_TO_DIG
		if hole < _PET_DIG:
			_pet_hole_span(portal, 81.0, 71.0, hole)
			pet.call("hold_trick", "dig", hole)
			return
		hole -= _PET_DIG
		if hole < _PET_DISAPPEAR:
			_pet_hole_span(portal, 71.0, 71.0, 0.0)
			pet.call("hold_trick", "disappear", hole)
			return
		hole -= _PET_DISAPPEAR
		_pet_hole_span(portal, 71.0, 81.0, hole)
		pet.call("hold_trick", "disappear", _PET_DISAPPEAR)
	)
	if portal != null and is_instance_valid(portal):
		portal.queue_free()


func _pet_hole_span(portal: Node, start_frame: float, end_frame: float, elapsed: float) -> void:
	if portal == null or not is_instance_valid(portal):
		return
	var frame := lerpf(start_frame, end_frame, clampf(elapsed / _PET_HOLE, 0.0, 1.0))
	portal.visible = true
	portal.call("pose_at", frame / 24.0)


func _pet_sound(clip: String) -> void:
	var stream := ToonAudio.stream("res://assets/pets/sfx/%s.ogg" % clip)
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _pet_praise(actor: ToonActor, look: Dictionary, hit: bool) -> void:
	var line := "Sigh"
	if hit:
		var dna: Array = look.get("dna", [])
		var boy := dna.size() > 8 and int(dna[8]) == 1
		line = "Good boy!" if boy else "Good girl!"
	actor.set_meta("chat_line", line)


func _pet_drop(pet: Node3D, portal: Node, follower: Node3D, shown: bool, actor: ToonActor) -> void:
	if portal != null and is_instance_valid(portal):
		portal.queue_free()
	if pet != null and is_instance_valid(pet):
		pet.call("release_trick")
		pet.queue_free()
	if follower != null and is_instance_valid(follower):
		follower.remove_meta("on_stage")
		follower.visible = shown
	if actor != null and is_instance_valid(actor):
		actor.set_meta("chat_line", "")


## MovieFire.__throwPie. The toon presses the button. A cannon rises under the
## cog, tips, and fires them out. There is no thrown pie in this movie.
func _fire(actor: ToonActor, marks: Array, still: Callable, contact: Callable) -> void:
	var cog := _first_cog(marks)
	var button: Node3D = null
	var face := Basis()
	var faced := false
	if actor != null:
		face = actor.global_basis
		if cog != null:
			_face_toon(actor, cog.global_position)
			faced = true
		button = _make("button")
		_hand(button, actor, "def_joint_left_hold")
	var state := {"face": faced, "rig": {}}
	var gate := {}
	await _run(FIRE_SECONDS, still, func(elapsed: float) -> void:
		if actor != null and is_instance_valid(actor):
			_pose_fire_toon(actor, elapsed)
		if button != null and is_instance_valid(button):
			var grown := 1.0
			if elapsed < 1.0:
				grown = lerpf(0.01, 1.0, elapsed)
			elif elapsed < 3.5:
				grown = 1.0
			elif elapsed < 4.5:
				grown = lerpf(1.0, 0.01, (elapsed - 3.5) / 1.0)
			else:
				grown = 0.01
				button.visible = false
			button.scale = Vector3.ONE * grown
		_once("fire-box", elapsed, 2.15, "AA_drop_trigger_box.ogg")
		var live: Dictionary = state.get("rig", {})
		if elapsed >= 3.0 and cog != null and is_instance_valid(cog) and live.is_empty():
			live = _fire_rig(cog)
			state["rig"] = live
		if not live.is_empty():
			_fire_cannon(live, elapsed - 3.0)
		_once("fire-adjust", elapsed, 5.0, "res://assets/audio/sfx/MG_cannon_adjust.ogg")
		_once("fire-adjust-back", elapsed, 7.6, "res://assets/audio/sfx/MG_cannon_adjust.ogg")
		_once("fire-boom", elapsed, 7.25, "res://assets/audio/sfx/MG_cannon_fire_alt.ogg")
		_once("fire-whistle", elapsed, 7.25, "res://assets/effects/fireworks/firework_whistle_01.ogg")
		if elapsed >= 3.0 and _latch(gate, "hit"):
			contact.call()
	)
	if actor != null and is_instance_valid(actor):
		actor.end_action("pushbutton")
		actor.end_action("wave")
		actor.end_action("salute")
		actor.end_action("duck")
		if bool(state.get("face", false)):
			actor.global_basis = face
		actor.set_locomotion(0.0, false, false, 0.0)
	_fire_clear(state.get("rig", {}))


## Button, then the wave, then the salute. The duck starts as the cannon fires.
func _pose_fire_toon(actor: ToonActor, elapsed: float) -> void:
	var salute_for := actor.action_length("salute")
	var salute_at := _FIRE_BOOM - salute_for
	if elapsed < 3.5:
		actor.pose_action("pushbutton", elapsed)
	elif elapsed < salute_at:
		actor.pose_action("wave", elapsed - 3.5)
	elif elapsed < _FIRE_BOOM:
		actor.pose_action("salute", elapsed - salute_at)
	else:
		actor.pose_action("duck", elapsed - _FIRE_BOOM)


func _fire_rig(cog: Node3D) -> Dictionary:
	var host := cog.get_parent()
	var holder := Node3D.new()
	holder.name = "FireCannon"
	if host != null:
		host.add_child(holder)
	else:
		add_child(holder)
	holder.global_position = cog.global_position
	holder.global_basis = Basis(cog.global_transform.basis.get_rotation_quaternion())
	var packed := load("res://assets/minigames/toon_cannon.glb") as PackedScene
	var barrel: Node3D = holder
	if packed != null:
		var model := packed.instantiate()
		holder.add_child(model)
		model.position = Vector3(0.0, -8.6, 0.0)
		var found := model.find_child("cannon", true, false) as Node3D
		barrel = found if found != null else model
	barrel.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	barrel.scale = Vector3(1.6, 1.0, 1.6)
	var seat := Node3D.new()
	seat.name = "CogSeat"
	barrel.add_child(seat)
	seat.position = Vector3(0.0, 6.7, 0.0)
	seat.scale = Vector3(1.0 / 1.6, 1.0, 1.0 / 1.6)
	var home_scale := cog.scale
	var home_xform := cog.transform
	# Street placement only sees direct children. This mark keeps a later
	# pass from pulling the cog back out of the barrel.
	cog.set_meta("fire_cannon", true)
	cog.reparent(seat, false)
	cog.position = Vector3.ZERO
	cog.rotation = Vector3.ZERO
	cog.scale = home_scale
	if cog.has_method("begin_react"):
		cog.call("begin_react", "pie-small", 0.0)
	var suit_level := 1
	if cog.get("cog_level") != null:
		suit_level = maxi(int(cog.get("cog_level")), 1)
	return {
		"holder": holder,
		"barrel": barrel,
		"seat": seat,
		"cog": cog,
		"host": host,
		"xform": home_xform,
		"scale": home_scale,
		"base": holder.global_position,
		"deep": 2.5 + float(suit_level) * 0.2,
		"small": maxf(0.9 - sqrt(float(suit_level)) * 0.1, 0.2),
	}


func _fire_cannon(rig: Dictionary, local: float) -> void:
	var holder := _node3d(rig.get("holder"))
	var barrel := _node3d(rig.get("barrel"))
	var cog := _node3d(rig.get("cog"))
	if holder == null or not is_instance_valid(holder):
		return
	var base: Vector3 = rig.get("base", holder.global_position)
	var lift := 0.0
	var pitch := 90.0
	if local < 2.0:
		lift = smoothstep(0.0, 2.0, local) * 7.0
	elif local < 2.6:
		lift = 7.0
		pitch = lerpf(90.0, 45.0, (local - 2.0) / 0.6)
	elif local < 4.6:
		lift = 7.0
		pitch = 45.0
	elif local < 5.2:
		lift = 7.0
		pitch = lerpf(45.0, 90.0, (local - 4.6) / 0.6)
	elif local < 6.2:
		lift = lerpf(7.0, 0.0, smoothstep(0.0, 1.0, (local - 5.2) / 1.0))
		pitch = 90.0
	holder.global_position = base + Vector3.UP * lift
	if barrel != null and is_instance_valid(barrel):
		barrel.rotation_degrees = Vector3(pitch, 0.0, 0.0)
	if cog == null or not is_instance_valid(cog):
		return
	var home: Vector3 = rig.get("scale", Vector3.ONE)
	var deep := float(rig.get("deep", 2.5))
	var small := float(rig.get("small", 0.9))
	if local < 0.25:
		cog.position = Vector3(0.0, lerpf(0.0, -1.0, local / 0.25), 0.0)
		cog.scale = home * lerpf(1.0, small, local / 1.0)
	elif local < 1.75:
		var sunk := clampf((local - 0.25) / 1.5, 0.0, 1.0)
		cog.position = Vector3(0.0, lerpf(-1.0, -deep, sunk), 0.0)
		cog.scale = home * small
		if cog.has_method("begin_react"):
			cog.call("begin_react", "pie-small", local)
	elif local < 4.25:
		cog.position = Vector3(0.0, -deep, 0.0)
		cog.scale = home * small
	else:
		var flown := clampf((local - 4.25) / 3.0, 0.0, 1.0)
		cog.position = Vector3(0.0, lerpf(-deep, 150.0, flown), 0.0)
		cog.scale = home * lerpf(small, 0.01, flown)
		if flown >= 1.0:
			cog.visible = false


func _fire_clear(rig: Dictionary) -> void:
	if rig.is_empty():
		return
	var cog := _node3d(rig.get("cog"))
	# StreetSuits is a Node, not a Node3D. _node3d would drop it and the
	# queue_free below would delete the cog with the cannon.
	var host_value: Variant = rig.get("host")
	var host: Node = host_value if _live(host_value) and host_value is Node else null
	var holder := _node3d(rig.get("holder"))
	if cog != null:
		if cog.has_meta("fire_cannon"):
			cog.remove_meta("fire_cannon")
		if host != null:
			cog.reparent(host, false)
			cog.transform = rig.get("xform", Transform3D.IDENTITY)
			cog.scale = rig.get("scale", Vector3.ONE)
		cog.visible = false
		if cog.has_method("begin_react"):
			cog.call("begin_react", "", 0.0)
		# The cannon took the cog off the street list, so the round's dismiss
		# never found it. Mark it defeated now that it is back on that list.
		if cog.has_method("defeat"):
			cog.call("defeat")
	if holder != null:
		holder.queue_free()


func _play_chorus(beats: Array, parties: Array, actor_of: Callable, cog_of: Callable, still: Callable, contact: Callable) -> void:
	var lead: Dictionary = beats[0]
	var actor: ToonActor = actor_of.call(int(lead.get("toon", 0)))
	var marks := _marks(beats, cog_of)
	_begin_camera(lead, actor, marks)
	var delays := chorus_delays(parties)
	var pending := {"n": parties.size()}
	_chording = true
	var clock := 0.0
	var began := Time.get_ticks_usec()
	for index in parties.size():
		var the_party: Array = parties[index]
		var delay := float(delays[index]) if index < delays.size() else 0.0
		var who: ToonActor = null
		if not the_party.is_empty():
			who = actor_of.call(int((the_party[0] as Dictionary).get("toon", 0)))
		var party_marks := _marks(the_party, cog_of)
		var batch := the_party
		var touch := func() -> void:
			_party = batch
			if contact.is_valid():
				contact.call()
		_play_party(the_party, who, party_marks, delay, actor_of, still, touch, pending)
	while int(pending["n"]) > 0 and still.call():
		_aim_time = clock
		await get_tree().process_frame
		if not is_inside_tree():
			_chording = false
			return
		clock = _keep_time(clock, began)
	_chording = false
	_aim_time = clock
	_clear_spawned()
	await _cog_death(marks, still)
	_finish_revives(marks)
	for the_party in parties:
		var rows: Array = the_party
		if rows.is_empty():
			continue
		var who: ToonActor = actor_of.call(int((rows[0] as Dictionary).get("toon", 0)))
		if who != null:
			_rest(who, _marks(rows, cog_of))
	await _watch_laser(beats, cog_of, still)


## The camera stays on a v3.0 while it is drawn back in for its last life.
func _watch_laser(beats: Array, cog_of: Callable, still: Callable) -> void:
	var drawn := _laser_of(beats)
	if drawn == 0:
		return
	_aim_cog = cog_of.call(drawn) as Node3D
	_aim_open = LASER_SECONDS + 1.0
	_aim_open_name = "three_wide"
	_aim_open_on = "cog"
	await _wait(LASER_SECONDS, still)


func _play_party(the_party: Array, actor: ToonActor, marks: Array, delay: float, actor_of: Callable, still: Callable, contact: Callable, pending: Dictionary) -> void:
	if delay > 0.0:
		await _wait(delay, still)
	if still.call():
		if actor == null or the_party.is_empty():
			contact.call()
		else:
			var lead: Dictionary = the_party[0]
			_make_owner = actor.get_instance_id()
			await _attack_one(lead, the_party, actor, marks, actor_of, still, contact)
			_clear_owner(actor.get_instance_id())
	pending["n"] = int(pending["n"]) - 1


func _marks(beats: Array, cog_of: Callable) -> Array:
	var marks: Array = []
	for item in beats:
		if not (item is Dictionary):
			continue
		var beat: Dictionary = item
		var cog_id := int(beat.get("cog", 0))
		var cog: Node = cog_of.call(cog_id)
		marks.append({
			"cog": cog,
			"id": cog_id,
			"hit": bool(beat.get("hit", false)),
			"hp": int(beat.get("cog_hp", 1)),
			"lured": bool(beat.get("lured", false)),
			"revived": bool(beat.get("revived", false)),
			"lives": int(beat.get("lives", 1)),
			"knockout": String(beat.get("tell", "")) == "knockout",
			"risen_hp": int(beat.get("risen_hp", -1)),
			"vanish": bool(beat.get("vanish", false)),
		})
	return marks


## The Toon's own part of a gag: the wind-up, the follow-through and the sparks.
func _begin_show(actor: ToonActor, track: int, level: int, marks: Array) -> Dictionary:
	if _toon_moves == null:
		_toon_moves = _TOON_MOVES.new()
		add_child(_toon_moves)
		_toon_moves.setup(self)
	_toon_moves.shakes = shakes
	return _toon_moves.begin(actor, track, level, _any_hit(marks))


func _throw(actor: ToonActor, pie_name: String, level: int, marks: Array, still: Callable, contact: Callable) -> void:
	var stamp := actor.get_instance_id()
	_make_owner = stamp
	var pie := _make(pie_name)
	_hand(pie, actor, "def_joint_right_hold")
	var aim := _first_cog(marks)
	var hit := _any_hit(marks)
	var gate := {}
	var show := _begin_show(actor, 4, level, marks)
	await _run(_span(4, level, marks), still, func(elapsed: float) -> void:
		_make_owner = stamp
		actor.pose_action("throw", _TOON_MOVES.clip_time(show, elapsed))
		# tPieLeavesHand 2.7, tPieHitsSuit 3.0, tSuitDodges 2.45.
		if pie_name == "birthday-cake":
			_pose_prop(pie, pie_name, elapsed)
		if elapsed < 2.7:
			# BattleProps.makeVariant. The whole fruit pie is the tart at 0.75.
			var rest := 0.75 if pie_name == "fruitpie" else 1.0
			pie.scale = Vector3.ONE * lerpf(0.01, rest, clampf(elapsed, 0.0, 1.0))
		elif level == 6 and marks.size() > 1:
			_fly_cake(pie, marks, elapsed)
		else:
			_fly(pie, aim, _HEIGHT if hit else _HEIGHT * 1.3, elapsed, 2.7, 0.3 if hit else 0.45, not hit, not hit)
		if hit and elapsed >= 3.0 and not pie.has_meta("splats"):
			pie.visible = false
			# MovieThrow removes the cake tiers at impact, then shows the splat.
			_hide_cake_hits(pie, marks)
			var splats: Array[Node3D] = []
			for mark in marks:
				var row: Dictionary = mark
				if not bool(row.get("hit", false)):
					continue
				var cog := _node3d(row.get("cog"))
				var splat := _make("splat")
				_tint(splat, _splat_color(pie_name), true)
				splat.scale = Vector3.ONE * _splat_scale(pie_name)
				if cog != null:
					splat.global_position = cog.global_position + Vector3(0.0, _HEIGHT, 0.0)
				splats.append(splat)
			pie.set_meta("splats", splats)
		if pie.has_meta("splats"):
			for shown in pie.get_meta("splats"):
				if _live(shown) and shown is Node3D:
					var card := shown as Node3D
					var age := elapsed - 3.0
					_pose_prop(card, "splat", age)
					# ActorInterval plays the clip, then removeProp. 24 fps, last frame included.
					var frames := 10
					if card.has_meta("prop_bank"):
						frames = int((card.get_meta("prop_bank") as Dictionary).get("frames", frames))
					card.visible = age <= float(maxi(frames - 1, 1)) / 24.0
					if card.visible:
						_face_camera(card)
		if elapsed >= 2.7 and pie.visible and not pie.has_meta("cake_flight"):
			_spin_pie(pie, aim, elapsed - 2.7)
		_toon_moves.step(show, elapsed, pie, marks)
		_react_marks(marks, elapsed, 3.0, "pie-small", 2.45)
		_wake_lured(marks, elapsed, 3.0)
		if level == 6:
			if hit:
				_once("throw", elapsed, 1.0, "AA_throw_wedding_cake.ogg", stamp)
				_once("pie", elapsed, 3.0, "AA_throw_wedding_cake_cog.ogg", stamp)
			else:
				_once("throw", elapsed, 2.45, "AA_throw_wedding_cake_miss.ogg", stamp)
		else:
			_once("throw", elapsed, 2.6, "AA_pie_throw_only.ogg", stamp)
			if hit:
				# The splat is loud right away, so it starts as the pie lands.
				_once("pie", elapsed, 2.95, _pie_hit(level), stamp)
		if elapsed >= 3.0 and _latch(gate, "hit"):
			contact.call()
	)
	_toon_moves.finish(show)
	actor.end_action("throw")


func _flower(actor: ToonActor, marks: Array, still: Callable, contact: Callable) -> void:
	var stamp := actor.get_instance_id()
	_make_owner = stamp
	var button := _make("button")
	_hand(button, actor, "def_joint_left_hold")
	button.scale = Vector3.ONE
	var flower := _make("squirting-flower")
	var joint := _joint(actor, "def_joint_attachFlower")
	if joint != null:
		flower.reparent(joint, false)
	flower.visible = false
	var spray := _make("spray")
	spray.visible = false
	_tint(spray, Color(0.75, 0.75, 1.0, 0.8))
	var aim := _first_cog(marks)
	var hit := _any_hit(marks)
	var gate := {}
	var show := _begin_show(actor, 5, 0, marks)
	# Flower grows at 1.0s over 0.5s. Spray starts at 2.5 and lasts 0.3s.
	await _run(_span(5, 0, marks), still, func(elapsed: float) -> void:
		_make_owner = stamp
		actor.pose_action("pushbutton", _TOON_MOVES.clip_time(show, elapsed))
		if elapsed >= 1.0:
			flower.visible = true
			var grown := clampf((elapsed - 1.0) / 0.5, 0.0, 1.0)
			var size := lerpf(0.01, 1.5, grown)
			if elapsed >= 2.5 and elapsed <= 2.8:
				size = 1.5
			elif elapsed > 2.8:
				size = lerpf(1.5, 0.01, clampf((elapsed - 2.8) / 0.5, 0.0, 1.0))
			flower.scale = Vector3.ONE * size
		if elapsed >= 2.5 and elapsed < 2.8 and aim != null:
			spray.visible = true
			_spray(spray, flower.global_position, aim.global_position + Vector3(0.0, _HEIGHT * 0.66, 0.0), 0)
		else:
			spray.visible = false
		_toon_moves.step(show, elapsed, flower, marks)
		_react_marks(marks, elapsed, 2.7, "squirt-small", 2.5)
		_wake_lured(marks, elapsed, 2.7)
		_once("squirt", elapsed, 2.1, "AA_squirt_flowersquirt.ogg" if hit else "AA_squirt_flowersquirt_miss.ogg", stamp)
		if elapsed >= 2.7 and _latch(gate, "hit"):
			contact.call()
	)
	_toon_moves.finish(show)
	actor.end_action("pushbutton")


func _squirt(actor: ToonActor, prop_name: String, level: int, marks: Array, still: Callable, contact: Callable) -> void:
	var stamp := actor.get_instance_id()
	_make_owner = stamp
	var prop := _make(prop_name)
	if level == 2:
		# MovieSquirt water-gun: right hand, not the joint origin.
		_seat(prop, actor, "def_joint_right_hold", Vector3(0.28, 0.1, 0.08), Vector3(85.6, -4.44, 94.43), Vector3.ONE)
	else:
		_hand(prop, actor, "def_joint_right_hold")
	var spray := _make("spray")
	spray.visible = false
	_tint(spray, Color(0.75, 0.75, 1.0, 0.8))
	var aim := _first_cog(marks)
	var hit := _any_hit(marks)
	var when := _squirt_when(level)
	var clip := String(when.get("clip", "pushbutton"))
	var spray_at := float(when.get("spray", 2.0))
	var hold := float(when.get("hold", 0.2))
	var contact_at := spray_at + 0.1
	var dodge_at := float(when.get("dodge", contact_at))
	var hydrant: Node3D = null
	if level == 4:
		hydrant = _make("hydrant")
		# The hose is parented to the hydrant, and the hydrant sits on the toon.
		hydrant.reparent(actor)
		hydrant.position = Vector3.ZERO
		hydrant.basis = Basis.IDENTITY
		prop.reparent(hydrant)
		prop.position = Vector3.ZERO
		prop.basis = Basis.IDENTITY
	var gate := {}
	var show := _begin_show(actor, 5, level, marks)
	await _run(_span(5, level, marks), still, func(elapsed: float) -> void:
		_make_owner = stamp
		actor.pose_action(clip, _TOON_MOVES.clip_time(show, elapsed))
		if prop_name == "glass" or prop_name == "firehose":
			var started := 0.7 if level == 4 else 0.0
			_pose_prop(prop, prop_name, maxf(elapsed - started, 0.0))
		if level != 4:
			prop.scale = Vector3.ONE * lerpf(0.01, 1.0, clampf(elapsed / 0.5, 0.0, 1.0))
		if elapsed >= spray_at and elapsed < spray_at + hold and aim != null:
			spray.visible = true
			_spray(spray, _squirt_from(actor, prop, level), aim.global_position + Vector3(0.0, _HEIGHT * 0.66, 0.0), level)
		else:
			spray.visible = false
		show["from"] = _squirt_from(actor, prop, level)
		_toon_moves.step(show, elapsed, prop, marks)
		_react_marks(marks, elapsed, contact_at, "squirt-small", dodge_at)
		_wake_lured(marks, elapsed, contact_at)
		_once("squirt", elapsed, float(when.get("sound", spray_at)), _SQUIRT_HIT[level] if hit else _SQUIRT_MISS[level], stamp)
		if elapsed >= contact_at and _latch(gate, "hit"):
			contact.call()
	)
	_toon_moves.finish(show)
	actor.end_action(clip)


func _sky_squirt(actor: ToonActor, prop_name: String, level: int, marks: Array, still: Callable, contact: Callable) -> void:
	var stamp := actor.get_instance_id()
	_make_owner = stamp
	var aim := _first_cog(marks)
	var hit := _any_hit(marks)
	var gate := {}
	var show := _begin_show(actor, 5, level, marks)
	var cloud := level == 5
	var prop: Node3D = null
	var spouts: Array = []
	if level >= 5:
		var button := _make("button")
		_hand(button, actor, "def_joint_left_hold")
		button.scale = Vector3.ONE
	if cloud:
		prop = _make(prop_name)
		prop.visible = false
		if aim != null:
			prop.global_position = aim.global_position + Vector3(0.0, _HEIGHT + 6.0, 0.0)
		prop.global_basis = _Z_UP
		_cloud_rain(prop)
	else:
		spouts = _geyser_rows(marks)
	await _run(_span(5, level, marks), still, func(elapsed: float) -> void:
		_make_owner = stamp
		actor.pose_action("pushbutton", _TOON_MOVES.clip_time(show, elapsed))
		if cloud:
			# pose(0) through the grow, then the bolt clip starts one second in.
			_pose_prop(prop, "stormcloud", 0.0 if elapsed < 2.5 else 1.0 + (elapsed - 2.5))
			# A hit holds the rain. A miss shrinks after the short 1.7s hold.
			var hold_until := 6.2 if hit else 4.2
			if aim != null:
				prop.global_position = aim.global_position + Vector3(0.0, _HEIGHT + 3.0, 0.0)
			prop.global_basis = _Z_UP
			if elapsed < 1.5:
				prop.visible = true
				prop.scale = Vector3.ONE * lerpf(0.05, 3.0, elapsed / 1.5)
			elif elapsed < hold_until:
				prop.visible = true
				prop.scale = Vector3.ONE * 3.0
			else:
				prop.scale = Vector3.ONE * lerpf(3.0, 0.05, clampf((elapsed - hold_until) / 0.5, 0.0, 1.0))
			_cloud_rain_step(prop, elapsed, hit, hold_until)
			# MovieSquirt storm cloud soaks. The smaller squirts use squirt-small.
			_react_marks(marks, elapsed, 2.9, "soak", 1.8)
			_wake_lured(marks, elapsed, 2.9)
		else:
			_step_geysers(spouts, elapsed)
		_toon_moves.step(show, elapsed, prop, marks)
		_once("sky", elapsed, 2.3 if cloud else 1.8, _SQUIRT_HIT[level] if hit else _SQUIRT_MISS[level], stamp)
		if cloud:
			_once("sky2", elapsed, 4.6, _SQUIRT_HIT[level] if hit else _SQUIRT_MISS[level], stamp)
		if elapsed >= 2.9 and _latch(gate, "hit"):
			contact.call()
	)
	_plant_geysers(spouts)
	_toon_moves.finish(show)
	actor.end_action("pushbutton")


## MovieSquirt.__doGeyser. The hole stays on the ground. Splash frames cycle at
## 12 fps while the spout scales up under the cog and throws it 14 units up.
func _geyser_rows(marks: Array) -> Array:
	var rows: Array = []
	for mark in marks:
		if not (mark is Dictionary):
			continue
		var row: Dictionary = mark
		var cog: Node3D = row.get("cog") as Node3D
		if cog == null:
			continue
		var mound := _make("geyser")
		var water := _make("geyser")
		_hide_named(mound, ["spout", "Splash_1", "Splash_2", "Splash_3", "Splash_4"])
		_hide_named(water, ["hole", "shadow"])
		mound.visible = false
		water.visible = false
		rows.append({
			"mound": mound,
			"water": water,
			"cog": cog,
			"hit": bool(row.get("hit", false)),
			"delay": float(int(cog.get_meta("do_id", 0)) % 5) * 0.12,
			"base": _GROUND.floor_of(cog),
			"body": str(cog.get("body")),
		})
	return rows


func _step_geysers(rows: Array, elapsed: float) -> void:
	for item in rows:
		var row: Dictionary = item
		var cog: Node3D = row.get("cog") as Node3D
		var mound: Node3D = row.get("mound") as Node3D
		var water: Node3D = row.get("water") as Node3D
		if cog == null or not is_instance_valid(cog):
			continue
		var base: Vector3 = row.get("base", cog.global_position)
		var delay := float(row.get("delay", 0.0))
		var local := elapsed - delay - 2.5
		var struck := bool(row.get("hit", false))
		var hold := 0.75 if struck else 0.25
		var water_scale := -1.0
		var mound_scale := -1.0
		if local >= 0.0:
			mound_scale = 1.0
			if local < 1.0:
				water_scale = lerpf(0.01, 1.8, local)
			elif local < 1.0 + hold:
				water_scale = 1.8
			elif local < 1.5 + hold:
				water_scale = lerpf(1.8, 0.01, (local - 1.0 - hold) / 0.5)
			else:
				var shrink := local - (1.5 + hold)
				if shrink < 0.5:
					mound_scale = lerpf(1.0, 0.01, shrink / 0.5)
				else:
					mound_scale = -1.0
		if mound != null:
			mound.visible = mound_scale > 0.0
			mound.global_position = base
			mound.global_basis = _upright(cog)
			if mound_scale > 0.0:
				mound.scale = Vector3.ONE * mound_scale
		if water != null:
			water.visible = water_scale > 0.0
			water.global_position = base
			water.global_basis = _upright(cog)
			if water_scale > 0.0:
				water.scale = Vector3.ONE * water_scale
				_cycle_splash(water, elapsed)
		if not struck:
			if elapsed >= 1.8 + delay:
				_dodge(cog, rows.size() > 1, elapsed - (1.8 + delay))
			continue
		var rise := elapsed - delay - 2.9
		var lift := 0.0
		if rise >= 0.0 and rise < 1.1:
			lift = lerpf(0.0, 14.0, rise / 1.1)
		elif rise >= 1.1 and rise < 1.7:
			lift = lerpf(14.0, 0.0, (rise - 1.1) / 0.6)
		cog.global_position = base + Vector3.UP * (lift - _GROUND.depth(cog))
		if rise >= 0.0:
			_react_one(cog, "slip-backward", _geyser_flail(str(row.get("body", "c")), rise))


func _geyser_flail(suit_body: String, rise: float) -> float:
	# slip-backward at half speed up to the flail frame, hold it, then finish.
	var flail := 16.0 if suit_body == "a" else 15.0
	var slow := (flail - 1.0) / 12.0
	if rise < slow:
		return rise * 0.5
	if rise < slow + 0.5:
		return flail / 24.0
	return flail / 24.0 + (rise - slow - 0.5)


func _cycle_splash(water: Node3D, elapsed: float) -> void:
	var frame := posmod(int(elapsed * 12.0), 4) + 1
	for index in 4:
		var splash := water.find_child("Splash_%d" % (index + 1), true, false) as Node3D
		if splash != null:
			splash.visible = index + 1 == frame


func _plant_geysers(rows: Array) -> void:
	for item in rows:
		var row: Dictionary = item
		var cog: Node3D = row.get("cog") as Node3D
		if cog == null or not is_instance_valid(cog):
			continue
		if cog.has_meta("lure_home"):
			_hold_lured(cog, false)
			cog.global_position = cog.get_meta("lure_home")
			cog.remove_meta("lure_home")
			cog.remove_meta("lure_ahead")
		else:
			cog.global_position = row.get("base", cog.global_position)
		cog.visible = true


func _hide_named(node: Node, names: PackedStringArray) -> void:
	if node is Node3D and names.has(str(node.name)):
		(node as Node3D).visible = false
	for child in node.get_children():
		_hide_named(child, names)


# MovieSquirt storm cloud. liquidate.ptf is parented to the cloud, so the
# sphere and the speed scale with it, while the raindrop card does not.
func _cloud_rain(cloud: Node3D) -> void:
	cloud.add_child(_rain_system("trickle", 15))
	cloud.add_child(_rain_system("rain", 30))
	cloud.add_child(_rain_system("rain2", 30))
	cloud.add_child(_rain_system("rain3", 30))


func _rain_system(node_name: String, amount: int) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = node_name
	# liquidate setPos (0, 0, -0.2), just under the cloud.
	particles.position = Vector3(0.0, 0.0, -0.2)
	particles.amount = amount
	particles.lifetime = 0.4
	particles.explosiveness = 0.0
	particles.local_coords = true
	particles.emitting = false
	particles.visibility_aabb = AABB(Vector3(-4.0, -4.0, -24.0), Vector3(8.0, 8.0, 26.0))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	# Radius 0.45 and speed 16, times the cloud's scale of 3. The node scale below undoes that for the card.
	process.emission_sphere_radius = 1.35
	process.direction = Vector3(0.0, 0.0, -1.0)
	process.spread = 8.0
	process.initial_velocity_min = 48.0
	process.initial_velocity_max = 48.0
	process.gravity = Vector3.ZERO
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.06, 0.225)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = load("res://assets/battle/props/raindrop.png")
	quad.material = mat
	particles.draw_pass_1 = quad
	return particles


func _cloud_rain_step(cloud: Node3D, elapsed: float, hit: bool, hold_until: float) -> void:
	var cloud_hold := 4.7 if hit else 1.7
	var trickle_for := cloud_hold * 0.25
	var rain_at := 2.5 + trickle_for * 2.0
	var particle_scale := 1.0 / maxf(cloud.scale.x, 0.05)
	var names: PackedStringArray = ["trickle", "rain", "rain2", "rain3"]
	for node_name in names:
		var system := cloud.get_node(node_name) as GPUParticles3D
		if system == null:
			continue
		system.scale = Vector3.ONE * particle_scale
	var trickle := cloud.get_node("trickle") as GPUParticles3D
	if trickle != null:
		trickle.emitting = elapsed >= 2.5 and elapsed < 2.5 + trickle_for
	for i in 3:
		var system := cloud.get_node(names[i + 1]) as GPUParticles3D
		if system == null:
			continue
		system.emitting = elapsed >= rain_at + float(i) * 0.3 and elapsed < hold_until


func _drop(actor: ToonActor, prop_name: String, level: int, marks: Array, still: Callable, contact: Callable) -> void:
	var stamp := actor.get_instance_id()
	_make_owner = stamp
	var button := _make("button")
	_hand(button, actor, "def_joint_left_hold")
	button.scale = Vector3.ONE
	var props: Array[Node3D] = []
	for mark in marks:
		var falling := _make(prop_name)
		falling.visible = false
		props.append(falling)
	var hit := _any_hit(marks)
	var fall := _DROP_FALL[clampi(level, 0, _DROP_FALL.size() - 1)]
	var shadows: Array[Node3D] = []
	for _mark in marks:
		shadows.append(_shadow())
	var gate := {}
	var show := _begin_show(actor, 6, level, marks)
	var react := "flatten" if level >= 3 else "drop-react"
	await _run(_span(6, level, marks), still, func(elapsed: float) -> void:
		_make_owner = stamp
		actor.pose_action("pushbutton", _TOON_MOVES.clip_time(show, elapsed))
		# The button lands at 2.44. The shadow grows until the object appears at 4.3.
		if elapsed >= 2.44 and _latch(gate, "box"):
			_sfx("AA_drop_trigger_box.ogg")
		# MovieDrop. The whistle ends as the object shows up. The boat has none:
		# its own sound builds for two seconds and crashes as it lands.
		if level < 6 and elapsed >= 2.81 and _latch(gate, "whistle"):
			gate["whistling"] = _sfx("incoming_whistleALT.ogg")
		if level == 6 and elapsed >= (2.44 if hit else 2.34) and _latch(gate, "boat"):
			_sfx(_DROP_HIT[level] if hit else _DROP_MISS[level])
		for index in props.size():
			var falling := props[index]
			var shadow := shadows[index]
			var mark: Dictionary = marks[index]
			var cog := _node3d(mark.get("cog"))
			if cog == null:
				falling.visible = false
				shadow.visible = false
				continue
			var missed := not bool(mark.get("hit", false))
			var rest := cog.global_position + Vector3(0.0, 0.75 if level < 2 else 0.0, 0.0)
			# Big drops miss five units in front of the cog. Small ones still land on it.
			if missed and level >= 3:
				rest += _forward(cog) * 5.0
			shadow.global_position = Vector3(rest.x, cog.global_position.y + 0.05, rest.z)
			if elapsed >= 2.44 and elapsed < 4.6:
				shadow.visible = true
				var grown := clampf((elapsed - 2.44) / (4.3 - 2.44), 0.0, 1.0)
				shadow.scale = Vector3.ONE * lerpf(0.01, 1.6, grown)
			else:
				shadow.visible = false
			if elapsed < 4.3:
				falling.visible = false
				continue
			falling.visible = true
			if prop_name == "ship":
				# The boat is not an actor. MovieDrop yaws it 90 past the cog.
				falling.global_basis = _upright(cog) * _panda_hpr(90.0, 0.0, 0.0)
				var fallen := clampf((elapsed - 4.3) / fall, 0.0, 1.0)
				var above := rest + Vector3(0.0, 5.0, 0.0)
				falling.global_position = above.lerp(rest, fallen) + Vector3(0.0, _drop_hop(elapsed - (4.3 + fall)), 0.0)
				var the_shrink_at := 4.3 + fall + 0.4
				var the_shrink_for := 0.3 if (not missed or level == 1 or level == 2) else 0.1
				if elapsed < the_shrink_at:
					falling.scale = Vector3.ONE
				else:
					var faded := clampf((elapsed - the_shrink_at) / the_shrink_for, 0.0, 1.0)
					falling.scale = Vector3.ONE * maxf(1.0 - faded, 0.01)
				continue
			# The channel is the fall. The root stays on the cog the way posObject does.
			falling.global_position = _drop_root(cog, level, missed)
			# The clip falls along local Z. The cog node is Y-up, so its basis
			# would lay the anvil on its side.
			falling.global_basis = _upright(cog)
			var full := not missed or level == 1 or level == 2
			var shown := elapsed - 4.3
			if not full:
				shown = minf(shown, fall)
			_pose_prop(falling, prop_name, shown)
			var clip_len := float(maxi(_prop_frames(prop_name) - 1, 1)) / 24.0
			var shrink_at := 4.3 + (clip_len - 0.3 if full else fall + 1.0)
			var shrink_for := 0.3 if full else 0.1
			var base := 1.0
			if prop_name == "weight":
				base = 0.75
			elif prop_name == "safe":
				base = 0.85
			if elapsed < shrink_at:
				falling.scale = Vector3.ONE * base
			else:
				var faded := clampf((elapsed - shrink_at) / shrink_for, 0.0, 1.0)
				falling.scale = Vector3.ONE * base * maxf(1.0 - faded, 0.01)
		_toon_moves.step(show, elapsed, null, marks)
		_react_marks(marks, elapsed, 4.3, react, 4.3)
		if elapsed >= 4.3 + fall and _latch(gate, "land"):
			if is_instance_valid(gate.get("whistling")):
				(gate["whistling"] as AudioStreamPlayer).queue_free()
			if level < 6:
				_sfx(_DROP_HIT[level] if hit else _DROP_MISS[level])
			elif hit:
				_sfx("AA_drop_boat_cog.ogg")
		if elapsed >= 4.3 and _latch(gate, "hit"):
			contact.call()
	)
	_toon_moves.finish(show)
	actor.end_action("pushbutton")


func _trap(actor: ToonActor, prop_name: String, level: int, marks: Array, still: Callable, contact: Callable) -> void:
	var stamp := actor.get_instance_id()
	_make_owner = stamp
	# MovieTrap.__trapTrain lays one railroad for the whole side, not one per cog.
	var railroad := prop_name == "traintrack"
	var props: Array[Node3D] = []
	var count := 1 if railroad else marks.size()
	for _index in count:
		var prop := _make(prop_name)
		if railroad:
			_hide_tunnels(prop)
		else:
			_hand(prop, actor, "def_joint_right_hold")
		props.append(prop)
	var clip := "toss" if level < 3 or level == 5 else "pushbutton"
	var button: Node3D = null
	if level == 3 or level == 4 or level == 6:
		button = _make("button")
		_hand(button, actor, "def_joint_left_hold")
	var gate := {}
	var show := _begin_show(actor, 1, level, marks)
	await _run(seconds("gag", 1, level, false), still, func(elapsed: float) -> void:
		_make_owner = stamp
		actor.pose_action(clip, _TOON_MOVES.clip_time(show, elapsed))
		if railroad:
			var lead := _first_cog(marks)
			if lead != null and not props.is_empty():
				_throw_trap(props[0], actor, lead, level, elapsed)
		else:
			for index in props.size():
				var prop := props[index]
				var mark: Dictionary = marks[index]
				var cog := _node3d(mark.get("cog"))
				if cog == null:
					continue
				_throw_trap(prop, actor, cog, level, elapsed)
				if prop_name == "banana" or prop_name == "rake" or prop_name == "marbles" or prop_name == "tnt":
					_pose_prop(prop, prop_name, elapsed)
		if button != null:
			button.scale = Vector3.ONE
		_toon_moves.step(show, elapsed, props[0] if not props.is_empty() else null, marks)
		var sound_at := 0.2
		if level == 0:
			sound_at = 0.25
		elif level == 5:
			sound_at = 1.0
		elif level >= 3:
			sound_at = 2.3
			_once("trapbox", elapsed, 2.3, "AA_drop_trigger_box.ogg", stamp)
		_once("trap", elapsed, sound_at, _TRAP_SFX[level] if level < _TRAP_SFX.size() else "TL_banana.ogg", stamp)
		if elapsed >= 3.5 and _latch(gate, "hit"):
			contact.call()
	)
	# A second trap in the same round collides. The throw still plays, then the dust cloud replaces the prop.
	var poof: Array[Node3D] = []
	if railroad and _trap_vanished(marks):
		poof = props
	elif railroad and not props.is_empty():
		var planted := props[0]
		for mark in marks:
			var row: Dictionary = mark
			var cog := _node3d(row.get("cog"))
			if cog != null:
				_plant(cog, planted, int(row.get("id", 0)), _TRAP_SFX[level] if level < _TRAP_SFX.size() else "TL_banana.ogg", level)
	else:
		for index in props.size():
			var mark: Dictionary = marks[index]
			if bool(mark.get("vanish", false)):
				poof.append(props[index])
				continue
			var cog := _node3d(mark.get("cog"))
			if cog != null:
				var planted := props[index]
				if level == 1:
					# The rake left on the cog is rake-step-mod, not the thrown rake.
					var react := _make("rake-react")
					react.global_transform = planted.global_transform
					planted.visible = false
					planted = react
				_plant(cog, planted, int(mark.get("id", 0)), _TRAP_SFX[level] if level < _TRAP_SFX.size() else "TL_banana.ogg", level)
	if not poof.is_empty():
		await _poof_traps(poof, still)
	if button != null:
		button.visible = false
	_toon_moves.finish(show)
	actor.end_action(clip)


func _trap_vanished(marks: Array) -> bool:
	for mark in marks:
		if mark is Dictionary and bool((mark as Dictionary).get("vanish", false)):
			return true
	return false


## createCartoonExplosionTrack. The dust actor billboards at the trap and plays once.
func _poof_traps(props: Array[Node3D], still: Callable) -> void:
	var clouds: Array[Node3D] = []
	for prop in props:
		if prop == null or not is_instance_valid(prop):
			continue
		var cloud := _make("dust")
		cloud.global_position = prop.global_position
		cloud.scale = Vector3(0.1, 0.9, 1.0)
		_dust_cards(cloud)
		prop.visible = false
		clouds.append(cloud)
	await _run(DUST_SECONDS, still, func(elapsed: float) -> void:
		for cloud in clouds:
			if cloud == null or not is_instance_valid(cloud):
				continue
			cloud.scale = Vector3(0.1, 0.9, 1.0)
			_face_camera(cloud)
			_pose_prop(cloud, "dust", elapsed)
	)
	for cloud in clouds:
		if cloud != null and is_instance_valid(cloud):
			cloud.visible = false


## BattleProps.makeVariant stacks cloud1 in front of cloud11. The texture is dual transparency.
func _dust_cards(cloud: Node3D) -> void:
	for child in cloud.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		var source: Material = mesh.get_active_material(0)
		if source == null and mesh.mesh != null:
			source = mesh.mesh.surface_get_material(0)
		var standard := source as StandardMaterial3D
		if standard == null:
			continue
		var next := standard.duplicate() as StandardMaterial3D
		next.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		next.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var named := mesh.name
		if not named.begins_with("cloud") and mesh.get_parent() != null:
			named = mesh.get_parent().name
		var number := named.trim_prefix("cloud").to_int()
		if number <= 0:
			number = 1
		next.render_priority = 12 - number
		mesh.set_surface_override_material(0, next)


func _lure(actor: ToonActor, prop_name: String, level: int, marks: Array, still: Callable, contact: Callable) -> void:
	var stamp := actor.get_instance_id()
	_make_owner = stamp
	var clip := "battlecast"
	if level == 1 or level == 3:
		clip = "hold-magnet"
	elif level == 5:
		clip = "hypnotize"
	elif level == 6:
		clip = "pushbutton"
	var screen_button: Node3D = null
	var prop := _make(prop_name)
	if level == 6:
		screen_button = _make("button")
		_hand(screen_button, actor, "def_joint_left_hold")
		screen_button.scale = Vector3.ONE
		prop.visible = false
	if level == 1:
		_seat(prop, actor, "def_joint_left_hold", Vector3(-0.27, 0.19, 0.29), Vector3(-90.0, 84.17, -180.0), Vector3(0.85, 0.85, 0.85))
	elif level == 3:
		_seat(prop, actor, "def_joint_left_hold", Vector3(-0.27, 0.08, 0.29), Vector3(-90.0, 84.17, -180.0), Vector3(1.32, 1.32, 1.32))
	elif level == 5:
		_seat(prop, actor, "def_joint_left_hold", Vector3(-1.03, 1.04, -0.3), Vector3(-96.55, 36.14, -170.59), Vector3(1.5, 1.5, 1.5))
	elif level != 6:
		_hand(prop, actor, "def_joint_right_hold")
	var bill: Node3D = null
	var bill_name := _LURE_DOLLAR[level] if level < _LURE_DOLLAR.size() else ""
	if bill_name != "":
		bill = _make(bill_name)
		var paid := _first_cog(marks)
		if paid != null:
			# MovieLure sets the bill on the suit, then detaches it. Leaving it
			# parented lets the reach carry the bill across the row.
			_place_dollar(bill, paid)
		else:
			_hand(bill, actor, "def_joint_right_hold")
	var gate := {}
	var show := _begin_show(actor, 2, level, marks)
	var lure_at := 3.5
	if level == 1 or level == 3:
		lure_at = 3.7
	elif level == 5:
		lure_at = 2.6
	elif level == 6:
		lure_at = 2.4
	await _run(_span(2, level, marks), still, func(elapsed: float) -> void:
		_make_owner = stamp
		actor.pose_action(clip, _TOON_MOVES.clip_time(show, elapsed))
		if prop_name == "fishing-pole" or prop_name == "hypno-goggles":
			_pose_prop(prop, prop_name, elapsed)
		if bill != null:
			_pose_prop(bill, "1dollar", elapsed)
		if level == 1 or level == 3 or level == 5:
			var held: Vector3 = prop.get_meta("grow")
			prop.scale = held
		elif level == 6:
			# The screen stays down through the button, then grows in 4 ahead of the toon.
			if elapsed < 2.5:
				prop.visible = false
			else:
				prop.visible = true
				if prop.get_parent() != self:
					prop.reparent(self)
				prop.global_position = actor.global_transform * Vector3(0.0, 4.0, 0.0)
				prop.global_basis = actor.global_transform.basis
				if elapsed >= 6.7:
					prop.scale = Vector3(1.0, 1.0, lerpf(1.0, 0.1, clampf((elapsed - 6.7) / 0.4, 0.0, 1.0)))
				else:
					prop.scale = Vector3.ONE * lerpf(0.1, 1.0, clampf((elapsed - 2.5) / 1.2, 0.0, 1.0))
		else:
			prop.scale = Vector3.ONE * lerpf(0.01, 1.0, clampf(elapsed / 0.6, 0.0, 1.0))
		_step_lure(marks, level, elapsed)
		_toon_moves.step(show, elapsed, prop, marks)
		var lure_sound := "TL_fishing_pole.ogg"
		var lure_delay := 0.5
		if level == 1:
			lure_sound = "TL_small_magnet.ogg"
			lure_delay = 0.7
		elif level == 3:
			lure_sound = "TL_large_magnet.ogg"
			lure_delay = 0.7
		elif level == 5:
			lure_sound = "TL_hypnotize.ogg"
		elif level == 6:
			lure_sound = "TL_presentation.ogg"
			lure_delay = 2.3
			_once("lurebox", elapsed, 2.5, "AA_drop_trigger_box.ogg", stamp)
		_once("lure", elapsed, lure_delay, lure_sound, stamp)
		if elapsed >= lure_at and _latch(gate, "hit"):
			contact.call()
	)
	if screen_button != null:
		screen_button.visible = false
	for mark in marks:
		if mark is Dictionary:
			var parked := _node3d((mark as Dictionary).get("cog"))
			if parked != null:
				parked.remove_meta("lure_new")
	_toon_moves.finish(show)
	actor.end_action(clip)


## MovieLure. Dollar cogs play walknreach, then loop lured 2.6 toward the toons.
## Magnets scrub the landing clip. Hypno and the presentation play hypnotize.
func _step_lure(marks: Array, level: int, elapsed: float) -> void:
	var react := "reach"
	var react_at := 3.5
	var react_for := 3.5
	var move_at := 3.5
	var move_for := 1.4
	var miss_at := 3.5
	var dollar := level == 0 or level == 2 or level == 4
	if level == 1 or level == 3:
		react = "landing"
		react_at = 2.6
		react_for = 3.11
		move_at = 3.95
		move_for = 0.8
		miss_at = 3.7
	elif level == 5:
		react = "hypnotized"
		react_at = 1.6
		react_for = 3.1
		move_at = 3.3
		move_for = 0.7
		miss_at = 2.3
	elif level == 6:
		react = "hypnotized"
		react_at = 3.8
		react_for = 3.1
		move_at = 5.5
		move_for = 0.7
		miss_at = 2.3
	for mark in marks:
		if not (mark is Dictionary):
			continue
		var row: Dictionary = mark
		var cog := _node3d(row.get("cog"))
		if cog == null:
			continue
		if not bool(row.get("hit", false)):
			if elapsed >= miss_at:
				_dodge(cog, marks.size() > 1, elapsed - miss_at)
			continue
		if elapsed < react_at:
			continue
		var age := elapsed - react_at
		var clip_time := age
		var playing := age < react_for
		if level == 1 or level == 3:
			clip_time = _magnet_landing_time(age)
			playing = clip_time >= 0.0
		if playing:
			_react_one(cog, react, clip_time)
		else:
			# The clip is done. loop('lured') is the pose they hold from now on.
			_hold_lured(cog, true)
			_react_one(cog, "", 0.0)
		if not cog.has_meta("lure_home"):
			cog.set_meta("lure_home", _GROUND.floor_of(cog))
			# reachPos is the same battle-Y step for every suit. Along the nose,
			# the end cogs walk across the cogs beside them.
			cog.set_meta("lure_ahead", _toward_toons(cog))
			cog.set_meta("lure_new", true)
		# The step belongs to this lure. A cog left up by an earlier lure stays put.
		if not bool(cog.get_meta("lure_new", false)):
			continue
		var home: Vector3 = cog.get_meta("lure_home")
		var ahead: Vector3 = cog.get_meta("lure_ahead")
		var spot := home + ahead * 2.6
		if dollar:
			# The reach clip is the step. Large suits ease 0.9 back while it plays,
			# then every suit is set onto reachPos.
			var placed := home
			if playing and _large_suit(cog):
				placed = home - ahead * 0.9 * clampf(age / 1.4, 0.0, 1.0)
			elif not playing:
				placed = spot
			cog.global_position = placed - Vector3.UP * _GROUND.depth(cog)
		elif elapsed >= move_at:
			var walked := clampf((elapsed - move_at) / move_for, 0.0, 1.0)
			cog.global_position = home.lerp(spot, walked) - Vector3.UP * _GROUND.depth(cog)
		if not playing:
			cog.set_meta("lure_spot", spot)
			cog.global_position = spot - Vector3.UP * _GROUND.depth(cog)


## MovieLure magnet. The landing clip is scrubbed backward, shaken, then finished.
func _magnet_landing_time(age: float) -> float:
	if age < 0.55:
		return lerpf(2.37, 1.82, age / 0.55)
	age -= 0.55
	if age < 0.8:
		var shake := 0.8 / 3.0
		return lerpf(1.82, 1.16, fmod(age, shake) / shake)
	age -= 0.8
	if age < 0.46:
		return lerpf(1.16, 0.7, age / 0.46)
	age -= 0.46
	if age < 1.3:
		return 0.7 + age
	return -1.0


func _large_suit(cog: Node3D) -> bool:
	return _LARGE_SUITS.has(String(cog.get("cog_code")))


## The trap was planted earlier. This beat is MovieLure.__createSuitDamageTrack.
func _spring_show(level: int, marks: Array, still: Callable, contact: Callable) -> void:
	var length := seconds("gag", 1, level, false, "spring")
	var pay_at := 0.5
	if level == 3 or level == 4:
		pay_at = 3.5
	elif level == 5:
		pay_at = 2.3
	elif level == 6:
		pay_at = 3.2
	var gate := {}
	await _run(length, still, func(elapsed: float) -> void:
		if _latch(gate, "go"):
			for mark in marks:
				if not (mark is Dictionary):
					continue
				var row: Dictionary = mark
				_spring(int(row.get("id", 0)), 0.0)
		if elapsed >= pay_at and _latch(gate, "hit"):
			contact.call()
		_pose_sprung(elapsed)
		_step_sprung(elapsed)
	)
	for mark in marks:
		if not (mark is Dictionary):
			continue
		var row: Dictionary = mark
		var cog := _node3d(row.get("cog"))
		_stand_home(cog)


func _step_sprung(elapsed: float) -> void:
	for item in _sprung:
		var record: Dictionary = item
		var cog := _node3d(record.get("cog"))
		if cog == null:
			continue
		var age := elapsed - float(record.get("born", 0.0))
		var trap_level := int(record.get("level", 0))
		if not record.has("feet"):
			record["feet"] = cog.global_position
		var feet: Vector3 = record["feet"]
		if trap_level == 1:
			_react_one(cog, "rake-react", age)
		elif trap_level == 6:
			if age >= 0.9:
				_react_one(cog, "flatten", age - 0.9)
		elif trap_level == 3 or trap_level == 4:
			_sink_cog(cog, feet, age, trap_level)
		elif trap_level == 0 or trap_level == 2:
			_react_one(cog, "slip-backward", age)
		else:
			_react_one(cog, "flail", minf(age, 0.7))


func _sink_cog(cog: Node3D, feet: Vector3, age: float, trap_level: int) -> void:
	var drop := 0.0
	var shown := true
	if trap_level == 3:
		if age >= 0.9 and age < 1.8:
			drop = lerpf(0.0, 3.1, (age - 0.9) / 0.9)
		elif age >= 1.8 and age < 2.2:
			drop = lerpf(3.1, 9.1, (age - 1.8) / 0.4)
		elif age >= 2.2 and age < 3.3:
			shown = false
		elif age >= 3.3 and age < 3.6:
			drop = lerpf(-15.0, 0.0, (age - 3.3) / 0.3)
	elif age >= 2.2 and age < 2.6:
		drop = lerpf(0.0, 9.1, (age - 2.2) / 0.4)
	elif age >= 2.6 and age < 4.2:
		shown = false
	elif age >= 4.2 and age < 4.5:
		drop = lerpf(-15.0, 0.0, (age - 4.2) / 0.3)
	cog.visible = shown
	if shown:
		cog.global_position = feet - Vector3.UP * drop


func _wake_lured(marks: Array, elapsed: float, at: float) -> void:
	for mark in marks:
		if not (mark is Dictionary):
			continue
		var row: Dictionary = mark
		if not bool(row.get("lured", false)) or not bool(row.get("hit", false)):
			continue
		var cog := _node3d(row.get("cog"))
		if cog == null or not cog.has_meta("lure_home"):
			continue
		var back := clampf((elapsed - at - 0.2) / 0.6, 0.0, 1.0)
		if back <= 0.0:
			continue
		if not row.has("wake_from"):
			row["wake_from"] = cog.global_position
		var start: Vector3 = row["wake_from"]
		var home: Vector3 = cog.get_meta("lure_home")
		cog.global_position = start.lerp(home, back)
		if back >= 1.0:
			_stand_home(cog)


func _stand_home(cog: Node3D) -> void:
	if cog == null or not is_instance_valid(cog):
		return
	_hold_lured(cog, false)
	cog.visible = true
	if cog.has_meta("lure_home"):
		cog.global_position = cog.get_meta("lure_home")
		cog.remove_meta("lure_home")
		cog.remove_meta("lure_ahead")
		cog.remove_meta("lure_new")
		cog.remove_meta("lure_spot")


func _sound(actor: ToonActor, prop_name: String, level: int, marks: Array, still: Callable, contact: Callable) -> void:
	var stamp := actor.get_instance_id()
	_make_owner = stamp
	var horn := _make("megaphone")
	# Both the megaphone and the instrument sit on the right hand.
	_hand(horn, actor, "def_joint_right_hold")
	var prop := _make(prop_name)
	var seat: Dictionary = _instrument_seat(level)
	_seat(prop, actor, "def_joint_right_hold", seat["pos"], seat["hpr"], Vector3.ONE)
	var gate := {}
	var show := _begin_show(actor, 3, level, marks)
	var react_at := _sound_react(level)
	var struck: Array = marks.filter(func(mark: Dictionary) -> bool: return bool(mark.get("hit", false)))
	var rings: Array[MeshInstance3D] = []
	var stay := 9.1 if level >= 6 else 4.2
	await _run(_span(3, level, marks), still, func(elapsed: float) -> void:
		_make_owner = stamp
		actor.pose_action("sound", elapsed)
		# Megaphone shows, the instrument grows after 1s, and the note hits at 2.45.
		horn.scale = Vector3.ONE * lerpf(0.01, 1.0, clampf(elapsed / 0.2, 0.0, 1.0))
		var grown := 0.325
		if level >= 0 and level < _SOUND_SIZE.size():
			grown = _SOUND_SIZE[level]
		var grow_for := 0.2
		if level == 2:
			grow_for = 1.0
		elif level >= 6:
			grow_for = 2.1
		var size := 0.01
		if elapsed >= 1.0:
			size = lerpf(0.01, grown, clampf((elapsed - 1.0) / grow_for, 0.0, 1.0))
		if level < 6 and elapsed >= 2.45 and elapsed < 2.65:
			size = lerpf(grown, grown * 1.7, (elapsed - 2.45) / 0.2)
		elif level < 6 and elapsed >= 2.65 and elapsed < 2.85:
			size = lerpf(grown * 1.7, grown, (elapsed - 2.65) / 0.2)
		elif elapsed >= stay:
			size = lerpf(grown, 0.01, clampf((elapsed - stay) / 0.1, 0.0, 1.0))
		prop.scale = Vector3(size, size * (1.4 if level < 6 and elapsed >= 2.45 and elapsed < 2.65 else 1.0), size)
		if level >= 6 and elapsed >= 2.2:
			# The singer floats out of the megaphone, turns to the Cogs and holds her note.
			if prop.get_parent() != self:
				var at := prop.global_position
				var turned := prop.global_basis.get_rotation_quaternion()
				prop.reparent(self)
				prop.set_meta("stage", at)
				prop.set_meta("turned", turned)
			var stage: Vector3 = prop.get_meta("stage")
			var walked := smoothstep(0.0, 1.0, clampf((elapsed - 2.2) / 0.8, 0.0, 1.0))
			var ahead := _toon_moves.ahead_of(actor, marks)
			var facing := Basis(ahead.cross(Vector3.UP), ahead, Vector3.UP).get_rotation_quaternion()
			var bob := Vector3.UP * sin(elapsed * 5.0) * 0.12 * walked
			var kept := prop.scale
			prop.global_basis = Basis((prop.get_meta("turned") as Quaternion).slerp(facing, walked)).scaled(kept)
			prop.global_position = stage.lerp(actor.global_position + ahead * 2.0 + Vector3.UP * 3.5, walked) + bob
		if level >= 6:
			_opera_rings(rings, prop, elapsed)
		_toon_moves.step(show, elapsed, prop, marks)
		# A sound only wakes them.
		_react_marks(struck, elapsed, react_at, "squirt-small", -1.0, false)
		_wake_lured(marks, elapsed, react_at)
		var note_at := 2.45
		var appear_at := 1.15
		if level == 1 or level == 3 or level == 4 or level == 5:
			appear_at = 1.05
		elif level == 2:
			appear_at = -1.0
			note_at = 1.7
		elif level >= 6:
			appear_at = 1.0
			note_at = 2.15
		if appear_at >= 0.0 and level < _SOUND_APPEAR.size() and _SOUND_APPEAR[level] != "":
			_once("appear", elapsed, appear_at, _SOUND_APPEAR[level], stamp)
		_once("sound", elapsed, note_at, _SOUND_SFX[level] if level < _SOUND_SFX.size() else "AA_sound_bikehorn.ogg", stamp)
		if level >= 6 and _any_hit(marks):
			_once("glass", elapsed, react_at, "AA_sound_Opera_Singer_Cog_Glass.ogg", stamp)
		if elapsed >= react_at and _latch(gate, "hit"):
			contact.call()
	)
	for ring: MeshInstance3D in rings:
		if is_instance_valid(ring):
			ring.queue_free()
	_toon_moves.finish(show)
	actor.end_action("sound")


## soundWave.ptf. One ring is born every 0.4 seconds from 2.8 on, for as long as the
## singer holds the note. Each grows out of her mouth for 4 seconds and fades.
const _RING_AT := 2.8
const _RING_EVERY := 0.4
const _RING_LIFE := 4.0
const _RING_WIDE := 21.0
const _RINGS := 7


func _opera_rings(rings: Array[MeshInstance3D], singer: Node3D, elapsed: float) -> void:
	while rings.size() < _RINGS and elapsed >= _RING_AT + _RING_EVERY * float(rings.size()):
		var ring := MeshInstance3D.new()
		var card := QuadMesh.new()
		card.size = Vector2.ONE
		card.material = _ring_paint()
		ring.mesh = card
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		ring.global_position = singer.to_global(_TOON_MOVES.SINGER_MOUTH)
		rings.append(ring)
	for index: int in rings.size():
		var age := (elapsed - _RING_AT - _RING_EVERY * float(index)) / _RING_LIFE
		rings[index].visible = age > 0.0 and age < 1.0
		rings[index].scale = Vector3.ONE * maxf(age * _RING_WIDE, 0.01)
		((rings[index].mesh as QuadMesh).material as StandardMaterial3D).albedo_color.a = clampf(1.0 - age, 0.0, 1.0)


func _ring_paint() -> StandardMaterial3D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.78, 0.88, 0.93, 0.99])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var picture := GradientTexture2D.new()
	picture.gradient = fade
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(1.0, 0.5)
	picture.width = 256
	picture.height = 256
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	paint.billboard_keep_scale = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.no_depth_test = true
	paint.albedo_texture = picture
	return paint


func _heal(actor: ToonActor, prop_name: String, level: int, beats: Array, actor_of: Callable, still: Callable, contact: Callable) -> void:
	var clip := _HEAL_CLIP[level] if level < _HEAL_CLIP.size() else "tickle"
	var dur := seconds("gag", 0, level, false)
	var prop: Node3D = null
	if prop_name != "":
		prop = _make(prop_name)
		if level == 2:
			_seat(prop, actor, "def_joint_right_hold", Vector3(-0.27, -0.24, -0.95), Vector3(-118.0, -10.6, -25.9), Vector3.ONE)
		elif level == 3:
			_seat(prop, actor, "def_joint_left_hold", Vector3(-0.28, 0.0, 0.14), Vector3(0.0, 0.0, -150.0), Vector3.ONE)
		elif level == 5:
			var hips := _hips(actor)
			if hips != null:
				_seat(prop, hips, "", Vector3.ZERO, Vector3.ZERO, Vector3.ONE)
			else:
				_hand(prop, actor, "def_joint_right_hold")
		else:
			_hand(prop, actor, "def_joint_right_hold")
	var hat: Node3D = null
	if level == 3:
		hat = _make("hat")
		_seat(hat, actor, "def_joint_right_hold", Vector3(0.23, 0.09, 0.69), Vector3(180.0, 0.0, 0.0), Vector3.ONE)
	var ladder: Node3D = null
	var glass: Node3D = null
	if level == 6:
		ladder = _make("ladder")
		glass = _make("glass")
		# MovieHeal: ladder is 4 ahead of the toon, the glass is just in front, pitched flat.
		ladder.global_position = actor.global_transform * Vector3(0.0, 4.0, 0.0)
		ladder.global_basis = actor.global_transform.basis
		glass.global_position = actor.global_transform * Vector3(0.0, 1.1, 0.2)
		glass.global_basis = actor.global_transform.basis * _panda_hpr(0.0, 90.0, 0.0)
		ladder.scale = Vector3(0.01, 0.01, 0.01)
		glass.scale = Vector3.ONE * 4.0
	var gate := {}
	var show := _begin_show(actor, 0, level, [])
	var patients: Array = []
	for item in beats:
		if item is Dictionary and bool((item as Dictionary).get("hit", false)):
			var who_of := _sos_real if _sos_busy else actor_of
			var patient: ToonActor = who_of.call(int((item as Dictionary).get("toon_id", (item as Dictionary).get("toon", 0))))
			if patient != null and not patients.has(patient):
				patients.append(patient)
	await _run(dur, still, func(elapsed: float) -> void:
		actor.pose_action(clip, elapsed)
		if prop != null and (prop_name == "feather" or prop_name == "cubes"):
			_pose_prop(prop, prop_name, elapsed)
		if prop != null and level != 5:
			prop.scale = Vector3.ONE * lerpf(0.01, 1.0, clampf(elapsed / 0.4, 0.0, 1.0))
		if hat != null:
			hat.scale = Vector3.ONE * lerpf(0.01, 1.0, clampf(elapsed / 0.4, 0.0, 1.0))
		if level == 5 and prop != null:
			prop.scale = Vector3.ONE * lerpf(0.01, 1.0, clampf(elapsed / 0.4, 0.0, 1.0))
		if ladder != null:
			var grown := clampf(elapsed / 1.5, 0.0, 1.0)
			if elapsed > dur - 1.5:
				grown = clampf((dur - elapsed) / 1.5, 0.0, 1.0)
			ladder.scale = Vector3(0.5, 0.5, 0.45) * maxf(grown, 0.01)
			if not actor.has_meta("battle_home"):
				actor.set_meta("battle_home", actor.global_position)
			var home: Vector3 = actor.get_meta("battle_home")
			var climb_to := ladder.global_position
			if elapsed < 1.5:
				actor.global_position = home.lerp(climb_to, elapsed / 1.5)
			elif elapsed < dur - 1.5:
				var risen := clampf((elapsed - 1.5) / 4.5, 0.0, 1.0)
				actor.global_position = climb_to + Vector3(0.0, risen * 3.2, 0.0)
			else:
				actor.global_position = climb_to.lerp(home, clampf((elapsed - (dur - 1.5)) / 1.5, 0.0, 1.0))
		_toon_moves.step(show, elapsed, prop, [], patients)
		if level == 2 and elapsed >= 1.4 and _latch(gate, "spark"):
			for patient: ToonActor in patients:
				if not is_instance_valid(patient):
					continue
				var lips := _make("lips")
				var head := _joint(patient, "def_head")
				if head == null:
					head = _joint(patient, "joint_head")
				if head != null:
					_seat(lips, head, "", Vector3(0.0, 0.0, -3.04), Vector3.ZERO, Vector3.ONE)
				else:
					lips.global_position = patient.global_position + Vector3(0.0, 3.5, 0.35)
				lips.scale = Vector3.ONE
		_once("heal", elapsed, _HEAL_DELAY[level] if level < _HEAL_DELAY.size() else 0.4, _HEAL_SFX[level] if level < _HEAL_SFX.size() else "AA_heal_tickle.ogg")
		if elapsed >= 1.4 and _latch(gate, "hit"):
			contact.call()
	)
	_toon_moves.finish(show)
	actor.end_action(clip)
	if actor.has_meta("battle_home"):
		actor.global_position = actor.get_meta("battle_home")
		actor.remove_meta("battle_home")


func _suit(beats: Array, actor_of: Callable, marks: Array, still: Callable, contact: Callable) -> void:
	var lead: Dictionary = beats[0]
	var cog := _first_cog(marks)
	var key := String(lead.get("anim", "glower"))
	var title := String(lead.get("attack", ""))
	var thrown_name := ""
	var body := "c"
	var code := ""
	if cog != null and "body" in cog:
		body = String(cog.body)
	if cog != null and "cog_code" in cog:
		code = String(cog.cog_code)
	var reaction := _attack_react(title, body)
	var hit_anim := String(reaction["hit"])
	var dodge_anim := String(reaction["dodge"])
	var hit_t := float(reaction["hit_t"])
	var dodge_t := float(reaction["dodge_t"])
	var length := _cog_length(title, body)
	var props: Array[Node3D] = []
	if cog != null:
		for item in _attack_rows(title, body, code):
			var row: Dictionary = item
			var shown := _make(String(row["prop"]))
			if not ProtoMoves.has(title):
				_CLASSIC_PROP_FINISH.apply(shown, String(row["prop"]))
			_seat(shown, cog, String(row["joint"]), row["pos"], row["hpr"], row["grow"])
			shown.set_meta("prop", String(row["prop"]))
			# Nothing is in his hands until its time comes.
			shown.visible = false
			if bool(row.get("thrown", false)):
				thrown_name = shown.name
			props.append(shown)
	var victims: Array = lead.get("victims", [])
	var gate := {}
	var fx := _begin_suit_fx(title, body, code, cog, victims, actor_of)
	if _live(cog) and title != "":
		var line := String(lead.get("said", title))
		cog.set_meta("chat_line", line)
		cog.set_meta("chat_until", Time.get_ticks_msec() + int(length * 1000.0))
		ToonSpeech.cog(line)
	# He turns to whoever he is after, as Suit.headsUp does, and back again at the end.
	var facing := cog.global_basis if _live(cog) else Basis.IDENTITY
	var swivel := 0.0
	if _live(cog) and victims.size() == 1:
		var mark := _first_victim(victims, actor_of)
		if mark != null:
			var toward := mark.global_position - cog.global_position
			toward.y = 0.0
			var ahead := _forward(cog)
			ahead.y = 0.0
			if toward.length() > 0.5:
				swivel = clampf(ahead.signed_angle_to(toward, Vector3.UP), -1.2, 1.2)
	if _live(cog):
		# His hands are full with whatever the attack uses.
		cog.set_meta("stamp_away", true)
	# A fatal hit keeps the round open for the shrink. This clip is only the attack.
	await _run(length, still, func(elapsed: float) -> void:
		# The battle can be taken down under it, when the Toon leaves the room.
		if cog == null or not is_instance_valid(cog):
			return
		if bool(lead.get("alarm", false)):
			_once("overtime-alarm", elapsed, 0.0, "res://assets/audio/sfx/SZ_trolley_bell.ogg")
		if _live(cog):
			if swivel != 0.0:
				var turned := smoothstep(0.0, 0.3, elapsed) * (1.0 - smoothstep(length - 0.35, length, elapsed))
				cog.global_basis = facing.rotated(Vector3.UP, swivel * turned)
			_react_one(cog, key, elapsed)
		if (title == "Pound Key!" or title == "Hang Up!") and elapsed >= 1.54:
			for shown in props:
				if shown.name == "receiver" and not shown.has_meta("ear"):
					var ear := Vector3(-0.45, 0.48, -0.62)
					var turn := Vector3(-87.47, -18.21, 7.82)
					if title == "Hang Up!":
						ear = Vector3(-0.53, 0.21, -0.54)
						turn = Vector3(-99.49, -35.27, 1.84)
					_seat(shown, cog, "joint_Rhold", ear, turn, Vector3.ONE)
					shown.set_meta("ear", true)
				elif shown.name == "receiver" and elapsed >= (4.68 if title == "Pound Key!" else 4.61) and not shown.has_meta("hung"):
					# He puts it back on the phone.
					_seat(shown, cog, "joint_Lhold", Vector3(0.23, 0.17, -0.11), Vector3(5.939, 2.763, -177.591), Vector3.ONE)
					shown.set_meta("hung", true)
		var missed := true
		for item in victims:
			if item is Dictionary and bool((item as Dictionary).get("hit", false)):
				missed = false
		var flight := _throw_flight(title, body, missed)
		for index: int in props.size():
			var shown := props[index]
			var clock := _prop_clock(title, index, String(shown.get_meta("prop")), flight.x)
			var seen := elapsed >= clock.x and (clock.z < 0.0 or elapsed < clock.z + 0.5)
			if title == "Pick Pocket!":
				seen = seen and not missed
			elif title == "Shred!" and index == 1:
				seen = seen and elapsed < clock.z
			elif title == "Cheesed Off!":
				# It bursts into crumbs when it lands.
				seen = seen and (missed or elapsed < 3.6)
			elif thrown_name != "" and shown.name == thrown_name and missed:
				seen = seen and elapsed < flight.x + flight.y
			shown.visible = seen
			var full: Vector3 = shown.get_meta("grow") if shown.has_meta("grow") else Vector3.ONE
			var size := 1.0 if clock.y <= 0.0 else clampf((elapsed - clock.x) / clock.y, 0.01, 1.0)
			if clock.z >= 0.0:
				size *= clampf(1.0 - (elapsed - clock.z) / 0.5, 0.01, 1.0)
			var dart := _dart_flight(title, index)
			if dart.y > 0.0:
				var mark := _first_victim(victims, actor_of)
				if elapsed < dart.x or mark == null:
					shown.scale = full * size
				else:
					_dart(shown, mark.global_position + Vector3(0.0, 2.4, 0.0), (elapsed - dart.x) / dart.y, missed)
				shown.visible = seen and elapsed < dart.x + dart.y
				continue
			var flying := thrown_name != "" and shown.name == thrown_name and elapsed >= flight.x
			if not flying:
				shown.scale = full * size
			if flying:
				var victim := _first_victim(victims, actor_of)
				if victim != null:
					if title == "Pecking Order!":
						# The birds are let go before they are any size at all.
						shown.scale = full * size
					var mark := victim.global_position + Vector3(0.0, 2.4, 0.0)
					var after: Dictionary = _AFTER_HIT.get(title, {})
					if after.has("over") and not missed:
						mark = _head_spot(victim) + Vector3.UP * float(after["over"])
					_arc(shown, mark, elapsed, flight.x, flight.y, missed)
					if not missed and after.has("grow"):
						var bigger := clampf((elapsed - flight.x) / flight.y, 0.0, 1.0)
						if after.has("tip"):
							# The can comes down over the Toon open end first, the sack flat side down.
							if not shown.has_meta("held"):
								shown.set_meta("held", shown.basis.get_rotation_quaternion())
							var upright := Quaternion(Vector3.RIGHT, deg_to_rad(float(after["tip"]) - 90.0))
							shown.basis = Basis((shown.get_meta("held") as Quaternion).slerp(upright, bigger))
						shown.scale = (shown.get_meta("grown") as Vector3) * Vector3.ONE.lerp(after["grow"], bigger)
					if not missed and elapsed >= flight.x + flight.y:
						var back := cog.global_position - victim.global_position
						back.y = 0.0
						_after_hit(shown, title, elapsed - flight.x - flight.y, mark, back.normalized())
						continue
					var tumble := float(_move_row(title).get("tumble", 0.0))
					if tumble != 0.0:
						var toward := victim.global_position - cog.global_position
						_face_along(shown, toward, (elapsed - flight.x) * tumble * TAU)
		for item in victims:
			if not (item is Dictionary):
				continue
			var victim: Dictionary = item
			if bool(victim.get("died", false)):
				continue
			var landed := bool(victim.get("hit", false))
			var react_at := hit_t if landed else dodge_t
			if elapsed < react_at:
				continue
			var actor: ToonActor = actor_of.call(int(victim.get("id", 0)))
			if actor == null:
				continue
			var clip := hit_anim if landed else dodge_anim
			var rows := _attack_splices(title, landed)
			if rows.is_empty():
				actor.pose_action(clip, elapsed - react_at)
				actor.set_meta("battle_clip", clip)
			else:
				_pose_spliced(actor, rows, elapsed - react_at)
		_step_suit_fx(fx, elapsed, victims, actor_of)
		var cues := _attack_cues(title, body, not missed)
		for index in cues.size():
			var cue: Array = cues[index]
			_once("atk%d" % index, elapsed, float(cue[0]), String(cue[1]))
		if missed and dodge_anim.begins_with("sidestep"):
			_once("step", elapsed, dodge_t + 0.5, "AV_side_step.ogg")
		var strike := hit_t if not missed else dodge_t
		if elapsed >= strike and _latch(gate, "hit"):
			contact.call()
	)
	for item in victims:
		if not (item is Dictionary) or bool((item as Dictionary).get("died", false)):
			continue
		var actor: ToonActor = actor_of.call(int((item as Dictionary).get("id", 0)))
		if actor == null:
			continue
		var played := String(actor.get_meta("battle_clip", ""))
		if played == "":
			played = hit_anim if bool((item as Dictionary).get("hit", false)) else dodge_anim
		actor.end_action(played)
		actor.remove_meta("battle_clip")
	_end_suit_fx(fx)
	if is_instance_valid(cog):
		cog.remove_meta("stamp_away")
		if swivel != 0.0:
			cog.global_basis = facing
	if _live(cog):
		cog.set_meta("chat_line", "")
		cog.set_meta("chat_until", 0)


const _PARTICLE_CARDS := "res://assets/battle/particles/"
const _SPARKLE := "res://assets/effects/fireworks/tt_t_efx_ext_particleSparkle.png"


## MovieSuitAttacks particle intervals, the storm cloud, and the scale bounces.
func _begin_suit_fx(title: String, body: String, _code: String, cog: Node3D, victims: Array, actor_of: Callable) -> Dictionary:
	var fx := {"sprays": [], "free": [], "actors": [], "hit": false, "title": title}
	if cog == null:
		return fx
	var struck := false
	for item in victims:
		if item is Dictionary and bool((item as Dictionary).get("hit", false)) and not bool((item as Dictionary).get("died", false)):
			struck = true
	fx["hit"] = struck
	var tall := 4.8
	if cog.get("height") != null:
		tall = float(cog.get("height"))
	var toon := _fx_toon(victims, actor_of, false)
	var gold := Color(1.0, 0.84, 0.0, 1.0)
	var snow := Color(1, 1, 1, 1)
	var yellow := Color(1, 1, 0, 0.8)
	var red := Color(1, 0, 0, 1)
	match title:
		"Brain Storm!":
			_storm_cloud(fx, cog, tall, 1.2, 2.2)
			_cloud_card(fx, "brainstorm-box", snow, 0.0, 2.2, 1.3, 7)
			_cloud_card(fx, "brainstorm-env", yellow, 0.5, 1.7, 1.3, 7)
			_cloud_card(fx, "brainstorm-track", Color(0.65, 0.85, 1.0, 1.0), 1.0, 1.2, 1.2, 7)
		"Freeze Assets!":
			_storm_cloud(fx, cog, tall, 0.2, 2.1)
			_cloud_card(fx, "snow-particle", snow, 0.0, 2.1, 0.08, 40)
		"Demotion!":
			_suit_card(fx, cog, "snow-particle", snow, Vector3(0, 3, -4), 6.0, 0.8, 40, 0.08, 0.7, 1.1, 25.0, Vector3(0, 0, -1), -2.0)
			if struck and toon != null:
				_suit_card(fx, toon, "snow-particle", snow, Vector3(0, 3, 0), 1.0, 0.5, 40, 0.08, 1.4, 2.9, 180.0, Vector3.UP, 0.0)
				_suit_card(fx, toon, "snow-particle", snow, Vector3(0, 3, 0), 4.0, 0.5, 30, 0.08, 6.65, 0.5, 80.0, Vector3.UP, 0.0)
		"Downsize!":
			_suit_card(fx, cog, "snow-particle", yellow, Vector3(0, 3.4, -2.9), 7.0, 1.3, 50, 0.08, 1.0, 1.28, 22.0, Vector3(0, 0, -1), -2.0)
			if struck and toon != null:
				_suit_card(fx, toon, "snow-particle", yellow, Vector3(0, 1.6, 0), 1.0, 0.3, 40, 0.06, 2.1, 1.9, 180.0, Vector3.UP, 0.0)
		"Re-Org!":
			_suit_card(fx, cog, "snow-particle", red, Vector3(0, 2.7, -5.7), 6.0, 0.8, 40, 0.05, 1.0, 1.9, 30.0, Vector3(0, 0, -1), 0.0)
		"Spin!":
			_suit_card(fx, cog, "snow-particle", red, Vector3(0, 3.2, -6.5), 6.0, 1.2, 36, 0.05, 1.0, 1.9, 28.0, Vector3(0, 0, -1), 0.0)
			if struck and toon != null:
				_suit_card(fx, toon, "snow-particle", red, Vector3(0.8, 2.2, 0.7), 4.0, 1.3, 24, 0.06, 2.1, 3.9, 70.0, Vector3.UP, 0.0)
				_suit_card(fx, toon, "snow-particle", red, Vector3(0.8, 1.3, 0.7), 4.0, 1.3, 24, 0.06, 2.1, 3.9, 70.0, Vector3.UP, 0.0)
				_suit_card(fx, toon, "snow-particle", red, Vector3(0.8, 0.5, 0.7), 4.0, 1.3, 24, 0.06, 2.1, 3.9, 70.0, Vector3.UP, 0.0)
		"Cheesed Off!":
			if struck and toon != null:
				_suit_card(fx, _toon_anchor(fx, toon), "soft-dot", Color(1.0, 0.78, 0.15, 1.0), Vector3(0, 2.6, 0), 5.0, 0.8, 60, 0.3, 3.5, 0.4, 180.0, Vector3.UP, -6.0)
		"Side Effects!":
			var goo := Color(0.35, 0.95, 0.2, 1.0)
			_suit_card(fx, cog, "soft-dot", goo, Vector3(0, 3.0, -2.2), 11.0, 0.75, 70, 0.16, 1.5, 0.8, 7.0, Vector3(0, 0, -1), -2.0)
			if struck and toon != null:
				_suit_card(fx, _toon_anchor(fx, toon), "soft-dot", goo, Vector3(0, 2.4, 0), 1.6, 0.9, 26, 0.12, 2.3, 2.0, 60.0, Vector3.UP, 0.0)
		"Rat Race!":
			var crumb := Color(1.0, 0.78, 0.15, 1.0)
			_suit_card(fx, cog, "soft-dot", crumb, Vector3(0, 3.2, -3.0), 9.0, 1.2, 36, 0.08, 1.0, 1.5, 16.0, Vector3(0, 0, -1), 0.0)
			if struck and toon != null:
				for ring_high: float in [0.5, 1.3, 2.2]:
					_suit_card(fx, _toon_anchor(fx, toon), "soft-dot", crumb, Vector3(0.0, ring_high, 0.0), 4.0, 1.3, 24, 0.08, 2.1, 3.9, 70.0, Vector3.UP, 0.0)
		"Head Shrink!":
			_suit_card(fx, cog, "", gold, Vector3(0, 4.2, -2.9), 12.0, 1.15, 40, 0.16, 0.3, 1.4, 24.0, Vector3(0, 0, -1), -1.0)
			var ring := Node3D.new()
			ring.name = "HeadShrinkCloud"
			add_child(ring)
			(fx["free"] as Array).append(ring)
			fx["ring"] = ring
			var dust := _word_cards("", gold, 4.0, 0.3, 28, 0.12, 180.0, Vector3.UP, 0.0)
			ring.add_child(dust)
			(fx["sprays"] as Array).append({"node": dust, "start": 1.42, "dur": 3.5})
			if toon != null:
				_suit_card(fx, toon, "", gold, Vector3(0, 7.5, 0), 2.3, 1.2, 24, 0.14, 1.5, 2.5, 20.0, Vector3.DOWN, -4.0)
		_:
			if not _move_row(title).is_empty():
				_begin_proto_fx(fx, _move_row(title, body), cog, tall, victims, actor_of, not ProtoMoves.has(title))
	return fx


func _storm_cloud(fx: Dictionary, cog: Node3D, tall: float, part_delay: float, part_dur: float) -> void:
	var cloud := _make("stormcloud")
	cloud.visible = false
	cloud.global_basis = _Z_UP
	var home := cog.global_position + Vector3(0.0, tall + 3.0, 0.0) + _forward(cog) * 3.0
	cloud.global_position = home
	fx["cloud"] = cloud
	fx["cloud_home"] = home
	fx["part_delay"] = part_delay
	fx["part_dur"] = part_dur


func _cloud_card(fx: Dictionary, file_name: String, tint: Color, offset: float, span: float, size: float, amount: int) -> void:
	var cloud: Node3D = fx.get("cloud")
	if cloud == null:
		return
	var part_at := 2.8 + float(fx.get("part_delay", 0.0))
	var cards := _word_cards(file_name, tint, 5.0, 1.0, amount, size, 160.0, Vector3.UP, 0.0)
	cloud.add_child(cards)
	(fx["sprays"] as Array).append({"node": cards, "start": part_at + offset, "dur": span})


func _suit_card(fx: Dictionary, parent: Node3D, file_name: String, tint: Color, local: Vector3, speed: float, life: float, amount: int, size: float, start: float, span: float, spread: float, direction: Vector3, gravity: float) -> void:
	if parent == null:
		return
	var cards := _word_cards(file_name, tint, speed, life, amount, size, spread, direction, gravity)
	parent.add_child(cards)
	cards.position = local
	(fx["sprays"] as Array).append({"node": cards, "start": start, "dur": span})
	(fx["free"] as Array).append(cards)


func _word_cards(file_name: String, tint: Color, speed: float, life: float, amount: int, size: float, spread: float, direction: Vector3, gravity: float) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.amount = maxi(amount, 1)
	particles.lifetime = maxf(life, 0.05)
	particles.explosiveness = 0.0
	particles.local_coords = true
	particles.emitting = false
	particles.visibility_aabb = AABB(Vector3(-12, -12, -12), Vector3(24, 24, 24))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.2
	process.direction = direction
	process.spread = spread
	process.initial_velocity_min = speed * 0.8
	process.initial_velocity_max = speed
	process.gravity = Vector3(0.0, gravity, 0.0)
	process.scale_min = size
	process.scale_max = size
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_color = tint
	var path := _SPARKLE if file_name == "" else _PARTICLE_CARDS + file_name + ".png"
	if ResourceLoader.exists(path):
		mat.albedo_texture = _AHEAD.take(path, true)
	quad.material = mat
	particles.draw_pass_1 = quad
	return particles


static var _cards := PackedStringArray()


## The words and flakes that fly from the Cogs' attacks.
static func card_files() -> PackedStringArray:
	if not _cards.is_empty():
		return _cards
	for file_name: String in ResourceLoader.list_directory(_PARTICLE_CARDS):
		if file_name.ends_with(".png"):
			_cards.append(_PARTICLE_CARDS + file_name)
	return _cards


## The round is known, so what the Cogs will hold is read while the Toons go first.
func ask_props(beats: Array, cog_of: Callable) -> void:
	for item in beats:
		var beat: Dictionary = item
		var title := String(beat.get("attack", ""))
		if title == "":
			continue
		var cog: Node3D = cog_of.call(int(beat.get("cog", 0)))
		if cog == null or not ("body" in cog and "cog_code" in cog):
			continue
		for row: Dictionary in _attack_rows(title, String(cog.get("body")), String(cog.get("cog_code"))):
			var prop_name := String(row["prop"])
			if not _GAG_PAINT.ask(prop_name):
				_AHEAD.ask(_PROPS + prop_name + ".glb")


func _step_suit_fx(fx: Dictionary, elapsed: float, victims: Array, actor_of: Callable) -> void:
	if fx.is_empty() or not fx.has("sprays"):
		return
	for item in fx["sprays"]:
		var row: Dictionary = item
		var spray: Variant = row.get("node")
		if not is_instance_valid(spray):
			continue
		var node := spray as GPUParticles3D
		if node == null:
			continue
		var start := float(row.get("start", 0.0))
		node.emitting = elapsed >= start and elapsed < start + float(row.get("dur", 0.0))
	var cloud: Node3D = fx.get("cloud")
	if cloud != null and is_instance_valid(cloud):
		_step_cloud(fx, cloud, elapsed, victims, actor_of)
	var ring: Node3D = fx.get("ring")
	if ring != null and is_instance_valid(ring):
		var toon := _fx_toon(victims, actor_of, false)
		var age := elapsed - 1.42
		if toon != null and age >= 0.0 and age < 3.5:
			var spin := age / 1.4 * TAU
			ring.global_position = toon.global_position + Vector3(cos(spin) * 0.7, 8.0, sin(spin) * 0.7)
			ring.visible = true
		else:
			ring.visible = false
	if fx.has("proto"):
		_step_proto_fx(fx, elapsed, victims, actor_of)
	if bool(fx.get("hit", false)):
		_apply_body_fx(fx, elapsed, victims, actor_of)


func _step_cloud(fx: Dictionary, cloud: Node3D, elapsed: float, victims: Array, actor_of: Callable) -> void:
	cloud.visible = true
	cloud.global_basis = _Z_UP
	var home: Vector3 = fx.get("cloud_home", cloud.global_position)
	var target := home
	var toon := _fx_toon(victims, actor_of, false)
	if toon != null:
		target = toon.global_position + Vector3(0.0, 6.0, 0.0)
	var part_at := 2.8 + float(fx.get("part_delay", 0.0))
	var shrink_at := part_at + float(fx.get("part_dur", 2.0)) + 0.4
	if elapsed < 0.7:
		cloud.global_position = home
		cloud.scale = Vector3.ONE * lerpf(0.01, 3.0, elapsed / 0.7)
		_pose_prop(cloud, "stormcloud", 0.0)
	elif elapsed < 1.8:
		cloud.global_position = home
		cloud.scale = Vector3.ONE * 3.0
		_pose_prop(cloud, "stormcloud", 0.0)
	elif elapsed < 2.8:
		cloud.global_position = home.lerp(target, (elapsed - 1.8) / 1.0)
		cloud.scale = Vector3.ONE * 3.0
		_pose_prop(cloud, "stormcloud", 0.0)
	elif elapsed < shrink_at:
		cloud.global_position = target
		cloud.scale = Vector3.ONE * 3.0
		var age := elapsed - part_at
		if age < 0.5:
			_pose_prop(cloud, "stormcloud", 3.0 + age)
		elif age < 1.0:
			_pose_prop(cloud, "stormcloud", 2.5 + (age - 0.5))
		else:
			_pose_prop(cloud, "stormcloud", 1.0 + (age - 1.0))
	else:
		cloud.global_position = target
		cloud.scale = Vector3.ONE * lerpf(3.0, 0.01, clampf((elapsed - shrink_at) / 0.5, 0.0, 1.0))


func _apply_body_fx(fx: Dictionary, elapsed: float, victims: Array, actor_of: Callable) -> void:
	for item in victims:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if not bool(row.get("hit", false)) or bool(row.get("died", false)):
			continue
		var actor: ToonActor = actor_of.call(int(row.get("id", 0)))
		if actor == null:
			continue
		_keep_actor(fx, actor)
		var title := String(fx.get("title", ""))
		if title == "Downsize!":
			actor.scale = _saved_scale(fx, actor) * _ramp(elapsed, [[2.8, 1.0], [3.8, 0.44], [3.9, 0.36], [4.0, 0.42], [4.1, 0.38], [4.2, 0.4], [6.3, 0.4], [6.8, 1.5], [6.95, 0.5], [7.1, 1.2], [7.25, 0.8], [7.4, 1.0]], 1.0)
		elif title == "Head Shrink!":
			var factor := _ramp(elapsed, [[2.9, 1.0], [4.0, 0.6], [5.6, 0.6], [6.0, 3.2], [6.4, 0.7], [6.7, 2.5], [7.0, 0.8], [7.2, 1.9], [7.4, 0.85], [7.55, 1.7], [7.7, 0.9], [7.8, 1.3], [7.9, 1.0]], 1.0)
			_scale_heads(fx, actor, factor)
		elif title == "Side Effects!":
			_tint_toon(fx, actor, _ramp(elapsed, [[2.2, 0.0], [2.6, 0.85], [4.2, 0.85], [5.2, 0.0]], 0.0), Color(0.4, 0.95, 0.3))
		var move: Dictionary = fx.get("proto", {})
		if move.has("tint"):
			var dye: Array = move["tint"]
			_tint_toon(fx, actor, _ramp(elapsed, dye[1], 0.0), dye[0])
		if move.has("squash"):
			var flat := _ramp(elapsed, move["squash"], 1.0)
			var wide := 1.0 + (1.0 - flat) * 0.9
			# A Toon's own axes are Panda's, with Z up.
			actor.scale = _saved_scale(fx, actor) * Vector3(wide, wide, flat)
		if move.has("erase"):
			_erase_toon(fx, actor, elapsed, move["erase"])
		if move.has("lift"):
			_lift_toon(fx, actor, elapsed, move)
		elif title == "Spin!" or title == "Rat Race!":
			var yaw := _ramp(elapsed, [[2.6, 0.0], [3.3, -10.0], [3.8, -30.0], [4.0, -60.0], [4.7, -700.0], [5.7, -1310.0], [6.1, 0.0]], 0.0)
			var base: Basis = _saved_basis(fx, actor)
			actor.global_basis = base.rotated(Vector3.UP, deg_to_rad(yaw))
		elif title == "Re-Org!":
			_reorg_head(fx, actor, elapsed)


## Paradigm Shift! The toon floats up, shakes, and is dropped.
func _lift_toon(fx: Dictionary, actor: ToonActor, elapsed: float, move: Dictionary) -> void:
	var lifted: Dictionary = fx.get_or_add("lifted", {})
	var ground: Vector3 = lifted.get_or_add(actor, actor.global_position)
	var spot := ground + Vector3.UP * _ramp(elapsed, move["lift"], 0.0)
	var wobble: Array = move["wobble"]
	if elapsed >= float(wobble[0]) and elapsed < float(wobble[1]):
		spot += _forward(fx["cog"]) * sin(elapsed * TAU * 16.0) * float(wobble[2])
	actor.global_position = spot


## Rub Out! The head goes first, then the body, then the legs, and then all of it is back.
func _erase_toon(fx: Dictionary, actor: ToonActor, elapsed: float, times: Array) -> void:
	var erased: Dictionary = fx.get_or_add("erased", {})
	if not erased.has(actor):
		var parts: Array = []
		for node: Node in actor.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if not mesh.visible or mesh.name == &"drop_shadow":
				continue
			var home := String(actor.get_path_to(mesh)).to_lower()
			parts.append([mesh, 0 if home.contains("def_head") else (1 if home.contains("joint_hips") else 2)])
		erased[actor] = parts
	for part: Array in erased[actor]:
		if is_instance_valid(part[0]):
			(part[0] as MeshInstance3D).visible = elapsed < float(times[part[1]]) or elapsed >= float(times[3])


## The toon's own colors slide to another color and back. The body poses in its
## shader, so a second skin laid over it would not follow along. A word in place
## of the color drains the toon to gray.
func _tint_toon(fx: Dictionary, actor: ToonActor, amount: float, dye: Variant) -> void:
	var tinted: Dictionary = fx.get_or_add("tinted", {})
	if not tinted.has(actor):
		var rows: Array = []
		for node in actor.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			var worn: Array[Material] = [mesh.material_override]
			for index in mesh.get_surface_override_material_count():
				worn.append(mesh.get_surface_override_material(index))
			for material in worn:
				var paint := material as ShaderMaterial
				if paint == null or not (paint.get_shader_parameter("albedo_color") is Color):
					continue
				if rows.any(func(row: Dictionary) -> bool: return row["paint"] == paint):
					continue
				# A cheesy effect that colors the toon is what shows in place of its own color.
				var cheesy: Variant = paint.get_shader_parameter("effect_tint")
				var worn_color := "effect_tint" if cheesy is Color and (cheesy as Color).a > 0.0 else "albedo_color"
				var glove: Variant = paint.get_shader_parameter("glove")
				if worn_color == "albedo_color" and glove is float and float(glove) > 0.5:
					# Custom gloves have more than one color, so the dye goes over the whole picture.
					rows.append({"paint": paint, "key": "effect_tint", "color": Color(1.0, 1.0, 1.0, 0.0), "main": paint.get_shader_parameter("albedo_color")})
					continue
				rows.append({"paint": paint, "key": worn_color, "color": paint.get_shader_parameter(worn_color)})
		tinted[actor] = rows
	for item in tinted[actor]:
		var row: Dictionary = item
		var color: Color = row["color"]
		if row.has("main"):
			var gray := (row["main"] as Color).get_luminance()
			var over: Color = dye if dye is Color else Color(gray, gray, gray)
			(row["paint"] as ShaderMaterial).set_shader_parameter("effect_tint", Color(over, amount))
			continue
		var goal := Color(color.get_luminance(), color.get_luminance(), color.get_luminance())
		if dye is Color:
			goal = dye
		goal.a = color.a
		(row["paint"] as ShaderMaterial).set_shader_parameter(String(row["key"]), color.lerp(goal, amount))


## The Protobot attacks in proto_moves.gd. Card heights on the cog are a share of
## how tall it is, so one row fits every size.
func _begin_proto_fx(fx: Dictionary, move: Dictionary, cog: Node3D, tall: float, victims: Array, actor_of: Callable, classic_prop_finish := false) -> void:
	fx["proto"] = move
	if bool(cog.get("is_skelecog")):
		# The robot is not as tall as the suit it came out of.
		var skull := _joint(cog, "joint_head")
		if skull != null:
			tall = cog.to_local(skull.global_position).y + 0.6
	fx["cog"] = cog
	fx["tall"] = tall
	var everyone: Array[ToonActor] = []
	var struck: Array[ToonActor] = []
	for item in victims:
		var victim: Dictionary = item
		var actor: ToonActor = actor_of.call(int(victim.get("id", 0)))
		if actor == null or bool(victim.get("died", false)):
			continue
		everyone.append(actor)
		if bool(victim.get("hit", false)):
			struck.append(actor)
	fx["everyone"] = everyone
	fx["struck"] = struck
	for item in move.get("cards", []):
		var card: Dictionary = item
		var hosts: Array = struck if card["on"] == "toon" else [cog]
		for host: Node3D in hosts:
			var at: Vector3 = card["at"]
			var speed := float(card["speed"])
			var way: Vector3 = card.get("dir", Vector3(0, 0, -1) if host == cog else Vector3.UP)
			var from := host
			if host == cog:
				at.y *= tall
				var spread := float(card["spread"])
				if spread < 30.0 and not card.has("dir") and not everyone.is_empty():
					# Aim at the toon's chest, and get there within the picture's life.
					var goal := cog.to_local(_toon_middle(everyone) + Vector3.UP * 2.3)
					var leg: Array = card.get("leg", [0.0, 1.0])
					var path := goal - at
					at += path * float(leg[0])
					way = path.normalized()
					speed = path.length() * (float(leg[1]) - float(leg[0])) / float(card["life"]) * 1.1
			else:
				from = _toon_anchor(fx, host)
				if bool(card.get("toward", false)):
					way = (cog.global_position + Vector3.UP * tall * 0.7 - host.global_position - at).normalized()
			_suit_card(fx, from, card["file"], card["tint"], at, speed, card["life"], card["count"], card["size"], card["start"], card["dur"], card["spread"], way, card.get("gravity", 0.0))
	if move.has("storm"):
		var storm: Array = move["storm"]
		_storm_cloud(fx, cog, tall, storm[0], storm[1])
		for item in storm[2]:
			var bolt: Array = item
			_cloud_card(fx, bolt[0], bolt[1], bolt[2], bolt[3], bolt[4], bolt[5])
	var stage: Array = []
	for item in move.get("stage", []):
		var spot: Dictionary = item
		var hosts: Array = [null]
		if spot["on"] != "path" and spot["on"] != "hand":
			hosts = struck if bool(spot.get("hit", false)) else everyone
		for host: ToonActor in hosts:
			var node: Node3D
			if spot.has("card"):
				node = _stage_card(String(spot["card"]))
			elif spot.has("mesh"):
				node = _tape_band()
				if classic_prop_finish and String(spot["mesh"]) == "tape":
					_CLASSIC_PROP_FINISH.apply(node, "tape-band")
			else:
				node = _make(String(spot["prop"]))
				if classic_prop_finish and String(spot["prop"]) == "bird":
					_CLASSIC_PROP_FINISH.apply(node, "bird")
			node.visible = false
			if spot.has("color"):
				_paint_clear(node, spot["color"], String(spot.get("on", "")) == "beam")
			if spot.has("tint"):
				(node.get_child(0) as Sprite3D).modulate = spot["tint"]
			stage.append({"node": node, "spot": spot, "toon": host})
	fx["stage"] = stage
	if move.has("dark"):
		fx["dark"] = _dark_room(fx, everyone)


## One loop of red tape, a little loose, with its end showing.
func _tape_band() -> Node3D:
	var the_wrap := _make("tape-band")
	for band: Node in the_wrap.get_children():
		(band as Node3D).rotation_degrees = Vector3(6.0, randf_range(0.0, 360.0), 0.0)
	return the_wrap


## A toon's own axes are Panda's, with Z up. Cards fall and rise along Y, so they
## hang from a plain node standing where the toon is.
func _toon_anchor(fx: Dictionary, toon: Node3D) -> Node3D:
	var anchor := Node3D.new()
	add_child(anchor)
	anchor.global_position = toon.global_position
	(fx["free"] as Array).append(anchor)
	return anchor


func _toon_middle(toons: Array) -> Vector3:
	var middle := Vector3.ZERO
	var here := toons.filter(func(who: Variant) -> bool: return is_instance_valid(who))
	for actor: ToonActor in here:
		middle += actor.global_position / float(here.size())
	return middle


## One flat picture that always faces the camera.
func _stage_card(file_name: String) -> Node3D:
	var the_wrap := Node3D.new()
	var card := Sprite3D.new()
	card.texture = load(_PARTICLE_CARDS + file_name + ".png") as Texture2D
	card.pixel_size = 1.0 / 256.0
	the_wrap.add_child(card)
	add_child(the_wrap)
	the_wrap.set_meta("gag_owner", _make_owner)
	_spawned.append(the_wrap)
	return the_wrap


func _paint_clear(node: Node3D, color: Color, beam: bool) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = _RAY if beam else _WAVE
	paint.set_shader_parameter("tint", color)
	for child in node.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).material_override = paint


## Cover Up! A black dome behind the toons and a black floor under them.
func _dark_room(fx: Dictionary, everyone: Array[ToonActor]) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Only the far side is drawn, so a camera outside the dome still sees in.
	paint.cull_mode = BaseMaterial3D.CULL_FRONT
	paint.albedo_color = Color(0.01, 0.01, 0.03, 0.0)
	var room := Node3D.new()
	add_child(room)
	(fx["free"] as Array).append(room)
	var middle := (fx["cog"] as Node3D).global_position
	if not everyone.is_empty():
		middle = middle.lerp(_toon_middle(everyone), 0.5)
	room.global_position = middle
	room.global_basis = Basis(Vector3.UP.cross(_forward(fx["cog"])), Vector3.UP, _forward(fx["cog"]))
	room.scale = Vector3(0.65, 1.0, 1.0)
	var dome := MeshInstance3D.new()
	var shell := SphereMesh.new()
	shell.radius = 14.0
	shell.height = 28.0
	dome.mesh = shell
	dome.material_override = paint
	room.add_child(dome)
	var floor_disc := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 14.0
	disc.bottom_radius = 14.0
	disc.height = 0.02
	floor_disc.mesh = disc
	var ground := paint.duplicate() as StandardMaterial3D
	ground.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Drawn first, or it covers the damage number.
	ground.render_priority = -1
	fx["dark_floor"] = ground
	floor_disc.material_override = ground
	floor_disc.position.y = 0.06
	room.add_child(floor_disc)
	return paint


## Stand a prop up with its front along a direction, tipped over by an angle.
func _face_along(node: Node3D, toward: Vector3, tip: float) -> void:
	var ahead := Vector3(toward.x, 0.0, toward.z)
	if ahead.length_squared() < 0.001:
		return
	ahead = ahead.normalized()
	var size := node.scale
	node.global_basis = Basis(Vector3.UP.cross(ahead), Vector3.UP, ahead) * Basis(Vector3.RIGHT, tip)
	node.scale = size


func _head_spot(actor: ToonActor) -> Vector3:
	var head := _joint(actor, "def_head")
	if head == null:
		head = _joint(actor, "joint_head")
	if head == null:
		return actor.global_position + Vector3.UP * 3.0
	return head.global_position


func _step_proto_fx(fx: Dictionary, elapsed: float, _victims: Array, _actor_of: Callable) -> void:
	var move: Dictionary = fx["proto"]
	# Looked at before it is put in a typed variable, because a removed Cog can not go in one.
	if not is_instance_valid(fx["cog"]):
		return
	var cog: Node3D = fx["cog"]
	var tall := float(fx["tall"])
	var struck: Array = fx["struck"]
	if fx.has("dark"):
		(fx["dark"] as StandardMaterial3D).albedo_color.a = _ramp(elapsed, move["dark"], 0.0)
		(fx["dark_floor"] as StandardMaterial3D).albedo_color.a = _ramp(elapsed, move["dark"], 0.0) * 0.8
	if move.has("shake") and shakes:
		var shake: Array = move["shake"]
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			fx["camera"] = camera
			var force := 0.0
			if elapsed >= float(shake[0]) and elapsed < float(shake[1]):
				force = float(shake[2]) * (1.0 - (elapsed - float(shake[0])) / (float(shake[1]) - float(shake[0])))
			camera.v_offset = sin(elapsed * 61.0) * force
			camera.h_offset = sin(elapsed * 47.0) * force * 0.5
	if move.has("cross") and elapsed >= float(move["cross"][0]) and elapsed < float(move["cross"][1]):
		for who: Variant in struck:
			if is_instance_valid(who):
				(who as ToonActor).cross_eyes()
	for item in fx["stage"]:
		var row: Dictionary = item
		var spot: Dictionary = row["spot"]
		# A Toon whose player left is gone by now. Looked at first, like the Cog above.
		if not is_instance_valid(row["node"]) or (typeof(row["toon"]) == TYPE_OBJECT and not is_instance_valid(row["toon"])):
			if is_instance_valid(row["node"]):
				(row["node"] as Node3D).visible = false
			continue
		var node: Node3D = row["node"]
		var toon: ToonActor = row["toon"]
		var grow: Array = spot.get("grow", [])
		var begin := float(spot.get("from", grow[0][0] if not grow.is_empty() else 0.0))
		var until := float(spot["until"])
		var missed := toon != null and not struck.has(toon)
		if missed and spot["on"] == "shot":
			until += (until - begin) * 0.6
		node.visible = elapsed >= begin and elapsed < until
		if not node.visible:
			continue
		var size := maxf(float(spot["size"]) * _ramp(elapsed, grow, float(grow[0][1]) if not grow.is_empty() else 1.0), 0.01)
		node.scale = Vector3.ONE * size
		var at: Vector3 = spot.get("at", Vector3.ZERO)
		var ahead := _forward(cog)
		var side := Vector3.UP.cross(ahead)
		var muzzle := cog.global_position + Vector3.UP * tall
		var head := _joint(cog, "joint_head")
		if head != null:
			muzzle = head.global_position
		if spot.has("hand"):
			var palm := _joint(cog, String(spot["hand"]))
			if palm != null:
				muzzle = palm.global_position
		muzzle += side * at.x + Vector3.UP * at.y + ahead * at.z
		if spot["on"] == "shot":
			muzzle = row.get_or_add("muzzle", muzzle)
		match String(spot["on"]):
			"toon", "head":
				var back := cog.global_position - toon.global_position
				back.y = 0.0
				back = back.normalized()
				var from := toon.global_position if spot["on"] == "toon" else _head_spot(toon)
				var hop := absf(sin((elapsed - begin) * 7.0)) * float(spot.get("hop", 0.0))
				if spot.has("dance"):
					# All over the face, then still on the end of the nose.
					var dance: Array = spot["dance"]
					var loose := 1.0 - smoothstep(float(spot["settle"]) - 0.4, float(spot["settle"]), elapsed)
					at += Vector3(sin(elapsed * float(dance[2])) * float(dance[0]), cos(elapsed * float(dance[2]) * 1.4) * float(dance[1]), 0.0) * loose
				node.global_position = from + Vector3.UP.cross(back) * at.x + Vector3.UP * (at.y + hop) + back * at.z
				if spot.has("card"):
					var camera := get_viewport().get_camera_3d()
					if camera != null:
						node.look_at(camera.global_position, Vector3.UP, true)
						node.scale = Vector3.ONE * size
					node.rotate_object_local(Vector3.BACK, -floorf((elapsed - begin) * 8.0) * TAU / 8.0 * float(spot.get("roll", 0.0)))
				else:
					_face_along(node, back, 0.0)
			"beam":
				var goal := toon.global_position + Vector3.UP * 2.5
				var sweep: Array = spot.get("wave", [0.0, 0.0, 0.0])
				var swing := side * sin((elapsed - begin) * float(sweep[1]) + float(sweep[2])) * float(sweep[0])
				if spot.has("aim"):
					var aim: Vector3 = spot["aim"]
					goal = toon.global_position + side * aim.x + Vector3.UP * aim.y - ahead * aim.z
				elif spot.has("print"):
					goal = _print_spot(toon, ahead) - ahead * _PRINT_TALL * clampf((elapsed - begin) / (until - begin), 0.0, 1.0)
				goal += swing
				node.global_position = muzzle
				node.look_at(goal, Vector3.UP, true)
				node.scale = Vector3(size, size, muzzle.distance_to(goal))
				if bool(spot.get("flicker", false)):
					node.rotate_object_local(Vector3.BACK, floorf(elapsed * 18.0) * 2.1)
					node.visible = fmod(elapsed, 0.14) < 0.1
			"shot":
				var aim_at: Vector3 = spot.get("aim", Vector3(0.0, 2.5, 0.0))
				var goal := toon.global_position + side * aim_at.x + Vector3.UP * aim_at.y - ahead * aim_at.z
				var flown := (elapsed - begin) / (float(spot["until"]) - begin)
				node.global_position = muzzle + (goal - muzzle) * flown
				if spot.has("card"):
					_face_viewer(node, size)
				else:
					_face_along(node, ahead, flown * float(spot.get("tumble", 0.0)) * TAU)
			"hand":
				node.global_position = muzzle
				_face_viewer(node, size)
			"print":
				# Feet toward the toon. It swings up on them.
				var flat := -ahead
				var turn := deg_to_rad(_ramp(elapsed, spot["flip"], 0.0))
				var rise := flat * cos(turn) + Vector3.UP * sin(turn)
				var across := Vector3.UP.cross(flat)
				node.global_position = _print_spot(toon, ahead)
				node.global_basis = Basis(across, rise, across.cross(rise)).scaled(Vector3.ONE * size)
				var picture := node.get_child(0) as Sprite3D
				var whole := picture.texture.get_size()
				var shown := maxf(_ramp(elapsed, spot["drawn"], 0.0), 0.01)
				picture.centered = false
				picture.pixel_size = _PRINT_TALL / whole.y
				picture.offset = Vector2(-whole.x * 0.5, 0.0)
				picture.region_enabled = true
				picture.region_rect = Rect2(0.0, whole.y * (1.0 - shown), whole.x, whole.y * shown)
			"path":
				var middle := cog.global_position + ahead * 10.0
				var everyone: Array = fx["everyone"]
				if everyone.any(func(who: Variant) -> bool: return is_instance_valid(who)):
					middle = _toon_middle(everyone)
				node.global_position = cog.global_position.lerp(middle, _ramp(elapsed, spot["along"], float(spot["along"][0][1]))) + Vector3.UP * float(spot["rise"])
				_face_along(node, ahead, 0.0)
				node.scale = Vector3(float(spot.get("wide", size)), size, size)


func _face_viewer(node: Node3D, size: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		node.look_at(camera.global_position, Vector3.UP, true)
	node.scale = Vector3.ONE * size


## Laser Printer draws just in front of the toon, a little off the floor.
const _PRINT_TALL := 4.2


func _print_spot(toon: Node3D, ahead: Vector3) -> Vector3:
	return toon.global_position - ahead * 0.9 + Vector3.UP * 0.08


func _keep_actor(fx: Dictionary, actor: ToonActor) -> void:
	var kept: Array = fx.get("actors", [])
	for item in kept:
		if (item as Dictionary).get("actor") == actor:
			return
	var heads: Array = []
	for node in actor.find_children("head_look", "Node3D", true, false):
		var look := node as Node3D
		var parts: Array = []
		for child in look.get_children():
			if child is Node3D:
				parts.append({"node": child, "scale": (child as Node3D).scale})
		heads.append({"node": look, "scale": look.scale, "pos": look.position, "rot": look.rotation, "parts": parts})
	kept.append({"actor": actor, "scale": actor.scale, "basis": actor.global_basis, "heads": heads})
	fx["actors"] = kept
	if actor.has_method("set_look_enabled"):
		actor.set_look_enabled(false)


func _saved_scale(fx: Dictionary, actor: ToonActor) -> Vector3:
	for item in fx.get("actors", []):
		var row: Dictionary = item
		if row.get("actor") == actor:
			return row.get("scale", Vector3.ONE)
	return actor.scale


func _saved_basis(fx: Dictionary, actor: ToonActor) -> Basis:
	for item in fx.get("actors", []):
		var row: Dictionary = item
		if row.get("actor") == actor:
			return row.get("basis", actor.global_basis)
	return actor.global_basis


func _scale_heads(fx: Dictionary, actor: ToonActor, factor: float) -> void:
	for item in fx.get("actors", []):
		var row: Dictionary = item
		if row.get("actor") != actor:
			continue
		for head_item in row.get("heads", []):
			var head: Dictionary = head_item
			for part_item in head.get("parts", []):
				var part: Dictionary = part_item
				var mesh := part.get("node") as Node3D
				if mesh == null:
					continue
				var base: Vector3 = part.get("scale", Vector3.ONE)
				mesh.scale = base * factor


func _reorg_head(fx: Dictionary, actor: ToonActor, elapsed: float) -> void:
	var lift := _ramp(elapsed, [[1.7, 0.0], [1.8, -0.03], [2.2, -0.04], [2.45, 2.2], [2.85, 2.2], [3.15, 3.1], [3.3, 0.3], [4.85, 0.3], [5.0, 1.0], [5.5, 1.0], [5.6, 0.0]], 0.0)
	var sway := _ramp(elapsed, [[1.7, 0.0], [1.8, -0.2], [1.9, 0.4], [2.0, -0.4], [2.1, 0.4], [2.2, -0.2], [2.45, 0.0]], 0.0)
	var heading := _ramp(elapsed, [[2.45, 0.0], [2.85, 360.0], [3.45, 360.0], [4.05, -745.0], [4.85, 25.0], [5.15, 0.0]], 0.0)
	var roll := _ramp(elapsed, [[2.45, 0.0], [2.85, 180.0], [4.85, 180.0], [5.15, 0.0]], 0.0)
	for item in fx.get("actors", []):
		var row: Dictionary = item
		if row.get("actor") != actor:
			continue
		for head_item in row.get("heads", []):
			var head: Dictionary = head_item
			var look := head.get("node") as Node3D
			if look == null:
				continue
			var pos: Vector3 = head.get("pos", Vector3.ZERO)
			var rot: Vector3 = head.get("rot", Vector3.ZERO)
			look.position = pos + Vector3(sway, lift, 0.0)
			look.rotation = Vector3(rot.x, deg_to_rad(heading), deg_to_rad(roll))


func _ramp(elapsed: float, keys: Array, before: float) -> float:
	if keys.is_empty():
		return before
	var first: Array = keys[0]
	if elapsed <= float(first[0]):
		return before
	var prev_t := float(first[0])
	var prev_v := float(first[1])
	for index in range(1, keys.size()):
		var row: Array = keys[index]
		var at := float(row[0])
		var goal := float(row[1])
		if elapsed < at:
			return lerpf(prev_v, goal, clampf((elapsed - prev_t) / maxf(at - prev_t, 0.001), 0.0, 1.0))
		prev_t = at
		prev_v = goal
	return prev_v


func _fx_toon(victims: Array, actor_of: Callable, hit_only: bool) -> ToonActor:
	for item in victims:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if bool(row.get("died", false)):
			continue
		if hit_only and not bool(row.get("hit", false)):
			continue
		var actor: ToonActor = actor_of.call(int(row.get("id", 0)))
		if actor != null:
			return actor
	return null


func _end_suit_fx(fx: Dictionary) -> void:
	if fx.is_empty():
		return
	var tinted: Dictionary = fx.get("tinted", {})
	for rows: Array in tinted.values():
		for item in rows:
			var row: Dictionary = item
			(row["paint"] as ShaderMaterial).set_shader_parameter(String(row["key"]), row["color"])
	for parts: Array in (fx.get("erased", {}) as Dictionary).values():
		for part: Array in parts:
			if is_instance_valid(part[0]):
				(part[0] as MeshInstance3D).visible = true
	var lifted: Dictionary = fx.get("lifted", {})
	for actor: Variant in lifted:
		if is_instance_valid(actor):
			(actor as Node3D).global_position = lifted[actor]
	var shaken: Variant = fx.get("camera")
	if shaken is Camera3D and is_instance_valid(shaken):
		(shaken as Camera3D).v_offset = 0.0
		(shaken as Camera3D).h_offset = 0.0
	for item in fx.get("actors", []):
		var row: Dictionary = item
		# A player can leave in the middle of an attack, and their Toon goes with them.
		var actor := _node3d(row.get("actor"))
		if actor != null:
			actor.scale = row.get("scale", actor.scale)
			actor.global_basis = row.get("basis", actor.global_basis)
			if actor.has_method("set_look_enabled"):
				actor.set_look_enabled(true)
		for head_item in row.get("heads", []):
			var head: Dictionary = head_item
			var look := _node3d(head.get("node"))
			if look != null:
				look.scale = head.get("scale", look.scale)
				look.position = head.get("pos", look.position)
				look.rotation = head.get("rot", look.rotation)
			for part_item in head.get("parts", []):
				var part: Dictionary = part_item
				var mesh := _node3d(part.get("node"))
				if mesh != null:
					mesh.scale = part.get("scale", mesh.scale)
		if actor is ToonActor:
			(actor as ToonActor).wear_effect_again()
	for node in fx.get("free", []):
		if is_instance_valid(node) and node is Node:
			(node as Node).queue_free()


func _plant(cog: Node3D, prop: Node3D, cog_id: int, sound_name: String, level: int) -> void:
	if _traps.has(cog_id):
		var previous: Dictionary = _traps[cog_id]
		var old: Node = previous.get("node")
		if old != null and old != prop and is_instance_valid(old):
			old.queue_free()
	if level == 6:
		_seat_track(prop, cog)
		prop.scale = Vector3.ONE
		_spawned.erase(prop)
		_traps[cog_id] = {"node": prop, "sound": sound_name, "level": level, "cog": cog}
		return
	var reach := _TRAP_REACH[clampi(level, 0, _TRAP_REACH.size() - 1)]
	if level == 1:
		reach += _rake_offset(cog)
	var spot := cog.global_position + _forward(cog) * reach
	spot.y = cog.global_position.y
	if level == 0:
		spot.y -= 0.35
	elif level == 5:
		spot.y += 0.4
	elif level == 3 or level == 4:
		spot.y += 0.025
	prop.reparent(self)
	prop.global_position = spot
	var size := 1.0
	if level == 1:
		size = 0.7
	elif level == 3 or level == 4:
		size = 1.7
	prop.scale = Vector3.ONE * size
	var turn := _trap_hpr(level)
	prop.global_basis = _suit_prop(cog, turn.x, turn.y, turn.z)
	_spawned.erase(prop)
	_traps[cog_id] = {"node": prop, "sound": sound_name, "level": level, "cog": cog}


func _spring(cog_id: int, elapsed: float) -> bool:
	if not _traps.has(cog_id):
		return false
	var record: Dictionary = _traps[cog_id]
	_traps.erase(cog_id)
	record["born"] = elapsed
	_sprung.append(record)
	var level := int(record.get("level", 0))
	if level == 5:
		_sfx("TL_dynamite.ogg")
		record["later"] = "ENC_cogfall_apart.ogg"
		record["later_at"] = 2.0
	elif level == 6:
		_sfx("TL_train.ogg")
		record["later"] = "TL_train_cog.ogg"
		record["later_at"] = 0.4
		var cog := _node3d(record.get("cog"))
		var node := _node3d(record.get("node"))
		if node != null and not node.has_meta("rail_train"):
			# MovieLure drives one train along the rails, from x=-7.131 through 45 feet.
			_show_tunnels(node)
			var train := _make("train")
			var along := node.global_basis.x
			if along.length_squared() < 0.01:
				along = _forward(cog) if cog != null else Vector3.RIGHT
			along = along.normalized()
			node.set_meta("rail_train", train)
			node.set_meta("rail_from", node.global_position + along * -7.131)
			node.set_meta("rail_to", node.global_position + along * (-7.131 + 45.0))
			train.global_position = node.get_meta("rail_from")
			train.global_basis = _train_basis(node)
		if node != null:
			record["train"] = node.get_meta("rail_train")
			record["from"] = node.get_meta("rail_from")
			record["to"] = node.get_meta("rail_to")
	elif level == 1:
		record["later"] = "TL_step_on_rake.ogg"
		record["later_at"] = 0.6
	elif level == 0 or level == 2:
		_sfx("AA_pie_throw_only.ogg")
		record["later"] = "Toon_bodyfall_synergy.ogg"
		record["later_at"] = 0.55
	elif level == 3:
		_sfx("TL_quicksand.ogg")
		record["later"] = "Toon_bodyfall_synergy.ogg"
		record["later_at"] = 0.8
	elif level == 4:
		_sfx("TL_trap_door.ogg")
		record["later"] = "Toon_bodyfall_synergy.ogg"
		record["later_at"] = 1.6
	else:
		_sfx(String(record.get("sound", "TL_step_on_rake.ogg")))
	return true


func _pose_sprung(elapsed: float) -> void:
	for item in _sprung:
		var record: Dictionary = item
		var node := _node3d(record.get("node"))
		if node == null:
			continue
		var age := elapsed - float(record.get("born", elapsed))
		var level := int(record.get("level", 0))
		var later := String(record.get("later", ""))
		if later != "" and age >= float(record.get("later_at", 0.0)) and not bool(record.get("later_played", false)):
			record["later_played"] = true
			_sfx(later)
		if level == 0:
			_pose_prop(node, "banana", 3.1 + age)
		elif level == 2:
			_pose_prop(node, "marbles", 3.1 + age)
		elif level == 5:
			_pose_prop(node, "tnt", age)
		if level == 1:
			# The head flips up, falls back, then bounces twice before it shrinks.
			var cog := _node3d(record.get("cog"))
			if cog != null:
				node.global_basis = _suit_prop(cog, 0.0, _rake_pitch(age), 0.0)
			if age >= 2.3:
				node.scale = Vector3.ONE * 0.7 * maxf(1.0 - clampf((age - 2.3) / 0.2, 0.0, 1.0), 0.01)
		elif level == 5 and age >= 2.3 and not bool(record.get("boom", false)):
			record["boom"] = true
			node.visible = false
			var boom := _make("explosion")
			boom.global_position = node.global_position + Vector3(0.0, 1.2, 0.0)
			boom.scale = Vector3.ONE * 1.6
		elif level == 6:
			var train := _node3d(record.get("train"))
			if train != null:
				var rolled := clampf(age / 2.0, 0.0, 1.0)
				var start: Vector3 = record.get("from", train.global_position)
				var finish: Vector3 = record.get("to", train.global_position)
				train.global_position = start.lerp(finish, rolled)
				train.global_basis = _train_basis(node)
		elif level <= 2 and age > 1.1:
			node.scale = Vector3.ONE * maxf(1.0 - clampf((age - 1.1) / 1.0, 0.0, 1.0), 0.01)
		elif age > 2.4:
			node.scale = Vector3.ONE * maxf(1.0 - clampf((age - 2.4) / 0.8, 0.0, 1.0), 0.01)


func _hold_lured(cog: Node3D, on: bool) -> void:
	if cog != null and cog.has_method("hold_lured"):
		cog.call("hold_lured", on)


## A pie or a squirt knocks a lured Cog off its feet and back where it came from. The hit
## starts, and 0.2 later the Cog is already falling. Each body starts the fall at its own time.
const _KNOCK_FROM := {"a": 2.43, "b": 1.94, "c": 2.58}


func _knock_back(cog: Node3D, hit_key: String, age: float) -> void:
	_hold_lured(cog, false)
	if age < 0.2:
		_react_one(cog, hit_key, age)
	else:
		_react_one(cog, "slip-forward", float(_KNOCK_FROM.get(str(cog.get("body")), 2.58)) + age - 0.2)


func _react_marks(marks: Array, elapsed: float, at: float, hit_key: String, miss_at: float = -1.0, knocks: bool = true) -> void:
	var dodge := at if miss_at < 0.0 else miss_at
	for mark in marks:
		var row: Dictionary = mark
		var when := at if bool(row.get("hit", false)) else dodge
		if elapsed < when:
			continue
		if not bool(row.get("hit", false)):
			_dodge(row.get("cog"), marks.size() > 1, elapsed - when)
			continue
		if bool(row.get("lured", false)) and _node3d(row.get("cog")) != null:
			if knocks:
				_knock_back(_node3d(row.get("cog")), hit_key, elapsed - when)
				continue
			_hold_lured(_node3d(row.get("cog")), false)
		# A killing hit still plays the react. The lose-mod follows the gag.
		_react_one(row.get("cog"), hit_key, elapsed - when)


## MovieUtil.createSuitDodgeMultitrack. The suits on one side step along with the one
## that dodges, or it would land on the suit beside it. The side with fewer suits goes.
func _dodge(cog: Variant, everyone: bool, elapsed: float) -> void:
	var body := _node3d(cog)
	if body == null:
		return
	var id := body.get_instance_id()
	if not _dodges.has(id):
		_dodges[id] = _dodge_plan(body, everyone)
	var plan: Dictionary = _dodges[id]
	_react_one(body, String(plan["key"]), elapsed)
	for near: Variant in plan["with"]:
		if _live(near) and String((near as Node).get("_fight_key")) in ["", String(plan["key"])]:
			_react_one(near, String(plan["key"]), elapsed)


func _dodge_plan(body: Node3D, everyone: bool) -> Dictionary:
	if everyone or not _line.is_valid():
		return {"key": "sidestep-left", "with": []}
	var right := _rail_axes(body)["right"] as Vector3
	var ups: Array = []
	var downs: Array = []
	for item: Variant in _line.call():
		var other := _node3d(item)
		if other == null or other == body or other.has_meta("lure_spot"):
			continue
		if (other.global_position - body.global_position).dot(right) < 0.0:
			ups.append(other)
		else:
			downs.append(other)
	# These axes face the toons, so a step to the left goes down them.
	return {"key": "sidestep-left", "with": ups} if ups.size() <= downs.size() else {"key": "sidestep-right", "with": downs}


func _cog_death(marks: Array, still: Callable) -> void:
	var dying := false
	for mark in marks:
		var row: Dictionary = mark
		# A client missing the suit node still ducks. MovieUtil ducks every toon.
		if int(row.get("hp", 1)) <= 0:
			dying = true
	if not dying:
		return
	_prepare_death()
	var points: Array[Vector3] = []
	var grounds: Array[float] = []
	var depts: Array[String] = []
	var finales: Array[_FINALE] = []
	var falling: Array[Node3D] = []
	var star := -1
	var length := LOSE_SECONDS
	for mark in marks:
		var row: Dictionary = mark
		if int(row.get("hp", 1)) > 0:
			continue
		var cog: Variant = row.get("cog")
		# Several Toons can hit the same Cog at once, and it still only falls apart once.
		if not (_live(cog) and cog is Node3D) or cog in falling:
			continue
		var body := cog as Node3D
		falling.append(body)
		var tall := 4.88
		if body.get("height") != null:
			tall = float(body.get("height"))
		# The Lockout is in his vault by the time that it goes off.
		var ground := _FAREWELL.ends_at(str(body.get("_outfit")), _GROUND.floor_of(body), get_tree()) if star < 0 else _GROUND.floor_of(body)
		points.append(ground + Vector3(0.0, tall - 0.2, 0.0))
		grounds.append(ground.y)
		depts.append(str(body.get("dept")))
		var finale := _FINALE.new()
		add_child(finale)
		var whole := marks.any(func(other: Dictionary) -> bool: return bool(other.get("knockout", false)) and int(other["id"]) == int(row["id"]))
		finale.setup(ground, tall, str(body.get("dept")), _forward(body), finales.is_empty() or whole, whole)
		var outfit := str(body.get("_outfit"))
		if star < 0 and _FAREWELL.has(outfit):
			star = finales.size()
			length = _FAREWELL.seconds(outfit)
			_farewell = _FAREWELL.new()
			add_child(_farewell)
			farewell_began.emit()
			_farewell.setup(outfit, body, _GROUND.floor_of(body), _forward(body), tall)
		finales.append(finale)
	var toons := _lineup_actors()
	var duck_len := 0.0
	for ducker in toons:
		if ducker is ToonActor and is_instance_valid(ducker):
			duck_len = maxf(duck_len, (ducker as ToonActor).action_length("duck"))
	var waits: Array[float] = []
	waits.resize(points.size())
	var gate := {}
	await _run(length, still, func(elapsed: float) -> void:
		var delta := get_process_delta_time()
		var act := Vector2(elapsed, elapsed) if star < 0 else _farewell.play(elapsed, delta)
		var alone := star >= 0 and points.size() == 1
		for mark in marks:
			var row: Dictionary = mark
			if int(row.get("hp", 1)) > 0:
				continue
			var cog: Variant = row.get("cog")
			if _live(cog) and cog is Node and (cog as Node).has_method("play_lose"):
				var bows := star >= 0 and _farewell.is_for(cog as Node)
				(cog as Node).call("play_lose", act.x if bows else elapsed)
				if bows:
					_farewell.place()
					continue
		# MovieUtil deathSoundTrack. A soft piece of the spin, then the loud
		# piece, then the crash at a third of full volume.
		var heard := act.y if alone else elapsed
		if not alone and elapsed >= 0.8 and _latch(gate, "spin"):
			_death_sfx("Cog_Death.ogg", 0.2, 1.5, 1.2)
		if heard >= 2.0 and _latch(gate, "spin_loud"):
			_death_sfx("Cog_Death.ogg", 0.8, 0.6, 3.0)
		if heard >= (5.2 if alone else 5.0) and _latch(gate, "crash"):
			_death_sfx("ENC_cogfall_apart.ogg", 0.32, 0.0, 0.0)
		for index in points.size():
			var clock := act.y if index == star else elapsed
			_burst_gears(index, points[index], grounds[index], depts[index], clock, delta, waits, gate)
			finales[index].play(clock, delta)
		_duck_line(toons, elapsed if star < 0 else _farewell.duck_time(), duck_len)
		if _scraps != null:
			_scraps.tick(delta)
	)
	for actor in toons:
		if actor is ToonActor and is_instance_valid(actor):
			(actor as ToonActor).end_action("duck")
	for finale: _FINALE in finales:
		finale.queue_free()
	if _farewell != null:
		_farewell.queue_free()
		_farewell = null
	if _scraps != null:
		_scraps.clear()


func _lineup_actors() -> Array:
	if not _lineup.is_valid():
		return []
	var found: Variant = _lineup.call()
	return found if found is Array else []


func _burst_gears(index: int, origin: Vector3, ground: float, dept: String, elapsed: float, delta: float, waits: Array[float], gate: Dictionary) -> void:
	if elapsed >= 2.1 and elapsed < 6.4:
		waits[index] = float(waits[index]) - delta
		if float(waits[index]) <= 0.0:
			waits[index] = 0.4
			_scraps.throw(2, origin, ground, dept, 6.0, 11.0, 0.7, 2.6)
	# singleGear is a pool of one. Each gear lives 4.2 seconds, then the
	# next one is born for what is left of the 5.7 second interval.
	if elapsed >= 0.7 and _latch(gate, "single:%d" % index):
		_scraps.throw(1, origin, ground, dept, 5.0, 14.0, 1.1, 4.2)
	if elapsed >= 4.9 and _latch(gate, "single2:%d" % index):
		_scraps.throw(1, origin, ground, dept, 5.0, 14.0, 1.1, 3.0)
	if elapsed >= 5.2 and _latch(gate, "ten:%d" % index):
		_scraps.throw(10, origin, ground, dept, 9.0, 13.0, 1.0, 2.8)
	if elapsed >= 5.4 and _latch(gate, "big:%d" % index):
		_scraps.throw(30, origin, ground, dept, 13.0, 17.0, 1.15, 2.7)


func _duck_line(toons: Array, elapsed: float, duck_len: float) -> void:
	if duck_len <= 0.0 or elapsed < 1.0:
		return
	var local := elapsed - 1.0
	var at := local
	if local <= duck_len:
		at = local
	elif 1.8 < duck_len and local - duck_len <= duck_len - 1.8:
		at = 1.8 + (local - duck_len)
	else:
		return
	for actor in toons:
		if is_instance_valid(actor) and actor is ToonActor:
			(actor as ToonActor).pose_action("duck", at)


func _prepare_death() -> void:
	if _scraps == null:
		_scraps = _SCRAPS.new()
		add_child(_scraps)


## Several gags can land together, and go through more than one life. The Cog gets up as what it
## is after the last of them, and not at all when that one finished it.
func _finish_revives(marks: Array) -> void:
	var risen := {}
	for row: Dictionary in marks:
		var id := int(row["id"])
		if bool(row["revived"]):
			var before: int = risen[id]["lives"] if risen.has(id) else 0
			risen[id] = {"cog": row["cog"], "lives": before + maxi(int(row["lives"]), 1), "hp": int(row["risen_hp"])}
		elif risen.has(id) and bool(row["hit"]):
			risen[id]["hp"] = int(row["hp"])
	for up: Dictionary in risen.values():
		var cog: Variant = up["cog"]
		if int(up["hp"]) == 0 or not (_live(cog) and cog is Node and (cog as Node).has_method("finish_revive")):
			continue
		for life in int(up["lives"]):
			(cog as Node).call("finish_revive")
		if int(up["hp"]) > 0 and (cog as Node).has_method("rise_with"):
			(cog as Node).call("rise_with", int(up["hp"]))


## True when a v3.0 is drawn back in for its last life once these gags are over.
static func draws_laser(beats: Array) -> bool:
	return _laser_of(beats) != 0


static func _laser_of(beats: Array) -> int:
	var found := 0
	for item: Variant in beats:
		if not (item is Dictionary):
			continue
		var beat: Dictionary = item
		if bool(beat.get("lasered", false)):
			found = int(beat.get("cog", 0))
		elif found != 0 and int(beat.get("cog", 0)) == found and bool(beat.get("hit", false)) and int(beat.get("cog_hp", 1)) == 0:
			found = 0
	return found


func _react_one(cog: Variant, key: String, elapsed: float) -> void:
	if _live(cog) and cog is Node and (cog as Node).has_method("begin_react"):
		(cog as Node).call("begin_react", key, elapsed)


func _rest(actor: ToonActor, marks: Array) -> void:
	for mark in marks:
		var row: Dictionary = mark
		var cog: Variant = row.get("cog")
		if _live(cog) and cog is Node and (cog as Node).has_method("begin_react") and int(row.get("hp", 1)) > 0:
			(cog as Node).call("begin_react", "", 0.0)
	for plan: Dictionary in _dodges.values():
		for near: Variant in plan["with"]:
			if _live(near):
				_react_one(near, "", 0.0)
	_dodges.clear()
	if actor != null:
		actor.set_locomotion(0.0, false, false, 0.0)


## MovieTrap trapPoint (0, 5 - SUIT_TRAP_DISTANCE, 0.025) and heading 0.
## The exported track is still Panda: X runs along the rails, Z is up.
func _seat_track(prop: Node3D, cog: Node3D) -> void:
	var axes := _rail_axes(cog)
	var origin: Vector3 = axes["origin"]
	var forward: Vector3 = axes["forward"]
	var right: Vector3 = axes["right"]
	prop.reparent(self)
	prop.global_position = origin + forward * (5.0 - 2.6) + Vector3.UP * 0.025
	# Local Y is the track's width. Negating forward keeps the basis right-handed
	# so the rails face up instead of being culled.
	prop.global_basis = Basis(right, -forward, Vector3.UP)


func _rail_axes(cog: Node3D) -> Dictionary:
	var host := get_parent()
	if host != null and host.has_method("_battle_basis"):
		var fight: Variant = host.get("_fight")
		if fight is Dictionary and not (fight as Dictionary).is_empty():
			return host.call("_battle_basis", fight)
	var ahead := -_forward(cog)
	var right := Vector3.UP.cross(ahead)
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	var origin := cog.global_position - ahead * 5.0
	origin.y = cog.global_position.y
	return {"origin": origin, "forward": ahead, "right": right}


func _train_basis(track: Node3D) -> Basis:
	# MovieLure setH(90). The grill is the nose at -Y, so it points along +X.
	return track.global_basis * Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1))


func _hide_tunnels(node: Node) -> void:
	_tunnel(node, false)


func _show_tunnels(node: Node) -> void:
	_tunnel(node, true)


func _tunnel(node: Node, shown: bool) -> void:
	var node_name := String(node.name)
	if node_name == "tunnel2" or node_name == "tunnel3":
		if node is Node3D:
			(node as Node3D).visible = shown
	for child in node.get_children():
		_tunnel(child, shown)


func _throw_trap(prop: Node3D, _actor: ToonActor, cog: Node3D, level: int, elapsed: float) -> void:
	if level == 6:
		# The track stays hidden through the button press, then grows in at the battle point.
		if elapsed < 2.5:
			prop.visible = false
			return
		prop.visible = true
		_seat_track(prop, cog)
		prop.scale = Vector3.ONE * lerpf(0.1, 1.0, clampf((elapsed - 2.5) / 1.2, 0.0, 1.0))
		return
	var reach := _TRAP_REACH[clampi(level, 0, _TRAP_REACH.size() - 1)]
	var spot := cog.global_position + _forward(cog) * reach
	spot.y = cog.global_position.y + (0.4 if level == 5 else 0.05)
	if level >= 3 and level != 5:
		if elapsed < 2.5:
			prop.visible = false
			return
		prop.visible = true
		prop.reparent(self)
		prop.global_position = spot
		# Quicksand and the trapdoor are flat in local X/Y. Stand that plane on the ground.
		if level == 3 or level == 4:
			prop.global_basis = _upright(cog)
			spot.y = cog.global_position.y + 0.025
			prop.global_position = spot
		# Placed traps grow to 1.7. The thrown ones stay at 1.
		var placed := 1.7 if level == 3 or level == 4 else 1.0
		prop.scale = Vector3.ONE * lerpf(0.1, placed, clampf((elapsed - 2.5) / 1.2, 0.0, 1.0))
		return
	if elapsed < 2.3:
		var full := 0.7 if level == 1 else 1.0
		prop.scale = Vector3.ONE * lerpf(0.01, full, clampf(elapsed, 0.0, 1.0))
		return
	var duration := 0.9
	if level == 1:
		duration = 1.1
	elif level == 2:
		duration = 1.2
	# The peel is thrown to the cog's feet, then slides out to the trap point.
	var near := cog.global_position + _forward(cog) * (reach - 2.0)
	near.y = spot.y
	if level == 0 and elapsed > 2.3 + duration:
		var slide := clampf((elapsed - 2.3 - duration) / 0.8, 0.0, 1.0)
		prop.global_position = near.lerp(spot, slide)
		prop.global_basis = _suit_prop(cog, 0.0, 0.0, 0.0)
		return
	if level == 2:
		# Marbles fling two units past the spot, then roll back, heading 94.
		var past := cog.global_position + _forward(cog) * (reach + 2.0)
		past.y = spot.y
		if elapsed < 2.5:
			_arc(prop, past, elapsed, 2.3, 0.2, false)
		else:
			if not prop.has_meta("marble_from"):
				prop.set_meta("marble_from", past)
			var rolled: Vector3 = prop.get_meta("marble_from")
			var roll := clampf((elapsed - 2.5) / 1.0, 0.0, 1.0)
			prop.global_position = rolled.lerp(spot, roll)
		prop.global_basis = _suit_prop(cog, 94.0, 0.0, 0.0)
		return
	var aim := near if level == 0 else spot
	_arc(prop, aim, elapsed, 2.3, duration, false)
	if level == 0:
		prop.global_basis = _suit_prop(cog, 0.0, 0.0, 0.0)
	elif level == 1:
		prop.global_basis = _suit_prop(cog, 63.43, -90.0, 63.43)
		prop.scale = Vector3.ONE * 0.7
	elif level == 5:
		prop.global_basis = _suit_prop(cog, 0.0, 90.0, 0.0)


func _fly_cake(pie: Node3D, marks: Array, elapsed: float) -> void:
	# The tiers leave the cake on the first frame. Remember that split, or the
	# next frame treats the empty cake as a model with no parts and the tiers
	# are never freed.
	if not pie.has_meta("cake_flight"):
		pie.set_meta("cake_flight", _cake_flight(pie, marks.size()))
	var flight: Array = pie.get_meta("cake_flight")
	for index in mini(marks.size(), flight.size()):
		var mark: Dictionary = marks[index]
		var cog := _node3d(mark.get("cog"))
		var missed := not bool(mark.get("hit", false))
		var group: Array = flight[index]
		for item in group:
			var piece := _node3d(item)
			if piece != null:
				_fly(piece, cog, _HEIGHT if not missed else _HEIGHT * 1.3, elapsed, 2.7, 0.3 if not missed else 0.45, missed, missed)


func _cake_flight(pie: Node3D, count: int) -> Array:
	var flight: Array = []
	var parts := _cake_parts(pie)
	if parts.is_empty():
		var copies: Array[Node3D] = [pie]
		for index in range(1, count):
			copies.append(_make("wedding-cake"))
		for copy in copies:
			flight.append([copy])
		return flight
	var groups := _cake_groups(parts, count)
	for group in groups:
		var flying: Array = []
		for item in group:
			var piece := _node3d(item)
			if piece == null:
				continue
			# reparentCakePart moves a tier onto the battle. removeProps deletes
			# it with the other spawned props, so it has to be tracked there.
			if not _spawned.has(piece):
				_spawned.append(piece)
			flying.append(piece)
		flight.append(flying)
	return flight


func _hide_cake_hits(pie: Node3D, marks: Array) -> void:
	if not pie.has_meta("cake_flight"):
		return
	var flight: Array = pie.get_meta("cake_flight")
	for index in mini(marks.size(), flight.size()):
		if not bool((marks[index] as Dictionary).get("hit", false)):
			continue
		var group: Array = flight[index]
		for item in group:
			var piece := _node3d(item)
			if piece != null:
				piece.visible = false


func _cake_parts(pie: Node3D) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for part_name in ["cake1", "cake2", "cake3", "caketop"]:
		var part := pie.find_child(part_name, true, false)
		if part is Node3D:
			found.append(part as Node3D)
	return found


func _cake_groups(parts: Array[Node3D], count: int) -> Array:
	if count <= 1 or parts.size() < 4:
		return [parts]
	if count == 2:
		return [[parts[0], parts[1]], [parts[2], parts[3]]]
	if count == 3:
		return [[parts[0], parts[1]], [parts[2]], [parts[3]]]
	return [[parts[0]], [parts[1]], [parts[2]], [parts[3]]]


func _arc(prop: Node3D, target: Vector3, elapsed: float, leave: float, duration: float, miss: bool) -> void:
	if not prop.has_meta("from"):
		var at := prop.global_position
		var grown := prop.scale
		prop.reparent(self)
		prop.global_position = at
		prop.scale = grown
		prop.set_meta("from", at)
		prop.set_meta("grown", grown)
	var start: Vector3 = prop.get_meta("from")
	var finish := target
	if miss:
		finish = start + (target - start) * 1.5
	var flight := maxf(duration, 0.05)
	var flown := clampf((elapsed - leave) / flight, 0.0, 1.0)
	var time := flown * flight
	var velocity := (finish.y - start.y - 0.5 * -32.144 * flight * flight) / flight
	var pos := start.lerp(finish, flown)
	pos.y = start.y + velocity * time + 0.5 * -32.144 * time * time
	prop.global_position = pos
	if miss and flown > 0.7:
		var grown: Vector3 = prop.get_meta("grown") if prop.has_meta("grown") else Vector3.ONE
		prop.scale = grown * maxf(1.0 - (flown - 0.7) / 0.3, 0.01)


func _drop_hop(age: float) -> float:
	if age <= 0.0:
		return 0.0
	if age < 0.15:
		return sin(age / 0.15 * PI) * 0.5
	if age < 0.3:
		return sin((age - 0.15) / 0.15 * PI) * 0.2
	return 0.0


func _forward(cog: Node3D) -> Vector3:
	# A Toon's model is still Panda's Z-up, so its Y points ahead.
	var forward := cog.global_transform.basis.y if cog is ToonActor else -cog.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.01:
		return Vector3(0.0, 0.0, -1.0)
	return forward.normalized()


## look_at would lay a Toon flat on the ground. See _forward.
func _face_toon(actor: ToonActor, spot: Vector3) -> void:
	var way := spot - actor.global_position
	way.y = 0.0
	if way.length_squared() > 0.25:
		actor.global_basis = actor.global_basis.rotated(Vector3.UP, _forward(actor).signed_angle_to(way, Vector3.UP))


## A street cog's basis is Y-up. Gag meshes are Panda Z-up, so local Z has to
## be world up and local Y has to be the direction the cog is facing.
func _upright(host: Node3D) -> Basis:
	var ahead := _forward(host)
	# Right-handed. UP x ahead mirrors the basis, and setting scale on a
	# mirrored node turns it upside down and backwards.
	var right := ahead.cross(Vector3.UP)
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	return Basis(right, ahead, Vector3.UP)


## placeTrap parents the prop to the suit, so heading is the cog's forward.
func _suit_prop(cog: Node3D, heading: float, pitch: float, roll: float) -> Basis:
	return _upright(cog) * _panda_hpr(heading, pitch, roll)


func _trap_hpr(level: int) -> Vector3:
	if level == 1:
		return Vector3(0.0, 270.0, 0.0)
	if level == 2:
		return Vector3(94.0, 0.0, 0.0)
	if level == 5:
		return Vector3(0.0, 90.0, 0.0)
	return Vector3.ZERO


func _rake_offset(cog: Node3D) -> float:
	return float(_RAKE_OFFSET.get(String(cog.get("cog_code")), 0.0))


## MovieLure steps on the rake. Pitch 270 lies flat, 180 stands it up.
func _rake_pitch(age: float) -> float:
	if age < 0.5:
		return 270.0
	if age < 0.6:
		return lerpf(270.0, 180.0, (age - 0.5) / 0.1)
	if age < 1.3:
		return 180.0
	if age < 1.7:
		return lerpf(180.0, 270.0, (age - 1.3) / 0.4)
	age -= 1.7
	if age < 0.15:
		return lerpf(270.0, 120.0, age / 0.15)
	age -= 0.15
	if age < 0.05:
		return lerpf(120.0, 270.0, age / 0.05)
	age -= 0.05
	if age < 0.15:
		return lerpf(270.0, 100.0, age / 0.15)
	age -= 0.15
	if age < 0.05:
		return lerpf(100.0, 270.0, age / 0.05)
	return 270.0


## MovieLure.reachPos subtracts 2.6 from battle Y. Battle +Y points at the cogs,
## so the step toward the toons is the opposite of _battle_basis.forward.
func _toward_toons(cog: Node3D) -> Vector3:
	var host := get_parent()
	if host != null and host.has_method("_battle_basis"):
		var fight: Variant = host.get("_fight")
		if fight is Dictionary and not (fight as Dictionary).is_empty():
			var axes: Dictionary = host.call("_battle_basis", fight)
			var forward: Vector3 = axes["forward"]
			forward.y = 0.0
			if forward.length_squared() > 0.0001:
				return -forward.normalized()
	return _forward(cog)


## SUIT_LURE_DOLLAR_DISTANCE is 5.1 in the suit's space, and suit.setScale
## multiplies it. That scale is baked onto the body child, so an unscaled 5.1
## sits on a large cog and the bill's arc passes over its head.
func _place_dollar(bill: Node3D, cog: Node3D) -> void:
	bill.reparent(self)
	bill.global_basis = _upright(cog)
	bill.scale = Vector3.ONE
	bill.global_position = cog.global_position + _forward(cog) * _dollar_reach(cog)


func _dollar_reach(cog: Node3D) -> float:
	var worn := cog.scale.x
	var suit := cog.get_node_or_null("Suit") as Node3D
	if suit == null:
		return 5.1 * worn
	for child in suit.get_children():
		if child is Node3D:
			worn *= (child as Node3D).transform.basis.x.length()
			break
	return 5.1 * worn


## MovieThrow pitches every child (0, -90, 0) so the pie face rides on lookAt's +Y.
func _face_flight(prop: Node3D, target: Vector3) -> void:
	var dir := target - prop.global_position
	if dir.length_squared() < 0.0001:
		return
	dir = dir.normalized()
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.98:
		up = Vector3.RIGHT
	var side := up.cross(dir).normalized()
	up = dir.cross(side).normalized()
	var kept := prop.scale
	prop.global_basis = Basis(side, dir, up)
	prop.scale = kept
	if prop.has_meta("flight_pose"):
		return
	prop.set_meta("flight_pose", true)
	for child in prop.get_children():
		var node := child as Node3D
		if node == null:
			continue
		var child_scale := node.scale
		node.basis = _panda_hpr(0.0, -90.0, 0.0)
		node.scale = child_scale


## MovieSquirt starts the stream at the nozzle, the bottle mouth, the hose, or the head.
func _squirt_from(actor: Node3D, prop: Node3D, level: int) -> Vector3:
	if level == 1:
		var head := _joint(actor, "def_head")
		if head == null:
			head = _joint(actor, "joint_head")
		if head != null:
			return actor.to_global(actor.to_local(head.global_position) + Vector3(0.0, 0.3, -0.2))
	var joint_name := ""
	var nudge := Vector3.ZERO
	if level == 2:
		joint_name = "joint_nozzle"
	elif level == 3:
		joint_name = "joint_toSpray"
		nudge = Vector3(0.0, -0.4, 0.0)
	elif level == 4:
		joint_name = "joint_water_stream"
		nudge = Vector3(0.0, -0.55, 0.0)
	if joint_name != "":
		var joint := _joint(prop, joint_name)
		if joint != null:
			return actor.to_global(actor.to_local(joint.global_position) + nudge)
	return prop.global_position


func _first_victim(victims: Array, actor_of: Callable) -> ToonActor:
	for item in victims:
		if item is Dictionary:
			var actor: ToonActor = actor_of.call(int((item as Dictionary).get("id", 0)))
			if actor != null:
				return actor
	return null


func _fly(prop: Node3D, aim: Node3D, height: float, elapsed: float, leave: float, flight: float, miss: bool, shrink: bool = false) -> void:
	if not prop.has_meta("from"):
		var at := prop.global_position
		var kept := prop.scale
		prop.reparent(self)
		prop.global_position = at
		prop.scale = kept
		prop.set_meta("from", at)
		prop.set_meta("rest", kept)
	if aim == null:
		return
	var start: Vector3 = prop.get_meta("from")
	var target := aim.global_position + Vector3(0.0, height, 0.0)
	if miss:
		target = start + (target - start) * 1.5
	var flown := clampf((elapsed - leave) / maxf(flight, 0.05), 0.0, 1.0)
	prop.global_position = start.lerp(target, flown)
	# MovieThrow.__propPreflight. lookAt aims local +Y, and the pie face is pitched onto that axis.
	_face_flight(prop, target)
	if shrink:
		var faded := 0.0 if flown < 0.7 else (flown - 0.7) / 0.3
		var rest: Vector3 = prop.get_meta("rest", Vector3.ONE)
		prop.scale = rest * maxf(1.0 - faded, 0.01)


func _run(length: float, still: Callable, step: Callable) -> void:
	var elapsed := 0.0
	var began := Time.get_ticks_usec()
	while elapsed < length:
		if not still.call():
			return
		# A chorus clock owns the camera. Each toon's clip would otherwise snap it back.
		if not _chording:
			_aim_time = elapsed
		step.call(elapsed)
		await get_tree().process_frame
		if not is_inside_tree():
			return
		elapsed = _keep_time(elapsed, began)
	if still.call():
		step.call(length)


## Godot shortens the step after a long hitch, but a sound that is playing does
## not wait. Catch up, or the rest of the movie stays behind its own sounds.
func _keep_time(clock: float, began: int) -> float:
	var next := clock + get_process_delta_time()
	var real := float(Time.get_ticks_usec() - began) / 1000000.0
	return real if real - next > 0.08 else next


## MovieUtil.getToonTeleportOutInterval. The street calls this the moment Run is accepted.
func run_away(actor: ToonActor) -> void:
	await _run_out(actor, func() -> bool: return is_inside_tree())


func _run_out(actor: ToonActor, still: Callable) -> void:
	if actor == null:
		await _wait(3.3, still)
		return
	var portal := _PORTAL.new() as Node3D
	portal.name = "TeleportPortal"
	portal.call("setup", _PORTAL.worn_by(actor))
	var hand := actor.find_child("def_joint_right_hold", true, false) as Node3D
	if hand == null:
		actor.add_child(portal)
	else:
		hand.add_child(portal)
	portal.transform = Transform3D.IDENTITY
	portal.call("pose_at", 0.0)
	actor.set_look_enabled(false)
	var shadow := actor.find_child("drop_shadow", true, false) as Node3D
	if shadow != null:
		shadow.visible = false
	var sounded := false
	var dropped := false
	var elapsed := 0.0
	while elapsed < 3.3 and still.call():
		actor.set_hole_clip(true, actor.global_position.y)
		actor.pose_action("teleport", elapsed)
		portal.call("pose_at", elapsed)
		if elapsed >= 0.5 and not sounded:
			sounded = true
			_run_sound()
		if elapsed >= 1.708 and not dropped:
			dropped = true
			portal.reparent(actor, false)
			portal.transform = Transform3D.IDENTITY
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	if is_instance_valid(portal):
		portal.queue_free()
	if not is_instance_valid(actor):
		return
	actor.set_hole_clip(false, 0.0)
	if not still.call():
		return
	actor.visible = false
	actor.set_meta("ran_home", true)


func _run_sound() -> void:
	var stream := load("res://assets/audio/sfx/AV_teleport.ogg") as AudioStream
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _wait(length: float, still: Callable) -> void:
	await _run(length, still, func(_elapsed: float) -> void:
		pass)


func _begin_camera(lead: Dictionary, actor: ToonActor, marks: Array) -> void:
	var kind := String(lead.get("kind", ""))
	var track := int(lead.get("track", -1))
	var level := int(lead.get("level", 0))
	var many := marks.size() > 1
	var the_seed := absi(int(lead.get("toon", 1)) * 13 + int(lead.get("cog", 1)) * 17 + track * 19 + level * 23 + int(lead.get("hp", 0)))
	_aiming = true
	_aim_time = 0.0
	_aim_actor = actor
	_aim_cog = _first_cog(marks)
	_scoring = kind == "score"
	_reviewing = kind == "review"
	_aim_flip = 1.0 if the_seed % 2 == 0 else -1.0
	_aim_open = 3.0
	_aim_open_name = "group_low"
	_aim_close_name = "group_low"
	_aim_open_on = "battle"
	_aim_close_on = "battle"
	if kind == "pet" or kind == "call":
		_aim_open = _PET_IN
		_aim_open_name = "toon_group"
		_aim_close_name = "toon_group"
		return
	if kind == "denied":
		_assign_shot(true, "clerk_form", "cog")
		_assign_shot(false, "clerk_form", "cog")
		return
	if kind == "mulligan":
		_assign_shot(true, "tee", "battle")
		_assign_shot(false, "tee", "battle")
		return
	if kind == "upgraded":
		_assign_shot(true, "bench", "battle")
		_assign_shot(false, "bench", "battle")
		return
	if kind == "dig":
		_assign_shot(true, "cog_row", "battle")
		_assign_shot(false, "cog_row", "battle")
		return
	if kind == "ball_in":
		_assign_shot(true, "tee", "battle")
		_assign_shot(false, "tee", "battle")
		return
	if kind == "wreck":
		var shot := "cog_row" if (lead.get("victims", []) as Array).is_empty() else "ball_toons"
		_assign_shot(true, shot, "battle")
		_assign_shot(false, shot, "battle")
		return
	if kind in _CROWD.KINDS:
		var shot := "ball_toons" if kind == "verdict" else "cog_row"
		_assign_shot(true, "tee" if kind == "wind_up" else shot, "battle")
		_assign_shot(false, "ball_toons" if kind == "review" else shot, "battle")
		if kind == "review":
			_aim_open = _CROWD.STUCK_AT - 0.35
		return
	if kind in _NIGHT.KINDS:
		var shot := "tee" if kind == "lights_out" else ("past_due" if kind == "past_due" else "cog_row")
		_assign_shot(true, shot, "battle")
		_assign_shot(false, "past_due" if kind == "bill" else shot, "battle")
		if kind == "bill":
			_aim_open = _NIGHT.STUCK_AT - 0.5
		return
	if kind in _SNAP.KINDS:
		var shot := "snowed" if kind == "blizzard" else ("tee" if kind == "cold_snap" else "cog_row")
		_assign_shot(true, "cog_row" if kind == "blizzard" else shot, "battle")
		_assign_shot(false, shot, "battle")
		if kind == "blizzard":
			_aim_open = _SNAP.HIT_AT - 0.75
		return
	if kind in _WET.KINDS:
		var shot := "felled" if kind in ["run_bath", "cold_shower"] else ("tee" if kind in ["leak", "washed_up"] else "cog_row")
		_assign_shot(true, shot, "battle")
		_assign_shot(false, "snowed" if kind == "cold_shower" else shot, "battle")
		if kind == "cold_shower":
			_aim_open = _WET.POURS_AT - 0.5
		return
	if kind in _DUST.KINDS:
		_assign_shot(true, "depot" if kind in ["dust_up", "achoo", "spring_clean"] else "tee", "battle")
		_assign_shot(false, "snowed" if kind == "clean_sweep" else ("depot" if kind == "achoo" else "tee"), "battle")
		if kind == "clean_sweep":
			_aim_open = _DUST.CLEANS_AT - 0.1
		return
	if kind in _LOCK.KINDS:
		# First him, and then what hangs over everybody.
		_assign_shot(true, "depot", "battle")
		_assign_shot(false, "depot" if kind == "lost_keys" else "locks", "battle")
		_aim_open = (_LOCK.BOLTS_AT if kind == "dead_bolt" else _LOCK.LOCKS_AT) - 0.25
		return
	if kind in _HEAT.KINDS:
		_assign_shot(true, "cog_row" if kind in ["heat_up", "crack_up", "let_off"] else "tee", "battle")
		_assign_shot(false, "snowed" if kind == "let_off" else ("tee" if kind == "pipe_burst" else "cog_row"), "battle")
		if kind == "let_off":
			_aim_open = _HEAT.BLOWS_AT - 0.35
		return
	if kind in _MANAGE.KINDS:
		var shot := "cog_row" if kind == "memo" else ("tee" if kind == "cuts" else "felled")
		_assign_shot(true, shot, "battle")
		_assign_shot(false, shot, "battle")
		return
	if kind in _THINK.KINDS:
		match kind:
			"called", "mind_read":
				_assign_shot(true, "thinker", "battle")
				_assign_shot(false, "thoughts", "battle")
				_aim_open = (_THINK.CALLED_AT if kind == "called" else _THINK.CLOUDS_AT) - 0.4
			"lightning":
				_assign_shot(true, "thinker", "battle")
				_assign_shot(false, "thoughts", "battle")
				_aim_open = _THINK.STRUCK_AT - 1.0
			_:
				_assign_shot(true, "thinker", "battle")
				_assign_shot(false, "thinker", "battle")
		return
	if kind == "burst":
		_assign_shot(true, "tee", "battle")
		_assign_shot(false, "burst", "battle")
		_aim_open = _SPOT.BURST_AT - 0.1
		return
	if kind in _BEAT.KINDS:
		var shot := "ball_toons" if kind == "loud" else ("tee" if kind == "double" else "cog_row")
		_assign_shot(true, shot, "battle")
		_assign_shot(false, shot, "battle")
		return
	if kind == "savings":
		_assign_shot(true, "cog_row", "battle")
		_assign_shot(false, "cog_row", "battle")
		return
	if kind == "prototype":
		_aim_open = 1.6
		_assign_shot(true, "gadget_self", "toon")
		_assign_shot(false, "toon_group" if level == _LAB.OVERCLOCK else "gadget_hit", "toon")
		return
	if kind == "cog":
		_aim_open = 2.8
		_aim_open_name = "throw_close"
		_aim_open_on = "cog"
		_aim_close_name = "three_left"
		_aim_close_on = "toon"
		return
	if track == 0:
		if level >= 6:
			_aim_open = 9.0
			return
		_aim_open = 2.8
		_aim_open_name = "toon_group"
		_aim_close_name = "toon_group"
		return
	if track == 1 or track == 2:
		if track == 2 and _train_trap():
			_aim_close_name = "behind_high_right"
			_aim_close_on = "toon"
		return
	if track == 3:
		_aim_open = 5.0 if level >= 6 else 3.1
		if many:
			_aim_open_name = "group_low" if the_seed % 2 == 0 else "suit_behind"
			_aim_close_name = "suit_behind" if the_seed % 2 == 0 else "group_low"
			return
		var sound_open: Array[String] = []
		sound_open.assign(["three_wide", "group_low", "suit_behind"] if level >= 6 else ["three_right", "group_low", "suit_behind"])
		_assign_shot(true, sound_open[the_seed % sound_open.size()], "toon")
		var sound_close: Array[String] = ["throw_close", "three_left", "group_low", "suit_behind"]
		_assign_shot(false, sound_close[(the_seed / 5) % sound_close.size()], "cog")
		return
	if many:
		_aim_open_name = "group_low" if the_seed % 2 == 0 else "suit_behind"
		_aim_close_name = "suit_behind" if the_seed % 2 == 0 else "group_low"
		return
	var opens: Array[String] = ["throw_close", "three_right", "behind", "group_low", "suit_behind"]
	_assign_shot(true, opens[the_seed % opens.size()], "toon")
	var closes: Array[String] = ["throw_close", "three_left", "group_low", "suit_behind"]
	_assign_shot(false, closes[(the_seed / 5) % closes.size()], "cog")


func _assign_shot(opening: bool, the_name: String, actor_on: String) -> void:
	var shot: Dictionary = _SHOTS.get(the_name, {})
	var on := actor_on if bool(shot.get("rel", false)) else "battle"
	if opening:
		_aim_open_name = the_name
		_aim_open_on = on
	else:
		_aim_close_name = the_name
		_aim_close_on = on


func _train_trap() -> bool:
	for key in _traps.keys():
		var record: Dictionary = _traps[key]
		if int(record.get("level", -1)) >= 6:
			return true
	return false


static func _squirt_when(level: int) -> Dictionary:
	# MovieSquirt starts the spray on a frame of the toon clip. Clips are 24fps.
	if level == 1:
		return {"clip": "spit", "spray": 82.0 / 24.0, "hold": 0.2, "dodge": 82.0 / 24.0 - 0.5, "sound": 1.7}
	if level == 2:
		return {"clip": "water-gun", "spray": 48.0 / 24.0, "hold": 0.4, "dodge": 1.1, "sound": 1.8}
	if level == 3:
		var spray := 53.0 / 24.0 + 0.05
		return {"clip": "hold-bottle", "spray": spray, "hold": 0.2, "dodge": maxf(spray + 0.1 - 0.7, 0.0), "sound": spray - 0.1}
	return {"clip": "firehose", "spray": 2.8, "hold": 2.0, "dodge": 2.1, "sound": 2.8}


func _shadow() -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.0, 1.0)
	mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.0, 0.0, 0.0, 0.45)
	mesh.material_override = mat
	mesh.visible = false
	mesh.set_meta("gag_owner", _make_owner)
	add_child(mesh)
	_spawned.append(mesh)
	return mesh


## MovieDrop.posObject. Small drops sit at shoulder height. The clip itself falls.
func _drop_root(cog: Node3D, level: int, missed: bool) -> Vector3:
	var rest := cog.global_position
	if missed and level >= 3:
		rest += _forward(cog) * 5.0
	var lift := 0.0
	if level <= 1:
		lift += 0.75
	if level < 3 and not missed:
		var body := "c"
		if "body" in cog:
			body = String(cog.body)
		var shoulder := 2.505
		if body == "a":
			shoulder = 3.32
		elif body == "b":
			shoulder = 3.435
		lift += shoulder * cog.scale.y
	rest.y += lift
	return rest


func _prop_frames(clip_name: String) -> int:
	return int(_prop_source(clip_name).get("frames", 0))


## Play a BattleProps actor channel. Joints carry the drop and the splat.
## A few props, the peel and the hose, move their vertices instead.
func _pose_prop(prop: Node3D, clip_name: String, elapsed: float) -> void:
	if prop == null or clip_name == "":
		return
	var bank: Dictionary = prop.get_meta("prop_bank", {}) if prop.has_meta("prop_bank") else {}
	if String(bank.get("clip", "")) != clip_name:
		bank = _bind_prop(prop, clip_name)
		prop.set_meta("prop_bank", bank)
	var frames := int(bank.get("frames", 0))
	if frames <= 1:
		return
	var time := clampf(elapsed * 24.0, 0.0, float(frames - 1))
	if prop.has_meta("repainted"):
		_GAG_PAINT.pose(prop, time)
	var frame := mini(int(time), frames - 1)
	var following := mini(frame + 1, frames - 1)
	var blend := 0.0 if following == frame else time - float(frame)
	for item in bank.get("joints", []):
		var record: Dictionary = item
		var node := record.get("node") as Node3D
		if node == null or not is_instance_valid(node):
			continue
		node.transform = _blend_prop_joint(record["frames"] as Array, frame, following, blend)
	for item in bank.get("meshes", []):
		var record: Dictionary = item
		var instance := record.get("instance") as MeshInstance3D
		if instance == null or not is_instance_valid(instance):
			continue
		_use_prop_pose(record, instance)
		var posed := _prop_blend_mesh(record, frame, following)
		var amount := 0.0
		if posed != null:
			if instance.mesh != posed:
				instance.mesh = posed
			amount = 0.0 if following == frame else blend
		for mat in record.get("pose_materials", []):
			if mat is ShaderMaterial:
				(mat as ShaderMaterial).set_shader_parameter("pose_blend", amount)


func _bind_prop(prop: Node3D, clip_name: String) -> Dictionary:
	var source := _prop_source(clip_name)
	var bank := {"clip": clip_name, "frames": int(source.get("frames", 0)), "joints": [], "meshes": []}
	for item in source.get("joints", []):
		var record: Dictionary = item
		var node := prop.find_child(String(record.get("name", "")), true, false) as Node3D
		if node == null:
			continue
		bank["joints"].append({"node": node, "frames": record["frames"]})
	# A repainted gag bends its own skin.
	for item in ([] if prop.has_meta("repainted") else source.get("meshes", [])):
		var record: Dictionary = item
		var mesh := _mesh_under(prop, String(record.get("parent", "")))
		if mesh == null:
			continue
		bank["meshes"].append({
			"instance": mesh,
			"original": mesh.mesh,
			"surfaces": record["surfaces"],
			"bytes": record["bytes"],
		})
	return bank


func _mesh_under(prop: Node, parent_name: String) -> MeshInstance3D:
	var parent := prop.find_child(parent_name, true, false)
	if parent == null:
		return null
	for child in parent.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh != null:
			return child as MeshInstance3D
	if parent is MeshInstance3D and (parent as MeshInstance3D).mesh != null:
		return parent as MeshInstance3D
	return null


func _prop_source(clip_name: String) -> Dictionary:
	if _prop_sources.has(clip_name):
		return _prop_sources[clip_name]
	var parsed := _parse_prop(_PROPS + clip_name + ".walk")
	_prop_sources[clip_name] = parsed
	return parsed


func _parse_prop(path: String) -> Dictionary:
	var empty := {"frames": 0, "joints": [], "meshes": []}
	if not FileAccess.file_exists(path):
		return empty
	var bytes := _PACKED.bytes_of(path)
	if bytes.size() < 16 or bytes.slice(0, 6).get_string_from_ascii() != "TWALK3":
		return empty
	var at := 8
	var frame_count := bytes.decode_u32(at)
	at += 4
	var node_count := bytes.decode_u32(at)
	at += 4
	var meshes: Array = []
	for _node_index in node_count:
		var name_len := bytes.decode_u16(at)
		at += 2
		var parent_name := bytes.slice(at, at + name_len).get_string_from_utf8()
		at += name_len
		var surface_count := bytes.decode_u32(at)
		at += 4
		var surfaces: Array = []
		for _surface_index in surface_count:
			var vertex_count := bytes.decode_u32(at)
			at += 4
			var has_uv := bytes.decode_u8(at)
			at += 1
			var uvs := PackedVector2Array()
			if has_uv != 0:
				uvs.resize(vertex_count)
				for index in vertex_count:
					var u := bytes.decode_float(at)
					at += 4
					var v := bytes.decode_float(at)
					at += 4
					uvs[index] = Vector2(u, v)
			var base := at
			at += frame_count * vertex_count * 12
			surfaces.append({"uv": uvs, "verts": vertex_count, "base": base})
		meshes.append({"parent": parent_name, "surfaces": surfaces, "bytes": bytes})
	var joints: Array = []
	if at + 4 <= bytes.size():
		var joint_count := bytes.decode_u32(at)
		at += 4
		for _joint_index in joint_count:
			if at + 2 > bytes.size():
				break
			var name_len := bytes.decode_u16(at)
			at += 2
			var joint_name := bytes.slice(at, at + name_len).get_string_from_utf8()
			at += name_len
			at += 64
			var frames: Array = []
			frames.resize(frame_count)
			for frame in frame_count:
				var cells := PackedFloat32Array()
				cells.resize(16)
				for cell in 16:
					cells[cell] = bytes.decode_float(at)
					at += 4
				frames[frame] = cells
			joints.append({"name": joint_name, "frames": frames})
	return {"frames": frame_count, "joints": joints, "meshes": meshes}


## Rotation eases between the baked joints. A prop that is scaling away,
## such as a splat, keeps the straight mix so the size does not pop.
func _blend_prop_joint(frames: Array, frame: int, following: int, blend: float) -> Transform3D:
	var current: PackedFloat32Array = frames[frame]
	if blend <= 0.001 or following == frame:
		return _prop_matrix(current)
	var nxt: PackedFloat32Array = frames[following]
	var from := _prop_matrix(current)
	var to := _prop_matrix(nxt)
	var from_scale := from.basis.get_scale()
	var to_scale := to.basis.get_scale()
	if from_scale.length_squared() < 0.0004 or to_scale.length_squared() < 0.0004 or from.basis.determinant() <= 0.0001 or to.basis.determinant() <= 0.0001:
		return _prop_matrix(_blended_cells(frames, frame, following, blend))
	var mixed_scale := from_scale.lerp(to_scale, blend)
	var mixed := Basis(from.basis.get_rotation_quaternion()).slerp(Basis(to.basis.get_rotation_quaternion()), blend)
	return Transform3D(mixed.scaled(mixed_scale), from.origin.lerp(to.origin, blend))


func _blended_cells(frames: Array, frame: int, following: int, blend: float) -> PackedFloat32Array:
	var current: PackedFloat32Array = frames[frame]
	if blend <= 0.001 or following == frame:
		return current
	var nxt: PackedFloat32Array = frames[following]
	var mixed := PackedFloat32Array()
	mixed.resize(16)
	for index in 16:
		mixed[index] = lerpf(current[index], nxt[index], blend)
	return mixed


## Keep the scale in the basis. Orthonormalizing would flatten the anvil and the splat.
func _prop_matrix(cells: PackedFloat32Array) -> Transform3D:
	return Transform3D(Basis(
		Vector3(cells[0], cells[1], cells[2]),
		Vector3(cells[4], cells[5], cells[6]),
		Vector3(cells[8], cells[9], cells[10])
	), Vector3(cells[12], cells[13], cells[14]))


func _use_prop_pose(record: Dictionary, instance: MeshInstance3D) -> void:
	if record.has("pose_materials"):
		return
	var source := instance.mesh
	var materials: Array[ShaderMaterial] = []
	var count := source.get_surface_count() if source != null else 0
	for index in count:
		var found := instance.get_surface_override_material(index)
		if found == null and source != null:
			found = source.surface_get_material(index)
		var posed := _prop_pose_material(found)
		instance.set_surface_override_material(index, posed)
		materials.append(posed)
	record["pose_materials"] = materials


func _prop_pose_material(source: Material) -> ShaderMaterial:
	var posed := ShaderMaterial.new()
	posed.shader = _PROP_POSE
	var albedo := Color.WHITE
	var texture: Texture2D = null
	var scissor := 0.0
	if source is StandardMaterial3D:
		var standard := source as StandardMaterial3D
		albedo = standard.albedo_color
		texture = standard.albedo_texture
		if standard.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			scissor = standard.alpha_scissor_threshold
		elif standard.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			scissor = 0.5
	elif source is BaseMaterial3D:
		var basic := source as BaseMaterial3D
		albedo = basic.albedo_color
		texture = basic.albedo_texture
	posed.set_shader_parameter("albedo_color", albedo)
	posed.set_shader_parameter("use_albedo_texture", 1.0 if texture != null else 0.0)
	if texture != null:
		posed.set_shader_parameter("albedo_texture", texture)
	posed.set_shader_parameter("alpha_scissor", scissor)
	posed.set_shader_parameter("pose_blend", 0.0)
	return posed


func _prop_blend_mesh(record: Dictionary, frame: int, following: int) -> ArrayMesh:
	var cache: Dictionary = record.get("blend_meshes", {})
	var key := frame * 10000 + following
	var cached: ArrayMesh = cache.get(key) as ArrayMesh
	if cached != null and cached.get_surface_count() > 0:
		return cached
	var current := _build_prop_mesh(record, frame)
	var nxt := _build_prop_mesh(record, following)
	if current == null or nxt == null or current.get_surface_count() != nxt.get_surface_count():
		return null
	var mixed := ArrayMesh.new()
	var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	for index in current.get_surface_count():
		var left: Array = current.surface_get_arrays(index)
		var right: Array = nxt.surface_get_arrays(index)
		var positions: PackedVector3Array = left[Mesh.ARRAY_VERTEX]
		var next_positions: PackedVector3Array = right[Mesh.ARRAY_VERTEX]
		if positions.size() != next_positions.size() or positions.is_empty():
			return null
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = positions
		var normal_slot: Variant = left[Mesh.ARRAY_NORMAL]
		if normal_slot is PackedVector3Array:
			var normals: PackedVector3Array = normal_slot
			if normals.size() == positions.size():
				arrays[Mesh.ARRAY_NORMAL] = normals
		# A dollar or a magnet has no texture coordinates. The slot is null.
		var uv_slot: Variant = left[Mesh.ARRAY_TEX_UV]
		if uv_slot is PackedVector2Array:
			var uvs: PackedVector2Array = uv_slot
			if uvs.size() == positions.size():
				arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_CUSTOM0] = _prop_rgba(next_positions)
		var next_normal_slot: Variant = right[Mesh.ARRAY_NORMAL]
		if next_normal_slot is PackedVector3Array:
			var next_normals: PackedVector3Array = next_normal_slot
			if next_normals.size() == positions.size():
				arrays[Mesh.ARRAY_TANGENT] = _prop_tangents(next_normals)
		mixed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		mixed.surface_set_material(index, current.surface_get_material(index))
	cache[key] = mixed
	record["blend_meshes"] = cache
	return mixed


static func _prop_rgba(points: PackedVector3Array) -> PackedFloat32Array:
	var packed := PackedFloat32Array()
	packed.resize(points.size() * 4)
	var at := 0
	for point in points:
		packed[at] = point.x
		packed[at + 1] = point.y
		packed[at + 2] = point.z
		packed[at + 3] = 0.0
		at += 4
	return packed


static func _prop_tangents(normals: PackedVector3Array) -> PackedFloat32Array:
	var packed := PackedFloat32Array()
	packed.resize(normals.size() * 4)
	var at := 0
	for normal in normals:
		packed[at] = normal.x
		packed[at + 1] = normal.y
		packed[at + 2] = normal.z
		packed[at + 3] = 1.0
		at += 4
	return packed


func _build_prop_mesh(record: Dictionary, frame: int) -> ArrayMesh:
	var bytes: PackedByteArray = record["bytes"]
	var original: Mesh = record.get("original") as Mesh
	var mesh := ArrayMesh.new()
	var surfaces: Array = record["surfaces"]
	for surface_index in surfaces.size():
		var surface: Dictionary = surfaces[surface_index]
		var count := int(surface["verts"])
		var base := int(surface["base"]) + frame * count * 12
		var positions := PackedVector3Array()
		positions.resize(count)
		var at := base
		for index in count:
			positions[index] = Vector3(bytes.decode_float(at), bytes.decode_float(at + 4), bytes.decode_float(at + 8))
			at += 12
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = positions
		arrays[Mesh.ARRAY_NORMAL] = _face_normals(positions)
		var uv_slot: Variant = surface.get("uv", null)
		if uv_slot is PackedVector2Array:
			var uvs: PackedVector2Array = uv_slot
			if uvs.size() == count:
				arrays[Mesh.ARRAY_TEX_UV] = uvs
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		if original != null and surface_index < original.get_surface_count():
			mesh.surface_set_material(surface_index, original.surface_get_material(surface_index))
	return mesh


func _face_normals(positions: PackedVector3Array) -> PackedVector3Array:
	var normals := PackedVector3Array()
	normals.resize(positions.size())
	var index := 0
	while index + 2 < positions.size():
		var edge := (positions[index + 1] - positions[index]).cross(positions[index + 2] - positions[index])
		var normal := edge.normalized() if edge.length_squared() > 0.000001 else Vector3.UP
		normals[index] = normal
		normals[index + 1] = normal
		normals[index + 2] = normal
		index += 3
	return normals


func _prop_name(track: int, level: int) -> String:
	if track < 0 or track >= _GAGS.size():
		return "tart"
	var row: Array = _GAGS[track]
	if level < 0 or level >= row.size():
		return "tart"
	return String(row[level])


func _make(prop_name: String) -> Node3D:
	var the_wrap := Node3D.new()
	the_wrap.name = prop_name
	the_wrap.set_meta("gag_owner", _make_owner)
	add_child(the_wrap)
	_spawned.append(the_wrap)
	var repainted := _GAG_PAINT.make(prop_name)
	if repainted != null:
		the_wrap.add_child(repainted)
		the_wrap.set_meta("repainted", true)
		return the_wrap
	var path := _PROPS + prop_name + ".glb"
	if not ResourceLoader.exists(path):
		return the_wrap
	var packed := _AHEAD.take(path) as PackedScene
	if packed == null:
		return the_wrap
	var model := packed.instantiate()
	the_wrap.add_child(model)
	if prop_name == "rake-react":
		_paint_like(model, "rake")
	return the_wrap


## The rake left by the Cog came without its pictures. It is the same rake that was
## thrown, so it borrows that one's paint.
func _paint_like(model: Node, prop_name: String) -> void:
	var packed := load(_PROPS + prop_name + ".glb") as PackedScene
	if packed == null:
		return
	var other := packed.instantiate()
	var paints: Array[Material] = []
	for node: Node in other.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for surface: int in mesh.get_surface_count():
			paints.append(mesh.surface_get_material(surface))
	other.free()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var bare := node as MeshInstance3D
		for surface: int in mini(bare.mesh.get_surface_count(), paints.size()):
			bare.set_surface_override_material(surface, paints[surface])


func _instrument_seat(level: int) -> Dictionary:
	# MovieSound setInstrumentStats. The instrument shares the megaphone's right hand.
	match level:
		0:
			return {"pos": Vector3(-1.1, -1.4, 0.1), "hpr": Vector3(145.0, 0.0, 0.0)}
		1:
			return {"pos": Vector3(-1.2, -1.3, 0.1), "hpr": Vector3(145.0, 0.0, 85.0)}
		2:
			return {"pos": Vector3(-1.3, -1.4, 0.1), "hpr": Vector3(145.0, 0.0, 85.0)}
		3:
			return {"pos": Vector3(-1.0, -1.5, 0.2), "hpr": Vector3(145.0, 0.0, 85.0)}
		4:
			return {"pos": Vector3(-0.6, -0.9, 0.15), "hpr": Vector3(145.0, 0.0, 85.0)}
		5:
			return {"pos": Vector3(-0.8, -0.9, 0.2), "hpr": Vector3(145.0, 0.0, 0.0)}
		_:
			return {"pos": Vector3(-1.04, -1.17, 0.26), "hpr": Vector3(145.0, 0.0, 90.0)}


func _attack_rows(title: String, body: String, code: String) -> Array:
	var right := "joint_Rhold"
	var left := "joint_Lhold"
	var one := Vector3.ONE
	match title:
		"Pound Key!", "Hang Up!":
			return [
				_prop_row("phone", left, Vector3(0.23, 0.17, -0.11), Vector3(5.939, 2.763, -177.591), one, false),
				_prop_row("receiver", left, Vector3(0.23, 0.17, -0.11), Vector3(5.939, 2.763, -177.591), one, false),
			]
		"Shred!":
			return [
				_prop_row("shredder", left, Vector3(0.0, -0.12, -0.34), Vector3(-90.0, -53.77, 0.0), Vector3(4.81, 4.81, 4.81), false),
				_prop_row("shredder-paper", right, Vector3(0.59, -0.31, 0.81), Vector3(79.224, 32.576, -179.449), one, false),
			]
		"Fountain Pen!":
			return [_prop_row("pen", right, Vector3.ZERO, Vector3.ZERO, Vector3(1.5, 1.5, 1.5), false)]
		"Fill With Lead!":
			return [
				_prop_row("pencil", right, Vector3(-0.29, -0.33, -0.13), Vector3(160.565, -11.653, -169.244), one, false),
				_prop_row("sharpener", left, Vector3(0.0, 0.0, -0.03), Vector3.ZERO, one, false),
			]
		"Write Off!", "Rub Out!":
			return [
				_prop_row("pad", left, Vector3(-0.66, 0.81, -0.06), Vector3(14.93, -2.29, 180.0), one, false),
				_prop_row("pencil", right, Vector3(0.04, -0.38, -0.1), Vector3(-170.223, -3.762, -62.929), one, false),
			]
		"Rubber Stamp!":
			if body == "c":
				return [
					_prop_row("pad", left, Vector3(0.19, -0.55, -0.21), Vector3(-166.76, -4.001, -1.658), one, false),
					_prop_row("rubber-stamp", right, Vector3(-0.64, -0.08, 0.11), Vector3.ZERO, one, false),
				]
			return [
				_prop_row("pad", left, Vector3(-0.65, 0.83, -0.04), Vector3(5.625, 4.456, -165.125), one, false),
				_prop_row("rubber-stamp", right, Vector3(-0.64, -0.17, -0.03), Vector3.ZERO, one, false),
			]
		"Razzle Dazzle!":
			return [_prop_row("smile", right, Vector3(0.0, -0.42, -0.04), Vector3(105.715, 73.977, 65.932), Vector3(1.39, 1.39, 1.39), false)]
		"Tee Off!":
			var ball_x := 2.1
			if code == "tbc":
				ball_x = 4.1
			elif code == "m":
				ball_x = 3.2
			elif code == "rb":
				ball_x = 4.2
			return [
				_prop_row("golf-club", left, Vector3.ZERO, Vector3(63.097, 43.988, -18.435), Vector3(1.1, 1.1, 1.1), false),
				_prop_row("golf-ball", "Suit", Vector3(ball_x, 0.0, 0.1), Vector3.ZERO, Vector3(1.5, 1.5, 1.5), true),
			]
		"Rolodex!":
			if body == "b":
				return [_prop_row("rollodex", left, Vector3(0.12, 0.24, 0.01), Vector3(99.032, 5.973, -179.839), Vector3(0.91, 0.91, 0.91), false)]
			return [_prop_row("rollodex", left, Vector3(-0.51, -0.03, -0.1), Vector3(89.673, 2.166, 177.786), Vector3(1.2, 1.2, 1.2), false)]
		"Evil Eye!":
			var gaze := Vector3(-0.4, 3.65, 5.01)
			if code == "cr":
				gaze = Vector3(-0.46, 4.85, 5.28)
			elif code == "le":
				gaze = Vector3(-0.64, 4.45, 5.91)
			return [_prop_row("evil-eye", "Suit", gaze, Vector3(-155.0, -20.0, 0.0), Vector3(11.0, 11.0, 11.0), false)]
		"Watercooler!":
			return [_prop_row("watercooler", left, Vector3(0.48, 0.11, -0.92), Vector3(20.403, 33.158, 69.511), Vector3(1.15, 1.15, 1.15), false)]
		"Glower Power!":
			var eyes := Vector3(0.4, 3.8, 3.7)
			if code == "hh":
				eyes = Vector3(0.3, 4.3, 5.3)
			elif code == "tbc":
				eyes = Vector3(0.6, 4.5, 6.0)
			var knives: Array = []
			for _pair: int in 3:
				for side: float in [1.0, -1.0]:
					knives.append(_prop_row("dagger", "Suit", Vector3(eyes.x * side, eyes.y, eyes.z), Vector3.ZERO, Vector3(0.4, 0.4, 0.4), false))
			return knives
		"Audit!", "Calculate!", "Tabulate!":
			return [_prop_row("calculator", left, Vector3(0.35, 0.52, 0.03), Vector3(1.352, -6.518, -6.045), Vector3(1.0, 1.37, 1.31), false)]
		"Clip On Tie!":
			return [_prop_row("clip-on-tie", right, Vector3(0.66, 0.51, 0.28), Vector3(-69.652, -17.199, 67.96), one, true)]
		"Canned!":
			return [_prop_row("can", right, Vector3(-0.14, 0.15, 0.08), Vector3(-10.584, 11.945, -161.684), Vector3(6.0, 6.0, 6.0), true)]
		"Pink Slip!":
			return [_prop_row("pink-slip", right, Vector3(0.07, -0.06, -0.18), Vector3(-172.075, -26.715, -89.131), Vector3(8.0, 8.0, 8.0), true)]
		"Sacked!":
			return [_prop_row("sandbag", right, Vector3(0.51, -2.03, -0.73), Vector3(90.0, -24.98, 77.73), Vector3(0.65, 1.47, 1.28), true)]
		"Half Windsor!":
			return [_prop_row("half-windsor", right, Vector3(0.02, 0.88, 0.48), Vector3(99.0, -3.0, -108.2), Vector3(7.0, 7.0, 7.0), true)]
		"Play Hardball!":
			return [_prop_row("baseball", right, Vector3(0.04, 0.03, -0.31), Vector3(-1.152, 86.581, -76.784), Vector3(5.0, 5.0, 5.0), true)]
		"Power Tie!":
			return [_prop_row("power-tie", right, Vector3(1.16, 0.24, 0.63), Vector3(171.561, 1.745, -163.443), Vector3(3.5, 3.5, 3.5), true)]
		"Pick Pocket!":
			return [_prop_row("1dollar", right, Vector3(-0.01, 0.45, -0.25), Vector3(136.424, -46.434, -129.712), Vector3(1.41, 1.41, 1.41), false)]
		"Red Tape!":
			var tape_x := -0.24 if code == "tf" or code == "nc" else 0.24
			return [_prop_row("redtape", right, Vector3(tape_x, 0.09, -0.38), Vector3(-1.152, 86.581, -76.784), Vector3(0.9, 0.9, 0.24), true)]
		"Bounce Check!":
			return [_prop_row("bounced-check", right, Vector3.ZERO, Vector3(95.247, 79.025, 88.849), Vector3(8.5, 8.5, 8.5), true)]
		"Market Crash!":
			return [_prop_row("newspaper", right, Vector3(-0.07, 0.17, -0.13), Vector3(161.867, -33.149, -48.086), Vector3(3.0, 3.0, 3.0), true)]
		"Cheesed Off!":
			return [_prop_row("cheese", right, Vector3(0.0, 0.2, -0.45), Vector3(0.0, 90.0, 0.0), Vector3(1.5, 1.5, 1.5), true)]
		"Side Effects!":
			return [_prop_row("test-tube", right, Vector3.ZERO, Vector3.ZERO, Vector3(1.5, 1.5, 1.5), false)]
		"Bite!", "Chomp!", "Nibble!":
			return [_prop_row("teeth", right, Vector3(-0.05, 0.41, -0.54), Vector3(4.465, -3.563, 51.479), Vector3(3.0, 3.0, 3.0), true)]
		"Eviction Notice!", "Restraining Order!":
			return [_prop_row("shredder-paper", right, Vector3(-0.04, 0.15, -1.38), Vector3(10.584, -11.945, 18.316), one, true)]
		"Cigar Smoke!":
			return [_prop_row("cigar", right, Vector3.ZERO, Vector3.ZERO, one, false)]
		"Throw Book!":
			return [_prop_row("lawbook", right, Vector3.ZERO, Vector3.ZERO, one, true)]
		_:
			var held: Array = []
			for item in ProtoMoves.row(title).get("props", []):
				var row: Array = item
				held.append(_prop_row(row[0], row[1], row[2], row[3], row[4], row[5]))
			return held


func _prop_row(prop_name: String, joint_name: String, pos: Vector3, hpr: Vector3, grow: Vector3, thrown: bool) -> Dictionary:
	return {"prop": prop_name, "joint": joint_name, "pos": pos, "hpr": hpr, "grow": grow, "thrown": thrown}


func _hips(actor: Node) -> Node3D:
	var hips := _joint(actor, "def_joint_hips")
	if hips == null:
		hips = _joint(actor, "joint_hips")
	return hips


func _seat(prop: Node3D, host: Node, joint_name: String, pos: Vector3, hpr: Vector3, grow: Vector3) -> void:
	var joint: Node3D = null
	if joint_name == "Suit":
		joint = host.get_node_or_null("Suit") as Node3D
		if joint == null:
			joint = host as Node3D
	elif joint_name == "":
		joint = host as Node3D
	else:
		joint = _joint(host, joint_name)
	if joint == null:
		prop.reparent(host)
		return
	prop.reparent(joint, false)
	prop.position = pos
	prop.basis = _panda_hpr(hpr.x, hpr.y, hpr.z)
	if joint_name == "Suit" and prop.is_inside_tree():
		# These are placed from where the Cog stands: to his right, ahead of him and up.
		var body := host as Node3D
		var ahead := _forward(body).normalized()
		var side := ahead.cross(Vector3.UP)
		var grown := body.global_basis.get_scale().y
		if body is StreetCog:
			grown /= (body as StreetCog).suit_scale()
		prop.global_position = body.global_position + (side * pos.x + ahead * pos.y + Vector3.UP * pos.z) * grown
		prop.global_basis = Basis(side, ahead, Vector3.UP) * _panda_hpr(hpr.x, hpr.y, hpr.z)
	prop.scale = Vector3(0.01, 0.01, 0.01)
	prop.set_meta("grow", grow)


## Panda setHpr: heading about Z, then pitch about X, then roll about Y.
## Godot applies the left quaternion first, so the product is heading, pitch, roll.
func _panda_hpr(heading: float, pitch: float, roll: float) -> Basis:
	var turn := Quaternion(Vector3(0, 0, 1), deg_to_rad(heading))
	var tilt := Quaternion(Vector3(1, 0, 0), deg_to_rad(pitch))
	var twist := Quaternion(Vector3(0, 1, 0), deg_to_rad(roll))
	return Basis(turn * tilt * twist)


func _hand(prop: Node3D, actor: Node3D, joint_name: String) -> void:
	var joint := _joint(actor, joint_name)
	if joint == null:
		prop.reparent(actor)
		prop.position = Vector3(0.2, 1.4, 0.4)
	else:
		prop.reparent(joint, false)
		prop.transform = Transform3D.IDENTITY
	prop.scale = Vector3(0.01, 0.01, 0.01)


func _on_joint(prop: Node3D, host: Node, joint_name: String, pose_name: String) -> void:
	var joint := _joint(host, joint_name)
	if joint == null:
		prop.reparent(host)
		return
	prop.reparent(joint, false)
	prop.transform = _pose(pose_name)
	prop.scale = Vector3.ONE


func _pose(pose_name: String) -> Transform3D:
	var data: Variant = _attach.get(pose_name, {})
	if not data is Dictionary:
		return Transform3D.IDENTITY
	var record: Dictionary = data
	var origin: Array = record.get("origin", [0, 0, 0])
	var x: Array = record.get("x", [1, 0, 0])
	var y: Array = record.get("y", [0, 1, 0])
	var z: Array = record.get("z", [0, 0, 1])
	if origin.size() < 3 or x.size() < 3 or y.size() < 3 or z.size() < 3:
		return Transform3D.IDENTITY
	return Transform3D(Basis(
		Vector3(float(x[0]), float(x[1]), float(x[2])),
		Vector3(float(y[0]), float(y[1]), float(y[2])),
		Vector3(float(z[0]), float(z[1]), float(z[2]))
	), Vector3(float(origin[0]), float(origin[1]), float(origin[2])))


func _joint(host: Node, joint_name: String) -> Node3D:
	if host == null:
		return null
	return host.find_child(joint_name, true, false) as Node3D


func _spray(spray: Node3D, from_world: Vector3, to_world: Vector3, level: int) -> void:
	var dir := to_world - from_world
	var distance := dir.length()
	if distance < 0.05:
		spray.visible = false
		return
	spray.reparent(self)
	# The stream runs along local +Y, from the nozzle toward the cog.
	# The basis has to stay right-handed. A mirrored one flips +Y when scaled,
	# and the water shoots back at the toon.
	var forward := dir / distance
	var up := Vector3.UP
	if absf(forward.dot(up)) > 0.98:
		up = Vector3.FORWARD
	var right := forward.cross(up).normalized()
	up = right.cross(forward).normalized()
	spray.global_basis = Basis(right, forward, up)
	spray.global_position = from_world
	var reach := distance / _SPRAY_LEN
	var thick := _SPRAY_SCALE[clampi(level, 0, _SPRAY_SCALE.size() - 1)]
	spray.scale = Vector3(reach * thick, reach, reach * thick)


func _face_camera(node: Node3D) -> void:
	if node == null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# setBillboardPointWorld. The splat card lies in local XZ, front toward local -Y, up local +Z.
	var to_cam := camera.global_position - node.global_position
	if to_cam.length_squared() < 0.0001:
		return
	to_cam = to_cam.normalized()
	var up := Vector3.UP
	if absf(to_cam.dot(up)) > 0.98:
		up = Vector3.FORWARD
	var right := up.cross(to_cam).normalized()
	var kept := node.scale
	node.global_basis = Basis(right, -to_cam, right.cross(-to_cam).normalized())
	node.scale = kept


func _tint(node: Node, color: Color, textured := false) -> void:
	if node.has_meta("repainted"):
		_GAG_PAINT.tint(node, color)
		return
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := child as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		var tint := StandardMaterial3D.new()
		tint.albedo_color = color
		tint.cull_mode = BaseMaterial3D.CULL_DISABLED
		if textured:
			var source := mesh_node.get_active_material(0)
			if source is StandardMaterial3D:
				tint.albedo_texture = (source as StandardMaterial3D).albedo_texture
			# splat-mod is an alpha-mask card. setColor tints it; it does not replace the graphic.
			tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			tint.alpha_scissor_threshold = 0.5
			tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mesh_node.material_override = tint


func _live(node: Variant) -> bool:
	return node != null and is_instance_valid(node)


## A freed cog is not null. Assigning it to a Node3D runs `is` and crashes.
func _node3d(value: Variant) -> Node3D:
	if _live(value) and value is Node3D:
		return value
	return null


func _first_cog(marks: Array) -> Node3D:
	for mark in marks:
		var cog: Variant = (mark as Dictionary).get("cog")
		if _live(cog) and cog is Node3D:
			return cog
	return null


## A pie in the air turns about the line it flies along.
func _spin_pie(pie: Node3D, aim: Node3D, age: float) -> void:
	if aim == null or not pie.has_meta("from"):
		return
	var way := aim.global_position + Vector3(0.0, _HEIGHT, 0.0) - (pie.get_meta("from") as Vector3)
	if way.length_squared() > 0.01:
		pie.global_basis = Basis(way.normalized(), age * 15.0) * pie.global_basis


func _any_hit(marks: Array) -> bool:
	for mark in marks:
		if bool((mark as Dictionary).get("hit", false)):
			return true
	return false


func _aside(actor: Node3D, cog: Node3D) -> Vector3:
	return _aside_from(actor.global_position, cog)


func _aside_from(origin: Vector3, cog: Node3D) -> Vector3:
	var away := cog.global_position - origin
	away.y = 0.0
	if away.length_squared() < 0.01:
		return Vector3.RIGHT
	return away.normalized().cross(Vector3.UP)


func _splat_color(pie_name: String) -> Color:
	return _TOON_MOVES.pie_color(maxi((_GAGS[4] as Array).find(pie_name), 0))


func _splat_scale(pie_name: String) -> float:
	if pie_name == "tart":
		return 0.3
	if pie_name.ends_with("slice"):
		return 0.5
	if pie_name == "birthday-cake" or pie_name == "wedding-cake":
		return 0.9
	return 0.7


func _pie_hit(level: int) -> String:
	if level <= 0:
		return "AA_tart_only.ogg"
	if level >= 5:
		return "AA_wholepie_only.ogg"
	return "AA_slice_only.ogg"


func _once(id: String, elapsed: float, at: float, file_name: String, the_owner: int = 0) -> void:
	var key := "%d:%s" % [the_owner, id]
	if elapsed < at or bool(_fired.get(key, false)):
		return
	_fired[key] = true
	_sfx(file_name)


func _latch(gate: Dictionary, id: String) -> bool:
	if bool(gate.get(id, false)):
		return false
	gate[id] = true
	return true


func _sfx(file_name: String) -> AudioStreamPlayer:
	var path := file_name if file_name.begins_with("res://") else _SFX + file_name
	var stream: AudioStream = _heard.get(path)
	if stream == null and ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	if stream == null:
		var file := FileAccess.open(path, FileAccess.READ)
		if file != null:
			stream = AudioStreamOggVorbis.load_from_buffer(file.get_buffer(file.get_length()))
	if stream == null:
		return null
	_heard[path] = stream
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player


## One piece of the cog death sound: volume is 0 to 1, from_time is where in
## the file it starts, and duration cuts it short (0 plays to the end). Each
## new piece replaces the one before, like the Sequence in MovieUtil.
func _death_sfx(file_name: String, volume: float, from_time: float, duration: float) -> void:
	if _death_player != null and is_instance_valid(_death_player):
		_death_player.stop()
		_death_player.queue_free()
	_death_player = null
	var path := _SFX + file_name
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	if stream == null:
		var file := FileAccess.open(path, FileAccess.READ)
		if file != null:
			stream = AudioStreamOggVorbis.load_from_buffer(file.get_buffer(file.get_length()))
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	player.volume_db = linear_to_db(volume)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play(from_time)
	_death_player = player
	if duration > 0.0:
		get_tree().create_timer(duration).timeout.connect(_cut_death_sfx.bind(player), CONNECT_ONE_SHOT)


## The scene can close before the timer does, so the player may already be gone.
func _cut_death_sfx(player: Variant) -> void:
	if is_instance_valid(player):
		player.stop()
		player.queue_free()
	if player == _death_player:
		_death_player = null


func _clear_owner(the_owner: int) -> void:
	if the_owner == 0:
		return
	var left: Array[Node] = []
	for node in _spawned:
		if is_instance_valid(node) and int(node.get_meta("gag_owner", 0)) == the_owner:
			node.queue_free()
		elif is_instance_valid(node):
			left.append(node)
	_spawned = left


func _clear_spawned() -> void:
	for item in _sprung:
		var record: Dictionary = item
		var node: Node = record.get("node")
		if node != null and is_instance_valid(node):
			node.queue_free()
	_sprung.clear()
	for node in _spawned:
		if is_instance_valid(node):
			node.queue_free()
	_spawned.clear()
