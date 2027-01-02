extends Node

## The local toon boards a cog building. fillSlot runs them into a seat and
## turns them toward the doors. The countdown sits on the elevator and Hop off
## uses the inventory button. The doors then close and the ride plays each floor.

const _ELEVATOR := preload("res://assets/buildings/cog/elevator.glb")
## How far in the back wall of a boss's own lift starts.
const _BACK_AT := 5.6
static var _collar: ArrayMesh
const _LOBBY := preload("res://assets/buildings/cog/suit_interior.glb")
const _HALL := preload("res://assets/buildings/cog/cubicle_room.glb")
const _OFFICE := preload("res://assets/buildings/cog/boss_suit_office.glb")
## A building shared by several departments has its own three rooms. They keep
## the elevator markers and the size of the originals. Loaded when first needed.
const _MIXED_ROOMS := {
	"lobby": "res://assets/buildings/multi/interior/multi-department-battle-floor-v3.glb",
	"hall": "res://assets/buildings/multi/interior/multi-department-cubicle-room-v3.glb",
	"office": "res://assets/buildings/multi/interior/executive-gallery.glb",
}
## The Protobots have their own three rooms, the same way. proto_floor.gd runs
## the parts that move.
const _PROTO_ROOMS := {
	"lobby": "res://assets/buildings/proto/proto_lab.glb",
	"hall": "res://assets/buildings/proto/proto_line.glb",
	"office": "res://assets/buildings/proto/proto_launch.glb",
}
## Each department has its own look in a building of its own. The plain rooms above are for
## any other building.
const _DEPT_ROOMS := {
	"s": {
		"lobby": "res://assets/buildings/cog/rooms/sellbot/battle_room.glb",
		"hall": "res://assets/buildings/cog/rooms/sellbot/cubicle_floor.glb",
		"office": "res://assets/buildings/cog/rooms/sellbot/boss_office.glb",
	},
	"m": {
		"lobby": "res://assets/buildings/cog/rooms/cashbot/battle_room.glb",
		"hall": "res://assets/buildings/cog/rooms/cashbot/cubicle_floor.glb",
		"office": "res://assets/buildings/cog/rooms/cashbot/boss_office.glb",
	},
	"l": {
		"lobby": "res://assets/buildings/cog/rooms/lawbot/battle_room.glb",
		"hall": "res://assets/buildings/cog/rooms/lawbot/cubicle_floor.glb",
		"office": "res://assets/buildings/cog/rooms/lawbot/boss_office.glb",
	},
	"c": {
		"lobby": "res://assets/buildings/cog/rooms/bossbot/battle_room.glb",
		"hall": "res://assets/buildings/cog/rooms/bossbot/cubicle_floor.glb",
		"office": "res://assets/buildings/cog/rooms/bossbot/boss_office.glb",
	},
}
const _PROTO_FLOOR := preload("res://scenes/buildings/proto_floor.gd")
## The department plaques in each room: where the plaque is from the middle of the room, its
## size, and the wall it is on. Those off to one side have a twin on the other side. The low
## ones by the elevator the Cogs come out of are what a Toon sees while picking gags, and the
## ones behind the Toons are for the shots that look back at them.
const _PLAQUE_SPOTS := {
	"own": {
		"lobby": [[Vector3(22.5, 6.9, -28.6), 3.0, "out"], [Vector3(22.5, 6.9, 28.6), 3.0, "in"]],
		"hall": [[Vector3(15.6, 5.0, -36.0), 2.4, "out"], [Vector3(0.0, 15.0, -39.7), 3.2, "out"], [Vector3(0.0, 15.0, 39.7), 3.2, "in"], [Vector3(18.0, 5.0, 36.0), 2.4, "in"]],
		"office": [[Vector3(26.0, 3.5, -15.2), 1.6, "out"], [Vector3(0.0, 14.4, -37.0), 3.0, "out"], [Vector3(0.0, 15.6, 37.2), 3.4, "in"], [Vector3(20.0, 6.4, 37.2), 2.6, "in"]],
	},
	"shared": {
		"lobby": [[Vector3(22.5, 6.9, -28.6), 3.0, "out"], [Vector3(22.5, 6.9, 29.0), 3.0, "in"]],
		"hall": [[Vector3(15.6, 5.0, -36.0), 2.4, "out"], [Vector3(0.0, 16.0, -38.3), 2.9, "out"], [Vector3(0.0, 16.0, 38.3), 2.9, "in"], [Vector3(18.0, 5.0, 36.0), 2.4, "in"]],
		"office": [[Vector3(26.0, 3.7, -8.0), 1.5, "out"], [Vector3(0.0, 14.4, -24.0), 3.0, "out"], [Vector3(0.0, 17.0, 37.2), 3.2, "in"], [Vector3(17.6, 7.0, 37.2), 2.6, "in"]],
	},
	"proto": {
		"lobby": [[Vector3(17.6, 6.4, -28.2), 2.6, "out"], [Vector3(17.6, 6.4, 28.2), 2.6, "in"]],
		"hall": [[Vector3(16.6, 6.2, -38.0), 2.3, "out"], [Vector3(16.6, 6.2, 38.0), 2.3, "in"]],
		"office": [[Vector3(24.4, 5.4, -22.0), 2.0, "side"], [Vector3(18.4, 6.8, -37.0), 2.6, "out"], [Vector3(18.4, 6.8, 37.0), 2.4, "in"]],
	},
}
## Each shared room has one Accent_ node per department: its light and painted steel.
const _ACCENTS := {
	"c": "Accent_Bossbot",
	"l": "Accent_Lawbot",
	"m": "Accent_Cashbot",
	"s": "Accent_Sellbot",
}
## The battle floor's wall panels beside the exit elevator, left to right. Two
## departments take the wide panels, one on each side of the elevator.
const _BAY_X := {"s": -37.9, "m": -22.0, "l": 22.0, "c": 37.9}
const _WIDE_BAYS: Array[float] = [-22.0, 22.0]
## The shared rooms were built before the Protobots. Their light takes the place of
## a department that is not in the building, the first of these.
const _PROTO_STAND_INS: Array[String] = ["c", "s", "l", "m"]
const _PROTO_STEEL := Color(0.16, 0.46, 0.60)
const _PROTO_WASH := Color(0.42, 0.86, 1.0)
## Steel dressing outside the walkable space. The toon never reaches it.
const _DRESSING: Array[String] = ["MultiDepartmentFinish", "MultiDepartmentBattleLighting"]
const _RUNS := preload("res://scenes/buildings/building_runs.gd")
const _SpeechBox := preload("res://scenes/chat/speech_box.gd")
const _WIN := preload("res://scenes/buildings/boss_win.gd")
const _STUDIO_WIN := preload("res://scenes/buildings/studio_win.gd")
const _BEAT := preload("res://scenes/battle/keep_beat.gd")
## How much faster the music goes while the Metronome is in double time.
const _DOUBLE_TIME := 1.1
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
## The building of a taskline mini-boss is a visit with a waiting room and one fight.
const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _SCALE := preload("res://scenes/buildings/boss_scale.gd")
const _BUILDINGS := preload("res://scenes/streets/street_buildings.gd")
const _CROWD := preload("res://scenes/battle/tough_crowd.gd")
const _NIGHT_WIN := preload("res://scenes/buildings/night_win.gd")
const _NIGHT_SHOW := preload("res://scenes/battle/night_show.gd")
const _SNOW_WIN := preload("res://scenes/buildings/snow_win.gd")
const _SNOW_SHOW := preload("res://scenes/battle/snow_show.gd")
const _LET_GO := preload("res://scenes/buildings/branch_win.gd")
const _TIMBER_SHOW := preload("res://scenes/battle/timber_show.gd")
const _POPCORN := preload("res://scenes/buildings/popcorn_win.gd")
const _TANK_SHOW := preload("res://scenes/battle/tank_show.gd")
const _THINK := preload("res://scenes/battle/think_tank.gd")
const _DAMP_SHOW := preload("res://scenes/battle/damp_show.gd")
const _STEAM_SHOW := preload("res://scenes/battle/steam_show.gd")
const _HEAT := preload("res://scenes/battle/under_pressure.gd")
const _DEEP := preload("res://scenes/cog_nation/deep_offices.gd")
const _DEEP_FLOOR := preload("res://scenes/cog_nation/deep_floor.gd")
const _DEEP_WIN := preload("res://scenes/cog_nation/deep_win.gd")
const _DAMP_WIN := preload("res://scenes/buildings/damp_win.gd")
const _STEAM_WIN := preload("res://scenes/buildings/steam_win.gd")
const _DUST_SHOW := preload("res://scenes/battle/dust_show.gd")
const _DUST := preload("res://scenes/battle/dust_up.gd")
const _LOCK_SHOW := preload("res://scenes/battle/lock_show.gd")
const _LOCK := preload("res://scenes/battle/lockdown.gd")
const _LOCK_WIN := preload("res://scenes/buildings/lock_win.gd")
const _SWEEP_WIN := preload("res://scenes/buildings/sweep_win.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _THEATER_WIN := preload("res://scenes/buildings/theater_win.gd")
const _THEATER := preload("res://scenes/battle/theater_show.gd")
## A Field Office. DistributedCogdoInterior's penthouse, elevator and paintings.
const _PENTHOUSE := "res://assets/buildings/field_office/field_penthouse.glb"
const _SUITE_CAR := "res://assets/buildings/field_office/field_elevator_in.glb"
## A department's own penthouse and elevator, used when there is one.
const _OWN_PENTHOUSE := "res://assets/buildings/field_office/field_penthouse_%s.glb"
const _OWN_CAR := "res://assets/buildings/field_office/field_lift_%s.glb"
## Three loose pieces for each penthouse. Two stand along the window wall and one across from
## them, more than 12 from the middle, which belongs to the battle and its camera.
const _DECOR := "res://assets/buildings/field_office/%s/penthouse_props.glb"
const _DECOR_OF := {"s": "sellbot", "m": "cashbot", "l": "lawbot", "c": "bossbot", "p": "protobot"}
const _DECOR_SPOTS := {"prop1": Vector4(-16.0, 0.0, -28.0, 90.0), "prop2": Vector4(15.9, 0.0, 13.5, -90.0), "prop3": Vector4(-16.0, 0.0, 24.0, 90.0)}
## The Cog on the front of a Field Office also hangs on its walls.
const _PORTRAIT := preload("res://scenes/buildings/mascot_painting.gd")
const _CAGE_DOOR := "res://assets/cogs/bosses/audio/CHQ_SOS_cage_door.ogg"
const _CAGE_LOWER := "res://assets/cogs/bosses/audio/CHQ_SOS_cage_lower.ogg"
const _FIELD_CARD := preload("res://scenes/buildings/field_card.gd")
const _LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _GAMES := preload("res://scenes/buildings/field_games.gd")
const _LAYOUTS := preload("res://scenes/buildings/field_maze_layouts.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")
const _MAZE_AT := Vector3(90.0, 0.0, 90.0)
## Panda's axes in Godot: X across, Y into the room, Z up.
const _PANDA := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
## cageHeights. Hung from the ceiling, and on the floor.
const _CAGE_HIGH := 11.36
const _CAGE_LOW := 0.01
const _ELEVATOR_MUSIC := "res://assets/buildings/cog/audio/tt_elevator.ogg"
## DistributedBattleBldg.setBossBattle. A normal floor and the top floor
## each have their own indoor battle theme.
const _FLOOR_MUSIC := "res://assets/buildings/cog/audio/encntr_general_bg_indoor.ogg"
const _BOSS_MUSIC := "res://assets/buildings/cog/audio/encntr_suit_winning_indoor.ogg"
## DistributedSuitInterior enterResting, after a floor that is not the top.
const _WAIT_MUSIC := "res://assets/buildings/cog/audio/encntr_toon_winning_indoor.ogg"
const _ELEVATOR_VOL := 0.8
const _BATTLE_VOL := 0.9
const _WAIT_VOL := 0.7
## A building shared by several departments has its own themes. The elevator
## ride keeps the original song. Each row is the song and its volume; the first
## and last were mixed louder than the originals, so they play lower to match.
const _MIXED_THEMES := {
	_FLOOR_MUSIC: ["res://assets/buildings/multi/audio/multi_general_bg_indoor.ogg", 0.51],
	_BOSS_MUSIC: ["res://assets/buildings/multi/audio/multi_suit_winning_indoor.ogg", 0.9],
	_WAIT_MUSIC: ["res://assets/buildings/multi/audio/multi_toon_winning_indoor.ogg", 0.41],
}
const _OPEN_SFX := "res://assets/buildings/cog/audio/elevator_door_open.ogg"
const _CLOSE_SFX := "res://assets/buildings/cog/audio/elevator_door_close.ogg"
const _HOP_UP := preload("res://assets/gui/rules/InventoryButtonUp.png")
const _HOP_DN := preload("res://assets/gui/rules/InventoryButtonDown.png")
const _HOP_OVER := preload("res://assets/gui/rules/InventoryButtonRollover.png")
## ElevatorData collRadius. The sphere is centered inside the car.
const REACH := 5.0
## fillSlot runs for 75 percent of TOON_BOARD_ELEVATOR_TIME, then turns.
const _BOARD_RUN := 0.75
const _BOARD_TURN := 0.25
const _BOARD_CAM := 1.5
const _EXIT_RUN := 1.0
## Elevator.enableExitButton. image_scale (20, 1, 11) on a 0.15 node.
const _HOP_W := 0.1804 * 20.0 * 0.15
const _HOP_H := 0.1137 * 11.0 * 0.15
## ElevatorPoints. elevator-in is still the panda marker: X across, Y in from
## the doors, Z up. The toons stand in the car, facing out.
const _SEATS: Array[Vector3] = [
	Vector3(-1.5, 5.0, 0.1), Vector3(1.5, 5.0, 0.1),
	Vector3(-2.5, 3.0, 0.1), Vector3(2.5, 3.0, 0.1),
]
## Street elevator local space is still the panda elevator: X across, Y in, Z up.
const _STAND: Array[Vector3] = [
	Vector3(-1.5, 5.0, 0.1), Vector3(1.5, 5.0, 0.1),
	Vector3(-2.5, 3.0, 0.1), Vector3(2.5, 3.0, 0.1),
]
## A shared building's street car is a foot shallower, 5.7 to its back wall, and
## its floor is at Z 0. The same two rows stand closer to the doors.
const _MIXED_STAND: Array[Vector3] = [
	Vector3(-1.5, 3.7, 0.02), Vector3(1.5, 3.7, 0.02),
	Vector3(-2.5, 1.9, 0.02), Vector3(2.5, 1.9, 0.02),
]
## ElevatorOutPoints. The victory run stops facing the shop.
const _OUT: Array[Vector3] = [
	Vector3(-4.6, -5.2, 0.1), Vector3(4.6, -5.2, 0.1),
	Vector3(-1.6, -6.2, 0.1), Vector3(1.6, -6.2, 0.1),
]
const _EXIT_OPEN := 2.0

var _room: Node3D
var _field: Node
var _cage: Node3D
var _cage_door: Node3D
var _captive: ToonActor
var _captive_free := false
var _rescue_line := ""
## The Laff this Toon got from the maze, or lost to it.
var _maze_laff := 0
var _rescue_said := ""
var _room_age := 0.0
var _car: Node3D
var _out: Node3D
var _suits: Node3D
var _floor_tags: Nametags
var _out_shut := 1.0
var _car_shut := 0.0
var _layer: CanvasLayer
var _banner: Label
var _away: PanelContainer
var _music: AudioStreamPlayer
var _tune := ""
var _cue := ""
var _ask := 0.0
var _harder_ask := 0
var _harder_told := 0
## The runs this Toon was asked about, and the one they said yes to.
var _harder_asked := 0
var _harder_picked := 0
var _inside := false
var _return := Vector3.ZERO
## Where each seat comes out of the building being won back, and the run they were found for.
var _outs: Array[Vector3] = []
var _outs_run := 0
var _hidden: Dictionary = {}
var _hop: TextureButton
var _clock: Label3D
var _cam_from := Vector3.ZERO
var _look_from := Vector3.ZERO
var _cam_blend := -1.0
var _avoid := 0
var _return_heading := 0.0
var _win_props: Array[Node3D] = []
var _win_fov := 0.0
var _sad_told := 0
## The shut Field Office this toon was last told about.
var _shut_told := 0
## The block whose warning is up, and the ones it was answered yes and no for.
var _warning := 0
var _warned := 0
var _refused := 0
var _declined := 0
var _exiting := false
var _exit_age := 0.0
var _exit_from := Vector3.ZERO
var _exit_to := Vector3.ZERO
var _exit_heading := 0.0
var _riders: Dictionary = {}
var _remote_exits: Dictionary = {}
var _timing: Dictionary = {}
var _credited_run := 0
var _bounty_key := 0
var _bounty_says := ""
var _bounty_tag: Label
var _planted := false
var _plant := Vector3.ZERO
var _plant_heading := 0.0
var _victory_shot := ""
var _victory_cam := Vector3.ZERO
var _victory_look := Vector3.ZERO
var _clock_key := ""
var _clock_left := 0.0
var _clock_posted := 0.0
var _clock_age := 0.0
var _reserve_key := ""
var _reserve_left := 0.0
var _reserve_posted := 0.0
var _reserve_age := 0.0
## Street boarding uses the panda elevator points. The far car uses the interior seats.
var _spots: Array = _STAND
var _floor_out := false
var _board_key := ""
var _ride_token := ""
var _ride_freed: Dictionary = {}
var _maze: Node
## The next floor's room, loaded in the background during the battle below it.
var _next_path := ""
var _next_scene: PackedScene
## How close a Toon is when a Cog building starts to get ready for them.
const _NEAR := 60.0
var _near_path := ""
var _near_wait := 0.0
## What a mini-boss needs later on, by path. It is let go when the visit is over.
var _warm: Dictionary = {}
## What the caged shopkeeper wears, and the building it was looked up for.
var _captive_clothes := PackedStringArray()
var _captive_block := -1


## The visit this Toon teleported out of. The district can take a moment to hear about it, and a
## Toon who is back on the street by then is not put inside again.
static var _walked_out := 0


## The Toon is leaving through a hole, in the middle of the building. Their friends carry on.
func walk_out() -> void:
	var run := _raw_mine()
	if not _inside or run.is_empty():
		return
	_walked_out = int(run.get("id", 0))
	ToonNet.ask_hop(int(run.get("district", _district())), _slug(), int(run.get("block", 0)))


## Any other way off the street, such as going sad.
func _exit_tree() -> void:
	var toon := _toon()
	if _walked_out == 0 and not (toon != null and bool(toon.call("reload_resume"))):
		walk_out()


func _ready() -> void:
	_suits = Node3D.new()
	_suits.name = "FloorSuits"
	add_child(_suits)
	_prepare_floor_tags()
	_layer = CanvasLayer.new()
	_layer.layer = 20
	add_child(_layer)
	_banner = Label.new()
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# The elevator and suite lines use the toon font.
	ToonGui.style_label(_banner, Color(1, 1, 1), 28, Color(0, 0, 0), 4)
	_banner.visible = false
	_layer.add_child(_banner)
	# How strong a Bounty makes the boss, on a plate of its own so it can be read over any room.
	_bounty_tag = Label.new()
	_bounty_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bounty_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ToonGui.style_label(_bounty_tag, Color(1, 1, 1), 26, Color(0, 0, 0), 4)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.09, 0.07, 0.05, 0.82)
	plate.set_corner_radius_all(12)
	plate.content_margin_left = 20.0
	plate.content_margin_right = 20.0
	plate.content_margin_top = 4.0
	plate.content_margin_bottom = 4.0
	_bounty_tag.add_theme_stylebox_override("normal", plate)
	_bounty_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bounty_tag.visible = false
	_layer.add_child(_bounty_tag)
	_build_hop()
	_build_clock()
	_use_game("s")
	set_process(true)


## Each department has its own minigame. The one from the visit before is let go of.
func _use_game(track: String) -> void:
	var script := _GAMES.client(track)
	if _maze != null:
		if _maze.get_script() == script:
			return
		_maze.call("clear")
		_maze.queue_free()
	_maze = script.new()
	add_child(_maze)


func _process(delta: float) -> void:
	_ask = maxf(_ask - delta, 0.0)
	_place_banner()
	_place_hop()
	_tick_remote_exits(delta)
	if _exiting:
		var raw := _raw_mine()
		if not raw.is_empty():
			var elevator := _street_elevator(int(raw.get("block", 0)))
			var open := String(raw.get("state", "")) == "boarding" and not bool(raw.get("depart", false))
			if elevator != null and open:
				_step_party(raw, elevator, delta)
		_step_exit(delta)
		_mask_remotes({})
		return
	var run := _mine()
	if run.is_empty():
		# A Toon who is falling down sad goes straight to the playground, not out to the street.
		var battles := get_parent().get_node_or_null("StreetFight")
		if _inside and battles != null and bool(battles.get("_dying")):
			return
		_leave()
		_release_riders()
		_offer(delta)
		_look_ahead(delta)
		_mask_remotes({})
		return
	_enter(run)
	_show(run, delta)
	_load_ahead(run)
	_sync_cogs(run)
	_mask_remotes(run)
	_place_floor_tags()


## A cog looks beside itself for the board that draws its name and its speech
## balloon. The street has one, and the floors need their own.
func _prepare_floor_tags() -> void:
	_floor_tags = Nametags.new()
	_floor_tags.name = "Nametags"
	_suits.add_child(_floor_tags)
	var layer := CanvasLayer.new()
	layer.name = "CogNametags"
	layer.layer = 0  # Under the screen UI.
	add_child(layer)
	_floor_tags.layer = layer
	_floor_tags.occlude = _floor_tag_hidden


func _place_floor_tags() -> void:
	if _floor_tags == null:
		return
	_floor_tags.camera = get_viewport().get_camera_3d()
	_floor_tags.place()


## A cog waiting behind the shut elevator doors keeps its name to itself.
func _floor_tag_hidden(actor: Node3D, _point: Vector3) -> bool:
	# Nobody can see into the room until the doors of the ride open.
	if _car_shut > 0.5 and String(_raw_mine().get("state", "")) == "riding":
		return true
	if _out == null or _out_shut < 0.5:
		return false
	var here: Vector3 = _out.global_transform.affine_inverse() * actor.global_position
	return absf(here.x) < 4.5 and here.y > 0.8 and here.y < 7.5


func _mine() -> Dictionary:
	var run := _raw_mine()
	var id := int(run.get("id", -1))
	if _declined != 0 and id == _declined or _walked_out != 0 and id == _walked_out:
		return {}
	return run


## The mini-boss whose building this toon is in, or nothing.
func boss_upstairs() -> String:
	if not _inside:
		return ""
	var place := _PLACES.of(String(_mine().get("place", "")))
	return String((place["boss"] as Dictionary)["name"]) if not place.is_empty() else ""


## The sorts of building this toon is in, for ToonTasks about beating Cogs in one. A shared
## Cog building is both sorts. A Field Office is only itself, as it is for clearing one.
func sorts_inside() -> Array[String]:
	var run := _mine()
	if run.is_empty():
		return []
	if bool(run.get("cogdo", false)):
		return ["field"]
	if String(run.get("mix", "")).length() > 1:
		return ["building", "mixed"]
	return ["building"]


## For the stream HUD: which floor this toon is on. Empty on the street.
func ride_view() -> Dictionary:
	if not _inside:
		return {}
	var run := _mine()
	if run.is_empty():
		return {}
	if _RUNS.is_deep(run):
		var story := int(run.get("floor", 0))
		return {"place": "Cog Stronghold, %s" % ("waiting room" if story == 0 else "floor %d of %d" % [story, _DEEP.FLOORS - 1])}
	if String(run.get("place", "")) != "":
		return {"place": String(_PLACES.of(String(run["place"]))["title"])}
	var kind := "Field Office" if bool(run.get("cogdo", false)) else "Cog Building"
	return {"place": "%s, floor %d of %d" % [kind, int(run.get("floor", 0)) + 1, int(run.get("floors", 1))]}


func _raw_mine() -> Dictionary:
	var peer := ToonNet.peer_id()
	for item in _rows():
		if not (item is Dictionary):
			continue
		var run: Dictionary = item
		for rider in run.get("toons", []):
			if rider is Dictionary and int((rider as Dictionary).get("id", 0)) == peer:
				return run
	return {}


func _rows() -> Array:
	var snap := ToonNet.latest("runs:%d:%s" % [_district(), _slug()])
	var rows: Variant = snap.get("rows", [])
	if rows is Array:
		return rows
	return []


func _offer(_delta: float) -> void:
	if _ask > 0.0 or _warning != 0:
		return
	var toon := _toon()
	if toon == null or bool(toon.call("battle_busy")):
		_banner.visible = false
		return
	var buildings := _buildings()
	if buildings == null:
		return
	var here: Vector3 = toon.call("battle_point")
	if _avoid != 0:
		var left := _street_elevator(_avoid)
		if left == null or _away_from(left, here):
			_avoid = 0
			_declined = 0
	# Shuffling about in the doorway is not walking away.
	var asked := maxi(_warned, _refused)
	if asked != 0:
		var at := _street_elevator(asked)
		if at == null or _car_gap(at, here) > REACH + 0.6:
			_warned = 0
			_refused = 0
	var best := 0
	var best_dist := REACH
	var field := false
	var about := ""
	var shut := false
	for item in _building_rows():
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if String(row.get("state", "")) == "clearing":
			continue
		var block := int(row.get("block", 0))
		if block == _avoid:
			continue
		var elevator := _street_elevator(block)
		if elevator == null:
			continue
		var dist := _car_gap(elevator, here)
		if dist > REACH:
			continue
		if dist < best_dist:
			best = block
			best_dist = dist
			field = bool(row.get("cogdo", false))
			about = _about(row)
			shut = _BUILDINGS.office_shut(row)
	if best == 0:
		_sad_told = 0
		_shut_told = 0
		return
	if shut:
		# Told once, until they walk away from it.
		if _shut_told != best:
			_shut_told = best
			toon.call("show_notice", "This Field Office isn't open yet!")
		return
	_ask = 1.2
	var hp: Vector2i = toon.call("battle_hp")
	if hp.x <= 0:
		# Told once. Walking away from the elevator arms it again.
		if _sad_told != best:
			_sad_told = best
			toon.call("tell_too_sad")
		return
	# Asked once at each elevator, and again only after walking away from it.
	if _refused == best:
		return
	if _warned != best:
		_warn(toon, best, "this Field Office" if field else "this Cog building", about)
		return
	_return = buildings.call("elevator_spot", best)
	_walked_out = 0
	var door := _street_elevator(best)
	if door != null:
		_return = _exit_spots(best, door)[0]
		_return_heading = _out_heading(door)
	ToonNet.ask_board(_district(), _slug(), best, str(toon.call("battle_name")), hp.x, hp.y)


## What makes this building harder than others. Empty when nothing does.
func _about(row: Dictionary) -> String:
	if bool(row.get("cogdo", false)):
		return "This is a %s Field Office." % _RULES.star_words(_BUILDINGS.office_stars(row, _zone()))
	var depts := _RULES.departments(String(row.get("mix", "")))
	return "This building has %s inside." % _RULES.depts_words(depts) if depts > 1 else ""


## Low on laff or without a gag that hurts, a Toon is asked first. Anyone else is
## let straight on.
func _warn(toon: Node, block: int, place: String, about: String) -> void:
	_warning = block
	var ok: bool = await toon.call("confirm_danger", place, -1, about)
	if not is_inside_tree():
		return
	_warning = 0
	if ok:
		_warned = block
		_refused = 0
		_ask = 0.0
	else:
		_refused = block
		_warned = 0


## Where on the street the Toon comes out, with the heading last. INF when they are not inside.
func way_out() -> Vector4:
	if not _inside:
		return Vector4.INF
	var spot := _plant if _planted else _return
	return Vector4(spot.x, spot.y, spot.z, _plant_heading if _planted else _return_heading)


## In by the front door of a mini-boss's building. back is where the Toon comes out again.
func visit_place(block: int, back: Vector3, heading: float) -> void:
	var toon := _toon()
	if toon == null or _inside:
		return
	_return = back
	_return_heading = heading
	var hp: Vector2i = toon.call("battle_hp")
	_walked_out = 0
	var place := _PLACES.at(_slug(), block)
	var tasks := ToonTasks.live()
	if place != "" and tasks != null:
		ToonNet.facility_act("task_boss", {"place": place, "step": tasks.step(), "bounty": tasks.has_bounty(_PLACES.gallery_id(place))})
	ToonNet.ask_board(_district(), _slug(), block, str(toon.call("battle_name")), hp.x, hp.y)


## The mini-boss whose waiting room this Toon is in, while the elevator is still here.
func waiting_for() -> String:
	var run := _mine() if _inside else {}
	return String(run.get("place", "")) if int(run.get("floor", 0)) == 0 and String(run.get("state", "")) in ["resting", "floorboard"] else ""


## The leader pressed GO. Everyone gets in the elevator once the whole group is in this room.
## Until then GO only brings in the ones who are still outside.
func ride_with_group(members: Array) -> void:
	var run := _mine()
	var here := (run.get("toons", []) as Array).map(func(toon: Dictionary) -> int: return int(toon.get("id", 0)))
	if members.any(func(peer: Variant) -> bool: return not here.has(int(peer))):
		return
	if waiting_for() == "" or _in_far_car(run, ToonNet.peer_id()):
		return
	_ask = 1.2
	_riders.erase(ToonNet.peer_id())
	_cam_blend = -1.0
	ToonNet.ask_next(_district(), _slug(), int(run.get("block", 0)))


func inside() -> bool:
	return _inside


func _enter(run: Dictionary) -> void:
	if _inside:
		return
	_inside = true
	_maze_laff = 0
	var toon := _toon()
	if toon != null:
		toon.call("hold_for_battle", true)
	_ensure_room(run)
	if toon != null and String(run.get("place", "")) != "" and _room != null:
		var side := -1.6 + float(_seat_index(run)) * 1.1
		toon.call("visit_friend", _room.global_position + Vector3(side, 0.2, _PLACES.LOBBY_HALF - 8.0), _heading_of(Vector3.FORWARD))


## A Toon in Hard Mode says so, and a leader in Hard Mode makes the mini-boss tougher for everybody.
## The others hear about it while they can still turn around.
func _check_harder(run: Dictionary) -> void:
	var toon := _toon()
	var tasks := ToonTasks.live()
	# A Cog Stronghold is hard enough for everybody.
	if toon == null or tasks == null or int(run.get("floor", 0)) != 0 or _RUNS.is_deep(run):
		return
	var id := int(run.get("id", 0))
	var place := String(run["place"])
	# A Toon with no ToonTask for this boss is back for another go.
	var again := not tasks.has_boss(place)
	var mine := tasks.hard_boss(place) or (again and (tasks.hard_on() or _harder_picked == id))
	if again and not tasks.hard_on() and not bool(run.get("mode_set", false)) and _harder_asked != id and int(run.get("host", 0)) == ToonNet.peer_id():
		_harder_asked = id
		_pick_harder(place, id)
	var someone := ""
	for rider: Dictionary in run.get("toons", []):
		if int(rider.get("id", 0)) == ToonNet.peer_id():
			mine = mine and not bool(rider.get("harder", false))
		elif int(rider.get("id", 0)) == int(run.get("host", 0)) and bool(run.get("hard", false)):
			someone = String(rider.get("name", "Another Toon"))
	if mine and Time.get_ticks_msec() > _harder_ask:
		_harder_ask = Time.get_ticks_msec() + 1500
		ToonNet.facility_act("task_harder", {})
	if someone != "" and _harder_told != id and _harder_picked != id and not tasks.hard_on():
		_harder_told = id
		var boss := String((_PLACES.of(place)["boss"] as Dictionary)["name"])
		toon.call("show_popup", "Careful! %s is leading this fight in Hard Mode.\n\n%s will have more health and hit harder, and give better rewards. To sit this one out, leave by the front door." % [someone, boss])


func _pick_harder(place: String, id: int) -> void:
	var boss := String((_PLACES.of(place)["boss"] as Dictionary)["name"])
	var lines := PackedStringArray(["You have beaten %s before!" % boss, "How do you want to fight this time?", "Hard Mode has more health and hits harder,", "and pays %d jellybeans and more gag experience." % _PLACES.hard_beans(place)])
	_close_harder(id)
	if bool(await _toon().call("ask_choice", lines, "Hard Mode", "Standard")):
		_harder_picked = id


## A Boarding Group can leave while somebody is still looking at that question. It closes by
## itself then, as Standard, so it is not in the way for the whole fight.
func _close_harder(id: int) -> void:
	await get_tree().process_frame
	var toon := _toon()
	var card: Node = (toon.call("_hud") as Node).get_node_or_null("VaultChoice") if toon != null else null
	while is_inside_tree() and is_instance_valid(card) and not card.is_queued_for_deletion():
		var run := _mine()
		if int(run.get("id", 0)) != id or waiting_for() == "" or _in_far_car(run, ToonNet.peer_id()):
			card.set_meta("choice", 2)
			return
		await get_tree().process_frame


## The waiting room's front door is behind a Toon who has just come in.
func _offer_way_out(run: Dictionary) -> void:
	var toon := _toon()
	if toon == null or _room == null or _ask > 0.0 or int(run.get("floor", 0)) != 0:
		return
	var here: Vector3 = _room.to_local(toon.call("battle_point"))
	if absf(here.x) < 4.0 and here.z > _PLACES.LOBBY_HALF - 2.6:
		_ask = 1.2
		ToonNet.ask_hop(_district(), _slug(), int(run.get("block", 0)))


## The end of a fight lets the toon go, and their own camera then pulls against
## the shot of the ending. Only when they were let go: holding stands them still.
func _keep_held() -> void:
	var toon := _toon()
	if toon != null and not bool(toon.call("held_for_battle")):
		toon.call("hold_for_battle", true)


func _leave() -> void:
	_bounty_tag.visible = false
	if not _inside:
		_banner.visible = false
		return
	_inside = false
	for prop: Node3D in _win_props:
		if is_instance_valid(prop):
			prop.queue_free()
	_win_props.clear()
	if _win_fov > 0.0 and get_viewport().get_camera_3d() != null:
		get_viewport().get_camera_3d().fov = _win_fov
	_win_fov = 0.0
	_floor_out = false
	_banner.visible = false
	if _maze != null:
		_maze.call("clear")
	if _field != null:
		_field.call("quiet")
	_hide_board_gui()
	_release_riders()
	_cam_blend = -1.0
	_quiet()
	_release_street()
	_next_path = ""
	_next_scene = null
	_warm.clear()
	_clear_cogs()
	_drop_room()
	var toon := _toon()
	if toon == null:
		return
	if _planted:
		toon.call("visit_friend", _plant, _plant_heading)
		_planted = false
	else:
		var back := _return
		back.y += 0.2
		toon.call("visit_friend", back, _return_heading)
	_return_heading = 0.0
	toon.call("hold_for_battle", false)
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		camera.fov = 52.0
	_victory_shot = ""


func _show(run: Dictionary, delta: float) -> void:
	var state := String(run.get("state", ""))
	var place := _PLACES.of(String(run.get("place", "")))
	var office: bool = run.get("cogdo", false) == true
	if office and _maze.call("busy") and int(run.get("floor", 0)) > 0:
		_maze.call("settle", run)
		_maze_laff = int(_maze.get("last_heal"))
		_maze.call("clear")
	if state == "exit" or state == "liberating":
		_present_victory(run, delta)
		return
	_ensure_room(run)
	if office:
		_show_field(run, state, delta)
		if state == "maze" or state == "mazeend" or state == "suite" or state == "rescue":
			return
	var block := int(run.get("block", 0))
	# A mini-boss's building has no elevator on the street.
	var buildings := _buildings() if place.is_empty() else null
	var fight := _fight_of(run)
	var fight_state := String(fight.get("state", ""))
	if String(run.get("place", "")) == _PLACES.CRITIC:
		_show_theater(run, fight, delta)
	if String(run.get("place", "")) == _PLACES.AUDITOR:
		_show_counting(fight, delta)
	if String(run.get("place", "")) == _PLACES.LAWBOT:
		_show_court(fight)
	if String(run.get("place", "")) == _PLACES.BLANKET:
		_show_attic(fight)
	if String(run.get("place", "")) == _PLACES.PRESSURE:
		_show_boiler(fight, delta)
	if String(run.get("place", "")) == _PLACES.SWEEP:
		_show_depot(fight, delta)
	if String(run.get("place", "")) == _PLACES.LOCKOUT:
		_show_vault(fight, delta)
	if String(run.get("place", "")) == _PLACES.MANAGER:
		_show_deck(fight, delta)
	if String(run.get("place", "")) == _PLACES.MASTERMIND:
		_show_cellar(fight, delta)
	var closed := 0.0
	if state == "closing":
		closed = 1.0 - clampf(float(run.get("left", 0.0)) / 2.0, 0.0, 1.0)
		_once("close", _CLOSE_SFX)
	elif state == "riding":
		var elapsed := 6.0 - float(run.get("left", 0.0))
		closed = 1.0 if elapsed < 4.0 else 1.0 - clampf((elapsed - 4.0) / 2.0, 0.0, 1.0)
		if elapsed >= 4.0:
			_once("open", _OPEN_SFX)
	elif state == "resting" or state == "floorboard":
		# enterResting closes the car you arrived in.
		closed = 1.0
	var out_closed := 1.0
	if state == "resting" or state == "floorboard":
		# The far car is the one that goes up. It stays open while you board.
		out_closed = 0.0
		if state == "floorboard" and bool(run.get("depart", false)):
			out_closed = 1.0 - clampf(float(run.get("left", 0.0)) / 2.0, 0.0, 1.0)
			if out_closed > 0.0:
				_once("floor-close", _CLOSE_SFX)
		else:
			_once("floor-open", _OPEN_SFX)
	elif fight_state == "reserves" and not bool(fight.get("flying", false)) and not bool(fight.get("growing", false)):
		var elapsed := _reserve_elapsed(fight, delta)
		var hold := float(fight.get("reserve_hold", 3.0))
		# openTime, then the hold, then SUIT_LEAVE_ELEVATOR_TIME, then closeTime.
		if elapsed < 2.0:
			out_closed = 1.0 - clampf(elapsed / 2.0, 0.0, 1.0)
			_once("reserves", _OPEN_SFX)
		elif elapsed < hold + 2.0:
			out_closed = 0.0
		else:
			out_closed = clampf((elapsed - hold - 2.0) / 2.0, 0.0, 1.0)
			_once("reserves-close", _CLOSE_SFX)
	elif fight_state == "input" and float(fight.get("march_span", 0.0)) > 0.0:
		var key := "%s:%s" % [int(fight.get("id", 0)), int(fight.get("seq", 0))]
		_march_age = _march_age + delta if key == _march_key else float(fight["march_span"]) - float(fight.get("march_left", 0.0))
		_march_key = key
		out_closed = clampf((_march_age - 2.0) / 2.0, 0.0, 1.0)
		if out_closed > 0.0 and out_closed < 1.0:
			_once("reserves-close", _CLOSE_SFX)
	_slide(_car, closed)
	_slide(_out, out_closed)
	_clear_backs()
	_out_shut = out_closed
	_car_shut = closed
	if buildings != null:
		var outside := 0.0
		if state == "closing":
			outside = closed
		elif state != "boarding":
			outside = 1.0
		buildings.call("set_doors", block, outside)
		var story := -1
		if state == "riding" or state == "battle" or state == "victory" or state == "failed" or state == "resting" or state == "floorboard":
			story = int(run.get("floor", 0))
		buildings.call("set_story", block, story)
	if _buildings() != null:
		buildings = _buildings()
		var story := int(run.get("floor", 0)) if state in ["riding", "battle", "victory", "failed", "resting", "floorboard"] else -1
		var floors := int(run.get("floors", 1))
		if _car != null:
			buildings.call("paint_elevator", _car, floors, story)
		if _out != null:
			buildings.call("paint_elevator", _out, floors, story)
	# The countdown stays on the street, so the street song keeps playing
	# until the ride. From there the building owns the music.
	if state == "riding":
		_hold_street()
		_play_music(_ELEVATOR_MUSIC, _ELEVATOR_VOL)
	elif state == "battle":
		_hold_street()
		if fight_state == "reward" and not _boss_floor(run):
			_play_theme(run, _WAIT_MUSIC, _WAIT_VOL)
		elif _boss_floor(run):
			# The Mastermind has a second song from the harvest on, the Pressure Point from the burst pipe,
			# The Clean Sweep from his spring cleaning and The Lockout from his dead bolt.
			var late := place.has("music_late") and (int(_THINK.mastermind(fight).get("crop", 0)) > 0 or ((bool(_HEAT.boiler(fight).get("burst", false)) or bool(_DUST.sweeper(fight).get("spring", false)) or bool(_LOCK.keeper(fight).get("bolted", false))) and fight_state != "movie") or _tune == String(place["music_late"]))
			_play_theme(run, String(place["music_late"]) if late else String(place.get("music", _BOSS_MUSIC)), _BATTLE_VOL)
			var keeper := _BEAT.keeper(fight)
			if _music != null and bool(keeper.get("double", false)) and (fight_state != "movie" or bool(keeper.get("double_was", false))):
				_music.pitch_scale = _DOUBLE_TIME
		else:
			_play_theme(run, _FLOOR_MUSIC, _BATTLE_VOL)
	elif state == "resting" or state == "floorboard":
		_hold_street()
		_play_theme(run, _WAIT_MUSIC, _WAIT_VOL)
	elif state == "victory" or state == "failed" or state == "won":
		_hold_street()
		_quiet()
	else:
		_quiet()
	_banner.visible = true
	if not state in ["resting", "floorboard", "riding"]:
		_bounty_tag.visible = false
	if state == "boarding" or state == "closing":
		_banner.visible = false
		_present_board(run, delta)
		return
	if state == "resting":
		_say_bounty(run)
		_offer_next(run)
		if not place.is_empty():
			_offer_way_out(run)
			_check_harder(run)
		_step_far_car(run, delta)
		return
	if state == "floorboard":
		_say_bounty(run)
		if _in_far_car(run, ToonNet.peer_id()):
			_present_out(run, delta)
		else:
			# Someone else is in the car. This toon still has the room, and can
			# see the clock and the others waiting.
			_offer_next(run)
			if not place.is_empty():
				_offer_way_out(run)
				_check_harder(run)
			_paint_clock(_out, not bool(run.get("depart", false)), float(run.get("left", 0.0)))
			_step_far_car(run, delta)
		return
	_hide_board_gui()
	_release_riders()
	if state == "riding":
		_floor_out = false
		_say_bounty(run)
		_aim_ride(6.0 - float(run.get("left", 0.0)))
		_pose_ride(run, delta)
		return
	elif state == "won":
		_credit_place(run)
		_play_win(run, delta)
		_banner.visible = String(place.get("won", "")) != ""
		_banner.text = String(place.get("won", ""))
		return
	elif state == "failed" and not place.is_empty():
		_banner.text = String(place["lost"])
	elif state == "victory":
		_banner.text = "You took the building back!"
	elif state == "failed":
		_banner.text = "The Cogs kept the building."
	elif fight_state == "reserves":
		var star := _SCENES.arriving(fight)
		_banner.visible = false
		_speak_away(star, _reserve_elapsed(fight, 0.0))
	elif state == "battle":
		_banner.visible = false
	else:
		_banner.text = "The elevator is closing"
	if state == "battle":
		return
	var toon := _toon()
	if toon == null or _car == null:
		return
	var seat := _seat(run)
	toon.call("visit_friend", seat, 180.0)


func _present_victory(run: Dictionary, delta: float) -> void:
	_keep_held()
	_drop_floor()
	_credit_building(run)
	_banner.visible = false
	_hide_board_gui()
	var block := int(run.get("block", 0))
	var buildings := _buildings()
	var elevator := _street_elevator(block)
	if buildings != null:
		buildings.call("set_story", block, -1)
	var state := String(run.get("state", ""))
	var left := _smooth_left(run, delta)
	var elapsed := (_EXIT_OPEN + _EXIT_RUN) - left
	if state == "liberating":
		elapsed = _EXIT_OPEN + _EXIT_RUN
	var closed := 0.0
	if elapsed < _EXIT_OPEN:
		closed = 1.0 - clampf(elapsed / _EXIT_OPEN, 0.0, 1.0)
		if elapsed > 0.05:
			_once("victory-open", _OPEN_SFX)
	if buildings != null:
		buildings.call("set_doors", block, closed)
	if elevator == null:
		return
	var frame := elevator.global_transform
	if buildings != null:
		frame = buildings.call("elevator_frame", block, elevator)
	var face_out := _out_heading(elevator)
	var face_in := wrapf(face_out + 180.0, 0.0, 360.0)
	var run_age := clampf(elapsed - _EXIT_OPEN, 0.0, _EXIT_RUN)
	# The street around the building is solid again by the time the doors are open.
	if _outs.is_empty() or (run_age > 0.0 and _outs_run != int(run.get("id", 0))):
		if run_age > 0.0:
			_outs_run = int(run.get("id", 0))
		_outs = _exit_spots(block, elevator)
	var index := 0
	for item in run.get("toons", []):
		if not (item is Dictionary):
			continue
		var rider: Dictionary = item
		var peer := int(rider.get("id", 0))
		var seat := index
		if rider.has("seat"):
			seat = int(rider.get("seat", index))
		var stands := _street_stand(elevator)
		var stand: Vector3 = stands[seat % stands.size()]
		var out_point: Vector3 = frame.affine_inverse() * (_outs[seat % _outs.size()] + Vector3.UP * 0.1)
		var mid := Vector3(stand.x, stand.y - 5.0, stand.z)
		var local := stand
		var heading := face_out
		var running := false
		if run_age <= 0.0:
			local = stand
		elif run_age < 0.25:
			local = stand.lerp(mid, run_age / 0.25)
			heading = _heading_of(frame.basis * (mid - stand))
			running = true
		elif run_age < 0.75:
			local = mid.lerp(out_point, (run_age - 0.25) / 0.5)
			heading = _heading_of(frame.basis * (out_point - mid))
			running = true
		else:
			local = out_point
			var turn := clampf((run_age - 0.75) / 0.25, 0.0, 1.0)
			var traveled := _heading_of(frame.basis * (out_point - mid))
			heading = rad_to_deg(lerp_angle(deg_to_rad(traveled), deg_to_rad(face_in), turn))
		var pos: Vector3 = frame * local
		if not _riders.has(peer):
			_riders[peer] = {"pose": ""}
		var info: Dictionary = _riders[peer]
		_put_rider(peer, pos, heading, running, delta, info)
		if peer == ToonNet.peer_id():
			_planted = true
			_plant = pos
			_plant_heading = heading
		index += 1
	_aim_victory(frame, state == "liberating")


## Clear of the shop that is coming back, and on the sidewalk where no Cog can start a battle.
func _exit_spots(block: int, elevator: Node3D) -> Array[Vector3]:
	var buildings := _buildings()
	if buildings != null:
		return buildings.call("exit_spots", block, elevator)
	var out: Array[Vector3] = []
	for spot in _OUT:
		out.append(elevator.global_transform * spot)
	return out


func _drop_floor() -> void:
	if _room == null:
		return
	_drop_room()
	_quiet_field()
	_clear_cogs()
	_quiet()
	_release_street()


## Flowers come up where the boss fell, and what it was carrying floats down.
func _play_win(run: Dictionary, delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if _room == null or camera == null:
		return
	var about := _PLACES.of(String(run["place"]))
	var age := _RUNS.WIN_TIME - _smooth_left(run, delta)
	var spot := _room.global_position + Vector3(0.0, 0.0, -4.0)
	if _win_props.is_empty():
		_win_fov = camera.fov
		for path: String in about["win"]:
			var prop := (load(path) as PackedScene).instantiate() as Node3D
			_room.add_child(prop)
			_win_props.append(prop)
	if _RUNS.is_deep(run):
		_DEEP_WIN.pose(_room, _win_props, camera, age, delta)
		return
	if String(run["place"]) == _PLACES.GROUNDBREAKER:
		_WIN.pose(_room, _win_props, camera, age, delta)
		return
	if String(run["place"]) == _PLACES.METRONOME:
		_STUDIO_WIN.pose(_room, _win_props, camera, age, delta)
		return
	if String(run["place"]) == _PLACES.CRITIC:
		_THEATER_WIN.pose(_room, _win_props, camera, age, delta, int(run.get("stars", 1)))
		return
	if String(run["place"]) == _PLACES.AUDITOR:
		_NIGHT_WIN.pose(_room, _win_props, camera, age, delta)
		return
	if String(run["place"]) == _PLACES.LAWBOT:
		_SNOW_WIN.pose(_room, _win_props, camera, age, delta)
		return
	if String(run["place"]) == _PLACES.BLANKET:
		_DAMP_WIN.pose(_room, _win_props, camera, age, delta)
		return
	if String(run["place"]) == _PLACES.PRESSURE:
		_STEAM_WIN.pose(_room, _win_props, camera, age, delta)
		return
	if String(run["place"]) == _PLACES.LOCKOUT:
		_LOCK_WIN.pose(_room, _win_props, camera, age, delta)
		return
	if String(run["place"]) == _PLACES.SWEEP:
		_SWEEP_WIN.pose(_room, _win_props, camera, age, delta)
		return
	if String(run["place"]) == _PLACES.MANAGER:
		_LET_GO.pose(_room, _win_props, camera, age, delta)
		return
	if String(run["place"]) == _PLACES.MASTERMIND:
		_POPCORN.pose(_room, _win_props, camera, age, delta)
		return
	var grown := clampf((age - 0.6) / 0.7, 0.0, 1.0)
	var bounce := 1.0 + sin(grown * PI) * 0.35 if grown > 0.0 else 0.0
	_win_props[0].global_transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(grown * bounce, 0.001)), spot)
	var fall := clampf(age / 4.0, 0.0, 1.0)
	var sway := (1.0 - fall) * 1.6
	var low := spot + Vector3(3.6 + sin(age * 2.3) * sway, lerpf(12.0, 1.9, fall) + (sin(age * 2.0) * 0.12 if fall >= 1.0 else 0.0), 3.0)
	_win_props[1].global_transform = Transform3D(Basis.from_euler(Vector3(sin(age * 2.3) * sway * 0.35, -PI * 0.5 + 0.25, sin(age * 1.9) * sway * 0.3)), low)
	camera.global_position = _room.global_position + Vector3(3.6 - age * 0.25, 5.2, 13.0)
	camera.look_at(spot + Vector3(1.0, 2.4, 0.0), Vector3.UP)
	camera.fov = 50.0


## Beating the boss counts for every Toon who is still standing.
## How strong a mini-boss will be when somebody here has a Bounty on him. The level is only
## told once it is the same for everyone who may still get into the lift, or has left with it.
func _say_bounty(run: Dictionary) -> void:
	var place := String(run.get("place", ""))
	_banner.visible = false
	if not _SCALE.HOME.has(place):
		_bounty_tag.visible = false
		return
	var toons: Array = run.get("toons", [])
	var key := int(run.get("id", 0))
	var wanted := false
	for toon: Dictionary in toons:
		wanted = wanted or bool(toon.get("bounty", false))
		key = key * 31 + int(toon.get("step", -1)) * 2 + int(bool(toon.get("bounty", false)))
	if not wanted:
		_bounty_tag.visible = false
		return
	var left := String(run.get("state", "")) == "riding"
	key = key * 2 + int(left)
	if key != _bounty_key or _bounty_says == "":
		_bounty_key = key
		var level := _SCALE.level_for(place, toons) if left else _SCALE.sure_level(place, toons)
		_bounty_says = "Bounty: Level %d" % level if level > 0 else "Bounty fight"
	if _bounty_tag.text != _bounty_says:
		_bounty_tag.text = _bounty_says
	var toon := _toon()
	var book: Variant = toon.get("_book") if toon != null else null
	_bounty_tag.visible = not (is_instance_valid(book) and bool(book.is_open()))


func _credit_place(run: Dictionary) -> void:
	_keep_held()
	if _credited_run == int(run.get("id", 0)):
		return
	_credited_run = int(run.get("id", 0))
	var tasks := ToonTasks.live()
	for toon: Dictionary in run.get("toons", []):
		if tasks != null and int(toon.get("id", 0)) == ToonNet.peer_id() and int(toon.get("hp", 0)) > 0:
			var id := String(run["place"])
			if _RUNS.is_deep(run):
				_credit_deep(run, tasks)
				return
			if id == _PLACES.CRITIC:
				_BEANS.earn(_CROWD.BEANS_PER_STAR * int(run.get("stars", 1)) * int(preload("res://scenes/shticker/calendar_holidays.gd").bean_scale("boss")))
			if bool(run.get("tough", false)):
				_BEANS.add_beans(_PLACES.hard_beans(id))
				_toon().call("show_notice", "You beat %s in Hard Mode! Here are %d extra jellybeans." % [String((_PLACES.of(id)["boss"] as Dictionary)["name"]), _PLACES.hard_beans(id)])
			tasks.note_mini_boss(id, int(_PLACES.of(id)["zone"]))
			tasks.note_bounty(_PLACES.gallery_id(id), run.get("facts", {}))
			# The victory screen is over by now, and the next battle did not earn this.
			tasks.take_quest_gains()


## A Cog Stronghold pays in jellybeans and the best SOS cards, and counts as a very tall building.
func _credit_deep(run: Dictionary, tasks: ToonTasks) -> void:
	var id := String(run["place"])
	var beans := _DEEP.beans(id)
	_BEANS.add_beans(beans)
	var card := String(load("res://scenes/cog_hq/boss_rewards.gd").call("grant_field_sos", _DEEP.SOS))
	card = card.trim_prefix("Thanks for the rescue!").strip_edges()
	var words := "You beat %s! Here are %d jellybeans.%s" % [String(run.get("title", "the Stronghold")), beans, "\n" + card if card != "" else ""]
	(load("res://scenes/achievements/achievements.gd") as GDScript).call("note", "fort")
	(load("res://scenes/achievements/achievements.gd") as GDScript).call("note_once", "fort:" + id)
	tasks.note_events([{"kind": "fort", "place": int(_DEEP.of(id)["zone"])}] as Array[Dictionary])
	tasks.note_building(String(run.get("track", "")), _DEEP.FLOORS - 1, int(_DEEP.of(id)["zone"]), _victor_laff(run))
	tasks.take_quest_gains()
	# The banner comes down first.
	await get_tree().create_timer(5.5).timeout
	if is_inside_tree() and _toon() != null:
		_toon().call("show_notice", words)


## The last battle is won. Counting the building now puts its ToonTask on this reward card.
func credit_if_last() -> void:
	var run := _mine()
	if not run.is_empty() and String(run.get("place", "")) == "" and int(run.get("floor", 0)) >= int(run.get("floors", 1)) - 1:
		_credit_building(run, true)


## on_card is for a win that the reward card is about to show. Counted any later, the card is over
## by then, and the next battle did not earn this.
func _credit_building(run: Dictionary, on_card := false) -> void:
	var run_id := int(run.get("id", 0))
	if _credited_run == run_id:
		return
	var mine := false
	for item in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == ToonNet.peer_id():
			mine = int((item as Dictionary).get("hp", 0)) > 0
	if not mine:
		return
	_credited_run = run_id
	var tasks := ToonTasks.live()
	if tasks == null:
		return
	var zone := _zone()
	if bool(run.get("cogdo", false)):
		var rewards = load("res://scenes/cog_hq/boss_rewards.gd")
		var stars := int(run.get("office_stars", 1))
		_rescue_line = String(rewards.call("grant_field_sos", stars))
		# A field office is its own objective. It does not count as a cog building.
		tasks.note_field(zone, _victor_laff(run), String(run.get("track", "s")), stars)
		if not on_card:
			tasks.take_quest_gains()
		return
	# A shared building counts for a task about any of its departments.
	var depts := String(run.get("mix", ""))
	if depts == "":
		depts = String(run.get("track", ""))
	tasks.note_building(depts, int(run.get("floors", 1)), zone, _victor_laff(run))
	if not on_card:
		tasks.take_quest_gains()


## The number of the street outside.
func _zone() -> int:
	var host := get_parent()
	var path := ""
	if host != null:
		path = host.scene_file_path
	if path == "" and get_tree().current_scene != null:
		path = get_tree().current_scene.scene_file_path
	return int(preload("res://scenes/interiors/shop_door.gd").street_zone(path))


func _victor_laff(run: Dictionary) -> Array:
	var found: Array = []
	var me := ToonNet.peer_id()
	for item in run.get("toons", []):
		if not (item is Dictionary):
			continue
		var toon: Dictionary = item
		if int(toon.get("id", -1)) == me:
			continue
		if int(toon.get("hp", 1)) <= 0:
			continue
		found.append(int(toon.get("max_hp", 0)))
	return found


var _march_key := ""
var _march_age := 0.0


func _reserve_elapsed(fight: Dictionary, delta: float) -> float:
	var span := maxf(float(fight.get("reserve_span", 3.0)), 0.1)
	var posted := float(fight.get("left", span))
	var key := "%s:%s" % [int(fight.get("id", 0)), int(fight.get("seq", 0))]
	if key != _reserve_key:
		_reserve_key = key
		_reserve_left = posted
		_reserve_age = 0.0
	elif posted != _reserve_posted and absf(posted - (_reserve_left - _reserve_age)) > 0.75:
		_reserve_left = posted
		_reserve_age = 0.0
	else:
		_reserve_age += delta
	_reserve_posted = posted
	return clampf(span - maxf(_reserve_left - _reserve_age, 0.0), 0.0, span)


func _smooth_left(run: Dictionary, delta: float) -> float:
	var key := "%s:%s" % [run.get("id", 0), run.get("state", "")]
	var posted := float(run.get("left", 0.0))
	if key != _clock_key:
		_clock_key = key
		_clock_left = posted
		_clock_age = 0.0
	elif posted != _clock_posted and absf(posted - (_clock_left - _clock_age)) > 0.45:
		_clock_left = posted
		_clock_age = 0.0
	else:
		_clock_age += delta
	_clock_posted = posted
	return maxf(_clock_left - _clock_age, 0.0)


## walkOutCameraTrack. 32.5 out, 9.4 up and tilted down 12 degrees while the
## toons run out, then 17 up and 13 degrees while the shop comes back.
func _aim_victory(frame: Transform3D, high: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var shot := "high" if high else "low"
	if _victory_shot != shot:
		_victory_shot = shot
		var out := frame.basis * Vector3(0.0, -1.0, 0.0)
		out.y = 0.0
		out = out.normalized()
		var tilt := deg_to_rad(13.0 if high else 12.0)
		_victory_cam = frame.origin + out * 32.5 + Vector3.UP * (17.0 if high else 9.4)
		_victory_look = _victory_cam - out * cos(tilt) * 10.0 - Vector3.UP * sin(tilt) * 10.0
	camera.global_position = _victory_cam
	camera.fov = 75.0 if high else 52.0
	if camera.global_position.distance_squared_to(_victory_look) > 0.04:
		camera.look_at(_victory_look, Vector3.UP)


## The parts of a visit that only a Field Office has.
func _show_field(run: Dictionary, state: String, delta: float) -> void:
	_room_age += delta
	if _cage != null:
		_tick_penthouse(delta)
	if int(run.get("floor", 0)) == 0:
		_use_game(String(run.get("track", "s")))
	if state == "riding" and int(run.get("floor", 0)) == 0:
		_maze.call("prepare", run, _RUNS.room_origin(int(run.get("block", 0))) + _MAZE_AT, _field_card())
	elif state == "maze" or state == "mazeend":
		_hold_street()
		_banner.visible = false
		var walker := _toon()
		_maze.call("prepare", run, _RUNS.room_origin(int(run.get("block", 0))) + _MAZE_AT, _field_card())
		_slide(_car, 1.0 - clampf(2.0 - _field_age("maze", delta) * 0.5, 0.0, 1.0))
		_release_riders()
		_maze.call("play", run, delta, walker)
	elif state == "riding":
		# CogdoElevatorMovie, five seconds of the ride up.
		var since := 6.0 - float(run.get("left", 0.0))
		if since < 5.0:
			_say_field(_maze_words(run))
		else:
			_quiet_field()
	elif state == "suite":
		_hold_street()
		_banner.visible = false
		_present_suite(run, delta)
	elif state == "rescue":
		_hold_street()
		_banner.visible = false
		_play_theme(run, _WAIT_MUSIC, _WAIT_VOL)
		_present_rescue(run, delta)
	else:
		_quiet_field()


## Seconds this client has spent in one part of the visit.
func _field_age(part: String, delta: float) -> float:
	if String(get_meta("field_part", "")) != part:
		set_meta("field_part", part)
		set_meta("field_age", 0.0)
	set_meta("field_age", float(get_meta("field_age")) + delta)
	return float(get_meta("field_age"))


## The maze and the Executive Suite share one card. Making it twice froze both.
func _field_card() -> Node:
	if _field == null:
		_field = _FIELD_CARD.new()
		add_child(_field)
	return _field


func _say_field(line: String) -> void:
	_field_card().call("say", line, "Executive Suite", true)


## What the maze did to this Toon.
func _maze_words(run: Dictionary) -> String:
	if (run.get("maze_doors", []) as Array).has(ToonNet.peer_id()):
		if _maze_laff > 0:
			return "Great job, Toons!\nThe Jokes you saved gave you %d Laff!" % _maze_laff
		return "Great job, Toons!\nYou made it out with your Jokes!"
	if _maze_laff < 0:
		return "You didn't make it out in time!\nYou lost your Jokes and %d Laff." % -_maze_laff
	return "You didn't make it out in time!\nYou lost your Jokes."


func _quiet_field() -> void:
	if _field != null:
		_field.call("quiet")


## CogdoExecutiveSuiteIntro. The camera rises to look at the cage.
func _present_suite(run: Dictionary, delta: float) -> void:
	_say_field("Oh no, they've got the shop keeper!\nDefeat the Cogs and free the captive.")
	_name_captive()
	_slide(_car, 0.0)
	_slide(_out, 1.0)
	_out_shut = 1.0
	_pose_ride(run, delta)
	var camera := get_viewport().get_camera_3d()
	if camera == null or _room == null:
		return
	if String(get_meta("field_part", "")) != "suite":
		_cam_from = camera.global_position
		set_meta("field_look", camera.global_basis.orthonormalized())
	var age := _field_age("suite", delta)
	var spot := _room.global_position + Vector3(8.0, 13.0, 0.0)
	camera.global_position = _cam_from.lerp(spot, smoothstep(0.0, 1.0, age / 3.0))
	camera.fov = 52.0
	var from: Basis = get_meta("field_look")
	camera.global_basis = from.slerp(Basis.IDENTITY, smoothstep(0.0, 1.0, (age - 2.5) / 0.5))


## __outroPenthouse. The cage comes down, the shopkeeper walks out, says thank
## you with an SOS card and waves goodbye.
func _present_rescue(run: Dictionary, delta: float) -> void:
	_keep_held()
	_quiet_field()
	_hide_board_gui()
	_name_captive()
	_credit_building(run)
	_clear_cogs()
	_slide(_car, 1.0)
	_slide(_out, 1.0)
	var age := _RUNS.RESCUE_TIME - _smooth_left(run, delta)
	if _room == null or _cage == null:
		return
	var origin := _room.global_position
	var index := 0
	for item in run.get("toons", []):
		if not (item is Dictionary):
			continue
		var peer := int((item as Dictionary).get("id", 0))
		if not _riders.has(peer):
			_riders[peer] = {"pose": ""}
		var row: Array[float] = [0.0, -4.0, 4.0, -8.0]
		_put_rider(peer, origin + Vector3(row[index % 4], 0.1, 6.0), 0.0, false, delta, _riders[peer])
		index += 1
	var toon := _toon()
	var camera := get_viewport().get_camera_3d()
	if camera != null and toon != null:
		var mine: Vector3 = toon.call("battle_point")
		camera.global_position = mine + Vector3(0.0, 9.0, 9.0)
		camera.fov = 52.0
		var look := mine + Vector3(5.0, 0.0, -15.0)
		if _captive != null and age > 4.5:
			look = _captive.global_position + Vector3(0.0, 2.0, 0.0)
		camera.look_at(look, Vector3.UP)
	var down := 1.0 - pow(1.0 - clampf(age / 0.75, 0.0, 1.0), 2.0)
	_cage.position = _panda_spot(_cage.position, lerpf(_CAGE_HIGH, _CAGE_LOW, down))
	if age > 0.02:
		_once("cage-lower", _CAGE_LOWER)
	if age > 0.75:
		_once("cage-door", _CAGE_DOOR)
	if _cage_door != null:
		var swing := 1.0 - pow(1.0 - clampf((age - 0.75) / 0.5, 0.0, 1.0), 2.0)
		_cage_door.basis = Basis(Vector3.RIGHT, deg_to_rad(90.0 * swing))
	if _captive == null:
		return
	if age < 1.5:
		return
	_captive_free = true
	var leave := _cage.global_transform * Vector3(0.0, -2.0, 0.0)
	var stop := origin + Vector3(0.0, 0.0, -10.0)
	leave.y = origin.y
	if age < 3.0:
		var along := (age - 1.5) / 1.5
		_captive.global_position = leave.lerp(stop, along)
		var away := _heading_of(stop - leave)
		_stand_captive(rad_to_deg(lerp_angle(deg_to_rad(away), PI, clampf((age - 2.5) / 0.5, 0.0, 1.0))))
		_captive.set_locomotion(3.2, false, false, delta)
		return
	_captive.global_position = stop
	_stand_captive(180.0)
	if age < 4.5:
		_captive_says("Yippee!", 1.5)
		_captive.set_locomotion(0.0, false, age < 4.2, delta)
		return
	if age < _RUNS.RESCUE_TIME - 2.5:
		_captive_says(_thanks(), _RUNS.RESCUE_TIME - 7.0)
	else:
		_captive_says("Bye!", 2.5)
		_captive.play_gesture("wave", 1.0, false)
	_captive.set_locomotion(0.0, false, false, delta)


## A full set of SOS pages gets told so, but still gets thanked.
func _thanks() -> String:
	var thanks := "Thanks for the rescue!"
	if _rescue_line == "":
		return thanks
	return _rescue_line if _rescue_line.begins_with(thanks) else thanks + "\n" + _rescue_line


## The cage hangs in the model's own axes, where up is Z.
func _panda_spot(at: Vector3, height: float) -> Vector3:
	return Vector3(at.x, at.y, height)


func _stand_captive(heading: float) -> void:
	_captive.global_basis = Basis(Vector3.UP, deg_to_rad(heading)) * _PANDA


func _captive_says(line: String, seconds: float) -> void:
	if _rescue_said == line or _captive == null:
		return
	_rescue_said = line
	_captive.set_meta("chat_line", line)
	_captive.set_meta("chat_until", Time.get_ticks_msec() + int(seconds * 1000.0))
	ToonSpeech.npc(_captive, line)


## __makeShopOwnerNpc. The shopkeeper of this very shop, two feet from the bars.
func _make_captive(block: int) -> void:
	_captive_free = false
	_rescue_line = ""
	_rescue_said = ""
	var style := _captive_style(block)
	if style == null:
		return
	_captive = ToonActor.new()
	_captive.name = "Captive"
	_room.add_child(_captive)
	_LOOKS.show(_captive, style, _captive_key(block))
	_captive.set_meta("tag_name", style.first_name)


func _name_captive() -> void:
	if _captive == null or not _captive.has_meta("tag_name"):
		return
	var tags := _name_board()
	if tags == null:
		return
	tags.call("add", _captive, String(_captive.get_meta("tag_name")), "npc")
	_captive.remove_meta("tag_name")


func _name_board() -> Node:
	var toon := _toon()
	return toon.get_node_or_null("Nametags") if toon != null else null


func _drop_room() -> void:
	if _captive != null and is_instance_valid(_captive):
		var tags := _name_board()
		if tags != null:
			tags.call("release", _captive)
	_captive = null
	_cage = null
	_cage_door = null
	_out = null
	_car = null
	if _room != null:
		_room.queue_free()
	_room = null


## The first floor is the maze, so its elevator stands at the maze's own door.
func _build_maze_floor(track: String) -> Node3D:
	var room := Node3D.new()
	var marker := Node3D.new()
	marker.name = "elevator-in"
	room.add_child(marker)
	marker.transform = _GAMES.client(track).call("elevator_frame")
	return room


func _build_penthouse(track: String) -> Node3D:
	var packed := load(_penthouse_path(track)) as PackedScene
	if packed == null:
		return null
	var room := packed.instantiate() as Node3D
	# Nobody walks far here outside of a battle, so only the floor and the outer walls are
	# solid. The walls leave the two elevators open, and those have walls of their own.
	var body := StaticBody3D.new()
	var solids: Array = [[Vector3(130.0, 2.0, 130.0), Vector3(0.0, -1.0, 0.0)]]
	for side: float in [-1.0, 1.0]:
		solids.append([Vector3(2.0, 30.0, 102.0), Vector3(23.9 * side, 15.0, 0.0)])
		for end: float in [-1.0, 1.0]:
			solids.append([Vector3(21.0, 30.0, 2.0), Vector3(14.8 * side, 15.0, 50.1 * end)])
	for solid: Array in solids:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = solid[0]
		shape.shape = box
		shape.position = solid[1]
		body.add_child(shape)
	room.add_child(body)
	# PAINTING_DICT. Four on the walls.
	var art := load(_PORTRAIT.PAINTING) as PackedScene
	for index in 4:
		var hook := _exact_name(room, "loc_painting%d" % (index + 1)) as Node3D
		if hook == null or art == null:
			continue
		var painting := art.instantiate() as Node3D
		hook.add_child(painting)
		_drop_spin(painting)
		_PORTRAIT.hang(painting, track)
	_add_decor(room, track)
	return room


func _decor_path(track: String) -> String:
	var path := _DECOR % String(_DECOR_OF.get(track, ""))
	return path if ResourceLoader.exists(path) else ""


func _add_decor(room: Node3D, track: String) -> void:
	var path := _decor_path(track)
	var packed := load(path) as PackedScene if path != "" else null
	if packed == null:
		return
	var decor := packed.instantiate() as Node3D
	room.add_child(decor)
	for called: String in _DECOR_SPOTS:
		var piece := _exact_name(decor, called) as Node3D
		if piece == null:
			continue
		var spot: Vector4 = _DECOR_SPOTS[called]
		piece.position = Vector3(spot.x, spot.y, spot.z)
		piece.rotation_degrees = Vector3(0.0, spot.w, 0.0)


func _penthouse_path(track: String) -> String:
	var own := _OWN_PENTHOUSE % track
	return own if ResourceLoader.exists(own) else _PENTHOUSE


func _car_path(track: String) -> String:
	var own := _OWN_CAR % track
	return own if ResourceLoader.exists(own) else _SUITE_CAR


## The cage door swings with the cage, and a few cards always face the camera.
func _rig_penthouse(block: int) -> void:
	_cage = _exact_name(_room, "cage") as Node3D
	_cage_door = _exact_name(_room, "cage_door") as Node3D
	if _cage == null:
		return
	if _cage_door != null:
		_cage_door.reparent(_cage, true)
	_make_captive(block)
	var cards: Array[Node3D] = []
	for wanted: String in ["hook__billboard", "floorLamp1__billboard", "floorLamp2__billboard", "floorLamp3__billboard", "floorLamp4__billboard"]:
		var card := _exact_name(_room, wanted) as Node3D
		if card != null:
			card.set_meta("rest_basis", card.basis)
			cards.append(card)
	var blinkers: Array[Node] = []
	for wanted: String in ["seq_node_counterFlash_GRP", "seq_node_monitorFlicker_GRP", "seq_node_monitorFlicker_GRP1"]:
		var blinker := _exact_name(_room, wanted)
		if blinker != null:
			blinkers.append(blinker)
	_room.set_meta("cards", cards)
	_room.set_meta("blinkers", blinkers)


func _tick_penthouse(delta: float) -> void:
	if _room == null or not _room.has_meta("cards"):
		return
	for blinker: Node in _room.get_meta("blinkers"):
		var shown := int(_room_age * 4.0) % maxi(blinker.get_child_count(), 1)
		for index in blinker.get_child_count():
			(blinker.get_child(index) as Node3D).visible = index == shown
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		for card: Node3D in _room.get_meta("cards"):
			var gap := camera.global_position - card.global_position
			# A Panda billboard shows its -Y face. Turn it about its own Z.
			card.basis = Basis(Vector3(0, 0, 1), atan2(gap.x, gap.z)) * (card.get_meta("rest_basis") as Basis)
	if _captive != null and not _captive_free:
		_captive.global_position = _cage.global_transform * Vector3(0.0, -2.0, 0.0)
		_stand_captive(180.0)
		_captive.set_locomotion(0.0, false, false, delta)


## The shopkeeper of this shop, or empty when it has none.
func _captive_npc(block: int) -> Dictionary:
	var door := preload("res://scenes/interiors/shop_door.gd")
	var path := ""
	var host := get_parent()
	if host != null:
		path = host.scene_file_path
	var street := int(door.street_zone(path))
	var zone := street - street % 100 + 500 + block
	var row: Dictionary = door.record(zone)
	var npcs: Array = row.get("npcs", [])
	return npcs[0] if not npcs.is_empty() and npcs[0] is Dictionary else {}


func _captive_key(block: int) -> String:
	return str(int(_captive_npc(block).get("id", 0)))


func _captive_style(block: int) -> ToonStyle:
	var npc := _captive_npc(block)
	var dna: Array = npc.get("dna", [])
	if dna.size() < 14:
		return null
	var style := ToonStyle.new()
	style.first_name = String(npc.get("name", "Shopkeeper"))
	style.head = String(dna[0])
	style.torso = String(dna[1])
	style.legs = String(dna[2])
	style.gender = String(dna[3])
	style.arm_color = int(dna[4])
	style.glove_color = int(dna[5])
	style.leg_color = int(dna[6])
	style.head_color = int(dna[7])
	style.top_tex = int(dna[8])
	style.top_color = int(dna[9])
	style.bot_tex = int(dna[12])
	style.bot_color = int(dna[13])
	return style


func _ensure_room(run: Dictionary) -> void:
	var block := int(run.get("block", 0))
	var kind := String(run.get("room", "lobby"))
	if kind == "":
		kind = "lobby"
	var office: bool = run.get("cogdo", false) == true
	if office:
		kind = "maze" if int(run.get("floor", 0)) == 0 else "penthouse"
	var mix := String(run.get("mix", ""))
	if _room != null and int(_room.get_meta("block", -1)) == block and String(_room.get_meta("kind", "")) == kind and String(_room.get_meta("mix", "")) == mix and int(_room.get_meta("spot", 0)) == int(run.get("spot", 0)) and String(_room.get_meta("track", "")) == String(run.get("track", "")):
		return
	if _room != null:
		_drop_room()
		_clear_cogs()
	var packed := _LOBBY
	if kind == "hall":
		packed = _HALL
	elif kind == "office":
		packed = _OFFICE
	var rooms := _own_rooms(run)
	if not rooms.is_empty():
		var path := String(rooms.get(kind, rooms["lobby"]))
		var shared := _next_scene if path == _next_path else null
		if shared == null:
			shared = load(path) as PackedScene
		if shared != null:
			packed = shared
	if kind == "maze":
		_room = _build_maze_floor(String(run.get("track", "s")))
	elif kind == "penthouse":
		_room = _build_penthouse(String(run.get("track", "s")))
	else:
		_room = packed.instantiate() as Node3D
	if _room == null:
		return
	_room.name = "SuitFloor"
	_room.set_meta("block", block)
	_room.set_meta("kind", kind)
	_room.set_meta("mix", mix)
	_room.set_meta("track", String(run.get("track", "")))
	_room.set_meta("spot", int(run.get("spot", 0)))
	_room.position = _RUNS.room_at(run)
	add_child(_room)
	if office:
		_fit_field_room(run, kind)
		return
	if mix != "":
		_show_departments(_room, mix)
		if kind == "office":
			_back_gallery(_room)
			_gild_statues(_room)
		elif kind == "lobby":
			_back_floor(_room)
	elif rooms == _PROTO_ROOMS:
		_PROTO_FLOOR.new().dress(_room, kind)
	var deep: Node3D = null
	if _RUNS.is_deep(run):
		deep = _DEEP_FLOOR.new()
		deep.call("furnish", _room, kind, String(run.get("track", "")))
	# The gallery brings its own simple collision, with ramps over the stairs.
	if _room.find_children("*", "StaticBody3D", true, false).is_empty():
		_solid_room(_room)
	# The floor model marks elevator-in and elevator-out. The cars hang on those.
	# A mini-boss's waiting room has its front door there instead.
	var place := String(run.get("place", ""))
	var lift := load(String(_PLACES.of(place)["lift"])) as PackedScene if place != "" else _ELEVATOR
	_car = _park_car("In", _find(_room, "elevator-in"), lift) if kind != "lobby" or place == "" else null
	_out = _park_car("Out", _find(_room, "elevator-out"), lift)
	for car: Node3D in [_car, _out]:
		_car_collar(car)
	if deep != null:
		deep.call("paint_lift", _car)
		deep.call("paint_lift", _out)
	if place == "":
		var depts := mix if mix != "" else String(run.get("track", "c"))
		for car: Node3D in [_car, _out]:
			if car != null:
				# The car is Z-up with its back wall at Y 6.8. Turn it to the doors.
				_hang_plaque(car, depts, Vector3(0.0, 6.74, 6.36), Vector3(90.0, 0.0, 0.0), 1.4)
		# The department's boards at the ends of the lobby hang where the plaques go.
		for board: Node in _room.find_children("*_EndBay_*", "Node3D", true, false):
			(board as Node3D).visible = false
		var spots: Dictionary = _PLAQUE_SPOTS["shared" if mix != "" else ("proto" if rooms == _PROTO_ROOMS else "own")]
		for spot: Array in spots.get(kind, spots["lobby"]):
			var at: Vector3 = spot[0]
			for side: float in ([1.0] if is_zero_approx(at.x) else [-1.0, 1.0]):
				var turn: float = {"out": 0.0, "in": 180.0}.get(spot[2], -90.0 * side)
				var plaque := _hang_plaque(_room, depts, Vector3(at.x * side, at.y, at.z), Vector3(0.0, turn, 0.0), spot[1])
				# These have no wall behind them: beside the cubicle floor, and by the gallery's stairs.
				if rooms != _PROTO_ROOMS and at.x > 0.0 and (kind == "hall" or (mix != "" and kind == "office" and turn == 0.0)):
					_plaque_posts(plaque, at.y / float(spot[1]))
	_slide(_car, 1.0)
	_slide(_out, 1.0)


## The plaque with the building's departments lit up.
func _hang_plaque(on: Node3D, depts: String, spot: Vector3, turn: Vector3, size: float) -> Node3D:
	var plaque: Node3D = preload("res://scenes/streets/street_buildings.gd").dept_plaque(depts, true)
	if plaque == null:
		return null
	on.add_child(plaque, true)
	plaque.position = spot
	plaque.rotation_degrees = turn
	plaque.scale = Vector3.ONE * size
	return plaque


## Stands a plaque on two steel posts, and keeps Toons from walking through it.
func _plaque_posts(plaque: Node3D, high: float) -> void:
	if plaque == null:
		return
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.3, 0.33, 0.38)
	steel.roughness = 1.0
	var pole := BoxMesh.new()
	pole.size = Vector3(0.16, high + 0.5, 0.16)
	pole.material = steel
	for side: float in [-1.6, 1.6]:
		var post := MeshInstance3D.new()
		post.name = "Post"
		post.mesh = pole
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plaque.add_child(post, true)
		post.position = Vector3(side, 0.25 - high * 0.5, -0.1)
	var box := BoxShape3D.new()
	box.size = Vector3(4.6, high + 0.77, 0.4)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = Vector3(0.0, (0.77 - high) * 0.5, 0.0)
	var body := StaticBody3D.new()
	body.name = "PlaqueBody"
	body.add_child(shape)
	plaque.add_child(body)


func _fit_field_room(run: Dictionary, kind: String) -> void:
	var car := load(_car_path(String(run.get("track", "s")))) as PackedScene
	if kind == "maze":
		_room.position += _MAZE_AT
		_car = _park_car("In", _find(_room, "elevator-in"), car)
		_out = null
		_seal_field_car(_car)
		_BUILDINGS.lift_stars(_car, int(run.get("office_stars", 1)))
		_slide(_car, 1.0)
		return
	_car = _park_car("In", _exact_name(_room, "elevatorIN_node") as Node3D, car)
	_out = _park_car("Out", _exact_name(_room, "elevatorOUT_node") as Node3D, car)
	for shaft: Node3D in [_car, _out]:
		var frame := _exact_name(shaft, "frame") as Node3D
		if frame != null:
			frame.visible = false
		_seal_field_car(shaft)
		_BUILDINGS.lift_stars(shaft, int(run.get("office_stars", 1)))
	_slide(_car, 1.0)
	_slide(_out, 1.0)
	_rig_penthouse(int(run.get("block", 0)))


## A Field Office's car has its doors further out than the others, so it has its own solid ones.
func _seal_field_car(car: Node3D) -> void:
	if car == null:
		return
	_BUILDINGS.seal_lift(car)
	var old := car.get_node_or_null("CarDoors")
	if old != null and car.get_node_or_null("LiftDoors") != null:
		car.remove_child(old)
		old.queue_free()


## The rooms of a building that does not use the original three. Empty when it does.
func _own_rooms(run: Dictionary) -> Dictionary:
	if bool(run.get("cogdo", false)):
		return {}
	if String(run.get("place", "")) != "":
		return _PLACES.of(String(run["place"]))["rooms"]
	if String(run.get("mix", "")) != "":
		return _MIXED_ROOMS
	var track := String(run.get("track", ""))
	return _PROTO_ROOMS if track == "p" else _DEPT_ROOMS.get(track, {})


## The big textured rooms take most of a second to load, which froze the elevator
## ride. The battle on the floor below is plenty of time to do it quietly.
func _load_ahead(run: Dictionary) -> void:
	if bool(run.get("cogdo", false)):
		# The maze is read while the party boards, and the penthouse during the maze.
		if int(run.get("floor", 0)) == 0:
			var track := String(run.get("track", "s"))
			var ahead: PackedStringArray = _GAMES.client(track).call("files", _LAYOUTS.of(run))
			ahead.append(_car_path(track))
			if String(run.get("state", "")) in ["maze", "mazeend"]:
				ahead = PackedStringArray(_PORTRAIT.files(track))
				ahead.append(_penthouse_path(track))
				if _decor_path(track) != "":
					ahead.append(_decor_path(track))
				var block := int(run.get("block", 0))
				if block != _captive_block:
					_captive_block = block
					_captive_clothes = _LOOKS.files(_captive_key(block))
				ahead.append_array(_captive_clothes)
			_warm_up({"ahead": Array(ahead)})
		return
	var rooms := _own_rooms(run)
	var place := String(run.get("place", ""))
	# A mini-boss has no fight below his room, so his is loaded while the Toons are in the lobby.
	var state := String(run.get("state", ""))
	if rooms.is_empty() or (state != "battle" and (place == "" or not state in ["resting", "floorboard"])):
		return
	if place != "":
		_warm_up(_PLACES.of(place))
	var kind: String = _RUNS.room_for(run, int(run.get("floor", 0)) + 1)
	var path := String(rooms.get(kind, ""))
	if path != "":
		_fetch(path)


## The first room of the closest Cog building starts to load while the Toon is
## still on the way over. It used to load as they stepped in, which froze the game.
func _look_ahead(delta: float) -> void:
	if _near_path != "":
		_fetch(_near_path)
	_near_wait -= delta
	if _near_wait > 0.0:
		return
	_near_wait = 0.4
	var toon := _toon()
	if toon == null:
		return
	var here: Vector3 = toon.call("battle_point")
	var best := _NEAR
	for item in _building_rows():
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		var elevator := _street_elevator(int(row.get("block", 0)))
		if elevator == null:
			continue
		var dist := elevator.global_position.distance_to(here)
		row = row.duplicate()
		row["track"] = _RUNS.shown_track(row, ToonNet.district_id())
		var path := String(_own_rooms(row).get("lobby", ""))
		if dist < best and path != "":
			best = dist
			_near_path = path


func _fetch(path: String) -> void:
	if path != _next_path:
		_next_path = path
		_next_scene = null
		if ResourceLoader.load_threaded_request(path) != OK:
			_next_path = ""
		return
	if _next_scene == null and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
		_next_scene = ResourceLoader.load_threaded_get(path) as PackedScene


## The crowd and the scoreboard of the Critic's theater. See theater_show.gd.
func _show_theater(run: Dictionary, fight: Dictionary, delta: float) -> void:
	if _room == null or String(_room.get_meta("kind", "")) != "office":
		return
	var theater := _room.get_node_or_null("TheaterShow")
	if theater == null:
		theater = _THEATER.new()
		theater.name = "TheaterShow"
		_room.add_child(theater)
		theater.call("fill", run, _suit_timing())
	theater.call("watch", fight, delta)


## The lights and the bills of the Night Auditor's counting room. See night_show.gd.
func _show_counting(fight: Dictionary, delta: float) -> void:
	if _room == null or String(_room.get_meta("kind", "")) != "office":
		return
	var show := _room.get_node_or_null("NightShow")
	if show == null:
		show = _NIGHT_SHOW.new()
		show.name = "NightShow"
		_room.add_child(show)
	show.call("watch", fight, delta)


## The Branch Manager's chair, his trees, and the leaves. See timber_show.gd.
func _show_deck(fight: Dictionary, delta: float) -> void:
	if _room == null or String(_room.get_meta("kind", "")) != "office":
		return
	var show := _room.get_node_or_null("TimberShow")
	if show == null:
		show = _TIMBER_SHOW.new()
		show.name = "TimberShow"
		_room.add_child(show)
	show.call("watch", fight, delta)


## The Mastermind's scarecrow, his tubes and his storm. See tank_show.gd.
func _show_cellar(fight: Dictionary, delta: float) -> void:
	if _room == null or String(_room.get_meta("kind", "")) != "office":
		return
	var show := _room.get_node_or_null("TankShow")
	if show == null:
		show = _TANK_SHOW.new()
		show.name = "TankShow"
		_room.add_child(show)
	show.call("watch", fight, delta)


## The snow in the Abominable Lawbot's court. See snow_show.gd.
func _show_court(fight: Dictionary) -> void:
	if _room == null or String(_room.get_meta("kind", "")) != "office":
		return
	var show := _room.get_node_or_null("SnowShow")
	if show == null:
		show = _SNOW_SHOW.new()
		show.name = "SnowShow"
		_room.add_child(show)
	show.call("watch", fight)


## The water in the Wet Blanket's attic. See damp_show.gd.
func _show_attic(fight: Dictionary) -> void:
	if _room == null or String(_room.get_meta("kind", "")) != "office":
		return
	var show := _room.get_node_or_null("DampShow")
	if show == null:
		show = _DAMP_SHOW.new()
		show.name = "DampShow"
		_room.add_child(show)
	show.call("watch", fight)


## The Lockout's vault and padlocks. See lock_show.gd.
func _show_vault(fight: Dictionary, delta: float) -> void:
	if _room == null or String(_room.get_meta("kind", "")) != "office":
		return
	var show := _room.get_node_or_null("LockShow")
	if show == null:
		show = _LOCK_SHOW.new()
		show.name = "LockShow"
		_room.add_child(show)
	show.call("watch", fight, delta)


## The Clean Sweep's brushes, buckets and dust. See dust_show.gd.
func _show_depot(fight: Dictionary, delta: float) -> void:
	if _room == null or String(_room.get_meta("kind", "")) != "office":
		return
	var show := _room.get_node_or_null("DustShow")
	if show == null:
		show = _DUST_SHOW.new()
		show.name = "DustShow"
		_room.add_child(show)
	show.call("watch", fight, delta)
	for cog: Dictionary in fight.get("cogs", []):
		if _DUST.is_sweep(cog):
			for body: Node in _suits.get_children():
				if int(body.get_meta("do_id", 0)) == int(cog["id"]):
					show.call("follow", body)


## The Pressure Point's furnace and all of his steam. See steam_show.gd.
func _show_boiler(fight: Dictionary, delta: float) -> void:
	if _room == null or String(_room.get_meta("kind", "")) != "office":
		return
	var show := _room.get_node_or_null("SteamShow")
	if show == null:
		show = _STEAM_SHOW.new()
		show.name = "SteamShow"
		_room.add_child(show)
	show.call("watch", fight, delta)
	for cog: Dictionary in fight.get("cogs", []):
		if _HEAT.is_boiler(cog):
			for body: Node in _suits.get_children():
				if int(body.get_meta("do_id", 0)) == int(cog["id"]):
					show.call("follow", body)


## Everything else a mini-boss brings along, loaded quietly before it is needed.
## One file at a time. Read all at once, their pictures all reached the graphics card on the
## same frame, and the game froze as the Toons boarded.
func _warm_up(about: Dictionary) -> void:
	for path: String in about.get("ahead", []) + about.get("win", []):
		if not _warm.has(path):
			_warm[path] = null
			ResourceLoader.load_threaded_request(path)
			return
		if _warm[path] == null:
			if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return
			if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
				_warm[path] = ResourceLoader.load_threaded_get(path)
				return


## The statues are nearly all metal in the model. Metal only shows what it
## reflects, and the room has nothing to reflect, so they looked olive. This
## keeps their painted detail and lights it as plain gold.
func _gild_statues(room: Node3D) -> void:
	var done: Dictionary = {}
	for item in room.find_children("*", "MeshInstance3D", true, false):
		var part := item as MeshInstance3D
		if part.mesh == null:
			continue
		for index in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(index) as BaseMaterial3D
			if source == null or not source.resource_name.begins_with("Polished Gold"):
				continue
			if not done.has(source):
				var gold := source.duplicate() as BaseMaterial3D
				gold.metallic = 0.0
				gold.metallic_texture = null
				gold.roughness = 0.45
				gold.roughness_texture = null
				# Brighter than white on purpose, to hold up in the dim room. A glow
				# would need its own shader, and that freezes the first visit.
				gold.albedo_color = Color(1.4, 1.22, 0.7) if source.albedo_texture != null else Color(0.98, 0.7, 0.18)
				done[source] = gold
			part.set_surface_override_material(index, done[source] as Material)


## The camera can swing out past the wall behind a toon, where the floor ends and
## the sky shows. This dark base runs on under the battle floor. The
## cubicle room must not have one, since its walls carry on far below.
func _back_floor(room: Node3D) -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.22, 0.24)
	steel.roughness = 1.0
	var slab := BoxMesh.new()
	slab.size = Vector3(240.0, 0.5, 240.0)
	slab.material = steel
	var back := MeshInstance3D.new()
	# _solid_room leaves anything named shadow alone.
	back.name = "shadow_backing"
	back.mesh = slab
	back.position = Vector3(0.0, -0.8, 0.0)
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(back)


## The gallery's walls only touch the edges of its floor and ceiling, and the sky
## shows through the seams. A plain slab behind each one covers them.
func _back_gallery(room: Node3D) -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.22, 0.24)
	steel.roughness = 1.0
	for height: float in [-0.29, 28.75]:
		var slab := BoxMesh.new()
		slab.size = Vector3(72.0, 0.5, 86.0)
		slab.material = steel
		var back := MeshInstance3D.new()
		# _solid_room leaves anything named shadow alone.
		back.name = "shadow_backing"
		back.mesh = slab
		back.position = Vector3(0.0, height, -3.0)
		back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(back)


## Only the departments that share this building keep their light. The plaques took the place
## of the old wall signs.
func _show_departments(room: Node3D, all_depts: String) -> void:
	var mix: String = preload("res://scenes/streets/street_buildings.gd").shown_departments(all_depts)
	var stand_in := _proto_stand_in(mix)
	for dept: String in _ACCENTS:
		var accent := _exact_name(room, String(_ACCENTS[dept])) as Node3D
		if accent != null:
			accent.visible = mix.contains(dept) or dept == stand_in
			if dept == stand_in:
				_paint_protobot(accent)
	for sign: Node in room.find_children("shadow_Accent_*", "Node3D", true, false):
		(sign as Node3D).visible = false
		# The sign used to hide the lamp's bright spot on the wall. Further out it is a soft wash.
		for lamp: Node in sign.get_parent().find_children("*", "Light3D", false, false):
			(lamp as Light3D).global_position.z += 1.0
	if mix.length() == 2 and String(room.get_meta("kind", "")) == "lobby":
		_flank_elevator(room, mix)


## Which department's light the Protobots borrow. Empty when they are not here.
func _proto_stand_in(mix: String) -> String:
	if mix.contains("p"):
		for dept: String in _PROTO_STAND_INS:
			if not mix.contains(dept):
				return dept
	return ""


## Turns another department's light and painted steel into the Protobots'.
func _paint_protobot(accent: Node3D) -> void:
	for part: Node in accent.find_children("*", "Light3D", true, false):
		(part as Light3D).light_color = _PROTO_WASH
	var mesh := accent as MeshInstance3D
	if mesh == null or mesh.mesh == null:
		return
	for surface: int in mesh.mesh.get_surface_count():
		var source := mesh.get_active_material(surface) as BaseMaterial3D
		if source != null:
			var paint := source.duplicate() as BaseMaterial3D
			paint.albedo_color = _PROTO_STEEL
			mesh.set_surface_override_material(surface, paint)


## Slides the two lights to the wide panels.
func _flank_elevator(room: Node3D, mix: String) -> void:
	var slot := 0
	var shown: Array[String] = []
	for dept: String in _BAY_X:
		if mix.contains(dept):
			shown.append(dept)
	var stand_in := _proto_stand_in(mix)
	if stand_in != "":
		shown.append(stand_in)
	for dept: String in shown:
		if slot >= _WIDE_BAYS.size():
			break
		var accent := _exact_name(room, String(_ACCENTS[dept])) as Node3D
		if accent != null:
			accent.position.x += _WIDE_BAYS[slot] - float(_BAY_X[dept])
		slot += 1


func _park_car(car_name: String, anchor: Node3D, model: PackedScene = _ELEVATOR) -> Node3D:
	var car := model.instantiate() as Node3D
	if car == null or _room == null:
		return null
	car.name = car_name
	if anchor != null:
		anchor.add_child(car)
	else:
		_room.add_child(car)
	car.transform = Transform3D.IDENTITY
	# elevator-in is panda Z-up. The import spins the car onto Godot Y, which
	# lays it on its side in that marker. Clearing the spin stands it up.
	_drop_spin(car)
	car.set_meta("back", car.find_child("Back", true, false))
	preload("res://scenes/streets/street_buildings.gd").frame_solid(car)
	_car_floor(car)
	_car_walls(car)
	_car_sill(car)
	return car


## The frame stops at Z 0 and the room's floor ends in front of it a hair lower,
## so the sky showed under the doors. This closes the gap from just below.
func _car_sill(car: Node3D) -> void:
	var slab := BoxMesh.new()
	# X -9.7..9.7 to reach under the gallery's door posts, Y -0.05..7.35, top at Z -0.04.
	slab.size = Vector3(19.4, 7.4, 0.5)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.22, 0.24)
	steel.roughness = 1.0
	slab.material = steel
	var sill := MeshInstance3D.new()
	sill.name = "CarSill"
	sill.mesh = slab
	sill.position = Vector3(0.0, 3.65, -0.29)
	sill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(sill)


## The hole in the room's wall is a hair wider than the frame, so from the side a line of
## nothing showed next to it. This stands right behind the frame's edge, all the way around.
func _car_collar(car: Node3D) -> void:
	if car == null:
		return
	if _collar == null:
		var steel := StandardMaterial3D.new()
		steel.albedo_color = Color(0.2, 0.22, 0.24)
		steel.roughness = 1.0
		var parts := SurfaceTool.new()
		for item: Array in [[Vector3(0.8, 0.3, 11.6), Vector3(8.15, 0.95, 5.8)], [Vector3(0.8, 0.3, 11.6), Vector3(-8.15, 0.95, 5.8)], [Vector3(17.1, 0.3, 0.8), Vector3(0.0, 0.95, 11.2)]]:
			var bar := BoxMesh.new()
			bar.size = item[0]
			parts.append_from(bar, 0, Transform3D(Basis.IDENTITY, item[1]))
		parts.set_material(steel)
		_collar = parts.commit()
	var collar := MeshInstance3D.new()
	collar.name = "CarCollar"
	collar.mesh = _collar
	collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(collar)


## Nothing is under the room past the frame, so a toon who gets behind the doors
## falls. The panels beside the doors and the car's own walls are always solid.
## The doors have their own body, which _slide turns on while they are shut.
func _car_walls(car: Node3D) -> void:
	# Panda axes: X across, Y in, Z up. The panels stand at Y 0.8, X 4 to 6.84.
	_car_block(car, "CarWalls", [
		[Vector3(4.0, 0.5, 9.0), Vector3(6.0, 1.05, 4.5)],
		[Vector3(4.0, 0.5, 9.0), Vector3(-6.0, 1.05, 4.5)],
		[Vector3(0.5, 6.0, 9.0), Vector3(4.25, 3.8, 4.5)],
		[Vector3(0.5, 6.0, 9.0), Vector3(-4.25, 3.8, 4.5)],
		[Vector3(9.0, 0.5, 9.0), Vector3(0.0, 7.05, 4.5)],
	])
	_car_block(car, "CarDoors", [[Vector3(8.0, 0.7, 9.0), Vector3(0.0, 1.15, 4.5)]])


func _car_block(car: Node3D, block_name: String, boxes: Array) -> void:
	var body := StaticBody3D.new()
	body.name = block_name
	body.collision_layer = 1
	body.collision_mask = 0
	for item: Array in boxes:
		var box := BoxShape3D.new()
		box.size = item[0]
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = item[1]
		body.add_child(shape)
	car.add_child(body)


## Shut doors stop a toon in the room. They never close on a toon in the car.
func _block_doors(car: Node3D, closed: float) -> void:
	var body := car.get_node_or_null("CarDoors") as StaticBody3D
	var past := 1.15
	if body == null:
		body = car.get_node_or_null("LiftDoors") as StaticBody3D
		past = 0.55
	if body == null:
		return
	var shut := closed > 0.9
	var toon := _toon()
	if shut and toon != null:
		var here: Vector3 = car.global_transform.affine_inverse() * (toon.call("battle_point") as Vector3)
		# The doors stand from Y 0.8 to 1.5. A toon pressed against the front of
		# them is at about 0.45, and must not count as inside. A Field Office's are at Y 0.1.
		if absf(here.x) < 4.5 and here.y > past and here.y < 7.5 and absf(here.z) < 6.0:
			shut = false
	var layer := 1 if shut else 0
	if body.collision_layer != layer:
		body.collision_layer = layer


## The elevator ground is a flat polygon over the hole in the suit floor.
func _car_floor(car: Node3D) -> void:
	if car.get_node_or_null("CarFloor") != null:
		return
	var body := StaticBody3D.new()
	body.name = "CarFloor"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# ground mesh: X -4..4, Y 0.8..6.8, top at Z 0.1.
	box.size = Vector3(8.0, 6.0, 0.2)
	shape.shape = box
	shape.position = Vector3(0.0, 3.8, 0.0)
	body.add_child(shape)
	car.add_child(body)


func _sync_cogs(run: Dictionary) -> void:
	var wanted := {}
	for item in run.get("cogs", []):
		if item is Dictionary:
			wanted[int((item as Dictionary).get("id", 0))] = item
	for item in _fight_of(run).get("cogs", []):
		if item is Dictionary and not wanted.has(int((item as Dictionary).get("id", 0))):
			wanted[int((item as Dictionary).get("id", 0))] = item
	var have := {}
	for child in _suits.get_children():
		if child == _floor_tags:
			continue
		have[int(child.get_meta("do_id", 0))] = child
	for id in have.keys():
		if wanted.has(int(id)):
			continue
		var actor: Variant = have[id]
		if not is_instance_valid(actor) or not (actor is Node):
			continue
		var body := actor as Node
		# A drop is still falling when the roster drops a dead cog. Freeing it
		# here crashes the movie on the next frame.
		if bool(body.get_meta("in_fight", false)):
			if body.has_method("fly_away"):
				body.call("fly_away")
			continue
		body.queue_free()
	for id in wanted.keys():
		if have.has(int(id)):
			continue
		var cog: Dictionary = wanted[id]
		var actor := StreetCog.new()
		actor.name = "FloorCog%d" % int(id)
		_suits.add_child(actor)
		var spot := _vec(cog.get("pos", cog.get("from", [])))
		# setup() is the street drop. A floor has no path, so that call removes
		# the suit. present() leaves it standing where the floor placed it.
		actor.present(cog, _suit_timing())
		actor.set_meta("do_id", int(id))
		actor.hold_fight(true, spot, deg_to_rad(float(cog.get("from_h", cog.get("h", 0.0)))))
		# Behind shut doors there is time to build them one at a time.
		if String(run.get("state", "")) == "riding":
			return


func _suit_timing() -> Dictionary:
	if not _timing.is_empty():
		return _timing
	var parsed := CogCatalog.data()
	if not parsed.is_empty():
		var timing: Variant = parsed.get("timing", {})
		if timing is Dictionary:
			_timing = timing
	return _timing


func _clear_cogs() -> void:
	for child in _suits.get_children():
		if child == _floor_tags:
			continue
		if child is Node3D:
			_floor_tags.release(child as Node3D)
		child.queue_free()


## The spot a rider stands in while the doors are open, before the battle run.
func arrival_seat(index: int) -> Vector3:
	if _car == null or _SEATS.is_empty():
		return Vector3.ZERO
	return _car.global_transform * _SEATS[index % _SEATS.size()]


func _seat(run: Dictionary) -> Vector3:
	if _car == null:
		return _RUNS.room_at(run)
	return _car.global_transform * _SEATS[_seat_index(run) % _SEATS.size()]


## __playElevator parents each toon to the in car, setHpr(180) facing out the
## doors, and loop('neutral') for the whole ride.
func _pose_ride(run: Dictionary, delta: float) -> void:
	var heading := _ride_heading()
	var toon := _toon()
	if toon == null or _car == null:
		return
	var index := 0
	for item in run.get("toons", []):
		if not (item is Dictionary):
			continue
		var rider: Dictionary = item
		var peer := int(rider.get("id", 0))
		var seat := index
		if rider.has("seat"):
			seat = int(rider.get("seat", index))
		var spot: Vector3 = _car.global_transform * _SEATS[seat % _SEATS.size()]
		var actor: ToonActor = null
		if peer == ToonNet.peer_id():
			toon.call("visit_friend", spot, heading)
			actor = toon.call("battle_actor")
		else:
			toon.call("pin_remote", peer, spot, heading)
			actor = toon.call("remote_actor", peer)
		if actor != null:
			var token := "%s:%s" % [int(run.get("id", 0)), int(run.get("floor", 0))]
			if _ride_token != token:
				_ride_token = token
				_ride_freed.clear()
			if not _ride_freed.has(peer):
				_ride_freed[peer] = true
				actor.clear_gesture()
				actor.end_action("victory")
			actor.set_locomotion(0.0, false, false, delta)
		index += 1


## setHpr(180) faces the car's -Y, out the doors.
func _ride_heading() -> float:
	return _out_heading(_car)


func _seat_index(run: Dictionary) -> int:
	var index := 0
	var peer := ToonNet.peer_id()
	for rider in run.get("toons", []):
		if rider is Dictionary and int((rider as Dictionary).get("id", 0)) == peer:
			if (rider as Dictionary).has("seat"):
				return int((rider as Dictionary).get("seat", index))
			return index
		index += 1
	return 0


func _street_stand(elevator: Node3D) -> Array[Vector3]:
	if elevator != null and elevator.has_meta("mixed_model"):
		return _MIXED_STAND
	return _STAND


## fillSlot parents the toon to the street elevator, runs to ElevatorPoints, and
## turns to face out. The camera eases to the boarding shot over 1.5 seconds.
func _present_board(run: Dictionary, delta: float) -> void:
	var elevator := _street_elevator(int(run.get("block", 0)))
	_spots = _street_stand(elevator)
	var open := String(run.get("state", "")) == "boarding" and not bool(run.get("depart", false))
	_paint_clock(elevator, open, float(run.get("left", 0.0)))
	if _hop != null:
		_hop.visible = open
	if elevator == null:
		return
	if _cam_blend < 0.0:
		_remember_cam()
	_cam_blend = minf(_cam_blend + delta / _BOARD_CAM, 1.0)
	_aim_board(elevator)
	_step_party(run, elevator, delta)


## DistributedSuitInterior enterResting. Control is the toon's, and the far
## elevator is the one that goes up.
func _offer_next(run: Dictionary) -> void:
	_board_key = ""
	_hide_board_gui()
	_spots = _STAND
	var toon := _toon()
	if toon != null and not _floor_out:
		toon.call("hold_for_battle", false)
	if _out == null or toon == null or _ask > 0.0:
		return
	var here: Vector3 = toon.call("battle_point")
	if _floor_out:
		if not _inside_out(here):
			_floor_out = false
		return
	if not _inside_out(here) or bool(run.get("depart", false)):
		return
	_ask = 1.2
	_riders.erase(ToonNet.peer_id())
	_cam_blend = -1.0
	ToonNet.ask_next(_district(), _slug(), int(run.get("block", 0)))


func _present_out(run: Dictionary, delta: float) -> void:
	if _floor_out or _out == null:
		_hide_board_gui()
		return
	var key := "floor:%s:%s" % [int(run.get("id", 0)), int(run.get("floor", 0))]
	if _board_key != key:
		_board_key = key
		_riders.erase(ToonNet.peer_id())
		_cam_blend = -1.0
		# Once, as the toon boards. This stands the toon still, so calling it
		# every frame restarts the run and the toon slides in on one pose.
		var toon := _toon()
		if toon != null:
			toon.call("hold_for_battle", true)
	_spots = _SEATS
	var open := not bool(run.get("depart", false))
	_paint_clock(_out, open, float(run.get("left", 0.0)))
	if _hop != null:
		_hop.visible = open
	if _cam_blend < 0.0:
		_remember_cam()
	_cam_blend = minf(_cam_blend + delta / _BOARD_CAM, 1.0)
	_aim_interior(_out)
	_step_far_car(run, delta)


## Seats only the toons who have boarded. One who hopped off runs back out into
## the room, then walks freely again.
func _step_far_car(run: Dictionary, delta: float) -> void:
	if _out == null:
		return
	_spots = _SEATS
	var mine := ToonNet.peer_id()
	var index := 0
	for item in run.get("toons", []):
		if not (item is Dictionary):
			continue
		var rider: Dictionary = item
		var peer := int(rider.get("id", 0))
		if _in_far_car(run, peer):
			_remote_exits.erase(peer)
			_step_rider(peer, int(rider.get("seat", index)), int(run.get("block", 0)), _out, delta)
		index += 1
	_spots = _STAND
	for peer: int in _riders.keys():
		if _in_far_car(run, peer):
			continue
		var info: Dictionary = _riders[peer]
		_riders.erase(peer)
		if peer != mine:
			_start_floor_exit(peer, info)


func _start_floor_exit(peer: int, info: Dictionary) -> void:
	var from: Vector3 = info.get("at", Vector3.ZERO)
	var dest: Vector3 = _out.global_transform * Vector3(0.0, -6.0, 0.0)
	dest.y = from.y
	_remote_exits[peer] = {"age": 0.0, "from": from, "to": dest, "heading": _out_heading(_out)}


## A server from before this list sends the whole party at once.
func _in_far_car(run: Dictionary, peer: int) -> bool:
	if String(run.get("state", "")) != "floorboard":
		return false
	if not run.has("aboard"):
		return true
	for item: Variant in run["aboard"]:
		if int(item) == peer:
			return true
	return false


## The far car is the same panda elevator. -Y is out the doors, Z is up.
func _aim_interior(car: Node3D) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var dest: Vector3 = car.global_transform * Vector3(0.0, -8.0, 4.0)
	var look: Vector3 = car.global_transform * Vector3(0.0, 2.0, 3.0)
	var blend := clampf(_cam_blend, 0.0, 1.0)
	camera.global_position = _cam_from.lerp(dest, blend)
	var focus := _look_from.lerp(look, blend)
	if camera.global_position.distance_squared_to(focus) > 0.04:
		camera.look_at(focus, Vector3.UP)


func _hop_floor(run: Dictionary) -> void:
	_floor_out = true
	_board_key = ""
	_riders.erase(ToonNet.peer_id())
	_cam_blend = -1.0
	_hide_board_gui()
	var toon := _toon()
	if toon != null and _out != null:
		var here: Vector3 = toon.call("battle_point")
		var flat: Vector3 = _room.global_position - _out.global_position if _room != null else Vector3.ZERO
		flat.y = 0.0
		var heading := _out_heading(_out)
		var spot := here
		if flat.length_squared() > 0.04:
			heading = _heading_of(flat)
			spot = _out.global_position + flat.normalized() * 6.0
			spot.y = here.y
		toon.call("visit_friend", spot, heading)
		toon.call("hold_for_battle", false)
	ToonNet.ask_floor_hop(_district(), _slug(), int(run.get("block", 0)))


func _inside_out(here: Vector3) -> bool:
	if _out == null:
		return false
	var spot: Vector3 = _out.global_transform * Vector3(0.0, 1.0, -2.5)
	if absf(here.y - spot.y) > 3.0:
		return false
	return Vector2(here.x - spot.x, here.z - spot.z).length() <= 3.5


func _solid_room(room: Node) -> void:
	if _DRESSING.has(str(room.name)):
		return
	if room is MeshInstance3D:
		var mesh := room as MeshInstance3D
		var low := str(mesh.name).to_lower()
		if mesh.mesh != null and not low.contains("shadow") and not low.contains("shad"):
			mesh.create_trimesh_collision()
			var body := mesh.get_node_or_null(str(mesh.name) + "_col") as StaticBody3D
			if body != null:
				body.collision_layer = 1
				body.collision_mask = 0
	for child in room.get_children():
		_solid_room(child)


func _step_party(run: Dictionary, elevator: Node3D, delta: float) -> void:
	var block := int(run.get("block", 0))
	var index := 0
	for item in run.get("toons", []):
		if not (item is Dictionary):
			continue
		var rider: Dictionary = item
		var peer := int(rider.get("id", 0))
		var seat := index
		if rider.has("seat"):
			seat = int(rider.get("seat", index))
		_step_rider(peer, seat, block, elevator, delta)
		index += 1
	_drop_boarded_riders()


func _step_rider(peer: int, seat: int, block: int, elevator: Node3D, delta: float) -> void:
	if peer == ToonNet.peer_id() and (_exiting or _floor_out):
		return
	var spots: Array = _spots if not _spots.is_empty() else _STAND
	var point: Vector3 = spots[seat % spots.size()]
	var goal := elevator.global_transform * point
	var face_out := _out_heading(elevator)
	if not _riders.has(peer):
		var start := _rider_point(peer, goal)
		var travel := goal - start
		travel.y = 0.0
		var face := face_out
		if travel.length_squared() > 0.04:
			face = _heading_of(travel)
		_riders[peer] = {
			"age": 0.0,
			"from": start,
			"face": face,
			"pose": "",
			"block": block,
			"seat": seat,
			"at": start,
		}
	var info: Dictionary = _riders[peer]
	info["age"] = float(info.get("age", 0.0)) + delta
	info["block"] = block
	info["seat"] = seat
	var age := float(info["age"])
	var from: Vector3 = info["from"]
	var approach := float(info["face"])
	var pos := goal
	var heading := face_out
	var running := false
	if age < _BOARD_RUN:
		pos = from.lerp(goal, clampf(age / _BOARD_RUN, 0.0, 1.0))
		heading = approach
		running = true
	elif age < _BOARD_RUN + _BOARD_TURN:
		var turn := clampf((age - _BOARD_RUN) / _BOARD_TURN, 0.0, 1.0)
		heading = rad_to_deg(lerp_angle(deg_to_rad(approach), deg_to_rad(face_out), turn))
		running = true
	info["at"] = pos
	_put_rider(peer, pos, heading, running, delta, info)


func _put_rider(peer: int, pos: Vector3, heading: float, running: bool, delta: float, info: Dictionary) -> void:
	var toon := _toon()
	if toon == null:
		return
	var local := peer == ToonNet.peer_id()
	var actor: ToonActor = null
	if local:
		toon.call("visit_friend", pos, heading)
		actor = toon.call("battle_actor")
	else:
		toon.call("pin_remote", peer, pos, heading)
		actor = toon.call("remote_actor", peer)
	if actor == null:
		return
	var pose := String(info.get("pose", ""))
	if running:
		if pose != "run":
			info["pose"] = "run"
			actor.clear_gesture()
		actor.set_locomotion(9.0, false, false, delta)
		return
	if pose != "stand":
		info["pose"] = "stand"
		actor.clear_gesture()
	actor.set_locomotion(0.0, false, false, delta)


func _rider_point(peer: int, fallback: Vector3) -> Vector3:
	var toon := _toon()
	if toon == null:
		return fallback
	if peer == ToonNet.peer_id():
		return toon.call("battle_point")
	var actor: ToonActor = toon.call("remote_actor", peer)
	if actor == null:
		return fallback
	return actor.global_position


func _drop_boarded_riders() -> void:
	var mine := ToonNet.peer_id()
	var gone: Array[int] = []
	for peer in _riders.keys():
		if _still_aboard(int(peer)):
			continue
		gone.append(int(peer))
	for peer in gone:
		var info: Dictionary = _riders[peer]
		_riders.erase(peer)
		if peer == mine:
			continue
		_start_remote_exit(peer, info)


func _still_aboard(peer: int) -> bool:
	for item in _rows():
		if not (item is Dictionary):
			continue
		for rider in (item as Dictionary).get("toons", []):
			if rider is Dictionary and int((rider as Dictionary).get("id", 0)) == peer:
				return true
	return false


func _start_remote_exit(peer: int, info: Dictionary) -> void:
	var elevator := _street_elevator(int(info.get("block", 0)))
	var seat := int(info.get("seat", 0))
	var from: Vector3 = info.get("at", Vector3.ZERO)
	var dest := from
	if elevator != null:
		var spots := _exit_spots(int(info.get("block", 0)), elevator)
		dest = spots[seat % spots.size()] + Vector3.UP * 0.1
	var travel := dest - from
	travel.y = 0.0
	var heading := _out_heading(elevator) if elevator != null else 0.0
	if travel.length_squared() > 0.04:
		heading = _heading_of(travel)
	_remote_exits[peer] = {
		"age": 0.0,
		"from": from,
		"to": dest,
		"heading": heading,
	}


func _tick_remote_exits(delta: float) -> void:
	var done: Array[int] = []
	for peer in _remote_exits.keys():
		var info: Dictionary = _remote_exits[peer]
		info["age"] = float(info.get("age", 0.0)) + delta
		var age := float(info["age"])
		var from: Vector3 = info["from"]
		var dest: Vector3 = info["to"]
		var heading := float(info["heading"])
		var running := age < _EXIT_RUN
		var pos := from.lerp(dest, clampf(age / _EXIT_RUN, 0.0, 1.0))
		_put_remote(int(peer), pos, heading, running, delta)
		if not running:
			done.append(int(peer))
	for peer in done:
		_remote_exits.erase(peer)
		var toon := _toon()
		if toon != null:
			toon.call("unpin_remote", peer)


func _put_remote(peer: int, pos: Vector3, heading: float, running: bool, delta: float) -> void:
	var toon := _toon()
	if toon == null:
		return
	toon.call("pin_remote", peer, pos, heading)
	var actor: ToonActor = toon.call("remote_actor", peer)
	if actor == null:
		return
	if running:
		actor.set_locomotion(9.0, false, false, delta)
		return
	actor.clear_gesture()
	actor.set_locomotion(0.0, false, false, delta)


func _hop_off() -> void:
	if _exiting:
		return
	var run := _raw_mine()
	if run.is_empty():
		return
	if String(run.get("state", "")) == "floorboard":
		_hop_floor(run)
		return
	if String(run.get("state", "")) != "boarding" or bool(run.get("depart", false)):
		return
	var block := int(run.get("block", 0))
	var elevator := _street_elevator(block)
	var toon := _toon()
	_exit_from = toon.call("battle_point") if toon != null else Vector3.ZERO
	_exit_to = _exit_from
	if elevator != null:
		var spots := _exit_spots(block, elevator)
		_exit_to = spots[_seat_index(run) % spots.size()] + Vector3.UP * 0.1
	var travel := _exit_to - _exit_from
	travel.y = 0.0
	if travel.length_squared() > 0.04:
		_exit_heading = _heading_of(travel)
	else:
		_exit_heading = _out_heading(elevator)
	_exit_age = 0.0
	_exiting = true
	_declined = int(run.get("id", 0))
	_avoid = block
	_riders.erase(ToonNet.peer_id())
	if _hop != null:
		_hop.visible = false
	if _clock != null:
		_clock.visible = false
	ToonNet.ask_hop(_district(), _slug(), block)


func _step_exit(delta: float) -> void:
	var run := _raw_mine()
	if not run.is_empty():
		var state := String(run.get("state", ""))
		if state != "boarding" or bool(run.get("depart", false)):
			_exiting = false
			_declined = 0
			_avoid = 0
			_hide_board_gui()
			return
	_exit_age += delta
	var along := clampf(_exit_age / _EXIT_RUN, 0.0, 1.0)
	_move_local(_exit_from.lerp(_exit_to, along), _exit_heading, true, delta)
	var elevator := _street_elevator(_avoid)
	if elevator != null:
		if _cam_blend < 0.0:
			_remember_cam()
		_cam_blend = minf(_cam_blend + delta / _BOARD_CAM, 1.0)
		_aim_board(elevator)
	if along < 1.0:
		return
	_exiting = false
	_inside = false
	_cam_blend = -1.0
	_hide_board_gui()
	_move_local(_exit_to, _exit_heading, false, delta)
	var toon := _toon()
	if toon != null:
		toon.call("hold_for_battle", false)
	_quiet()
	_release_street()
	_clear_cogs()
	_drop_room()


func _move_local(pos: Vector3, heading: float, running: bool, delta: float) -> void:
	var toon := _toon()
	if toon == null:
		return
	toon.call("visit_friend", pos, heading)
	var actor: ToonActor = toon.call("battle_actor")
	if actor == null:
		return
	if running:
		actor.set_locomotion(9.0, false, false, delta)
		return
	actor.clear_gesture()
	actor.set_locomotion(0.0, false, false, delta)


## Elevator.enterBoarding. The shot sits in front of the open doors.
func _aim_board(elevator: Node3D) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var dest := _before(elevator, 16.0, 5.5)
	var look: Vector3 = elevator.global_transform * Vector3(0.0, 0.0, 5.5)
	var blend := clampf(_cam_blend, 0.0, 1.0)
	camera.global_position = _cam_from.lerp(dest, blend)
	var focus := _look_from.lerp(look, blend)
	if camera.global_position.distance_squared_to(focus) > 0.04:
		camera.look_at(focus, Vector3.UP)


## A spot out in front of the doors. The distance is in street units, so a
## smaller doorway does not pull the camera in.
func _before(elevator: Node3D, distance: float, height: float) -> Vector3:
	var out := (elevator.global_basis * Vector3(0.0, -1.0, 0.0)).normalized()
	return elevator.global_transform * Vector3(0.0, 0.0, height) + out * distance


func _remember_cam() -> void:
	_cam_blend = 0.0
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		_cam_from = Vector3.ZERO
		_look_from = Vector3.FORWARD
		return
	_cam_from = camera.global_position
	_look_from = _cam_from - camera.global_basis.z * 12.0


## startCountdownClock. Sign-font digits on the car, just inside the frame.
func _paint_clock(elevator: Node3D, show: bool, left: float) -> void:
	if _clock == null:
		return
	if not show or elevator == null:
		_clock.visible = false
		return
	var face := elevator.global_transform.basis * Vector3(0.0, -1.0, 0.0)
	face.y = 0.0
	if face.length_squared() < 0.0001:
		face = Vector3.FORWARD
	face = face.normalized()
	var right := Vector3.UP.cross(face)
	if right.length_squared() < 0.001:
		right = Vector3.RIGHT
	right = right.normalized()
	var at: Vector3 = elevator.global_transform * Vector3(0.0, 2.0, 7.5)
	_clock.global_transform = Transform3D(Basis(right, Vector3.UP, face).orthonormalized().scaled(Vector3.ONE * minf(elevator.global_basis.z.length(), 1.0)), at)
	var whole := ceili(left) if left > 0.0 else 0
	var text := str(whole)
	if _clock.text != text:
		_clock.text = text
	_clock.visible = true


func _hide_board_gui() -> void:
	if _hop != null:
		_hop.visible = false
	if _clock != null:
		_clock.visible = false


func _release_riders() -> void:
	if _riders.is_empty():
		return
	var toon := _toon()
	var mine := ToonNet.peer_id()
	for peer in _riders.keys():
		if toon == null:
			continue
		if int(peer) == mine:
			var actor: ToonActor = toon.call("battle_actor")
			if actor != null:
				actor.clear_gesture()
				actor.set_locomotion(0.0, false, false, 0.0)
			continue
		toon.call("unpin_remote", int(peer))
	_riders.clear()


func _build_hop() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ElevatorHop"
	layer.layer = 30
	add_child(layer)
	_hop = TextureButton.new()
	_hop.name = "HopOff"
	_hop.texture_normal = _HOP_UP
	_hop.texture_pressed = _HOP_DN
	_hop.texture_hover = _HOP_OVER
	_hop.ignore_texture_size = true
	_hop.stretch_mode = TextureButton.STRETCH_SCALE
	_hop.focus_mode = Control.FOCUS_NONE
	_hop.visible = false
	_hop.self_modulate = Color(0.5, 0.5, 0.5, 1.0)
	_hop.pressed.connect(_hop_off)
	ToonGui.button_sounds(_hop)
	var caption := Label.new()
	caption.text = "Hop off"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The button tint is the gray image. The caption stays the light text color.
	caption.modulate = Color(2.0, 2.0, 2.0, 1.0)
	caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hop.add_child(caption)
	layer.add_child(_hop)


func _build_clock() -> void:
	var root := Node3D.new()
	root.name = "ElevatorClock"
	add_child(root)
	_clock = Label3D.new()
	_clock.name = "Clock"
	_clock.font = ToonGui.sign_font()
	_clock.font_size = 110
	_clock.pixel_size = 2.0 / 110.0
	_clock.modulate = Color(0.5, 0.5, 0.5, 1.0)
	_clock.outline_size = 0
	_clock.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# TextNode keeps the baseline on (0, 2, 7.5). Bottom alignment parks the
	# descent there instead, so the digits rise into the top of the frame.
	_clock.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_clock.offset = Vector2(0.0, -_clock.font.get_descent(_clock.font_size))
	_clock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clock.visible = false
	root.add_child(_clock)


func _place_hop() -> void:
	if _hop == null:
		return
	var view := get_viewport().get_visible_rect().size
	ToonGui.place(_hop, view, 0.0, 0.8, _HOP_W, _HOP_H)
	var caption := _hop.get_child(0) as Label
	if caption == null:
		return
	ToonGui.style_label(caption, Color(0.9, 0.9, 0.9), maxi(int(round(0.12 * view.y * 0.5)), 8), Color(0, 0, 0, 0), 0)


func _street_elevator(block: int) -> Node3D:
	var buildings := _buildings()
	if buildings == null or not buildings.has_method("elevator_node"):
		return null
	var elevator: Variant = buildings.call("elevator_node", block)
	if elevator is Node3D and is_instance_valid(elevator):
		return elevator
	return null


## CollisionSphere(0, 5, 0, collRadius) on the elevator model. The sphere fills
## the car and meets the doorway. A disk of that radius around the door would
## board you from the sidewalk.
func _car_gap(elevator: Node3D, here: Vector3) -> float:
	var local: Vector3 = elevator.global_transform.affine_inverse() * here
	return local.distance_to(Vector3(0.0, 5.0, 0.0))


func _away_from(elevator: Node3D, here: Vector3) -> bool:
	return _car_gap(elevator, here) > REACH


func _out_heading(elevator: Node3D) -> float:
	if elevator == null:
		return 0.0
	var out := elevator.global_transform.basis * Vector3(0.0, -1.0, 0.0)
	out.y = 0.0
	if out.length_squared() < 0.0001:
		return 0.0
	return _heading_of(out)


func _heading_of(dir: Vector3) -> float:
	return rad_to_deg(atan2(-dir.x, -dir.z))


func _aim_ride(elapsed: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _car == null:
		return
	var bob := 4.0
	if elapsed < 0.5:
		bob = 4.0
	elif elapsed < 1.0:
		bob = lerpf(4.0, 3.8, (elapsed - 0.5) / 0.5)
	elif elapsed < 1.5:
		bob = lerpf(3.8, 4.0, (elapsed - 1.0) / 0.5)
	elif elapsed < 2.5:
		bob = 4.0
	elif elapsed < 3.0:
		bob = lerpf(4.0, 4.2, (elapsed - 2.5) / 0.5)
	elif elapsed < 4.0:
		bob = lerpf(4.2, 4.0, (elapsed - 3.0) / 1.0)
	# camera.setPos(0, 14, height), setH(180). Behind the toons, level, out the doors.
	camera.global_position = _car.global_transform * Vector3(0.0, 14.0, bob)
	var look: Vector3 = _car.global_transform * Vector3(0.0, 0.0, bob)
	if camera.global_position.distance_squared_to(look) > 0.04:
		camera.look_at(look, Vector3.UP)


func _fight_of(run: Dictionary) -> Dictionary:
	var want := int(run.get("fight", 0))
	if want == 0:
		return {}
	var snap := ToonNet.latest("fights:%d:%s" % [_district(), _slug()])
	var rows: Variant = snap.get("rows", [])
	if not (rows is Array):
		return {}
	for item in rows:
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == want:
			return item
	return {}


func _boss_floor(run: Dictionary) -> bool:
	return int(run.get("floor", 0)) + 1 >= maxi(int(run.get("floors", 1)), 1)


func _play_theme(run: Dictionary, path: String, volume: float) -> void:
	if String(run.get("mix", "")) != "" and _MIXED_THEMES.has(path):
		var theme: Array = _MIXED_THEMES[path]
		if ToonAudio.present(String(theme[0])):
			_play_music(String(theme[0]), float(theme[1]))
			return
	_play_music(path, volume)


func _play_music(path: String, volume: float) -> void:
	if _tune == path and _music != null and _music.playing:
		return
	_tune = path
	var stream := ToonAudio.stream(path) as AudioStreamOggVorbis
	if stream == null:
		return
	stream.loop = true
	if _music == null:
		_music = ToonAudio.music_player()
		_music.name = "BuildingMusic"
		add_child(_music)
	_music.stream = stream
	_music.volume_db = linear_to_db(volume)
	_music.pitch_scale = 1.0
	_music.play()


func _quiet() -> void:
	_tune = ""
	if _music != null:
		_music.stop()


var _street: AudioStreamPlayer
var _street_on := false


func _hold_street() -> void:
	if _street != null and is_instance_valid(_street):
		# A street battle that ends late puts the song back. Keep it down.
		if _street.playing:
			_street_on = true
			_street.stop()
		return
	_street = _street_player()
	if _street == null:
		return
	_street_on = _street.playing
	_street.stop()


func _release_street() -> void:
	var player := _street
	var resume := _street_on
	_street = null
	_street_on = false
	if resume and player != null and is_instance_valid(player):
		player.play()


func _street_player() -> AudioStreamPlayer:
	var current: Node = self
	while current != null:
		for child in current.get_children():
			if child == _music:
				continue
			var player := child as AudioStreamPlayer
			# Toontown Central and Donald's Dock streets name it StreetMusic. The
			# rest are built by neighborhood.gd.
			if player != null and str(player.name) in ["StreetMusic", "NeighborhoodMusic"]:
				return player
		current = current.get_parent()
	return null


func _once(token: String, path: String) -> void:
	if _cue == token:
		return
	_cue = token
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _slide(car: Node3D, closed: float) -> void:
	if car == null:
		return
	var left := _find(car, "left-door")
	if left == null:
		left = _find(car, "left_door")
	var right := _find(car, "right-door")
	if right == null:
		right = _find(car, "right_door")
	var slide := 3.5 * clampf(closed, 0.0, 1.0)
	if left != null:
		left.position.x = slide
	if right != null:
		right.position.x = -slide
	_block_doors(car, closed)


## The camera rides behind the Toons, past the back of the car. A boss's own lift has a
## solid back with things on it, so that is out of the way while the camera is behind it.
func _clear_backs() -> void:
	var camera := get_viewport().get_camera_3d()
	for car: Node3D in [_car, _out]:
		var back := car.get_meta("back", null) as Node3D if car != null else null
		if back != null:
			back.visible = camera == null or car.to_local(camera.global_position).y < _BACK_AT


func _drop_spin(root: Node3D) -> void:
	for child in root.get_children():
		if not (child is Node3D):
			continue
		var body := child as Node3D
		var basis := body.basis
		var z_up := basis.x.distance_to(Vector3(1, 0, 0)) < 0.02
		z_up = z_up and basis.y.distance_to(Vector3(0, 0, -1)) < 0.02
		z_up = z_up and basis.z.distance_to(Vector3(0, 1, 0)) < 0.02
		if z_up:
			body.basis = Basis.IDENTITY
		return


func _dept_color(track: String) -> Color:
	if track == "l":
		return Color(0.45, 0.48, 0.62)
	if track == "m":
		return Color(0.4, 0.55, 0.45)
	if track == "s":
		return Color(0.55, 0.42, 0.55)
	return Color(0.55, 0.48, 0.45)


func _place_banner() -> void:
	var view := get_viewport().get_visible_rect().size
	if _banner == null or view.y < 1.0:
		return
	_banner.position = Vector2(view.x * 0.5 - 220.0, view.y * 0.18)
	_banner.size = Vector2(440.0, 48.0)
	if _bounty_tag.visible:
		var wide := _bounty_tag.get_minimum_size()
		_bounty_tag.size = wide
		_bounty_tag.position = Vector2((view.x - wide.x) * 0.5, view.y * 0.03)


func _buildings() -> Node:
	return get_parent().get_node_or_null("StreetBuildings")


func _toon() -> Node:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("PlaygroundToon")


func _mask_remotes(run: Dictionary) -> void:
	var toon := _toon()
	if toon == null or not toon.has_method("remote_actor"):
		return
	var mine := int(run.get("id", -1))
	var away := {}
	for item in _rows():
		if not (item is Dictionary):
			continue
		var other: Dictionary = item
		var together := mine > 0 and int(other.get("id", 0)) == mine
		var state := String(other.get("state", ""))
		var gone := state == "riding" or state == "battle" or state == "victory" or state == "failed" or state == "resting" or state == "floorboard" or state == "maze" or state == "mazeend" or state == "suite" or state == "rescue" or state == "won"
		if together or not gone:
			continue
		for rider in other.get("toons", []):
			if rider is Dictionary:
				away[int((rider as Dictionary).get("id", 0))] = true
	for peer in _hidden.keys():
		if away.has(int(peer)):
			continue
		var actor: ToonActor = toon.call("remote_actor", int(peer))
		if actor != null:
			actor.visible = true
	_hidden = away
	for peer in away.keys():
		var actor: ToonActor = toon.call("remote_actor", int(peer))
		if actor != null:
			actor.visible = false


func _building_rows() -> Array:
	var snap := ToonNet.latest("buildings:%d:%s" % [_district(), _slug()])
	var rows: Variant = snap.get("rows", [])
	if rows is Array:
		return rows
	return []


func _district() -> int:
	var buildings := _buildings()
	if buildings != null:
		return int(buildings.get("district_id"))
	return ToonNet.district_id()


func _slug() -> String:
	var buildings := _buildings()
	if buildings != null:
		return str(buildings.get("street_slug"))
	return ""


func _exact_name(root: Node, needle: String) -> Node:
	if root == null:
		return null
	if str(root.name) == needle:
		return root
	for child in root.get_children():
		var found := _exact_name(child, needle)
		if found != null:
			return found
	return null


func _find(root: Node, needle: String) -> Node3D:
	if root == null:
		return null
	var wanted := needle.to_lower()
	if str(root.name).to_lower().contains(wanted) and root is Node3D:
		return root
	for child in root.get_children():
		var found := _find(child, needle)
		if found != null:
			return found
	return null


func _vec(value: Variant) -> Vector3:
	if value is Array:
		var row: Array = value
		if row.size() >= 3:
			return Vector3(float(row[0]), float(row[1]), float(row[2]))
	return Vector3.ZERO


## What a boss says in its opening scene while the camera is on something else. It is the
## same metal box its words come up in over its head, along the bottom of the screen.
func _speak_away(star: Dictionary, elapsed: float) -> void:
	var said := _SCENES.caption_at(star, elapsed) if not star.is_empty() else ""
	if said == "":
		_hush_away()
		return
	if _away == null:
		_away = PanelContainer.new()
		_away.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := _SpeechBox.make(_SpeechBox.TOON_RIM, 18.0, Vector2(12.0, 8.0), true) as _SpeechBox
		box.tail = false
		_away.add_theme_stylebox_override("panel", box)
		var words := Label.new()
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_away.add_child(words)
		_banner.get_parent().add_child(_away)
	var view := get_viewport().get_visible_rect().size
	var px := maxi(roundi(view.y * 0.034), 12)
	var line := _away.get_child(0) as Label
	line.add_theme_font_override("font", ToonGui.suit_font())
	line.add_theme_font_size_override("font_size", px)
	line.add_theme_color_override("font_color", Color(0.05, 0.05, 0.05))
	line.text = said
	var look := _away.get_theme_stylebox("panel") as _SpeechBox
	look.tune(Color.WHITE, _SpeechBox.TOON_RIM, float(px))
	_away.visible = true
	_away.reset_size()
	_away.position = Vector2((view.x - _away.size.x) * 0.5, view.y * 0.9 - _away.size.y)


func _hush_away() -> void:
	if _away != null:
		_away.visible = false
