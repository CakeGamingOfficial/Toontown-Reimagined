extends Node

## Place.enterTeleportIn plays Toon.getTeleportInTrack. A trolley task in
## Toontown Central pops up at an initial drop point. Logging in from Pick a
## Toon uses that disc, at the last playground or Cog HQ. Map teleports, and
## Tutorial Tom after the battle, throw the portable hole instead:
## Toon.getTeleportOutTrack, then getTeleportInTrack on arrival.

const _PLACES := preload("res://scenes/places/hood_places.gd")
const _FIREWORKS := preload("res://scenes/effects/firework_show.gd")
const _LINKS := preload("res://scenes/places/tunnel_links.gd")
const _TITLE := preload("res://scenes/places/zone_title.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _WALK_FEEL := preload("res://scenes/playgrounds/walk_feel.gd")
const _SWIM_FEEL := preload("res://scenes/playgrounds/swim_feel.gd")
const _LIQUID_PLAY := preload("res://scenes/liquids/liquid_play.gd")
const _UI_SETTINGS := preload("res://scenes/shticker/ui_settings.gd")
const _ChatSettings := preload("res://scenes/shticker/chat_settings.gd")
const _DOORS := preload("res://scenes/interiors/house_door.gd")
const _SHOP := preload("res://scenes/interiors/gag_shop_door.gd")
const _PET := preload("res://scenes/interiors/pet_shop_door.gd")
const _KART := preload("res://scenes/interiors/kart_shop_door.gd")
const _HALL := preload("res://scenes/interiors/toon_hall_door.gd")
const _LIB := preload("res://scenes/interiors/library_door.gd")
const _TELLER := preload("res://scenes/interiors/bank_door.gd")
const _HQ := preload("res://scenes/interiors/toon_hq_door.gd")
const _CAMERA_WALL := preload("res://scenes/playgrounds/camera_wall.gd")
const _BLDG := preload("res://scenes/interiors/shop_door.gd")
const _FACTORY := preload("res://scenes/cog_hq/factory_elevator.gd")
const _MINT := preload("res://scenes/cog_hq/mint_elevator.gd")
const _OFFICE := preload("res://scenes/cog_hq/office_elevator.gd")
const _OFFICE_RUN := preload("res://scenes/cog_hq/office_run.gd")
const _COURSE := preload("res://scenes/cog_hq/course_kart.gd")
const _COURSE_RUN := preload("res://scenes/cog_hq/course_run.gd")
const _BOSS := preload("res://scenes/cog_hq/dept_boss.gd")
const _WORN_HEAD := preload("res://scenes/cogs/worn_head.gd")
const _WORN_SUIT := preload("res://scenes/cogs/worn_suit.gd")
const _BOSS_GATE := preload("res://scenes/cog_hq/boss_gate.gd")
const _LAW_DOORS := preload("res://scenes/cog_hq/lawbot_doors.gd")
const _CLUB_DOORS := preload("res://scenes/cog_hq/bossbot_doors.gd")
const _SELL_DOORS := preload("res://scenes/cog_hq/sellbot_hq_doors.gd")
const _SAFE_SPOT := preload("res://scenes/streets/safe_spot.gd")
const _VOID_FENCES := preload("res://scenes/playgrounds/void_fences.gd")
const _PROTO_DOORS := preload("res://scenes/cog_hq/protobot_place.gd")
const _BANK_GUI := preload("res://scenes/interiors/bank_gui.gd")
const _CATALOG := preload("res://scenes/catalog/catalog_book.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _MAILBOX := preload("res://scenes/estate/mailbox.gd")
const _SURFACES := preload("res://scenes/interiors/house_surfaces.gd")
const _HOUSE_EDIT := preload("res://scenes/interiors/house_editor.gd")
const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _GUEST := preload("res://scenes/estate/estate_guest.gd")
const _FLAT := preload("res://assets/neighborhoods/toontown_central/ttc_paint.gd")
const _PROMOTION := preload("res://scenes/cog_hq/promotion_hud.gd")
const _STREET_CLERK := preload("res://scenes/streets/street_clerk.gd")
const _TASKLINE := preload("res://scenes/quests/taskline/line_tasks.gd")
const _ENDING := preload("res://scenes/ending/ending_party.gd")
const _LAST_LAUGH := preload("res://scenes/ending/last_laugh.gd")
const _SILLY_DAY := preload("res://scenes/ending/silly_day.gd")
const _SCIENTISTS := preload("res://scenes/interiors/silly_scientists.gd")
const _TASK_EVENTS := preload("res://scenes/quests/taskline/task_events.gd")
const _QUIZ := preload("res://scenes/quests/taskline/quiz_panel.gd")
const _TASK_JOKES := preload("res://scenes/quests/taskline/task_jokes.gd")
const _RESISTANCE := preload("res://scenes/resistance/resistance.gd")
const _RANGER_LORE := preload("res://scenes/resistance/resistance_lore.gd")
const _SPROCKET_SHOP := preload("res://scenes/resistance/sprocket_shop.gd")
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _SHOP_GUI := preload("res://scenes/interiors/gag_shop_gui.gd")
const _QUEST_CHOICE := preload("res://scenes/quests/quest_choice.gd")
const _SPECIAL_TASKS := preload("res://scenes/quests/special_tasks.gd")
const _SPEECH_BOX := preload("res://scenes/chat/speech_box.gd")
const _QUEST_DIALOG := preload("res://scenes/quests/quest_dialog.gd")
const _RUN_NOTE := preload("res://scenes/gui/run_note.gd")
const _TASK_TRACKER := preload("res://scenes/quests/task_tracker.gd")
const _TRACK_CHOICE := preload("res://scenes/quests/track_choice.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _KNOW := preload("res://scenes/know_how/know_how.gd")
const _FISH := preload("res://scenes/fishing/fish_tank.gd")
const _SELL := preload("res://scenes/fishing/fish_sell_gui.gd")
const _CAST := preload("res://scenes/fishing/fishing_session.gd")
const _MARGINS := preload("res://scenes/toons/margin_tags.gd")
const _TROLLEY := preload("res://scenes/trolley/trolley.gd")
const _MINIGOLF := preload("res://scenes/golf/minigolf_karts.gd")
const _KENNEL := preload("res://scenes/pets/doodle_kennel.gd")
const _DOODLE := preload("res://scenes/pets/doodle.gd")
const _PET_GUI := preload("res://scenes/pets/pet_shop_gui.gd")
const _PORTAL := preload("res://scenes/playgrounds/teleport_portal.gd")
const _ACTS := preload("res://scenes/playgrounds/teleport_acts.gd")
## How fast a Toon goes through a door, and how far they walk out of one.
const _DOOR_PACE := 7.6
const _STEP_OUT := 4.6
const _IRIS := preload("res://scenes/gui/iris.gdshader")
const _TELEPORT_SFX := "res://assets/audio/sfx/AV_teleport.ogg"
const _PICK_SCENE := "res://scenes/toons/pick_a_toon.tscn"
const _BEAN_JAR := preload("res://scenes/gui/bean_jar.gd")
# Toon.getJar: pitch 290, half a unit forward and up, in the right hand's space.
const _JAR_XFORM := Transform3D(
	Basis(
		Vector3(1.0, 0.0, 0.0),
		Vector3(0.0, 0.3420201, -0.9396926),
		Vector3(0.0, 0.9396926, 0.3420201)
	),
	Vector3(0.0, 0.5, 0.5)
)
# Toon.getTeleportOutTrack / getTeleportInTrack, in seconds.
const _OUT_TIME := 3.4
const _SOUND_AT := 0.5
const _DROP_AT := 1.708
const _IN_OPEN := 0.3
const _IN_HOLD := 0.6
const _JUMP_FROM := 0.45
# HouseGlobals.houseDrops headings, one lot per Pick a Toon slot.
const _ESTATE_HEADING: Array[float] = [-90.0, 116.565, 77.1957, 356.6, 248.962, 36.8699]

static var from_toontorial := false
static var teleport_in := false
## Why a boss lobby just sent this Toon back outside, or empty.
static var turned_away := ""
## Welcome Valley is a copy of Toontown Central. Arriving there must not replace lastHood.
static var keep_last_hood := false
# Set with teleport_in when the map threw a portal. Arrival then plays
# getTeleportInTrack instead of the login disc.
static var portal_in := false
## The Teleport button on a ToonTask. {"kind", "zone"} of the door to land at.
static var task_trip := {}
## Set when a street battle drops this toon to 0 laff. The next playground
## shows DeathForceAcknowledge once, then the Sad walk until a treasure heals them.
static var went_sad := false
# Kept between the playground and its shops, so walking through a door does not start the wait again.
static var _rest_left := _REST_SECONDS
var _rests_here := false
var _told_trolley := false
const _TOO_SAD := "You are too sad to fight the Cogs!\n\nPick up treasures in a playground until you are happy again."
const _TOO_SAD_TROLLEY := "You may not board the trolley until your Laff meter is smiling."
# SafeZoneManagerAI. A toon resting in a playground gets one laff back this often.
const _REST_SECONDS := 30.0
const _DEATH_ACK := "The Cogs took all your gags!\n\nYou are sad. You may not leave the playground until you are happy."
const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _OK_UP := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_UP.png")
const _OK_DOWN := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_DN.png")
const _OK_HOVER := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_Rllvr.png")
const _NO_UP := preload("res://assets/toons/gui/CloseBtn_UP.png")
const _NO_DOWN := preload("res://assets/toons/gui/CloseBtn_DN.png")
const _NO_HOVER := preload("res://assets/toons/gui/CloseBtn_Rllvr.png")
# "in" loads this toon's house. "out" returns to the yard in front of the door.
static var door_trip := ""
## The zone whose tunnel a toon should stand outside, or 0. Teleporting to a street
## uses it, so they land on the sidewalk and never inside a building.
static var by_tunnel := 0
var _ack: Control
var _ack_was_locked := false

const FORWARD_SPEED := 20.0
const REVERSE_SPEED := 10.0
## How much faster forward and side steps are with Run on.
const RUN_BOOST := 1.6
const TURN_SPEED := 100.0
## The slowest a barely tilted stick walks, as a share of the full speed.
const STICK_CREEP := 0.35
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const GRAVITY := 64.348
## Estate.startAprilFoolsControls. The walker is 32.174 * 2. April Toons and
## the Silly Meter extension set 32.174 * 0.75, and only on the estate.
const _APRIL_GRAVITY := 32.174 * 0.75
const JUMP_FORCE := 24.0
const _FEATS := preload("res://scenes/achievements/achievements.gd")
const _AWAY := preload("res://scenes/toons/away_watch.gd")
const JUMP_LOCK := 0.2
const HARD_LAND := -30.0
const HARD_LOCK := 0.3
# Same tube the HQ stairs use. A radius-1 body stands on the landing and
# floats over the 45-degree plaza stairs.
const BODY_RADIUS := 0.35
# Street curbs rise 0.5. Plaza stairs rise 0.82, and the top one is 0.90.
# Cashbot HQ treads rise 1.82, so the step has to clear that riser.
const STEP_HEIGHT := 1.95
# Brushing along a curb or a stair steps onto it, but not onto anything higher. The step
# sideways is just enough to have the feet past the edge.
const SIDE_RISE := 1.0
const SIDE_STEP := 0.47
const _SELLBOT_SUITS: Array = _WORN_SUIT.SELLBOT
const _BOSSBOT_SUITS: Array = _WORN_SUIT.BOSSBOT
const _CASHBOT_SUITS: Array = _WORN_SUIT.CASHBOT
const _PROTOBOT_SUITS: Array = _WORN_SUIT.PROTOBOT
const _LAWBOT_SUITS: Array = _WORN_SUIT.LAWBOT
const _CAM_PITCH_HOME := 0.0
const _CAM_PITCH_MIN := -18.0
const _CAM_PITCH_MAX := 42.0
## LocalAvatar.cameraPositions, in the order Tab steps through them. X is to
## the toon's right and Y is ahead, both for a toon 3 units tall. Z is height
## over the eyes and does not grow with the toon. The second one is the view
## out of the toon's own eyes.
const _CAM_VIEWS: Array[Vector3] = [
	Vector3(0.0, -9.0, 0.0),
	Vector3(0.0, 0.5, 0.0),
	Vector3(5.7, 7.65, 2.0),
	Vector3(0.0, -24.0, 4.0),
	Vector3(0.0, -12.0, 4.0),
]
const _CAM_EYES := 1
## How far up and down the toon can look through its own eyes.
const _CAM_EYES_PITCH := 55.0
## The toon's own body goes here while it looks through its eyes.
const _SELF_LAYER := 1 << 18
const _CAM_DIST_MIN := 0.38
const _CAM_DIST_MAX := 2.1

var _body: CharacterBody3D
var _ground_y := 0.0
var _player: ToonActor
var _cog_suit: StreetCog
## True while that suit has the Cog's own head on.
var _cog_head := false
var _shown_heading := 0.0
var _gliding := false
var _gait_speed := 0.0
var _gait_turning := false
var _gait_jumping := false
var _camera: Camera3D
var _nametags: Nametags
var _margins: Node
## When the edge cards are next looked at, in milliseconds.
var _margins_at := 0
var _remotes: RemoteToons
var _heading := 0.0
var _hood := 0
var _home := Vector3(-90.7, 0.35, 60.0)
var _home_heading := 102.575
var _void_time := 0.0
var _eye_height := 3.0
var _jumping := false
var _jump_lock := 0.0
var _locked := true
var _furniture_layer := 1
var _table_layer := 1
var _through_door := false
var _quest_wait := false
var _clerk_arrow: TextureRect
var _chat_dropped := false
var _quest_advance := false
var _quest_npc: Node3D
var _hq_actor: Node3D
var _hq_face := Basis.IDENTITY
var _quest_choice := false
var _quest_cam_age := 0.0
var _quest_cam_from := Vector3.ZERO
var _quest_cam_look := Vector3.ZERO
var _quest_cam_on := false
## The part of the way out to the camera's spot that is free of walls, or -1 until measured.
var _quest_room := -1.0
var _deliver_hold := false
var _mail_ready := true
var _mail_box = null
var _mail_boxes: Array = []
var _estate_houses: Array[Node3D] = []
var _battle_hold := false
var _group_hold := false
var _filming := false
var _portaling := false
var _tunnel_ready := false
var _door_ready := false
var _gag_sought := false
var _gag_building: Node3D
var _gag_door: Node3D
var _pet_ready := false
var _pet_sought := false
var _pet_building: Node3D
var _pet_door: Node3D
var _pet_trip := ""
var _kart_ready := false
var _kart_sought := false
var _kart_building: Node3D
var _kart_trip := ""
var _hall_ready := false
var _hall_sought := false
var _hall_building: Node3D
var _hall_door: Node3D
var _lib_ready := false
var _lib_sought := false
var _lib_building: Node3D
var _lib_door: Node3D
var _teller_ready := false
var _teller_sought := false
var _teller_building: Node3D
var _teller_door: Node3D
var _hq_ready := false
var _officer_ready := false
var _npc_ready := false
var _hq_sought := false
var _hq_building: Node3D
# The hall must not share _door_ready. The gag shop arms that flag whenever
# the toon is simply not standing at the shop, which walked a hall exit
# straight back through the same door.
var _bank_ready := false
var _bank_open := false
var _phone_ready := false
var _catalog_open := false
var _closet_ready := false
var _closet_open := false
var _closet_cam := Transform3D.IDENTITY
var _phone_done := false
var _fish_open := false
var _casting := false
var _cast_ready := false
var _shore: Node3D
var _clerk_ready := false
var _pet_clerk_ready := false
var _kart_clerk_ready := false
var _kart_shop_done := false
var _fish_ready := false
var _clerk_mouth: Node3D
var _clerk_line: PanelContainer
var _clerk_label: Label
var _clerk_left := 0.0
var _trolley: Node
var _minigolf: Node
# Walk up to the jellybean bank. The sphere opens the counter, the way
# DistributedBank listens for enter on bankSphere.
const _BANK_REACH := 4.0
# __takeOutToonJar stands at (0, -3.125 * (FTScale + 0.2), 0). Every bank is scale 1.
const _BANK_STAND := 3.75
const _BANK_WALK := 0.5
const _BANK_ANIM := 3.8
const _BANK_GUI_AT := 3.0
const _BANK_JAR_IN := 1.5
const _BANK_PUT := 2.0
const _BANK_PING_LO := 48.0 / 24.0
const _BANK_PING_HI := 92.0 / 24.0
var _from_door := ""
var _shop_trip := ""
var _hall_trip := ""
var _lib_trip := ""
var _teller_trip := ""
var _hq_trip := ""
var _tunnels: Array[Dictionary] = []
var _bldg_trip := ""
var _factory_trip := ""
var _factory_entrance := 0
var _mint_trip := ""
var _office_trip := ""
var _course_trip := ""
var _boss_trip := ""
var _bldg_ready := false
var _shot := false
var _shot_origin: Node3D
var _shot_from := Vector3.ZERO
var _shot_blend := 0.0
var _tasks: ToonTasks
## District this place was entered under. The seat can change while the
## teleport-out is still playing, and that is not an arrival yet.
var entered_district := -1
var _loadout: ToonLoadout
var _book: ShtickerBook
var _map: Control
var _run_note: _RUN_NOTE
var _meter: LaffMeter
var _line: PanelContainer
var _line_label: Label
var _line_text := ""
var _line_left := 0.0
var _line_kind := ""
var _cam_yaw := 0.0
# The height the camera follows. It eases toward the feet so each stair step
# lifts the view smoothly instead of popping it up a few inches at a time.
var _cam_feet_y := NAN
## How much of the way back to its seat the camera may go before something solid.
var _cam_room := 1.0
var _cam_tick := 0
# Remembered results of searches through the whole place for docks and
# fishermen. Searching every physics step cost about 10 ms a step.
var _scan_cache := {}
var _cam_pitch := 0.0
## Page Up and Page Down. 1 looks up, at the fireworks when there are any, and -1 looks down.
var _cam_tip := 0
var _cam_dragging := false
## Half as wide as a firework show with room to spare, and the closest that fits on screen.
const _SHOW_WIDE := 128.0
const _SHOW_NEAR := 165.0
var _tip_up := 0.0
var _tip_down := 0.0
var _tip_wide := false
## Where the camera stands to watch a firework show, worked out once per look.
var _show_seat := Vector3.ZERO
var _show_seen: Node3D
var _show_fov := 70.0
var _cam_distance := 1.0
## Which of _CAM_VIEWS is in use. It stays the same from place to place.
static var _cam_view := 0
## The last drawn frame that the follow camera was in charge.
var _cam_follow_frame := -10
var _self_hidden := false
var _self_tick := 0
var _door_cam := false
var _cam_steering := false
var _feel := _WALK_FEEL.new()
var _swim := _SWIM_FEEL.new()
var _right_yaw := 0.0
var _running := false
var _auto_fresh := false
var _reversing := false
var _active := false


## DevConsole sets _reload_armed before it rebuilds the place. A street only
## builds this toon for a tunnel or a shop door, so a reload has to notice
## that flag or the free-fly camera is what comes back.
static func reload_resume() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return false
	var console := tree.root.get_node_or_null("DevConsole")
	return console != null and bool(console.get("_reload_armed"))


## A street keeps the free-fly camera until a toon is due. Every door home
## counts, not only a shop or a tunnel. Missing one leaves no one to walk.
static func expects_avatar() -> bool:
	# Go To a friend is not a tunnel or a door. Without this the street keeps
	# the free-fly camera and nobody is standing next to them.
	if reload_resume() or from_toontorial or teleport_in or portal_in or ToonSocial.visit_on:
		return true
	if door_trip != "" or _LINKS.arriving():
		return true
	if String(_SHOP.trip) != "" or String(_PET.trip) != "" or String(_HALL.trip) != "" or String(_LIB.trip) != "" or String(_TELLER.trip) != "":
		return true
	if String(_HQ.trip) != "" or String(_BLDG.trip) != "" or String(_FACTORY.trip) != "" or String(_MINT.trip) != "" or String(_OFFICE_RUN.trip) != "" or String(_COURSE_RUN.trip) != "" or String(_BOSS_GATE.trip) != "" or String(_LAW_DOORS.trip) != "" or String(_SELL_DOORS.trip) != "" or String(_PROTO_DOORS.trip) != "" or String(_CLUB_DOORS.trip) != "":
		return true
	return false


static func attach(host: Node) -> void:
	if Engine.is_editor_hint():
		return
	if host.get_node_or_null("PlaygroundToon") != null:
		return
	var arrival: Node = (load("res://scenes/playgrounds/playground_toon.gd") as GDScript).new()
	arrival.name = "PlaygroundToon"
	host.add_child(arrival)


func laff_missing() -> int:
	if _loadout == null:
		return 0
	return maxi(_loadout.max_hp - _loadout.hp, 0)


func _is_sad() -> bool:
	return _loadout != null and _loadout.hp < 1


## A race pad or kart stand holds the toon until the dialog is finished.
func hold_for_race(holding: bool) -> void:
	_locked = holding
	if holding and _body != null:
		_body.velocity = Vector3.ZERO


func is_held() -> bool:
	return _locked


## A party activity moves the toon itself. This keeps the heading for when it
## lets go, and tells everyone else how the toon looks meanwhile.
func party_pose(heading: float, speed: float, jumping: bool, clip: String) -> void:
	_heading = heading
	if _remotes == null:
		return
	if clip != "":
		_remotes.note_anim(heading, clip)
	else:
		_remotes.note(heading, speed, false, jumping, false)


func _party_playing() -> bool:
	var party := get_parent().get_node_or_null("PartyGrounds")
	return party != null and party.has_method("holds_camera") and bool(party.call("holds_camera"))


## The park geyser holds the toon and the camera while someone rides it.
func _on_geyser() -> bool:
	return _ride() != null


## The geyser in Chip 'n Dale's Park, the slide in Acorn Acres or the train in Cog Nation, while the toon is on it.
func _ride() -> Node:
	for title: String in ["AcornGeyser", "AcornSlide", "CogTrain"]:
		var ride := get_parent().get_node_or_null(title)
		if ride != null and bool(ride.call("holds_camera")):
			return ride
	return null


## Free to be swept up: not busy, talking, fishing or already held by something.
func may_be_carried() -> bool:
	return not battle_busy() and not _fish_open and not _casting and not MagicWords.noclip() and not MagicWords.detached_camera()


func heal(amount: int) -> void:
	if _loadout == null or amount <= 0 or _loadout.hp >= _loadout.max_hp:
		return
	_loadout.set_hp(mini(_loadout.hp + amount, _loadout.max_hp), _loadout.max_hp)
	if _player != null:
		_player.set_sad(_is_sad())
	# The laff meter follows this loadout live, and other players read it from
	# the same object. The file is what the next launch loads.
	_loadout.save()


## DistributedToonAI.toonUpTask. Laff slowly comes back in a playground.
func _rest(delta: float) -> void:
	if not _rests_here or _battle_hold or laff_missing() == 0:
		_rest_left = _REST_SECONDS
		return
	_rest_left -= delta
	if _rest_left <= 0.0:
		_rest_left = _REST_SECONDS
		heal(1)


var _squish_left := 0.0
## Seconds before a hazard can hurt again. Outlasts the freeze, so a Toon has time to walk clear.
var _squish_safe := 0.0


## Train.__handleCollisionSphereEnter. Ten laff and a two-second stun.
func squish(damage: int) -> void:
	if _struck(damage, 4.0):
		_squish_left = 2.0


## DistributedLevel.setOuch with "Squish". Something heavy came down on the Toon.
func squash(damage: int) -> bool:
	if not _struck(damage, 4.0):
		return false
	_squish_left = 2.0
	if _player != null and not _is_sad():
		_player.squash()
	return true


## DistributedLevel.setOuch. It hurts, and the Toon blinks and can walk clear. False if
## nothing could hurt them just now.
func ouch(damage: int) -> bool:
	return _struck(damage, 3.5)


func _struck(damage: int, rest: float) -> bool:
	if _loadout == null or _squish_safe > 0.0 or _battle_hold or _is_sad() or damage <= 0:
		return false
	_loadout.take_damage(damage)
	_loadout.save()
	_squish_safe = rest
	if _player != null:
		_player.set_sad(_is_sad())
		_player.flash_stun()
		ToonSpeech.speak(_player, "!")
	if _is_sad():
		_go_home_sad()
	return true


## A hazard took the last of the laff.
func _go_home_sad() -> void:
	var hood := _PLACES.sad_home(_scene_path(), 0)
	if hood == 0 and _tasks != null:
		hood = _tasks.playground_hood()
	if hood == 0:
		hood = _PLACES.TTC
	leave_sad(hood)


## Every way of going sad ends here. The Toon wakes up in a playground, or a permadeath Toon is
## over, and Pick a Toon asks what happens to them.
static func leave_sad(hood: int) -> void:
	var loadout := ToonLoadout.in_play()
	if loadout != null and loadout.fall():
		ToonLoading.change_to(_PICK_SCENE)
		return
	went_sad = true
	teleport_in = true
	portal_in = true
	ToonLoading.change_to(_PLACES.scene_for(hood))


func _paint_interior() -> void:
	# The room was drawn for Panda's unlit path. Leave the shop light for the
	# toon, and draw the walls the same way the streets are drawn.
	if not _PLACES.is_building_interior(_scene_path()):
		return
	var room := get_parent().get_node_or_null("Geometry")
	if room == null:
		return
	_FLAT.paint(room)


func district_entered() -> int:
	return entered_district


func _ready() -> void:
	# The seat changes before the teleport-out finishes. Alerts wait until this
	# place is the one that id belongs to.
	entered_district = ToonNet.district_id()
	_tasks = ToonTasks.for_selected()
	ToonTasks.bind(_tasks)
	var arriving := from_toontorial
	var logging_in := teleport_in
	var from_portal := portal_in
	var task_stop := task_trip
	task_trip = {}
	var sad_arrival := went_sad
	went_sad = false
	var from_door := door_trip
	var from_shop := String(_SHOP.trip)
	var from_pet := String(_PET.trip)
	var from_kart := String(_KART.trip)
	var from_hall := String(_HALL.trip)
	var from_lib := String(_LIB.trip)
	var from_teller := String(_TELLER.trip)
	var from_hq := String(_HQ.trip)
	var from_bldg := String(_BLDG.trip)
	var from_tunnel := _LINKS.arriving()
	var from_factory := _FACTORY.trip
	var from_mint := _MINT.trip
	var from_office := String(_OFFICE_RUN.trip)
	var from_course := String(_COURSE_RUN.trip)
	var from_boss := String(_BOSS_GATE.trip)
	var from_law := String(_LAW_DOORS.trip)
	var from_sell := String(_SELL_DOORS.trip)
	var from_proto := String(_PROTO_DOORS.trip)
	var from_club := String(_CLUB_DOORS.trip)
	var restoring := reload_resume()
	_VISIT.check(_scene_path())
	var visiting := ToonSocial.visit_on
	var beside := visiting and ToonSocial.visit_beside
	var friend_at := ToonSocial.visit_point
	var friend_facing := ToonSocial.visit_heading
	ToonSocial.visit_beside = false
	var incoming := arriving or logging_in or from_portal or visiting or from_door != "" or from_shop != "" or from_pet != "" or from_kart != "" or from_hall != "" or from_lib != "" or from_teller != "" or from_hq != "" or from_bldg != "" or from_tunnel or from_factory != "" or from_mint != "" or from_office != "" or from_course != "" or from_boss != "" or from_law != "" or from_sell != "" or from_proto != "" or from_club != ""
	from_toontorial = false
	teleport_in = false
	portal_in = false
	door_trip = ""
	_SHOP.trip = ""
	_PET.trip = ""
	_KART.trip = ""
	_HALL.trip = ""
	_LIB.trip = ""
	_TELLER.trip = ""
	_HQ.trip = ""
	_BLDG.trip = ""
	_from_door = from_door
	_shop_trip = from_shop
	_pet_trip = from_pet
	_kart_trip = from_kart
	_hall_trip = from_hall
	_lib_trip = from_lib
	_teller_trip = from_teller
	_hq_trip = from_hq
	_bldg_trip = from_bldg
	_factory_trip = from_factory
	_factory_entrance = _FACTORY.entrance
	_FACTORY.trip = ""
	_mint_trip = from_mint
	_MINT.trip = ""
	_office_trip = from_office
	_OFFICE_RUN.trip = ""
	_course_trip = from_course
	_COURSE_RUN.trip = ""
	_boss_trip = from_boss
	_BOSS_GATE.trip = ""
	var scene_path := _scene_path()
	var hood_here := _PLACES.hood_for_scene(scene_path)
	if hood_here == 0 and not scene_path.is_empty():
		hood_here = _PLACES.hood_for_file(scene_path.get_file())
	var on_playground := _PLACES.is_playground(hood_here)
	# These two can also stand on a street, where nobody rests.
	_rests_here = on_playground and not _PLACES.is_shop(scene_path) and not _PLACES.is_toon_hq(scene_path)
	if not restoring and not arriving and not logging_in and not incoming and not _tasks.in_playground and not on_playground:
		queue_free()
		return
	var trip: Dictionary = {}
	if from_tunnel:
		trip = _LINKS.take()
	_active = true
	_hood = _current_hood()
	var boss_intro := _boss_intro_scene()
	_spawn(arriving or logging_in or from_factory == "in" or from_office == "in" or from_course == "in" or (from_boss == "in" and not boss_intro))
	_SHOP.prepare(get_parent(), _hood)
	_PET.prepare(get_parent(), _hood)
	_KART.prepare(get_parent())
	_HALL.prepare(get_parent())
	_LIB.prepare(get_parent())
	_place_mailbox()
	if _VISIT.visiting():
		var guest := _GUEST.new()
		guest.name = "EstateGuest"
		add_child(guest)
	elif _VISIT.is_home(_scene_path()):
		preload("res://scenes/estate/estate_host.gd").open(get_tree())
	if _PLACES.is_house(_scene_path()):
		preload("res://scenes/interiors/house_rooms.gd").place(get_parent())
		_SURFACES.apply(get_parent())
		preload("res://scenes/interiors/house_furniture.gd").place(get_parent())
		if _own_home():
			var editor := _HOUSE_EDIT.new()
			editor.name = "HouseEditor"
			add_child(editor)
			editor.open_house(self)
	_TELLER.prepare(get_parent())
	_HQ.prepare(get_parent())
	_STREET_CLERK.place(get_parent())
	_TASK_EVENTS.attach(get_parent(), self, _tasks)
	_RESISTANCE.place(get_parent())
	_tag_neighbors()
	_PROMOTION.place(self)
	_paint_interior()
	var window := get_tree().root
	if _BLDG.street_zone(_scene_path()) != 0:
		_BLDG.prepare(get_parent())
	else:
		_BLDG.prepare_landmarks(get_parent())
	if not window.close_requested.is_connected(_keep_quests):
		window.close_requested.connect(_keep_quests)
	_quiet_fly_camera()
	_collect_tunnels(get_parent())
	if _player != null and _is_sad():
		_player.set_sad(true)
	_ready_hud()
	_bring_doodle()
	_trolley = _TROLLEY.new()
	_trolley.name = "Trolley"
	add_child(_trolley)
	if not _trolley.setup(self):
		_trolley = null
	_minigolf = _MINIGOLF.new()
	_minigolf.name = "MiniGolf"
	add_child(_minigolf)
	if not _minigolf.setup(self):
		_minigolf = null
	if _WORN_SUIT.lobby(_scene_path()) != "":
		_dress_for_lobby(arriving or logging_in or from_portal)
	elif turned_away != "":
		_say_turned_away()
	# setFactoryInteriorZone. The exterior doors close, then enterTeleportIn
	# plays on the factory floor. The toon does not ride the interior car.
	if from_factory == "in" or from_mint == "in" or from_office == "in" or from_course == "in" or (from_boss == "in" and not _boss_intro_scene()) or (from_proto != "" and from_portal):
		await _portal_in()
		if sad_arrival:
			await _death_ack()
		_locked = false
		_place_camera()
		return
	# A facility was won. The toon went into its hole inside, and comes out of it here.
	if from_portal and "out" in [from_factory, from_mint, from_office, from_course]:
		_tasks.note_hood(_hood)
		await _step_aside()
		await _portal_in()
		if sad_arrival:
			await _death_ack()
		_locked = false
		_place_camera()
		return
	if from_hall == "in" or from_hall == "out":
		_tasks.note_hood(_hood)
		if from_hall == "out":
			await _settle_hall_exit()
		await _step_out()
		if sad_arrival:
			await _death_ack()
		_locked = false
		_place_camera()
		return
	if from_sell != "":
		var sell_doors := get_parent().get_node_or_null("SellbotHqDoors")
		if sell_doors != null and sell_doors.has_method("play_exit"):
			await sell_doors.play_exit(self)
		else:
			_fade_in()
		if sad_arrival:
			await _death_ack()
		_locked = false
		_place_camera()
		return
	if from_door != "" or from_shop != "" or from_pet != "" or from_kart != "" or from_lib != "" or from_teller != "" or from_hq != "" or from_bldg != "":
		_tasks.note_hood(_hood)
		if from_lib == "out":
			await _settle_library_exit()
		if from_teller == "out":
			await _settle_teller_exit()
		if from_kart == "out":
			await _settle_kart_exit()
		if from_hq == "out":
			await _settle_hq_exit()
		if from_bldg == "out" and _BLDG.street_zone(_scene_path()) == 0:
			await _settle_building_exit()
		await _step_out()
		if sad_arrival:
			await _death_ack()
		_locked = false
		_place_camera()
		return
	if arriving or logging_in or not trip.is_empty():
		_show_zone_title()
	if not trip.is_empty():
		var origin := _match_arrival(String(trip["from_code"]), int(trip["from_zone"]))
		if origin != null:
			_filming = true
			_locked = true
			await _tunnel_in(origin, float(trip["lateral"]))
			_filming = false
		else:
			await _step_off_path()
		if sad_arrival:
			await _death_ack()
		_locked = false
		_place_camera()
		return
	if arriving:
		_tasks.note_playground()
	elif _tasks.in_playground and not restoring:
		if keep_last_hood:
			keep_last_hood = false
		else:
			_tasks.note_hood(_hood)
	if arriving or logging_in:
		if task_stop.is_empty():
			await _step_off_path()
		if from_portal:
			if not task_stop.is_empty():
				await _stand_at_task(task_stop)
			if beside:
				await _settle_visit(friend_at, friend_facing)
			await _portal_in()
		elif _boss_intro_scene():
			# The department introduction is already playing. A teleport hole
			# would hide the toon and pull the camera off the elevator.
			_fade_in()
			if _player != null:
				_player.visible = true
			_locked = true
			return
		else:
			await _portal_in()
	if sad_arrival:
		if _player != null:
			_player.set_sad(true)
		await _death_ack()
	if _boss_intro_scene():
		_fade_in()
		if _player != null:
			_player.visible = true
		_locked = true
		return
	_locked = false
	_place_camera()


func _exit_tree() -> void:
	_KEYS.auto_run = false
	_keep_quests()


## The journal is already written on each quest change. Closing the window
## after the toontorial writes it once more, so a quit cannot drop the last task.
func _keep_quests() -> void:
	if _tasks != null and _tasks.in_playground:
		_tasks.save()
	if _loadout != null:
		_loadout.save()


func _process(delta: float) -> void:
	_show_self()
	_glide(delta)
	_follow_disguise(delta)
	if not _active or _player == null:
		return
	_rest(delta)
	_player.rest_asleep(_may_doze())
	if _map != null and _body != null:
		_map.call("follow", _body.global_position, _heading)
	if _player != null:
		var reading := _book != null and _book.is_open()
		var carry := _tasks != null and (_tasks.carrying_delivery() or _deliver_hold) and not _battle_hold and not reading
		_player.hold_parcel(carry)
	if not _locked:
		_quest_npc = null
	if _locked or _filming or _portaling or _bank_open or _battle_hold or (_book != null and _book.is_open()):
		_release_camera_mouse(true)
	else:
		_stick_look(delta)
	if _trolley != null:
		_trolley.tick(delta)
	if _minigolf != null:
		_minigolf.tick(delta)
	if _portaling:
		_place_camera()
		_place_line(delta)
		return
	if _filming:
		var tunnel_speed := _LINKS.run_speed()
		_player.set_locomotion(tunnel_speed, false, false, delta)
		if _remotes != null:
			_remotes.note(_heading, tunnel_speed, false, false, false)
		if _shot and is_instance_valid(_shot_origin):
			_aim_tunnel_camera(_shot_origin, _shot_from, _shot_blend)
		_place_line(delta)
		return
	# Physics stops while a movie holds the toon. Publish a stand so the last
	# walk does not keep playing on everyone else's screen.
	if _locked and _remotes != null and not _through_door and not _party_playing() and not _on_geyser():
		var stuck_anim := _remotes.published_anim()
		var racing := get_parent().get_node_or_null("SpeedwayRacing")
		var boarding := racing != null and racing.has_method("holds_camera") and bool(racing.call("holds_camera"))
		# The starting-block kart is the body other toons should see.
		if boarding:
			_remotes.note(_heading, 0.0, false, false, true)
		elif stuck_anim == "walk" or stuck_anim == "run" or stuck_anim == "reverse" or stuck_anim == "turn" or stuck_anim == "jump" or stuck_anim == "sad-walk":
			_remotes.note(_heading, 0.0, false, false, false)
	MagicWords.maintain(get_parent())
	_FIREWORKS.follow(get_parent())
	var book_open := _book != null and _book.is_open()
	if _battle_hold:
		pass
	elif _fish_open or _casting:
		if _casting and _remotes != null and _player != null and _player.has_meta("fish_anim"):
			_remotes.note_fishing(_heading, String(_player.get_meta("fish_anim")), float(_player.get_meta("fish_pose", -1.0)), int(_player.get_meta("fish_rod", 0)))
	elif has_node("PhotoMode"):
		pass
	elif MagicWords.detached_camera() and not book_open and not _bank_open and not _locked:
		MagicWords.fly_camera(_camera, delta)
	elif _trolley != null and _trolley.holds_camera():
		_trolley.aim(_camera)
	elif _minigolf != null and _minigolf.has_method("holds_camera") and bool(_minigolf.call("holds_camera")):
		_minigolf.call("aim", _camera)
	elif _speedway_camera():
		pass
	elif _boss_camera():
		pass
	elif _party_camera():
		pass
	elif _on_geyser():
		_ride().call("aim", _camera)
	elif _course_camera():
		pass
	elif _closet_open:
		_hold_closet_camera.call_deferred()
	elif _door_cam:
		pass
	elif _cannon_cam():
		pass
	elif _table_cam():
		pass
	elif _furniture_cam():
		pass
	elif _quest_npc != null and is_instance_valid(_quest_npc):
		_aim_quest_camera(delta)
	else:
		_place_camera()
	_place_line(delta)


## A Toon who is only standing around nods off once the player has been gone for a while.
func _may_doze() -> bool:
	if not _AWAY.away() or _locked or _filming or _portaling or _bank_open or _is_sad() or _cog_suit != null:
		return false
	if not may_open_screen() or has_node("PhotoMode") or (_book != null and _book.is_open()):
		return false
	return _player.is_visible_in_tree() and not _player.holding_book() and not _player.under_water() and Vector2(_body.velocity.x, _body.velocity.z).length() < 0.1


func _physics_process(delta: float) -> void:
	var place := get_parent()
	if place != null and not bool(place.get_meta("street_ready", true)):
		# Toontown Central and Donald's Dock fold their own blocks and never
		# pump that queue. Keep folding here or the toon stays planted.
		var geom := place.get_node_or_null("Geometry")
		if geom != null and geom.has_method("pump_street"):
			geom.call("pump_street")
		if not bool(place.get_meta("street_ready", true)):
			if _body != null:
				_body.velocity = Vector3.ZERO
			return
	_squish_safe = maxf(_squish_safe - delta, 0.0)
	if _squish_left > 0.0:
		_squish_left = maxf(_squish_left - delta, 0.0)
		if _body != null:
			_body.velocity = Vector3.ZERO
		_leave_water()
		return
	if _battle_hold:
		_KEYS.auto_run = false
		if _body != null:
			_body.velocity = Vector3.ZERO
		_leave_water()
		return
	if not _active or _locked:
		_KEYS.auto_run = false
		_leave_water()
		return
	# Doors and tunnels measure from where the toon really is.
	if _player != null:
		_player.position = Vector3.ZERO
	var stood := _body.position if _body != null else Vector3.ZERO
	var faced := _shown_heading
	_ride_flower()
	_walk(delta)
	if _body != null:
		_feel.stepped(_body.position - stood, _shown_heading - faced)
	if _is_sad():
		_try_trolley()
		return
	_try_tunnel()
	_try_house_door()
	_try_gag_door()
	_try_pet_door()
	_try_kart_door()
	_try_hall_door()
	_try_library_door()
	_try_teller_door()
	_try_hq_door()
	_try_bank()
	_try_phone()
	_try_slots()
	_try_mailbox()
	_try_dog_house()
	_try_closet()
	_try_building_door()
	_try_clerk()
	_try_pet_clerk()
	_try_kart_clerk()
	_try_officer()
	_try_quest_npc()
	_try_fisherman()
	_try_fishing()
	_try_trolley()


func _unhandled_input(event: InputEvent) -> void:
	if _quest_wait and _quest_click(event):
		_quest_advance = true
		get_viewport().set_input_as_handled()
		return
	if _peek_hotkey(event):
		return
	if not _active or _casting:
		return
	_steer_camera(event)
	if _filming or _locked:
		return
	if _battle_hold:
		return
	if _book != null and not _group_hold and _tasks != null and _tasks.book_ready() and _book_hotkey(event):
		_book.toggle_hotkey()
		get_viewport().set_input_as_handled()
		return
	if _book != null and not _group_hold and _KEYS.event_is(event, "cogs"):
		# With the book open, the key turns to its own page.
		if _book.is_open():
			_book.toggle_gallery()
		elif _tasks != null and _tasks.book_ready() and may_open_screen():
			_hold_for((load("res://scenes/shticker/gallery_popup.gd") as GDScript).new() as CanvasLayer)
		get_viewport().set_input_as_handled()
		return
	if _KEYS.event_is(event, "photo") and may_open_screen():
		open_photo()
		get_viewport().set_input_as_handled()
		return
	if _KEYS.event_is(event, "run"):
		_UI_SETTINGS.set_run_on(not _UI_SETTINGS.run_on())
		_note_run()
		get_viewport().set_input_as_handled()
		return
	if _KEYS.event_is(event, "auto"):
		_KEYS.auto_run = not _KEYS.auto_run and not _group_hold
		_auto_fresh = false
		_note_run(true)
		get_viewport().set_input_as_handled()
		return
	if _KEYS.event_is(event, "camera") and Engine.get_process_frames() - _cam_follow_frame <= 2:
		var back := event is InputEventKey and (event as InputEventKey).shift_pressed
		_set_cam_view(_cam_view + (-1 if back else 1))
		get_viewport().set_input_as_handled()
		return
	for tip: int in [1, -1]:
		if _KEYS.event_is(event, "look_up" if tip == 1 else "look_down") and Engine.get_process_frames() - _cam_follow_frame <= 2:
			# Either key brings the view back first. Going straight from the sky to the ground
			# swung the camera all the way over the toon.
			_cam_tip = tip if _cam_tip == 0 and _tip_up <= 0.0 and _tip_down <= 0.0 else 0
			get_viewport().set_input_as_handled()
			return
	if _map != null and _map_hotkey(event):
		_map.call("toggle")
		get_viewport().set_input_as_handled()


## A card near the bottom of the screen, so the key never leaves anyone guessing.
func _note_run(auto := false) -> void:
	if _run_note == null or not is_instance_valid(_run_note):
		_run_note = _RUN_NOTE.new()
		_hud().add_child(_run_note)
	var view := get_viewport().get_visible_rect().size
	var area := _RUN_NOTE.home(view)
	area.position += _UI_SETTINGS.shift("run_note", area, view)
	if auto:
		_run_note.pop(_KEYS.auto_run, "%s or a walking key stops" % _KEYS.hint("auto") if _KEYS.auto_run else "", area, "Auto-Run")
		return
	var on := _UI_SETTINGS.run_on()
	var key := _KEYS.label("run")
	if key == "" and _KEYS.pad_label("run") != "None":
		key = _KEYS.pad_label("run")
	var hint := ""
	if on and _is_sad():
		hint = "Once you feel better"
	elif key != "":
		hint = "Press %s to %s" % [key, "walk" if on else "run"]
	_run_note.pop(on, hint, area)


func _peek_hotkey(event: InputEvent) -> bool:
	if _book == null:
		return false
	var pressed := false
	if event is InputEventKey:
		pressed = (event as InputEventKey).pressed
	elif event is InputEventJoypadButton:
		pressed = (event as InputEventJoypadButton).pressed
	elif event is InputEventJoypadMotion:
		pressed = (event as InputEventJoypadMotion).axis_value > 0.55
	else:
		return false
	var which := ""
	if _KEYS.matches(event, "gags"):
		which = "gags"
	elif _KEYS.matches(event, "tasks"):
		which = "tasks"
	else:
		return false
	if not pressed:
		_book.hide_peek(which)
		get_viewport().set_input_as_handled()
		return true
	if not _active or _casting or _filming or _locked or _battle_hold or _fish_open or _bank_open or _portaling:
		return true
	if _book.is_open() or _tasks == null or not _tasks.book_ready():
		return true
	_book.show_peek(which)
	get_viewport().set_input_as_handled()
	return true


func _book_hotkey(event: InputEvent) -> bool:
	# The Controls page can rebind the book key. Escape still opens it, the
	# way the original shticker book does, unless that press is cancelling a rebind.
	if _KEYS.event_is(event, "book") or _KEYS.event_is_cancel(event):
		return true
	if not (event is InputEventKey):
		return false
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return false
	return key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE


func _map_hotkey(event: InputEvent) -> bool:
	# ToontownGlobals.MapHotkey. want-toggle-quest-map opens and closes on Alt.
	if not (event is InputEventKey):
		return false
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return false
	return (key.keycode == KEY_ALT or key.physical_keycode == KEY_ALT) and _KEYS.spare(KEY_ALT)


## The game says this, not the Toon, so it is not a speech bubble.
func show_notice(message: String) -> void:
	preload("res://scenes/chat/game_notice.gd").tell(_hud(), message)


## TTDialog.Acknowledge. A door rejection stops the toon until OK.
func show_popup(message: String) -> void:
	if _ack != null and is_instance_valid(_ack):
		return
	_ack_was_locked = _locked
	_locked = true
	if _body != null:
		_body.velocity = Vector3.ZERO
	var view := get_viewport().get_visible_rect().size
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud().add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := TextureRect.new()
	panel.texture = _DIALOG
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.stretch_mode = TextureRect.STRETCH_SCALE
	panel.modulate = Color(1.0, 1.0, 0.75)
	panel.size = Vector2(minf(view.x * 0.5, 820.0), minf(view.y * 0.42, 480.0))
	panel.position = (view - panel.size) * 0.5
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	var label := Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(panel.size.x * 0.1, panel.size.y * 0.1)
	label.size = Vector2(panel.size.x * 0.8, panel.size.y * 0.48)
	ToonGui.settle(label, Vector2(panel.size.x * 0.8, panel.size.y * 0.48))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A longer message is written smaller, so that it stays above the button.
	var letters := int(panel.size.y * 0.075)
	while letters > 13 and ToonGui.font().get_multiline_string_size(message, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x * 0.8, letters).y > panel.size.y * 0.5:
		letters -= 1
	ToonGui.style_label(label, Color(0.05, 0.05, 0.05), letters, Color(0, 0, 0, 0), 0)
	panel.add_child(label)
	var button := TextureButton.new()
	button.texture_normal = _OK_UP
	button.texture_pressed = _OK_DOWN
	button.texture_hover = _OK_HOVER
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.focus_mode = Control.FOCUS_NONE
	ToonGui.button_sounds(button)
	var diameter := panel.size.y * 0.16
	button.size = Vector2(diameter, diameter)
	button.position = Vector2((panel.size.x - diameter) * 0.5, panel.size.y * 0.62)
	button.pressed.connect(_close_popup)
	panel.add_child(button)
	var ok := Label.new()
	ok.text = "OK"
	ok.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ok.position = Vector2(0, button.position.y + diameter)
	ok.size = Vector2(panel.size.x, panel.size.y * 0.12)
	ok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ToonGui.style_label(ok, Color(0.05, 0.05, 0.05), int(panel.size.y * 0.07), Color(0, 0, 0, 0), 0)
	panel.add_child(ok)
	_ack = root


func _close_popup() -> void:
	if _ack != null and is_instance_valid(_ack):
		_ack.queue_free()
	_ack = null
	if not _ack_was_locked:
		_locked = false


func _on_phrase(text: String) -> void:
	var chat := _hud().get_node_or_null("SpeedChat")
	_line_kind = "plus"
	var from_menu := chat != null and bool(chat.get("phrase_is_speedchat"))
	if from_menu:
		_line_kind = "speed"
	say_line(text)
	_line_kind = ""
	var trick := int(chat.get("said_trick")) if chat != null else -1
	if trick >= 0:
		chat.set("said_trick", -1)
	if from_menu and _body != null:
		_DOODLE.hear(get_parent(), _body, text, trick)
	if from_menu:
		_SECRETS.hear(self, _tasks, text)


func say_line(text: String, seconds: float = -1.0) -> void:
	if _line == null:
		_line = PanelContainer.new()
		_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_line.z_index = 15
		var the_box := StyleBoxFlat.new()
		the_box.bg_color = Color(1, 1, 1, 0.98)
		the_box.border_color = Color(0.05, 0.05, 0.05)
		the_box.set_border_width_all(3)
		the_box.set_corner_radius_all(16)
		the_box.content_margin_left = 12
		the_box.content_margin_right = 16
		the_box.content_margin_top = 6
		the_box.content_margin_bottom = 6
		_line.add_theme_stylebox_override("panel", the_box)
		_line_label = Label.new()
		_line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ToonGui.style_label(_line_label, Color(0.05, 0.05, 0.08), 22, Color(0, 0, 0, 0), 0)
		_line.add_child(_line_label)
		Nametags.under(_hud()).add_child(_line)
	ToonGui.show_speech(_line_label, text, 22)
	var box := _line.get_theme_stylebox("panel") as _SPEECH_BOX
	if box != null:
		box.tune(_ChatSettings.bubble(_line_kind), _SPEECH_BOX.TOON_RIM, 22.0)
	_line_text = text
	if seconds < 0.0:
		_line_left = maxf(2.8, float(text.length()) * 0.045)
	else:
		_line_left = seconds
	_line.visible = _book == null or not _book.is_open()
	ToonSpeech.speak(_player, text)


## Drop a line this toon just said. A different line, such as SpeedChat, stays up.
func quiet_line(expected: String = "") -> void:
	if _line_label == null or _line == null:
		return
	if expected != "" and _line_text != expected:
		return
	_line_text = ""
	_line_left = 0.0
	_line.visible = false


func _speedway_camera() -> bool:
	# The starting block pulls the camera back while the toon brings out the kart.
	var racing := get_parent().get_node_or_null("SpeedwayRacing")
	if racing == null or not racing.has_method("holds_camera"):
		return false
	if not bool(racing.call("holds_camera")):
		return false
	racing.call("aim", _camera)
	return true


func _boss_camera() -> bool:
	var host := get_parent()
	if host == null:
		return false
	# Only the four boss rooms have a VpShow or BossRounds. Searching every
	# other place for them each frame cost about 3 ms in Toontown Central.
	if not (String(host.name) in ["SellbotVp", "CashbotCfo", "LawbotCj", "BossbotCeo"]):
		return false
	# The VP movie writes this same camera. Leaving the orbit on top of it
	# snaps every introduction shot back to the toon.
	var show := host.find_child("VpShow", true, false)
	if show != null and show.has_method("holds_camera") and bool(show.call("holds_camera")):
		return true
	var rounds := host.find_child("BossRounds", true, false)
	if rounds == null or not rounds.has_method("holds_camera"):
		return false
	if not bool(rounds.call("holds_camera")):
		return false
	rounds.call("aim", _camera)
	return true


## The moles and the putting green of a Golf Course have their own view.
func _course_camera() -> bool:
	var games := get_parent().get_node_or_null("CoursePuzzles")
	if games == null or not bool(games.call("holds_camera")):
		return false
	games.call("aim", _camera)
	return true


func _party_camera() -> bool:
	var party := get_parent().get_node_or_null("PartyGrounds")
	if party == null or not party.has_method("holds_camera"):
		return false
	if not bool(party.call("holds_camera")):
		return false
	party.call("aim", _camera)
	return true


func _quiet_fly_camera() -> void:
	var fly := get_parent().get_node_or_null("Camera") as Camera3D
	if fly == null:
		return
	fly.current = false
	fly.set_process(false)
	fly.set_process_unhandled_input(false)


func _current_hood() -> int:
	var scene_path := ""
	var current := get_tree().current_scene
	if current != null:
		scene_path = current.scene_file_path
	var hood: int = _PLACES.hood_for_scene(scene_path)
	if hood == 0 and not scene_path.is_empty():
		hood = _PLACES.hood_for_file(scene_path.get_file())
	if hood == 0 and _tasks != null:
		hood = _tasks.last_hood
	if hood == 0:
		hood = _PLACES.TTC
	return hood


const _CHEESY := preload("res://scenes/toons/cheesy.gd")
const _SECRETS := preload("res://scenes/interiors/shop_secrets.gd")
var _effect_ends: Timer


## DistributedToon.setCheesyEffect. Puts on what the journal says, or the everyday look where
## effects do not show. The Toons other players see are told what came out of this.
func _show_effect(animate: bool) -> void:
	if _player == null or _tasks == null:
		return
	var id := _tasks.effect_now()
	if id != 0:
		_mind_effect_end()
		if not _CHEESY.shows_in(_scene_path(), _in_field_office()) or not _CHEESY.fits_hood(int(_tasks.effect.get("hood", 0)), _current_hood()):
			id = 0
	_player.set_effect(id, animate)


## True when an effect would show on this Toon here. For the magic word.
func effects_show() -> bool:
	return _CHEESY.shows_in(_scene_path(), _in_field_office())


## It wears off by itself. Looking again at least once a minute keeps up with a clock that was
## set, or a game that was slowed down.
func _mind_effect_end() -> void:
	if _effect_ends == null:
		_effect_ends = Timer.new()
		_effect_ends.one_shot = true
		_effect_ends.timeout.connect(_show_effect.bind(true))
		add_child(_effect_ends)
	_effect_ends.start(clampf(_tasks.effect_left(), 0.5, 60.0))


func _in_field_office() -> bool:
	var office := get_parent().get_node_or_null("CogBuilding")
	return office != null and bool(office.call("inside")) and "field" in office.call("sorts_inside")


func hold_for_battle(held: bool) -> void:
	_battle_hold = held
	# A Field Office holds the Toon as they go in and lets go as they come out.
	_show_effect(false)
	if not held or _player == null:
		return
	_player.set_locomotion(0.0, false, false, 0.0)
	# Everyone else would keep seeing the last steps the toon took.
	if _remotes != null and _remotes.published_anim() in ["walk", "run", "reverse", "turn", "jump", "sad-walk"]:
		_remotes.note(_heading, 0.0, false, false, false)


## A Boarding Group waits in place while GO counts down. This is not a battle, so
## the district does not call the toon busy.
func hold_for_group(held: bool) -> void:
	_group_hold = held
	if held and _book != null and _book.is_open():
		_book.toggle_hotkey()


func held_for_battle() -> bool:
	return _battle_hold


## A held toon that something else is walking, like the Field Office maze.
func walk_held(speed: float, delta: float) -> void:
	if _player == null:
		return
	_player.set_locomotion(speed, false, false, delta)
	if _remotes != null:
		_remotes.note(_heading, speed, false, false, false)


func show_laff_meter(shown: bool) -> void:
	if _meter != null:
		_meter.visible = shown


func show_street_buttons(shown: bool) -> void:
	if _book != null:
		_book.set_corner_button(shown)
	if _map != null and _map.has_method("set_corner_button"):
		_map.call("set_corner_button", shown)
	var tracker := _hud().get_node_or_null("TaskTracker")
	if tracker != null and tracker.has_method("hold_for_battle"):
		tracker.call("hold_for_battle", not shown)


func battle_busy() -> bool:
	if not _active or _locked or _filming or _portaling or _bank_open or _battle_hold:
		return true
	return _book != null and _book.is_open()


func battle_point() -> Vector3:
	if _body == null:
		return Vector3.ZERO
	return _body.global_position


## The height of the floor the toon stands on, or last stood on while it is in
## the air.
func battle_ground() -> float:
	if _body != null and _body.is_on_floor():
		return _body.global_position.y
	return _ground_y


## How tall the toon is to a Cog walking into it.
func battle_tall() -> float:
	var solid := _body.get_node_or_null("BodyCapsule") as CollisionShape3D if _body != null else null
	var shape := solid.shape as CapsuleShape3D if solid != null else null
	return shape.height if shape != null else 3.0


func battle_name() -> String:
	var style := ToonRoster.selected_style()
	if style == null:
		return "Toon"
	return style.display_name()


func battle_hp() -> Vector2i:
	if _loadout == null:
		return Vector2i(ToonLoadout.START_HP, ToonLoadout.START_HP)
	return Vector2i(_loadout.hp, _loadout.max_hp)


## A Cog building, facility, or boss door. Shops never ask. Empty means it is safe
## to walk in.
## Laff at a fifth of the meter, or no sound, throw, squirt, or drop. `dest` counts the
## places in boarding_party.gd, for a place made for more laff than this toon has. `about`
## is a line about the place itself, which only shows when there is something to warn about.
## A sad toon is turned away from anything that leads to a Cog fight.
func confirm_danger(place: String, dest := -1, about := "") -> bool:
	return await _confirm_lines(_danger_lines(place, dest, about))


## Asked when a Toon starts a Boarding Group or joins one, so there is still time to get gags.
func confirm_group(joining: bool) -> bool:
	var lines := _unready_lines()
	if not lines.is_empty():
		lines.append("Join the Boarding Group anyway?" if joining else "Start a Boarding Group anyway?")
	return await _confirm_lines(lines)


## For the leader's GO. Laff and gags were asked about when the group got together.
func confirm_place(place: String, dest: int) -> bool:
	var lines := BoardingParty.warnings(dest, _loadout.max_hp) if _loadout != null else PackedStringArray()
	if not lines.is_empty():
		lines.append("Go into %s anyway?" % place)
	return await _confirm_lines(lines)


func _confirm_lines(lines: PackedStringArray) -> bool:
	if _is_sad():
		await tell_too_sad()
		return false
	if lines.is_empty():
		return true
	var was_locked := _locked
	_locked = true
	var going := await _yes_no(lines)
	if is_inside_tree():
		_locked = was_locked
	return going


func _too_sad_for_trolley() -> void:
	_locked = true
	_body.velocity = Vector3.ZERO
	await _death_ack(_TOO_SAD_TROLLEY)
	if is_inside_tree():
		_locked = false


func tell_too_sad() -> void:
	var was_locked := _locked
	_locked = true
	await _death_ack(_TOO_SAD)
	if is_inside_tree():
		_locked = was_locked


func _danger_lines(place: String, dest: int, about: String) -> PackedStringArray:
	if _loadout == null or _loadout.max_hp <= 0:
		return PackedStringArray()
	var lines := BoardingParty.warnings(dest, _loadout.max_hp) if dest >= 0 else PackedStringArray()
	lines.append_array(_unready_lines())
	if about != "" and not lines.is_empty():
		lines.append(about)
	if not lines.is_empty():
		lines.append("Go into %s anyway?" % place)
	return lines


func _unready_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	if _loadout == null or _loadout.max_hp <= 0:
		return lines
	if _loadout.hp > 0 and _loadout.hp * 5 <= _loadout.max_hp:
		lines.append("Your laff is very low.")
	if _no_damage_gags():
		lines.append("You have no gags that can damage a cog.")
	return lines


func _no_damage_gags() -> bool:
	if _loadout == null:
		return false
	for track in [3, 4, 5, 6]:
		if not _loadout.track_open(track):
			continue
		for level in ToonLoadout.LEVEL_COUNT:
			if _loadout.count_of(track, level) > 0:
				return false
	return true


func battle_loadout() -> ToonLoadout:
	return _loadout


func adopt_record(record: Dictionary) -> void:
	if _loadout != null:
		_loadout.apply_dict(record)
	if _tasks != null:
		_tasks.apply_dict(record)
	_show_effect(false)


func battle_actor() -> ToonActor:
	return _player


func place_for_battle(point: Vector3, heading: float) -> void:
	visit_friend(point, heading)


func pin_remote(peer: int, point: Vector3, heading: float) -> void:
	if _remotes != null:
		_remotes.pin(peer, point, heading)


func unpin_remote(peer: int) -> void:
	if _remotes != null:
		_remotes.unpin(peer)


func unpin_remotes() -> void:
	if _remotes != null:
		_remotes.unpin_all()


func remote_actor(peer: int) -> ToonActor:
	if _remotes == null:
		return null
	return _remotes.actor_for(peer)


func visit_friend(point: Vector3, heading: float) -> void:
	if _body == null or _player == null:
		return
	_body.global_position = point
	_heading = heading
	_face(_player, heading)
	if _remotes != null:
		_remotes.turn(heading)


## Turns the toon to look at a point. A boss room may have turned the body itself, and that
## would be added to the heading, so the body goes back to straight first.
func face_point(target: Vector3) -> void:
	if _body == null:
		return
	_body.rotation = Vector3.ZERO
	var way := target - _body.global_position
	way.y = 0.0
	if way.length_squared() > 0.0025:
		visit_friend(_body.global_position, rad_to_deg(atan2(-way.x, -way.z)))


## DevConsole's Reload button frees the place and builds it again. This puts
## the toon back on the spot they were standing, facing the same way.
func plant(point: Vector3, heading: float) -> void:
	visit_friend(point, heading)
	_home = point
	_home_heading = heading


func _arrival_spot() -> Dictionary:
	if _scene_path().ends_with("goofy_speedway.tscn"):
		var race: Dictionary = preload("res://scenes/racing/speedway_racing.gd").take_drop()
		if not race.is_empty():
			return {"point": _snap_drop(race["point"]), "heading": float(race["heading"])}
	var golf: Dictionary = _MINIGOLF.take_drop()
	if not golf.is_empty() and _scene_path().contains("minigolf"):
		return {"point": _snap_drop(golf["point"]), "heading": float(golf["heading"])}
	if by_tunnel != 0:
		var mouth := _match_arrival(_LINKS.code_for_zone(by_tunnel), by_tunnel)
		by_tunnel = 0
		if mouth != null:
			ToonSocial.visit_on = false
			return {
				"point": _snap_drop(_LINKS.world_on(mouth, Vector3(0.0, 12.0, 0.5))),
				"heading": _LINKS.heading_of(mouth.global_basis.y),
			}
	if ToonSocial.visit_on and ToonSocial.visit_scene == _scene_path():
		ToonSocial.visit_on = false
		return {"point": _snap_drop(ToonSocial.visit_point), "heading": ToonSocial.visit_heading}
	var club: Dictionary = _CLUB_DOORS.arrival(get_parent())
	if not club.is_empty():
		return {"point": _snap_drop(club["point"]), "heading": float(club["heading"])}
	var law: Dictionary = _LAW_DOORS.arrival(get_parent())
	if not law.is_empty():
		return {"point": _snap_drop(law["point"]), "heading": float(law["heading"])}
	var sell: Dictionary = _SELL_DOORS.arrival(get_parent())
	if not sell.is_empty():
		return {"point": _snap_drop(sell["point"]), "heading": float(sell["heading"])}
	var proto: Dictionary = _PROTO_DOORS.arrival(get_parent())
	if not proto.is_empty():
		return {"point": _snap_drop(proto["point"]), "heading": float(proto["heading"])}
	var scene_path := _scene_path()
	if _factory_trip != "":
		var ride: Dictionary = _FACTORY.arrival(get_parent(), _factory_entrance, _factory_trip == "in")
		_factory_trip = ""
		if not ride.is_empty():
			return {"point": _snap_drop(ride["point"]), "heading": float(ride["heading"])}
	if _mint_trip != "":
		var mint_ride: Dictionary = _MINT.arrival(get_parent(), _mint_trip == "in")
		_mint_trip = ""
		if not mint_ride.is_empty():
			return {"point": _snap_drop(mint_ride["point"]), "heading": float(mint_ride["heading"])}
	if _office_trip != "":
		var office_ride: Dictionary = _OFFICE.arrival(get_parent(), _office_trip == "in")
		_office_trip = ""
		if not office_ride.is_empty():
			return {"point": _snap_drop(office_ride["point"]), "heading": float(office_ride["heading"])}
	if _course_trip != "":
		var course_ride: Dictionary = _COURSE.arrival(get_parent(), _course_trip == "in")
		_course_trip = ""
		if not course_ride.is_empty():
			return {"point": _snap_drop(course_ride["point"]), "heading": float(course_ride["heading"])}
	if _boss_trip != "":
		var boss_ride: Dictionary = _BOSS.arrival(get_parent()) if _boss_trip == "in" else _BOSS_GATE.arrival(get_parent())
		_boss_trip = ""
		if not boss_ride.is_empty():
			return {"point": _snap_drop(boss_ride["point"]), "heading": float(boss_ride["heading"])}
	if _shop_trip == "out":
		return _shop_outside_drop()
	if _pet_trip == "out":
		return _pet_outside_drop()
	if _kart_trip == "out":
		return _kart_outside_drop()
	if _hall_trip == "out":
		return _hall_outside_drop()
	if _lib_trip == "out":
		return _library_outside_drop()
	if _teller_trip == "out":
		return _teller_outside_drop()
	if _hq_trip == "out":
		return _hq_outside_drop()
	if _bldg_trip == "out":
		return _building_outside_drop()
	if _PLACES.is_gag_shop(scene_path):
		return _shop_inside_drop()
	if _PLACES.is_pet_shop(scene_path):
		return _pet_inside_drop()
	if _PLACES.is_kart_shop(scene_path):
		return _kart_inside_drop()
	if _PLACES.is_toon_hall(scene_path):
		return _hall_inside_drop()
	if _PLACES.is_library(scene_path):
		return _library_inside_drop()
	if _PLACES.is_bank(scene_path):
		return _teller_inside_drop()
	if _PLACES.is_toon_hq(scene_path):
		return _hq_inside_drop()
	if _PLACES.is_shop(scene_path):
		return _building_inside_drop()
	if _PLACES.is_house(scene_path):
		return _house_drop()
	if _hood == _PLACES.ESTATE and _from_door == "out":
		return _estate_door_drop()
	if _hood == _PLACES.ESTATE:
		return _estate_drop()
	# A street has no hood of its own, so the lines below would use the last playground's spots.
	var street := get_parent().get_node_or_null("Geometry")
	if street != null and street.has_meta("street_drop"):
		var stand: Vector4 = street.get_meta("street_drop")
		return {"point": _snap_drop(Vector3(stand.x, stand.y, stand.z)), "heading": stand.w}
	# Coming back to a street after a lost connection has no spot either. The tunnel from
	# its playground is always there to stand by.
	var zone := _LINKS.zone_for_scene(scene_path)
	if posmod(zone, 1000) != 0:
		var hood_zone := _PLACES.hood_of(zone)
		var tunnel := _match_arrival(_LINKS.code_for_zone(hood_zone), hood_zone)
		if tunnel != null:
			return {"point": _snap_drop(_LINKS.world_on(tunnel, Vector3(0.0, 12.0, 0.5))), "heading": _LINKS.heading_of(tunnel.global_basis.y)}
	if _scene_path().begins_with("res://scenes/streets/"):
		for found: Node in get_parent().find_children("linktunnel_*", "", true, false):
			var way_in := _LINKS.origin_under(found)
			if way_in != null:
				return {"point": _snap_drop(_LINKS.world_on(way_in, Vector3(0.0, 12.0, 0.5))), "heading": _LINKS.heading_of(way_in.global_basis.y)}
	if _hood == 18000:
		return {"point": _snap_drop(_PLACES.drop_for(_hood)), "heading": _PLACES.heading_for(_hood)}
	if _PLACES.has_random_drops(_hood):
		# Playground.enterTeleportIn uses HoodMgr.getPlaygroundCenterFromId,
		# which picks one of that hood's drop points at random. Sellbot HQ
		# has six of them around the courtyard.
		var choice: Dictionary = _PLACES.random_drop(_hood)
		var spot: Vector3 = choice["point"]
		return {"point": _snap_drop(spot), "heading": float(choice["heading"])}
	if _PLACES.has_drop(_hood):
		return {
			"point": _snap_drop(_PLACES.drop_for(_hood)),
			"heading": _PLACES.heading_for(_hood),
		}
	return _view_drop()


func _scene_path() -> String:
	var current := get_tree().current_scene
	if current != null and not current.scene_file_path.is_empty():
		return current.scene_file_path
	if get_parent() != null:
		return get_parent().scene_file_path
	return ""


func _boss_intro_scene() -> bool:
	var path := _scene_path()
	return path.ends_with("sellbot_vp.tscn") or path.ends_with("cashbot_cfo.tscn") or path.ends_with("lawbot_cj.tscn") or path.ends_with("bossbot_ceo.tscn") or path.ends_with("protobot_crd.tscn")


func _own_home() -> bool:
	return _PLACES.is_house(_scene_path()) and _VISIT.own_room()


func _estate_slot() -> int:
	var host := get_parent()
	if host != null and "estate_slot" in host:
		return clampi(int(host.get("estate_slot")), 0, 5)
	return clampi(ToonRoster.selected_index(), 0, 5)


func _house_drop() -> Dictionary:
	# DistributedDoor.avatarExitTrack finishes at (-doorX, -6) on the interior
	# door, facing into the room.
	var origin := _DOORS.find_origin(get_parent())
	if origin == null:
		return {"point": Vector3(0.0, 0.35, 0.0), "heading": 0.0}
	var drop: Dictionary = _DOORS.inside_drop(origin)
	var point: Vector3 = drop["point"]
	return {"point": _snap_drop(point), "heading": float(drop["heading"])}


func _estate_door_drop() -> Dictionary:
	var house := _DOORS.find_house(get_parent(), _VISIT.house_seat())
	if house == null:
		return _estate_drop()
	var origin := _DOORS.find_anchor(house)
	if origin == null:
		return _estate_drop()
	var drop: Dictionary = _DOORS.outside_drop(house, origin)
	var point: Vector3 = drop["point"]
	return {"point": _snap_drop(point), "heading": float(drop["heading"])}


func _try_trolley() -> void:
	if _trolley == null or _body == null or _book != null and _book.is_open():
		return
	if not _trolley.can_board() or not _trolley.near(_body):
		if not _trolley.near(_body):
			_told_trolley = false
		return
	if _is_sad():
		# Once for each time they walk up, or the message would never let them leave.
		if not _told_trolley:
			_told_trolley = true
			_too_sad_for_trolley()
		return
	_locked = true
	_body.velocity = Vector3.ZERO
	if _player != null:
		_player.set_locomotion(0.0, false, false, 0.016)
	if not _trolley.board(_body, _player):
		_locked = false


func _try_bank() -> void:
	if _body == null or get_parent() == null or not _PLACES.is_house(_scene_path()):
		_bank_ready = true
		return
	var bank := get_parent().find_child("bank", true, false) as Node3D
	if bank == null:
		_bank_ready = true
		return
	var offset := bank.global_position - _body.global_position
	var gap := Vector2(offset.x, offset.z).length()
	if gap > _BANK_REACH or absf(offset.y) > 6.0:
		_bank_ready = true
		return
	if _book != null and _book.is_open():
		_bank_ready = false
		return
	if not _bank_ready:
		return
	_bank_ready = false
	if not _VISIT.own_room():
		_GUEST.notice(self, "Sorry, this is not your bank.")
		return
	_locked = true
	_body.velocity = Vector3.ZERO
	_use_bank(bank)


## __takeOutToonJar walks to the machine, grows the jar, and plays "bank".
## The counter opens 3 seconds in. Closing it runs __putAwayToonJar backward.
func _use_bank(bank: Node3D) -> void:
	if _player == null or _body == null:
		_locked = false
		return
	var stand := bank.to_global(Vector3(0.0, -_BANK_STAND, 0.0))
	stand.y = _body.global_position.y
	var face := bank.global_transform.basis * Vector3(0.0, 1.0, 0.0)
	face.y = 0.0
	var aim := _heading
	if face.length_squared() > 0.0001:
		aim = _heading_toward(face)
	var start := _body.global_position
	var start_heading := _heading
	var elapsed := 0.0
	var delta := 0.0
	var ping := _BANK_PING_LO
	var ping_dir := 1.0
	var jar: Node3D = null
	var shown := false
	while true:
		if elapsed < _BANK_WALK:
			var weight := _ease_in_out(elapsed / _BANK_WALK)
			_body.global_position = start.lerp(stand, weight)
			_heading = rad_to_deg(lerp_angle(deg_to_rad(start_heading), deg_to_rad(aim), weight))
			_face(_player, _heading)
			_player.play_walk(delta)
		else:
			if jar == null:
				_body.global_position = stand
				_heading = aim
				_face(_player, _heading)
				jar = _attach_jar()
				_player.set_look_enabled(false)
			var anim_time := elapsed - _BANK_WALK
			if anim_time < _BANK_ANIM:
				_player.pose_action("bank", anim_time)
			else:
				_player.pose_action("bank", ping)
			_set_jar_scale(jar, _ease_out(clampf(anim_time / _BANK_JAR_IN, 0.0, 1.0)))
			if not shown and elapsed >= _BANK_GUI_AT:
				shown = true
				_open_bank_gui()
			if shown and not _bank_open:
				break
		_place_camera()
		await get_tree().process_frame
		if not is_inside_tree():
			return
		delta = get_process_delta_time()
		elapsed += delta
		if elapsed - _BANK_WALK >= _BANK_ANIM:
			ping += ping_dir * delta
			if ping >= _BANK_PING_HI:
				ping = _BANK_PING_HI
				ping_dir = -1.0
			elif ping <= _BANK_PING_LO:
				ping = _BANK_PING_LO
				ping_dir = 1.0
	var put := 0.0
	while put < _BANK_PUT:
		var along := clampf(put / _BANK_PUT, 0.0, 1.0)
		_player.pose_action("bank", lerpf(2.0, 0.0, along))
		if jar != null:
			_set_jar_scale(jar, 1.0 - _ease_in(along))
		_place_camera()
		await get_tree().process_frame
		if not is_inside_tree():
			return
		put += get_process_delta_time()
	if jar != null and is_instance_valid(jar):
		jar.queue_free()
	_player.end_action("bank")
	_player.set_look_enabled(true)
	_locked = false
	if _book != null:
		_book.refresh_jar()


## DistributedPhone's sphere is 0.2, just in front of the handset. The toon's
## own radius makes the phone answer from a step away.
const _PHONE_REACH := 2.2
# takePhoneInterval stands at the phone's (0, -4.5, 0) and walks for one second.
const _PHONE_WALK := 1.0
const _PHONE_STAND := 4.5
const _PHONE_PICKUP_AT := 0.625
const _PHONE_HANDLE_AT := 1.625
const _PHONE_HANG_AT := 1.0
const _PHONE_CLIPS := "res://assets/props/phone_clips.bin"
const _PHONE_PICKUP := "res://assets/audio/sfx/telephone_pickup1.ogg"
const _PHONE_HANDLE := "res://assets/audio/sfx/telephone_handle2.ogg"
const _PHONE_HANG := "res://assets/audio/sfx/telephone_hang_up.ogg"
const _PHONE_RING := "res://assets/audio/sfx/telephone_ring.ogg"
static var _phone_book: Dictionary = {}


## DistributedCloset's sphere is 2.125. The toon walks to the closet's
## (1.67, -3.29) and the wardrobe opens.
const _CLOSET_REACH := 3.2
const _CLOSET_WALK := 1.0
const _WARDROBE := preload("res://scenes/catalog/wardrobe.gd")


func _try_closet() -> void:
	if _body == null or get_parent() == null or not _PLACES.is_house(_scene_path()):
		_closet_ready = true
		return
	if _catalog_open or _bank_open or _closet_open or (_book != null and _book.is_open()):
		_closet_ready = false
		return
	var closet := get_parent().find_child("closet", true, false) as Node3D
	if closet == null:
		_closet_ready = true
		return
	var offset := closet.global_position - _body.global_position
	if Vector2(offset.x, offset.z).length() > _CLOSET_REACH or absf(offset.y) > 6.0:
		_closet_ready = true
		return
	if not _closet_ready:
		return
	_closet_ready = false
	_locked = true
	_body.velocity = Vector3.ZERO
	_use_closet(closet)


func _use_closet(closet: Node3D) -> void:
	if _player == null or _body == null:
		_locked = false
		return
	var stand := closet.to_global(Vector3(1.67, -3.29, 0.0))
	stand.y = _body.global_position.y
	var face := closet.global_position - stand
	face.y = 0.0
	var aim := _heading_toward(face) if face.length_squared() > 0.0001 else _heading
	var start := _body.global_position
	var start_heading := _heading
	var elapsed := 0.0
	while elapsed < _CLOSET_WALK:
		var weight := _ease_in_out(elapsed / _CLOSET_WALK)
		_body.global_position = start.lerp(stand, weight)
		_heading = rad_to_deg(lerp_angle(deg_to_rad(start_heading), deg_to_rad(aim), weight))
		_face(_player, _heading)
		_player.play_walk(get_process_delta_time())
		_place_camera()
		await get_tree().process_frame
		if not is_inside_tree():
			return
		elapsed += get_process_delta_time()
	_body.global_position = stand
	_heading = aim
	_face(_player, _heading)
	_player.set_locomotion(0.0, false, false, 0.0)
	_wear_clothes(not _VISIT.own_room(), "shirt")


func _wear_clothes(guest: bool, page: String) -> void:
	if _camera != null:
		_closet_cam = _camera.global_transform
	var book := _WARDROBE.new()
	book.name = "Wardrobe"
	_hud().add_child(book)
	if guest:
		book.set("trying", true)
		_GUEST.notice(self, "This isn't your closet, but you may try on the clothes.")
	_closet_open = true
	_hud().visible = false
	var style := ToonRoster.selected_style()
	var camera_yaw := _cam_yaw
	var kept: bool = await book.open(_player, style, page)
	_cam_yaw = camera_yaw
	_adopt_facing()
	if _camera != null:
		_camera.top_level = false
	_closet_open = false
	_hud().visible = true
	if kept and style != null:
		_CLOSET.dress(style)
	_locked = false


## Whether something from the Toon Menu can open right now.
## With a controller, the stick moves the pointer while the Toon stands still for something. It
## stays with whatever game or ride is using it.
func wants_pointer() -> bool:
	if not (_locked or _fish_open or _battle_hold or _bank_open or _catalog_open or _closet_open):
		return false
	if _portaling or _filming or _casting and not _fish_open or _through_door or _party_playing() or _on_geyser() or has_node("PhotoMode"):
		return false
	if _trolley != null and _trolley.holds_camera():
		return false
	var place := get_parent()
	for row: String in ["SpeedwayRacing", "CoursePuzzles"]:
		var game := place.get_node_or_null(row)
		if game != null and game.has_method("holds_camera") and bool(game.call("holds_camera")):
			return false
	if _battle_hold:
		# The Field Office maze walks a held toon.
		return false
	if String(place.name) in ["SellbotVp", "CashbotCfo", "LawbotCj", "BossbotCeo"]:
		return false
	return true


func next_camera_view() -> void:
	_set_cam_view(_cam_view + 1)


func may_open_screen() -> bool:
	return not battle_busy() and not _casting and not _group_hold and not _fish_open and not _catalog_open and not _closet_open and _body != null and _body.is_on_floor()


## Holds the Toon still until this screen is gone.
func _hold_for(screen: CanvasLayer) -> void:
	_locked = true
	_body.velocity = Vector3.ZERO
	_player.set_locomotion(0.0, false, false, 0.0)
	if _remotes != null:
		_remotes.note(_heading, 0.0, false, false, false)
	screen.tree_exited.connect(func() -> void: _locked = false)
	add_child(screen)


func open_groups() -> void:
	if not may_open_screen():
		return
	var finder := (load("res://scenes/groups/group_finder.gd") as GDScript).new() as CanvasLayer
	finder.connect("go", _go_to_leader)
	_hold_for(finder)


func open_gift() -> void:
	if may_open_screen():
		_hold_for((load("res://scenes/gifts/gift_screen.gd") as GDScript).new() as CanvasLayer)


## The gift of the day comes up by itself, once the Toon has stood in a playground for a moment.
func _offer_gift() -> void:
	var gifts := load("res://scenes/gifts/daily_gift.gd") as GDScript
	if gifts == null or not _PLACES.is_playground(_PLACES.hood_for_scene(_scene_path())) or not bool(gifts.call("waiting")):
		return
	if _tasks == null or not _tasks.in_playground:
		return
	var calm := 0.0
	while is_inside_tree() and calm < 2.5:
		await get_tree().create_timer(0.25, false).timeout
		if not is_inside_tree():
			return
		var busy := _locked or _filming or _portaling or _is_sad() or not may_open_screen() or (_book != null and _book.is_open()) or get_viewport().gui_get_focus_owner() is LineEdit
		calm = 0.0 if busy else calm + 0.25
	if is_inside_tree() and bool(gifts.call("should_show")):
		open_gift()


func open_photo() -> void:
	if not may_open_screen() or _camera == null:
		return
	var studio := (load("res://scenes/photo/photo_mode.gd") as GDScript).new() as CanvasLayer
	studio.set("toon", self)
	studio.set("player", _player)
	studio.set("camera", _camera)
	if _cam_view == _CAM_EYES:
		_set_cam_view(0)
	_hold_for(studio)


func _go_to_leader(av: int, called: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var go := load("res://scenes/friends/go_to.gd") as GDScript
	var theirs := int(ToonSocial.lookup(av).get("district", ToonNet.district_id()))
	var crossed := theirs != ToonNet.district_id()
	if crossed and not await _cross_to(av, called, go):
		return
	var why := String(go.call("friend", av, called, self))
	if why == "":
		return
	show_popup(why)
	if crossed:
		# They moved on meanwhile. Come up in the new district the usual way.
		while is_instance_valid(_ack):
			await get_tree().process_frame
			if not is_inside_tree():
				return
		teleport_to_hood(_PLACES.hood_for_scene(_scene_path()))


## TeleportPanelOtherShard. Asks first, then takes a seat in the other Toon's district.
func _cross_to(av: int, called: String, go: GDScript) -> bool:
	var why := String(go.call("closed", av, called))
	if why == "" and _is_sad():
		why = "You need more laff to teleport."
	if why != "":
		show_popup(why)
		return false
	_locked = true
	_body.velocity = Vector3.ZERO
	_player.set_locomotion(0.0, false, false, 0.0)
	var where := ToonSocial.lookup(av)
	var title := String(where.get("district_name", ""))
	var yes := await _yes_no(["%s is in the %s District." % [called, title], "Do you want to switch to it?"])
	if not is_inside_tree():
		return false
	if not yes:
		_locked = false
		return false
	var refused: Array[String] = []
	var hear := func(reason: String) -> void: refused.append(reason)
	var net := ToonNet.live()
	net.district_rejected.connect(hear)
	var answer := ToonNet.join_named(title)
	var left := 8.0 if answer.begins_with("Asking") else 0.0
	while left > 0.0 and refused.is_empty() and ToonNet.district_id() != int(where["district"]):
		await get_tree().process_frame
		if not is_inside_tree():
			net.district_rejected.disconnect(hear)
			return false
		left -= get_process_delta_time()
	net.district_rejected.disconnect(hear)
	_locked = false
	if ToonNet.district_id() == int(where["district"]):
		return true
	why = refused[0] if not refused.is_empty() else (answer if not answer.begins_with("Asking") else "")
	show_popup(why if why != "" else "The %s District did not answer. Try again later." % title)
	return false


## The Wardrobe, wherever the Toon is standing.
func open_outfits() -> void:
	if not may_open_screen():
		return
	_locked = true
	_body.velocity = Vector3.ZERO
	_player.set_locomotion(0.0, false, false, 0.0)
	if _remotes != null:
		_remotes.note(_heading, 0.0, false, false, false)
	_wear_clothes(false, "outfits")


var _slots_ready := true


## The slot machine opens for a Toon who walks up to its front. Guests can play too, with their
## own jellybeans.
func _try_slots() -> void:
	var near: Node3D = null
	var room := get_parent().get_node_or_null("OrderedFurniture") if get_parent() != null else null
	if room != null and _body != null:
		for piece in room.get_children():
			if String(piece.get_meta("token", "")).begins_with("furniture:11000:") or String(piece.get_meta("token", "")).begins_with("furniture:11001:"):
				var local := (piece as Node3D).to_local(_body.global_position)
				if absf(local.x) < 1.9 and local.z > 0.0 and local.z < 3.6 and absf(local.y) < 3.0:
					near = piece as Node3D
	if near == null:
		_slots_ready = true
		return
	if not _slots_ready or (_book != null and _book.is_open()) or not may_open_screen():
		return
	_slots_ready = false
	var toward := near.global_position - _body.global_position
	toward.y = 0.0
	if toward.length_squared() > 0.01:
		_heading = _heading_toward(toward)
		_face(_player, _heading)
	var screen := (load("res://scenes/slots/slot_screen.gd") as GDScript).new() as CanvasLayer
	screen.set("machine", near)
	screen.tree_exited.connect(func() -> void:
		if _book != null:
			_book.refresh_jar())
	_hold_for(screen)


func _try_phone() -> void:
	if _body == null or get_parent() == null or not _PLACES.is_house(_scene_path()):
		_phone_ready = true
		return
	if _catalog_open or _bank_open or _closet_open or (_book != null and _book.is_open()):
		_phone_ready = false
		return
	var phone := get_parent().find_child("phone", true, false) as Node3D
	if phone == null:
		_phone_ready = true
		return
	var offset := phone.global_position - _body.global_position
	if Vector2(offset.x, offset.z).length() > _PHONE_REACH or absf(offset.y) > 6.0:
		_phone_ready = true
		return
	if not _phone_ready:
		return
	_phone_ready = false
	_locked = true
	_catalog_open = true
	_body.velocity = Vector3.ZERO
	if _player != null:
		_player.set_locomotion(0.0, false, false, 0.016)
	_use_phone(phone)


## takePhoneInterval, then the catalog, then replacePhoneInterval.
func _use_phone(phone: Node3D) -> void:
	if _player == null or _body == null:
		_finish_phone()
		return
	_phone_done = false
	_player.ensure_clip("takePhone")
	_player.ensure_clip("phoneNeutral")
	_player.ensure_clip("phoneBack")
	_player.set_look_enabled(false)
	var size := _phone_size()
	var home_scale := phone.scale
	var toon_scale := _player.scale
	_bind_phone(phone, size)
	var stand := phone.to_global(Vector3(0.0, -_PHONE_STAND, 0.0))
	stand.y = _body.global_position.y
	var face := phone.global_transform.basis * Vector3(0.0, 1.0, 0.0)
	face.y = 0.0
	var aim := _heading
	if face.length_squared() > 0.0001:
		aim = _heading_toward(face)
	var start := _body.global_position
	var start_heading := _heading
	var out_len := _phone_length(size, "phoneOut")
	var lead := maxf(_PHONE_WALK, out_len)
	var elapsed := 0.0
	var delta := 0.0
	while elapsed < lead:
		if elapsed < _PHONE_WALK:
			var weight := _ease_in_out(elapsed / _PHONE_WALK)
			_body.global_position = start.lerp(stand, weight)
			_heading = rad_to_deg(lerp_angle(deg_to_rad(start_heading), deg_to_rad(aim), weight))
			_face(_player, _heading)
			_player.play_walk(delta)
		else:
			_body.global_position = stand
			_heading = aim
			_face(_player, _heading)
		_pose_phone(size, "phoneOut", elapsed, false)
		phone.scale = home_scale.lerp(toon_scale, _ease_in_out(clampf(elapsed / _PHONE_WALK, 0.0, 1.0)))
		_place_camera()
		if not await _phone_frame():
			return
		delta = get_process_delta_time()
		elapsed += delta
	_body.global_position = stand
	_heading = aim
	_face(_player, _heading)
	var take_len := _player.action_length("takePhone")
	var grabbed := false
	var handled := false
	elapsed = 0.0
	while elapsed < take_len:
		_player.pose_action("takePhone", elapsed)
		_pose_phone(size, "takePhone", elapsed, false)
		if not grabbed and elapsed >= _PHONE_PICKUP_AT:
			grabbed = true
			_play_phone_sfx(_PHONE_PICKUP)
			_grab_receiver(phone)
		if not handled and elapsed >= _PHONE_HANDLE_AT:
			handled = true
			_play_phone_sfx(_PHONE_HANDLE)
		_place_camera()
		if not await _phone_frame():
			return
		elapsed += get_process_delta_time()
	if not grabbed:
		_grab_receiver(phone)
	_play_phone_sfx(_PHONE_RING)
	_open_catalog()
	var neutral := 0.0
	while not _phone_done:
		var toon_span := _player.action_length("phoneNeutral")
		var shown := neutral if toon_span <= 0.0 else fposmod(neutral, toon_span)
		_player.pose_action("phoneNeutral", shown)
		_pose_phone(size, "phoneNeutral", neutral, true)
		_place_camera()
		if not await _phone_frame():
			return
		neutral += get_process_delta_time()
	var back_len := _player.action_length("phoneBack")
	var returned := false
	elapsed = 0.0
	while elapsed < back_len:
		_player.pose_action("phoneBack", elapsed)
		_pose_phone(size, "phoneBack", elapsed, false)
		if not returned and elapsed >= _PHONE_HANG_AT:
			returned = true
			_return_receiver()
			_play_phone_sfx(_PHONE_HANG)
		_place_camera()
		if not await _phone_frame():
			return
		elapsed += get_process_delta_time()
	if not returned:
		_return_receiver()
		_play_phone_sfx(_PHONE_HANG)
	if not home_scale.is_equal_approx(phone.scale):
		var from_scale := phone.scale
		var put := 0.0
		while put < 1.0:
			phone.scale = from_scale.lerp(home_scale, _ease_in_out(clampf(put, 0.0, 1.0)))
			_place_camera()
			if not await _phone_frame():
				return
			put += get_process_delta_time()
	phone.scale = home_scale
	if back_len > 0.0:
		_player.end_action("phoneBack")
	elif take_len > 0.0:
		_player.end_action("phoneNeutral")
	_player.set_look_enabled(true)
	_reset_phone()
	if _phone_done and _tasks != null:
		_tasks.note_phone()
		if _book != null:
			_book.refresh_tasks()
	_finish_phone()


func _phone_frame() -> bool:
	await get_tree().process_frame
	return is_inside_tree()


func _finish_phone() -> void:
	_return_receiver()
	_catalog_open = false
	_locked = false
	_phone_ready = false
	_phone_done = false


func _open_catalog() -> void:
	var book := _CATALOG.new()
	book.name = "Catalog"
	book.tasks = _tasks
	var style := ToonRoster.selected_style()
	_CLOSET.dress(style)
	book.call("open", style, _player)
	book.connect("finished", _catalog_closed)
	_hud().add_child(book)


func _catalog_closed() -> void:
	_phone_done = true


func _phone_size() -> String:
	var style := ToonRoster.selected_style()
	if style == null or style.torso.is_empty() or style.legs.is_empty():
		return "ms"
	return (style.torso.substr(0, 1) + style.legs.substr(0, 1)).to_lower()


func _play_phone_sfx(path: String) -> void:
	var stream := load(path) as AudioStream
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


var _phone_rig: Array = []
var _receiver: MeshInstance3D
var _receiver_joint: Node3D
var _receiver_home := Transform3D.IDENTITY
var _receiver_held := false


func _bind_phone(phone: Node3D, size: String) -> void:
	_read_phone_book()
	_phone_rig.clear()
	var record: Dictionary = _phone_book.get(size, {})
	var joints: Array = record.get("joints", [])
	for joint in joints:
		var data: Dictionary = joint
		var node := phone.find_child(String(data.get("name", "")), true, false) as Node3D
		if node == null:
			_phone_rig.append({})
		else:
			_phone_rig.append({
				"node": node,
				"rest": node.transform,
				"bind": data["bind"],
			})


func _pose_phone(size: String, anim: String, elapsed: float, loop: bool) -> void:
	var record: Dictionary = _phone_book.get(size, {})
	var anims: Dictionary = record.get("anims", {})
	var clip: Dictionary = anims.get(anim, {})
	var frames := int(clip.get("frames", 0))
	var tracks: Array = clip.get("tracks", [])
	if frames <= 1 or tracks.size() != _phone_rig.size():
		return
	var span := float(frames - 1)
	var time := elapsed * 24.0
	if loop:
		time = fposmod(time, span)
	else:
		time = clampf(time, 0.0, span)
	var frame := mini(int(time), frames - 1)
	var following := mini(frame + 1, frames - 1)
	var blend: float = 0.0 if following == frame else time - float(frame)
	for index in _phone_rig.size():
		var rig: Dictionary = _phone_rig[index]
		if rig.is_empty():
			continue
		var track: Array = tracks[index]
		var posed: Transform3D = track[frame]
		if blend > 0.0:
			var after: Transform3D = track[following]
			posed = posed.interpolate_with(after, blend)
		var node := rig["node"] as Node3D
		var rest: Transform3D = rig["rest"]
		var bind: Transform3D = rig["bind"]
		node.transform = rest * bind.affine_inverse() * posed


func _phone_length(size: String, anim: String) -> float:
	_read_phone_book()
	var record: Dictionary = _phone_book.get(size, {})
	var anims: Dictionary = record.get("anims", {})
	var clip: Dictionary = anims.get(anim, {})
	var frames := int(clip.get("frames", 0))
	if frames <= 1:
		return 0.0
	return float(frames - 1) / 24.0


func _reset_phone() -> void:
	for rig in _phone_rig:
		if rig.is_empty():
			continue
		var node := rig["node"] as Node3D
		if node != null and is_instance_valid(node):
			node.transform = rig["rest"]
	_phone_rig.clear()


func _grab_receiver(phone: Node3D) -> void:
	if _receiver_held or _player == null:
		return
	var joint := phone.find_child("joint_receiver", true, false) as Node3D
	var mesh := _first_mesh(joint)
	var hand := _find(_player, "def_joint_left_hold")
	if joint == null or mesh == null or hand == null:
		return
	_receiver = mesh
	_receiver_joint = joint
	_receiver_home = mesh.transform
	mesh.reparent(hand)
	mesh.transform = _receiver_in_hand()
	_receiver_held = true


func _return_receiver() -> void:
	if not _receiver_held or _receiver == null or not is_instance_valid(_receiver):
		_receiver_held = false
		return
	if _receiver_joint != null and is_instance_valid(_receiver_joint):
		_receiver.reparent(_receiver_joint)
		_receiver.transform = _receiver_home
	_receiver_held = false


## __receiverToHand. Panda pos/hpr (0.0906813, 0.380375, 0.1, 32.41, 70.68, 137.04).
func _receiver_in_hand() -> Transform3D:
	var basis := Basis(
		Vector3(-0.962526, 0.150694, -0.225466),
		Vector3(-0.177324, 0.27931, 0.943685),
		Vector3(0.205183, 0.948302, -0.242121)
	)
	return Transform3D(basis, Vector3(0.090681, 0.380375, 0.1))


func _first_mesh(node: Node) -> MeshInstance3D:
	if node == null:
		return null
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _first_mesh(child)
		if found != null:
			return found
	return null


func _read_phone_book() -> void:
	if not _phone_book.is_empty():
		return
	var file := FileAccess.open(_PHONE_CLIPS, FileAccess.READ)
	if file == null:
		return
	var magic := file.get_buffer(7).get_string_from_utf8()
	if magic != "PHONE1":
		file.close()
		return
	var sizes := file.get_32()
	for _size_index in sizes:
		var size_name := _phone_string(file)
		var joint_count := file.get_32()
		var joints: Array = []
		for _joint_index in joint_count:
			joints.append({
				"name": _phone_string(file),
				"bind": _phone_xform(file),
			})
		var anim_count := file.get_32()
		var anims := {}
		for _anim_index in anim_count:
			var anim_name := _phone_string(file)
			var frames := file.get_32()
			var tracks: Array = []
			for _track_index in joint_count:
				var track: Array[Transform3D] = []
				for _frame_index in frames:
					track.append(_phone_xform(file))
				tracks.append(track)
			anims[anim_name] = {"frames": frames, "tracks": tracks}
		_phone_book[size_name] = {"joints": joints, "anims": anims}
	file.close()


func _phone_string(file: FileAccess) -> String:
	var length := file.get_16()
	return file.get_buffer(length).get_string_from_utf8()


func _phone_xform(file: FileAccess) -> Transform3D:
	var cells := PackedFloat32Array()
	cells.resize(16)
	for index in 16:
		cells[index] = file.get_float()
	var basis := Basis(
		Vector3(cells[0], cells[1], cells[2]),
		Vector3(cells[4], cells[5], cells[6]),
		Vector3(cells[8], cells[9], cells[10])
	)
	return Transform3D(basis, Vector3(cells[12], cells[13], cells[14]))


func _open_bank_gui() -> void:
	_bank_open = true
	var panel := _BANK_GUI.new() as Node
	panel.name = "BankGui"
	panel.connect("finished", _bank_gui_closed)
	_hud().add_child(panel)


func _bank_gui_closed() -> void:
	_bank_open = false
	if _book != null:
		_book.refresh_jar()


## DistributedNPCToonBase puts a CollisionTube one unit in front of the clerk,
## radius 3.25, from the floor to above their head. The toon's own sphere is
## 1.4, so the counter in front of them is inside the trigger. A fisherman's
## tube uses getCollSphereRadius, which is 1.
const _CLERK_FORWARD := 1.0
const _CLERK_REACH := 3.25 + 1.4
const _FISHER_REACH := 1.0 + 1.4
const _NO_FISH := "Come back here to sell fish to the Pet Shop for jellybeans."
const _THANKS_FISH := "Thanks! The Pet Shop will love these. Bye!"
const _TROPHY_FISH := "Wow! You collected %d of %d fish. That deserves a trophy and a Laff boost!"
const _FISH_SLOW := "Need more time to think?"
const _BUCKET := preload("res://scenes/estate/fish_bucket.gd")
## The Estate's bucket is a bit wider than a fisherman, and it cannot talk.
const _BUCKET_REACH := 3.1
const _BUCKET_LINES := {
	_NO_FISH: "Catch some fish, then come back to this bucket to sell them for jellybeans.",
	_THANKS_FISH: "Sold! The Pet Shop will love these fish.",
	_FISH_SLOW: "Your fish are still yours. Come back to the bucket when you want to sell them.",
}


## DistributedFishingSpot sphere is 1.5. LocalAvatar's into-sphere is another
## 1, so the centers can be 2.5 apart. The pier origin sits about 2 units back
## from the end of the planks. A 1.5 check from this toon's feet misses that
## end on every dock.
const _DOCK_MARGIN := 2.5


func aim_fishing(heading: float) -> void:
	_heading = heading
	if _player != null:
		_face(_player, heading)


func stand_fishing(at: Vector3) -> void:
	if _body == null:
		return
	_body.velocity = Vector3.ZERO
	_body.global_position = at


func refresh_fishing_jar() -> void:
	if _book != null:
		_book.refresh_jar()


func _try_fishing() -> void:
	if _casting or _body == null or _player == null:
		return
	var spot := _nearest_shore()
	# Each dock is its own sphere. Walking off one and onto the next starts
	# a cast, the same as a new enterFishingSpotSphere.
	if spot != _shore:
		_shore = spot
		_cast_ready = true
	if spot == null:
		return
	if not _cast_ready or _is_sad():
		return
	if _book != null and _book.is_open():
		_cast_ready = false
		return
	_cast_ready = false
	_casting = true
	_locked = true
	_body.velocity = Vector3.ZERO
	var session := _CAST.new()
	session.open(_player, _camera, spot, _body.global_position, _heading)
	add_child(session)
	# The bigger Exit button of Handheld Mode takes the book button's corner.
	if _book != null and _UI_SETTINGS.handheld_on():
		_book.set_corner_button(false)
	await session.finished
	if not is_inside_tree():
		return
	_casting = false
	_locked = false
	if _book != null:
		if _UI_SETTINGS.handheld_on():
			_book.set_corner_button(true)
		_book.refresh_jar()


## host.find_children, remembered for two seconds per place. The playground
## has thousands of nodes, so a fresh search every physics step was the
## biggest cost in Toontown Central.
func _find_cached(host: Node, pattern: String, type: String) -> Array:
	var key := "%s|%s" % [pattern, type]
	var now := Time.get_ticks_msec()
	var entry: Dictionary = _scan_cache.get(key, {})
	if int(entry.get("host", 0)) == host.get_instance_id() and now - int(entry.get("at", 0)) < 2000:
		return entry["nodes"]
	var found := host.find_children(pattern, type, true, false)
	_scan_cache[key] = {"host": host.get_instance_id(), "at": now, "nodes": found}
	return found


func _nearest_shore() -> Node3D:
	var host := get_parent()
	if host == null or _body == null:
		return null
	var best: Node3D = null
	var best_gap := INF
	# Each shore is named FishingShore. A second one is renamed FishingShore2,
	# so an exact search only ever found the dock by Toon HQ.
	for node in _find_cached(host, "FishingShore*", "Node3D"):
		if not is_instance_valid(node):
			continue
		var spot := node as Node3D
		if spot == null or not spot.has_meta("heading") or not spot.is_visible_in_tree():
			continue
		var gap := _shore_gap(spot)
		if gap <= _DOCK_MARGIN and gap < best_gap:
			best_gap = gap
			best = spot
	return best


func _shore_gap(spot: Node3D) -> float:
	var offset := spot.global_position - _body.global_position
	return Vector2(offset.x, offset.z).length()


func _try_fisherman() -> void:
	if _body == null:
		_fish_ready = true
		return
	var fisher := _nearest_fisherman()
	if fisher == null:
		_fish_ready = true
		return
	if _book != null and _book.is_open():
		_fish_ready = false
		return
	if not _fish_ready:
		return
	_fish_ready = false
	_talk_fisherman(fisher)


func _nearest_fisherman() -> Node3D:
	var host := get_parent()
	if host == null:
		return null
	var best: Node3D = null
	var best_gap := _FISHER_REACH
	for node in _find_cached(host, "Fishermen", "StaticBody3D"):
		if not is_instance_valid(node):
			continue
		var body := node as Node3D
		if body == null or not body.is_visible_in_tree():
			continue
		var actor := _clerk_actor(body)
		var center := body.global_position + _clerk_forward(actor) * _CLERK_FORWARD
		var offset := center - _body.global_position
		var gap := Vector2(offset.x, offset.z).length()
		if gap <= best_gap:
			best_gap = gap
			best = body
	if best == null and _PLACES.is_estate(_scene_path()):
		for node: Node in _find_cached(host, _BUCKET.NAME, "StaticBody3D"):
			if not is_instance_valid(node):
				continue
			var bucket := node as Node3D
			var apart := bucket.global_position - _body.global_position
			if Vector2(apart.x, apart.z).length() <= _BUCKET_REACH and absf(apart.y) < 4.0:
				return bucket
	return best


## A fisherman says it. The bucket's words come up on the screen.
func _fish_word(actor: Node3D, line: String, hold: float) -> void:
	if actor.name == _BUCKET.NAME:
		show_notice(String(_BUCKET_LINES.get(line, line)))
	else:
		_say_clerk(actor, line, hold)


func _talk_fisherman(fisher: Node3D) -> void:
	var actor := _clerk_actor(fisher)
	var toward := actor.global_position - _body.global_position
	toward.y = 0.0
	if toward.length_squared() > 0.0001:
		_heading = _heading_toward(toward)
		_face(_player, _heading)
	if _FISH.value() <= 0:
		_fish_word(actor, _NO_FISH, 4.5)
		return
	_pin_for_panel()
	_fish_open = true
	await _frame_fisherman(actor)
	if not is_inside_tree():
		return
	var panel := _SELL.new()
	panel.name = "FishSell"
	panel.set("toon_name", ToonActor.name_of(_player))
	# Over the chat box and the frame rate panel.
	var over := CanvasLayer.new()
	over.layer = 101
	_hud().add_child(over)
	over.add_child(panel)
	var reason: String = await panel.finished
	over.queue_free()
	if not is_inside_tree():
		return
	var line := _NO_FISH
	var hold := 4.5
	if reason == "sold":
		var result: Dictionary = _FISH.sell()
		if _book != null:
			_book.refresh_jar()
		var won := _fish_trophy(result)
		line = _THANKS_FISH if won == "" else won
		hold = 3.5 if won == "" else 5.5
	elif reason == "timeout":
		line = _FISH_SLOW
		hold = 2.4
	_fish_open = false
	_locked = false
	_fish_word(actor, line, hold)


## A trophy for the fish just sold gives a Laff boost. These are the clerk's words for it,
## or nothing without one.
func _fish_trophy(sale: Dictionary) -> String:
	var trophies := int(sale.get("trophies", 0))
	if trophies <= 0 or _loadout == null:
		return ""
	var full := _loadout.max_hp >= _loadout.most_laff()
	_loadout.set_hp(_loadout.hp + trophies, _loadout.max_hp + trophies)
	_loadout.save()
	return (_TROPHY_FISH.replace(" and a Laff boost", "") if full else _TROPHY_FISH) % [int(sale.get("collected", 0)), int(sale.get("total", 70))]


func _frame_fisherman(actor: Node3D) -> void:
	if _camera == null or actor == null:
		await get_tree().create_timer(1.0).timeout
		return
	var forward := _clerk_forward(actor)
	if actor.name == _BUCKET.NAME:
		forward = actor.global_basis.z
	var right := Vector3.UP.cross(forward)
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	right = right.normalized()
	var height := 3.0
	if actor is ToonActor:
		height = (actor as ToonActor).clamped_height()
	var at := actor.global_position - right * 5.0 + forward * 9.0 + Vector3(0.0, height - 0.5, 0.0)
	var look := actor.global_position + Vector3(0.0, height * 0.85, 0.0)
	var from := _camera.global_position
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(_glide_fish_camera.bind(from, at, look), 0.0, 1.0, 1.0)
	await tween.finished


func _glide_fish_camera(weight: float, from: Vector3, at: Vector3, look: Vector3) -> void:
	if _camera == null:
		return
	_camera.global_position = from.lerp(at, weight)
	_camera.look_at(look, Vector3.UP)


func _try_clerk() -> void:
	if _body == null:
		return
	var clerk := _nearest_clerk() if _PLACES.is_gag_shop(_scene_path()) else _street_clerk()
	if clerk == null:
		_clerk_ready = true
		return
	if _book != null and _book.is_open():
		_clerk_ready = false
		return
	if not _clerk_ready or _loadout == null:
		return
	_clerk_ready = false
	_shop_with(clerk)


func _bring_doodle() -> void:
	if _body == null or not _KENNEL.has_pet():
		return
	# It lives on the estate, and comes along to the playgrounds and streets. Anywhere else a
	# battle calls it in for one trick.
	var home := _PLACES.is_estate(_scene_path())
	if not home and not (_doodle_may_come() and DisplaySettings.doodle_along()):
		return
	var record := _KENNEL.current()
	var pet = _DOODLE.new()
	pet.name = "Doodle"
	get_parent().add_child(pet)
	pet.show_pet(record["dna"], String(record.get("name", "")))
	pet.roaming = not home
	pet.heals = home or not _scene_path().contains("/streets/")
	pet.away = not home
	pet.visible = home
	pet.follow(_body)


const _KENNEL_HOME := preload("res://scenes/pets/doodle_kennel.gd")


func _doodle_may_come() -> bool:
	var path := _scene_path()
	if path.contains("/streets/"):
		return true
	var hood := _PLACES.hood_for_scene(path)
	return hood != 18000 and _PLACES.is_playground(hood)


## The choice in the options changed while the Toon is out.
func doodle_choice() -> void:
	if _PLACES.is_estate(_scene_path()):
		return
	var pet := get_parent().get_node_or_null("Doodle") as Node3D
	if pet != null and pet.visible and not DisplaySettings.doodle_along() and not _battle_hold:
		pet.call("teleport_home")
		return
	refresh_doodle()


func doodle_can_come() -> bool:
	return _KENNEL_HOME.has_pet() and _doodle_may_come() and not _is_sad()


## Places its Toon goes that a doodle can't follow: trolleys, holes, karts and Cog buildings.
## A sad Toon's doodle goes home.
func doodle_waits() -> bool:
	if _player == null or _portaling or _is_sad() or _through_door or MagicWords.ghosting():
		return true
	if not _player.visible and not _battle_hold:
		return true
	if _trolley != null and _trolley.holds_camera():
		return true
	var building := get_parent().get_node_or_null("CogBuilding")
	return building != null and bool(building.call("inside"))


## Behind the Toon, as far as the camera is concerned.
func doodle_side() -> Vector3:
	return Vector3.BACK.rotated(Vector3.UP, deg_to_rad(_heading))


## After the Developer page changes the doodle, gives one or takes it away.
func refresh_doodle() -> void:
	var old := get_parent().get_node_or_null("Doodle")
	var at := Vector3.INF
	if old is Node3D:
		at = (old as Node3D).global_position
		# It writes its mood down as it goes, which would undo the change.
		old.set("gui", true)
		old.name = "OldDoodle"
		old.queue_free()
	_bring_doodle()
	var pet := get_parent().get_node_or_null("Doodle") as Node3D
	if pet != null and at != Vector3.INF:
		pet.global_position = at


## The Toon stands still while they train their doodle.
func train_doodle(pet: Node3D) -> void:
	if _locked or _body == null or (_book != null and _book.is_open()):
		return
	_pin_for_panel()
	var panel := (load("res://scenes/pets/doodle_trainer.gd") as GDScript).new() as Control
	panel.name = "DoodleTrainer"
	panel.set("pet", pet)
	_hud().add_child(panel)
	var trick: int = await Signal(panel, "finished")
	if not is_inside_tree():
		return
	_locked = false
	if trick >= 0 and is_instance_valid(pet):
		pet.call("show_off", trick)


## The dog house by the Toon's home. Walking up to its door opens the doodle's clothes.
const _DOG_REACH := 2.6
var _dog_ready := true


func _try_dog_house() -> void:
	if _body == null or not _PLACES.is_estate(_scene_path()):
		return
	var yard := get_parent().get_node_or_null("EstateYard")
	if yard == null or not bool(yard.call("at_dog_house", _body.global_position, _DOG_REACH)):
		_dog_ready = true
		return
	if not _dog_ready or _locked or _is_sad():
		return
	_dog_ready = false
	if _book != null and _book.is_open():
		return
	if _VISIT.visiting():
		_GUEST.notice(self, "Sorry, this is not your dog house.")
		return
	var pet := get_parent().get_node_or_null("Doodle") as Node3D
	if pet == null:
		show_notice("This is where a doodle's outfits are kept. Adopt one at the Pet Shop!")
		return
	pet.call("call_over_quietly")
	_pin_for_panel()
	var closet := (load("res://scenes/pets/doodle_closet.gd") as GDScript).new() as Control
	closet.name = "DoodleCloset"
	closet.set("pet", pet)
	_hud().add_child(closet)
	await Signal(closet, "finished")
	if is_inside_tree():
		_locked = false


## PetMovies. The Toon's half of calling, petting and feeding a doodle. A visitor's Toon
## waits for the doodle to come over first, because it lives in its owner's game.
const _BEAN_AT := 2.4
const _BEAN_FLIES := 1.2
const _PET_FROM := {"l": 2.0, "m": 1.5, "s": 1.0}
const _BEAN_TINTS: Array[Color] = [Color(0.95, 0.2, 0.25), Color(0.25, 0.75, 0.3), Color(0.25, 0.55, 1.0), Color(1.0, 0.8, 0.15), Color(0.75, 0.35, 0.9), Color(1.0, 0.5, 0.75)]


var _doodle_yaw := NAN
var _yaw_before := 0.0


func doodle_time(pet: Node3D, what: String) -> void:
	if _locked or _body == null or _player == null or _player.disguised or (_book != null and _book.is_open()):
		return
	if what == "call":
		_pin_for_panel()
		_player.ensure_clip("callPet")
		if await _act_out("callPet", 64.0 / 24.0, func(elapsed: float, before: float) -> void:
			if before < 0.54 and elapsed >= 0.54:
				_play_phone_sfx("res://assets/pets/sfx/call_pet.ogg")):
			_end_doodle_time()
		return
	var cue := "petIn" if what == "scratch" else "toBeg"
	var waited := 0.0
	while is_instance_valid(pet) and String(pet.call("clip_name")) != cue:
		waited += get_process_delta_time()
		if waited > 12.0 or not await _phone_frame():
			return
	if _locked or not is_instance_valid(pet) or pet.global_position.distance_to(_body.global_position) > 7.0:
		return
	_pin_for_panel()
	var away := pet.global_position - _body.global_position
	away.y = 0.0
	if away.length_squared() > 0.001:
		_heading = rad_to_deg(atan2(-away.x, -away.z))
		_face(_player, _heading)
		if what == "scratch" and not bool(pet.get("remote")):
			# The hand has to land on its head.
			var far := float(_PET_FROM.get(_leg_size(), 1.5))
			var spot := _body.global_position + away.normalized() * far
			pet.global_position = Vector3(spot.x, pet.global_position.y, spot.z)
		if not bool(pet.get("remote")):
			pet.rotation.y = atan2(away.x, away.z)
	# The camera swings to the side, so both of them are in the picture.
	_doodle_yaw = 52.0
	_yaw_before = _cam_yaw
	var kept := true
	if what == "scratch":
		_play_phone_sfx("res://assets/pets/sfx/pet_the_pet.ogg")
		var ends := 0.0
		for clip: String in ["petin", "petloop", "petend"]:
			_player.ensure_clip(clip)
		ends = _player.action_length("petin") + _player.action_length("petend")
		kept = await _act_out("petin", _player.action_length("petin"))
		kept = kept and await _act_out("petloop", maxf(8.042 - ends, 0.5), Callable(), true)
		kept = kept and await _act_out("petend", _player.action_length("petend"))
	else:
		kept = await _feed_bean(pet)
	if kept:
		_end_doodle_time()


func _leg_size() -> String:
	return String(_player.leg_kind())


func _end_doodle_time() -> void:
	if not is_nan(_doodle_yaw):
		_doodle_yaw = NAN
		create_tween().tween_property(self, "_cam_yaw", _yaw_before, 0.7).set_trans(Tween.TRANS_SINE)
	_player.release_pose()
	_locked = false


## Plays one clip while the Toon stands still. False once this Toon has left the place.
func _act_out(clip: String, seconds: float, watch := Callable(), around := false) -> bool:
	var elapsed := 0.0
	var whole := maxf(_player.action_length(clip), 0.05)
	while elapsed < seconds:
		_player.pose_action(clip, fposmod(elapsed, whole) if around else minf(elapsed, whole))
		_place_camera()
		if not await _phone_frame():
			return false
		var before := elapsed
		elapsed += get_process_delta_time()
		if not is_nan(_doodle_yaw):
			_cam_yaw = lerpf(_cam_yaw, _doodle_yaw, 1.0 - exp(-4.0 * get_process_delta_time()))
		if watch.is_valid():
			watch.call(elapsed, before)
	return true


func _feed_bean(pet: Node3D) -> bool:
	_play_phone_sfx("res://assets/pets/sfx/beg_eat_swallow.ogg")
	_player.ensure_clip("feedPet")
	var bean := MeshInstance3D.new()
	var shape := CapsuleMesh.new()
	shape.radius = 0.09
	shape.height = 0.3
	bean.mesh = shape
	bean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scenes/pets/doodle_coat.gdshader")
	paint.set_shader_parameter("tint", _BEAN_TINTS.pick_random())
	paint.set_shader_parameter("gloss", 0.6)
	bean.material_override = paint
	bean.visible = false
	get_parent().add_child(bean)
	var hand := _player.find_child("def_joint_right_hold", true, false) as Node3D
	var from := [Vector3.ZERO]
	var spin := Vector3(randf(), randf(), randf()) * TAU * 2.0
	var kept := await _act_out("feedPet", _player.action_length("feedPet"), func(elapsed: float, _before: float) -> void:
		if not is_instance_valid(bean):
			return
		var flown := (elapsed - _BEAN_AT) / _BEAN_FLIES
		bean.visible = elapsed >= 0.3 and flown < 1.0
		if flown < 0.0:
			if hand != null:
				bean.global_position = hand.global_position + Vector3(0.0, 0.1, 0.0)
				from[0] = bean.global_position
		elif flown < 1.0 and is_instance_valid(pet):
			var goal: Vector3 = pet.call("mouth")
			bean.global_position = (from[0] as Vector3).lerp(goal, flown) + Vector3.UP * sin(flown * PI) * 1.3
			bean.rotation = spin * flown)
	if is_instance_valid(bean):
		bean.queue_free()
	return kept


func _try_pet_clerk() -> void:
	if _body == null or not _PLACES.is_pet_shop(_scene_path()):
		_pet_clerk_ready = true
		return
	var clerk := _nearest_clerk()
	if clerk == null:
		_pet_clerk_ready = true
		return
	if _book != null and _book.is_open():
		_pet_clerk_ready = false
		return
	if not _pet_clerk_ready or _locked:
		return
	_pet_clerk_ready = false
	_shop_pets(clerk)


func _try_kart_clerk() -> void:
	if _body == null or not _PLACES.is_kart_shop(_scene_path()):
		_kart_clerk_ready = true
		return
	var clerk := _nearest_clerk()
	if clerk == null:
		_kart_clerk_ready = true
		return
	if _book != null and _book.is_open():
		_kart_clerk_ready = false
		return
	if not _kart_clerk_ready or _locked:
		return
	_kart_clerk_ready = false
	_shop_karts(clerk)


func _shop_karts(clerk: Node3D) -> void:
	var actor := _clerk_actor(clerk)
	var toward := actor.global_position - _body.global_position
	toward.y = 0.0
	if toward.length_squared() > 0.0001:
		_heading = _heading_toward(toward)
		_face(_player, _heading)
	_say_clerk(actor, "Welcome to the Kart Shop!", 1.0)
	_pin_for_panel()
	var panel: Node = load("res://scenes/racing/ticket_shop.gd").new()
	panel.name = "TicketShop"
	_hud().add_child(panel)
	_kart_shop_done = false
	panel.connect("finished", _finish_kart_shop)
	while not _kart_shop_done and is_inside_tree():
		await get_tree().process_frame
	if not is_inside_tree():
		return
	_locked = false
	if is_instance_valid(actor):
		_say_clerk(actor, "Thanks for stopping by!", 1.2)


func _finish_kart_shop() -> void:
	_kart_shop_done = true


func _shop_pets(clerk: Node3D) -> void:
	var actor := _clerk_actor(clerk)
	var toward := actor.global_position - _body.global_position
	toward.y = 0.0
	if toward.length_squared() > 0.0001:
		_heading = _heading_toward(toward)
		_face(_player, _heading)
	_say_clerk(actor, "Hello! Welcome to the Pet Shop.", 1.0)
	_pin_for_panel()
	var panel = _PET_GUI.new()
	panel.name = "PetShop"
	panel.zone = _hood
	panel.toon_name = ToonActor.name_of(_player)
	_hud().add_child(panel)
	var reason: String = await panel.finished
	var trophy := _fish_trophy(panel.sale) if reason == "fish" else ""
	if not is_inside_tree():
		return
	if _book != null:
		_book.refresh_jar()
	_locked = false
	if not is_instance_valid(actor):
		return
	var goodbye := "Remember, if you see a Doodle you like, make sure to adopt him before someone else does!"
	var hold := 3.2
	if reason == "adopted":
		goodbye = "Congratulations on purchasing a Doodle! Your new friend will follow you around Toontown, and lives at your estate."
		hold = 4.0
	elif reason == "returned":
		goodbye = "Don't worry.  We'll find a good home for your Doodle."
		hold = 3.2
	elif reason == "fish":
		goodbye = "These are some fine specimens! Thanks." if trophy == "" else trophy
		hold = 2.6 if trophy == "" else 5.5
	elif reason == "timeout":
		goodbye = "Need more time to think?"
		hold = 2.4
	_say_clerk(actor, goodbye, hold)


func _pick_track(quest_id: int) -> int:
	var panel := _TRACK_CHOICE.new()
	panel.name = "TrackChoice"
	var tracks: Array = _tasks.choice_tracks(quest_id)
	panel.set_tracks(int(tracks[0]), int(tracks[1]))
	_hud().add_child(panel)
	var track: int = await panel.chosen
	if is_instance_valid(panel):
		panel.queue_free()
	return track


func _try_officer() -> void:
	if _body == null or not _PLACES.has_officers(_scene_path()) or _tasks == null:
		_officer_ready = true
		return
	var officer := _nearest_officer()
	if officer == null:
		_officer_ready = true
		return
	if _book != null and _book.is_open():
		_officer_ready = false
		return
	if _locked or not _officer_ready:
		return
	var card := _tasks.ready_hq()
	var offers := _tasks.offers()
	var choosing := _tasks.hq_track_choice()
	var won := not _tasks.ready_specials().is_empty() or not _tasks.ready_bounties().is_empty()
	var pending := 0
	var spoiled := _tasks.needs_new(0)
	if not spoiled and card.is_empty() and offers.is_empty() and choosing == 0 and not won and _tasks.fun_offers().is_empty():
		pending = _tasks.pending_hq()
		if pending == 0:
			_officer_ready = false
			_greet_idle(_clerk_actor(officer))
			return
	_officer_ready = false
	var actor := _clerk_actor(officer)
	# setupCamera stays on for the whole visit. Unlocking in the middle
	# hands the orbit back and the rest of the movie plays on the toon.
	_start_hq_movie(actor, false)
	if won:
		await _speak_pages(actor, _turn_in_extras())
		if not is_inside_tree():
			return
	if spoiled:
		await _speak_pages(actor, _tasks.renew_carried(0))
		if _book != null:
			_book.refresh_tasks()
		_end_hq_movie()
		return
	if pending != 0:
		await _speak_pages(actor, _tasks.busy_pages(pending))
		_end_hq_movie()
		return
	if not card.is_empty():
		var finished_id := int(card.get("id", 0))
		var finished := _tasks.after_pages(finished_id)
		var paid := _tasks.reward_due(finished_id)
		var given := _tasks.turn_in(finished_id)
		_grant_task_reward(card, paid)
		if _book != null:
			_book.refresh_tasks()
		await _speak_pages(actor, finished)
		if not is_inside_tree():
			return
		if given != 0:
			await _speak_assign(actor, given)
			if not is_inside_tree():
				return
		offers = _tasks.offers()
	choosing = _tasks.hq_track_choice()
	if choosing != 0:
		await _speak_pages(actor, _tasks.choice_pages(choosing))
		if not is_inside_tree():
			return
		_start_hq_movie(actor, true)
		_pin_for_panel()
		var track: int = await _pick_track(choosing)
		if not is_inside_tree():
			return
		_start_hq_movie(actor, false)
		if track < 0:
			_say_clerk(actor, "Come back when you have decided.", 1.5)
			await get_tree().create_timer(1.5).timeout
			_end_hq_movie()
			return
		_tasks.choose_track(choosing, track)
		_after_track_choice()
		if _book != null:
			_book.refresh_tasks()
		await _speak_pages(actor, _tasks.after_pages(choosing))
		if not is_inside_tree():
			return
		offers = _tasks.offers()
	var fun := _tasks.fun_offers()
	if not offers.is_empty():
		var picked := await _choose_poster(actor, offers, "Choose a ToonTask.", "Choose a ToonTask!")
		if not is_inside_tree():
			return
		if picked != 0:
			_tasks.assign(picked, 0, _pay_of(offers, picked))
			if _book != null:
				_book.refresh_tasks()
			await _speak_assign(actor, picked)
		elif fun.is_empty():
			_say_clerk(actor, "Come back later if you need a ToonTask! Bye!", 1.5)
			await get_tree().create_timer(1.5).timeout
	if is_inside_tree() and not fun.is_empty():
		await _offer_fun(actor, fun, not offers.is_empty())
	if is_inside_tree():
		await _teach_know_how(actor)
	_end_hq_movie()


## QuestMovieQuestChoice. The posters stay up until Choose, Cancel, or 20 seconds. 0 is none.
func _choose_poster(actor: Node3D, cards: Array[Dictionary], words: String, title: String) -> int:
	_start_hq_movie(actor, true)
	_pin_for_panel()
	_say_clerk(actor, words, 30.0)
	var panel := _QUEST_CHOICE.new() as QuestChoice
	panel.name = "QuestChoice"
	_hud().add_child(panel)
	panel.show_quests(cards, title)
	var picked: int = await panel.chosen
	if is_instance_valid(panel):
		panel.queue_free()
	_say_clerk(null, "", 0.0)
	if is_inside_tree():
		_start_hq_movie(actor, false)
	return picked


## Hands in every finished Daily, Weekly and Just for Fun task and every Bounty that was won.
## Gives back what the officer says about each one.
func _turn_in_extras() -> PackedStringArray:
	var said: Array[String] = []
	_tasks.pay_together(_pay_extras.bind(said))
	if _book != null:
		_book.refresh_tasks()
		_book.refresh_jar()
	return PackedStringArray(said)


func _pay_extras(said: Array[String]) -> void:
	for card: Dictionary in _tasks.ready_specials():
		var paid := _tasks.turn_in_special(int(card["id"]))
		var slot := String(paid["slot"])
		if slot == "":
			continue
		var done := "You finished your %s!" % ("Just for Fun task" if slot == _SPECIAL_TASKS.FUN else String(card["headline"]))
		said.append("%s %s" % [done, "Here are %s jellybeans." % _bean_words(int(paid["beans"])) if int(paid["beans"]) > 0 else "You have no room for more jellybeans, though."])
		# The extra is a page of its own, so the bubble stays small enough to see the officer.
		var extra: Dictionary = card.get("extra", {})
		match String(extra.get("kind", "")):
			"":
				pass
			"effect":
				said.append(_CHEESY.given_words(int(extra["id"]), int(extra["minutes"])))
			"clothing":
				said.append("You also get a Clothing Ticket!")
			_:
				said.append("You also get %s!" % String(paid["extra"]))
	for card: Dictionary in _tasks.ready_bounties():
		var paid := _tasks.turn_in_bounty(String(card["slot"]))
		var many := int(paid["badges"])
		if many <= 0:
			continue
		var badges := "a Bounty Badge" if many == 1 else "%d Bounty Badges" % many
		var gift := "Here are %s jellybeans and %s." % [_bean_words(int(paid["beans"])), badges] if int(paid["beans"]) > 0 else "Here %s %s. You have no room for more jellybeans, though." % ["is" if many == 1 else "are", badges]
		said.append("You caught %s! %s" % [String(card["words"]).trim_prefix("Defeat "), gift])
		if bool(paid["rest"]):
			said.append("You missed the challenge, though. Try again this week to win the rest!")


## Just for Fun tasks can be picked with a full ToonTask page as well.
func _offer_fun(actor: Node3D, offers: Array[Dictionary], ask: bool) -> void:
	if ask:
		_say_clerk(actor, "Would you like something Just for Fun?", 60.0)
		_pin_for_panel()
		var yes := await _yes_no(["Would you like something", "Just for Fun?"])
		if not is_inside_tree():
			return
		_say_clerk(null, "", 0.0)
		if not yes:
			_say_clerk(actor, "Maybe next time! Bye!", 1.5)
			await get_tree().create_timer(1.5).timeout
			return
	var picked := await _choose_poster(actor, _QUEST_CHOICE.special_cards(_tasks, offers), "Here is something Just for Fun!", "Pick one Just for Fun!")
	if not is_inside_tree():
		return
	if picked != 0 and _tasks.take_fun(picked):
		if _book != null:
			_book.refresh_tasks()
		_say_clerk(actor, "Have fun! Come back when you are done.", 2.0)
	else:
		_say_clerk(actor, "Come back any time for something fun! Bye!", 2.0)
	await get_tree().create_timer(2.0).timeout


func _try_quest_npc() -> void:
	if _body == null or _tasks == null:
		_npc_ready = true
		return
	var path := _scene_path()
	if not (_PLACES.is_toon_hall(path) or _PLACES.is_library(path) or _PLACES.is_shop(path) or _PLACES.is_bank(path)):
		_npc_ready = true
		return
	var npc := _nearest_quest_npc()
	if npc == null:
		_npc_ready = true
		return
	if _book != null and _book.is_open():
		_npc_ready = false
		return
	if _locked or not _npc_ready:
		return
	var npc_id := int(npc.get_meta("npc_id", 0))
	# Banker Bob takes back his own tasks. The rest of the time he opens the vault.
	var card := _tasks.for_npc(npc_id)
	var spoiled := _tasks.needs_new(npc_id)
	if npc_id == 2002 and card.is_empty() and not spoiled:
		await _meet_banker(npc)
		return
	var shop_offers: Array[Dictionary] = []
	if card.is_empty() and not spoiled:
		shop_offers = _tasks.offers_for(npc_id)
		if shop_offers.is_empty():
			if npc_id == 2001 and _tasks.ending_seen():
				await _party_again(_clerk_actor(npc))
			elif npc_id == 2004 or npc_id == 1007 or npc_id == 3008 or npc_id == 4008 or npc_id == 5007 or npc_id == 9010:
				_meet_tailor(npc)
			elif npc_id in _SCIENTISTS.IDS and _SCIENTISTS.hello(npc_id) != "":
				_npc_ready = false
				_say_clerk(_clerk_actor(npc), _SCIENTISTS.hello(npc_id), 5.0)
			else:
				_npc_ready = false
				var note := _tasks.chapter_note(npc_id)
				if note.is_empty():
					_greet_idle(_clerk_actor(npc))
				else:
					await _speak_pages(_clerk_actor(npc), note)
			return
	_npc_ready = false
	await _quest_talk(npc_id, _clerk_actor(npc), card, spoiled, shop_offers)


## A Toon Resistance leader at an outpost, or Lord Lowden Clear in Toon Hall. False when there
## is no ToonTask to talk about, and then they say something else.
func leader_talk(npc_id: int, actor: Node3D, leave: float) -> bool:
	if _tasks == null or not can_chat():
		return false
	var card := _tasks.for_npc(npc_id)
	var offered: Array[Dictionary] = []
	if card.is_empty():
		offered = _tasks.offers_for(npc_id)
	var note := _tasks.leader_note(npc_id) if card.is_empty() and offered.is_empty() else PackedStringArray()
	if card.is_empty() and offered.is_empty() and note.is_empty():
		if npc_id != 90000 or not _tasks.laugh_seen() or _reminded == npc_id:
			_reminded = 0
			return false
		_reminded = npc_id
		await _laugh_again(actor)
		return true
	# Every other visit in the middle of a task is only a chat.
	if card.is_empty() == false and bool(card.get("ready", false)) or not offered.is_empty():
		_reminded = 0
	elif _reminded == npc_id:
		_reminded = 0
		return false
	else:
		_reminded = npc_id
	_talk_leave = leave
	if note.is_empty():
		await _quest_talk(npc_id, actor, card, false, offered)
	else:
		await _speak_pages(actor, note)
	_talk_leave = INF
	return true


## How far away this Toon can walk before the one who is talking stops, and who said last that
## a task is not done yet.
var _talk_leave := INF
var _reminded := 0


func _walked_off(actor: Node3D) -> bool:
	return _talk_leave < INF and (_body == null or not is_instance_valid(actor) or battle_busy() or _body.global_position.distance_to(actor.global_position) > _talk_leave)


## Everything a Toon with ToonTasks does: takes one back, hands one out, or asks how it goes.
## setupCamera. The two of them are filmed for the whole talk, as in a Toon HQ.
func _quest_talk(npc_id: int, actor: Node3D, card: Dictionary, spoiled: bool, shop_offers: Array[Dictionary]) -> void:
	_talk_leave = INF
	_start_hq_movie(actor, false)
	await _quest_words(npc_id, actor, card, spoiled, shop_offers)
	if is_inside_tree():
		_end_hq_movie()


func _quest_words(npc_id: int, actor: Node3D, card: Dictionary, spoiled: bool, shop_offers: Array[Dictionary]) -> void:
	if spoiled:
		await _speak_pages(actor, _tasks.renew_carried(npc_id))
		if _book != null:
			_book.refresh_tasks()
		return
	if card.is_empty():
		await _offer_from_npc(actor, shop_offers, npc_id)
		return
	var quest_id := int(card.get("id", 0))
	if card.has("stop"):
		if card.has("quiz"):
			if not await _ask_punchline(actor, npc_id):
				return
		elif card.has("bring"):
			if not _give_gags(card["bring"]):
				await _speak_pages(actor, PackedStringArray([_short_gags(card["bring"])]))
				return
			_tasks.note_gags(npc_id)
		else:
			_tasks.note_visit(npc_id)
		if _book != null:
			_book.refresh_tasks()
		await _speak_pages(actor, PackedStringArray(card["stop"]))
		# Often the one it was for is also the one who finishes the task.
		card = _tasks.for_npc(npc_id)
		if not is_inside_tree() or not bool(card.get("ready", false)) or not _TASKLINE.is_line(int(card.get("id", 0))):
			return
		quest_id = int(card["id"])
	if not bool(card.get("ready", false)):
		await _speak_pages(actor, _tasks.busy_pages(quest_id))
		return
	if String(card.get("kind", "")) == "track":
		await _speak_pages(actor, _tasks.choice_pages(quest_id))
		if not is_inside_tree():
			return
		_start_hq_movie(actor, true)
		var track: int = await _pick_track(quest_id)
		if not is_inside_tree():
			return
		_start_hq_movie(actor, false)
		if track < 0:
			_say_clerk(actor, "Come back when you have decided.", 1.5)
			return
		_tasks.choose_track(quest_id, track)
		_after_track_choice()
		if _book != null:
			_book.refresh_tasks()
		await _speak_pages(actor, _tasks.after_pages(quest_id))
		return
	if String(_TASKLINE.info(quest_id).get("scene", "")) == "party":
		await _go_to_party(actor)
		if not is_inside_tree():
			return
		_start_hq_movie(actor, false)
	elif String(_TASKLINE.info(quest_id).get("scene", "")) == "laugh":
		await _speak_pages(actor, PackedStringArray(["AHEM! Everybody is here! And the Chief Research Director is NOT!", "Stand right there! Somebody has been waiting a very long time to tell you something!"]))
		if not is_inside_tree():
			return
		_end_hq_movie()
		await _play_laugh()
		if not is_inside_tree():
			return
		_start_hq_movie(actor, false)
	elif String(_TASKLINE.info(quest_id).get("scene", "")) == "silly":
		await _speak_pages(actor, PackedStringArray(["You're back! And you're dripping! Is he... Did you...", "Shh! Listen! The meter is moving! Everybody hold on to your hat!"]))
		if not is_inside_tree():
			return
		_end_hq_movie()
		_pin_for_panel()
		await _SILLY_DAY.play_silly(get_parent() as Node3D)
		if not is_inside_tree():
			return
		_start_hq_movie(actor, false)
		_tasks.note_silly()
	var finished := _tasks.after_pages(quest_id)
	_deliver_hold = String(card.get("headline", "")) == "DELIVER"
	var paid := _tasks.reward_due(quest_id)
	var given := _tasks.turn_in(quest_id, npc_id)
	_grant_task_reward(card, paid)
	if _book != null:
		_book.refresh_tasks()
	await _speak_pages(actor, finished)
	_deliver_hold = false
	if is_inside_tree():
		await _teach_know_how(actor)
	if not is_inside_tree():
		return
	if given != 0:
		await _speak_assign(actor, given)


## The first Know-How point comes with a few words about it. The book opens when the talk is over.
func _teach_know_how(actor: Node3D) -> void:
	if _book == null or not _KNOW.take_lesson(_tasks):
		return
	await _speak_pages(actor, _KNOW.LESSON)
	_open_know_how()


func _open_know_how() -> void:
	var give_up := Time.get_ticks_msec() + 10000
	while is_inside_tree() and not can_chat() and Time.get_ticks_msec() < give_up:
		await get_tree().process_frame
	if is_inside_tree() and can_chat():
		_book.open_to_know()


## The ending. The task is handed in after it, so leaving in the middle only means that it
## plays again.
func _go_to_party(actor: Node3D) -> void:
	await _speak_pages(actor, PackedStringArray(["There you are! Nothing is going on. Nothing at all!", "Close your eyes, and come with me."]))
	if not is_inside_tree():
		return
	_end_hq_movie()
	await _play_party()


func _play_party() -> void:
	_pin_for_panel()
	await _ENDING.play(get_parent() as Node3D)
	if not is_inside_tree():
		return
	_locked = false
	_tasks.note_ending()


func _play_laugh() -> void:
	_pin_for_panel()
	await _LAST_LAUGH.play_laugh(get_parent() as Node3D)
	if not is_inside_tree():
		return
	_locked = false
	_tasks.note_laugh()


## Lord Lowden Clear would like to hear that joke again, too.
func _laugh_again(actor: Node3D) -> void:
	_npc_ready = false
	_say_clerk(actor, "I am STILL laughing about that joke! Shall we hear it again?", 60.0)
	_pin_for_panel()
	var yes := await _yes_no(["Would you like to see", "the last laugh again?"])
	_locked = false
	if not is_inside_tree():
		return
	_say_clerk(null, "", 0.0)
	if yes:
		await _play_laugh()


## Flippy remembers the party as well as anybody.
func _party_again(actor: Node3D) -> void:
	_npc_ready = false
	_say_clerk(actor, "That was some party! Do you want to remember it with me?", 60.0)
	_pin_for_panel()
	var yes := await _yes_no(["Would you like to see", "the party in Toon Hall again?"])
	_locked = false
	if not is_inside_tree():
		return
	_say_clerk(null, "", 0.0)
	if yes:
		await _play_party()
	else:
		_greet_idle(actor)


## Gags of one track, whichever ones this Toon can spare best. Nothing is taken when there
## are not enough.
func _give_gags(wanted: Dictionary) -> bool:
	if _loadout == null:
		return false
	var track := int(wanted["track"])
	var held := 0
	for level in ToonLoadout.LEVEL_COUNT:
		held += _loadout.count_of(track, level)
	if held < int(wanted["many"]):
		return false
	var left := int(wanted["many"])
	for level in ToonLoadout.LEVEL_COUNT:
		while left > 0 and _loadout.count_of(track, level) > 0:
			_loadout.spend_gag(track, level)
			left -= 1
	_loadout.save()
	return true


func _short_gags(wanted: Dictionary) -> String:
	return "I need %d %s gags. Come back when you have them in your pouch!" % [int(wanted["many"]), ToonLoadout.TRACK_NAMES[int(wanted["track"])]]


## A shopkeeper tells a joke and has forgotten how it ends. A wrong answer can be tried again.
func _ask_punchline(actor: Node3D, npc_id: int) -> bool:
	var joke: Array = _TASK_JOKES.JOKES[randi() % _TASK_JOKES.JOKES.size()]
	_say_clerk(actor, String(joke[0]), 60.0)
	var panel := _QUIZ.new() as Control
	_hud().add_child(panel)
	panel.call("ask", joke)
	var right: bool = await Signal(panel, "chosen")
	if is_instance_valid(panel):
		panel.queue_free()
	if not is_inside_tree():
		return false
	if right:
		_tasks.note_quiz(npc_id)
		await _speak_pages(actor, PackedStringArray([String(joke[1]), "Ha ha ha! That is it!"]))
	else:
		_say_clerk(actor, "Hmm. That is not how it goes. Come back and try again!", 4.0)
	return right and is_inside_tree()


func _greet_idle(actor: Node3D) -> void:
	if actor == null:
		return
	_say_clerk(actor, _QUEST_DIALOG.idle_greeting(_toon_called()), 5.0)


func _toon_called() -> String:
	var style := ToonRoster.selected_style()
	if style == null:
		return "Toon"
	var called := style.display_name()
	return called if not called.is_empty() else "Toon"


func _meet_banker(clerk: Node3D) -> void:
	_npc_ready = false
	var actor := _clerk_actor(clerk)
	var offer := _BEANS.next_vault()
	if offer.is_empty():
		_say_clerk(actor, "Your jellybean vault holds %s of %s." % [_bean_words(_BEANS.vault()), _bean_words(_BEANS.vault_limit())], 1.6)
		return
	var cost := int(offer.get("cost", 0))
	var capacity := int(offer.get("capacity", 0))
	var opening := _BEANS.vault_tier() <= 0
	var question := "Would you like to purchase a jellybean vault? It holds %s jellybeans." % _bean_words(capacity)
	if not opening:
		question = "Would you like to purchase a bigger jellybean vault?"
	var held := _bean_words(_BEANS.bank())
	var lines: PackedStringArray = [
		"Would you like to purchase a jellybean vault?",
		"It holds %s jellybeans." % _bean_words(capacity),
		"It costs %s jellybeans." % _bean_words(cost),
		"Your jellybean bank has %s jellybeans." % held,
	]
	if not opening:
		lines[0] = "Would you like to purchase a bigger jellybean vault?"
	_say_clerk(actor, question, 60.0)
	_pin_for_panel()
	var yes := await _yes_no(lines)
	_locked = false
	_say_clerk(null, "", 0.0)
	if not is_inside_tree():
		return
	if not yes:
		_say_clerk(actor, "Come back if you want a jellybean vault.", 1.5)
	elif _BEANS.buy_next_vault():
		var opened := "Your jellybean vault is open. It holds %s jellybeans." % _bean_words(_BEANS.vault_limit())
		if not opening:
			opened = "Your jellybean vault now holds %s." % _bean_words(_BEANS.vault_limit())
		_say_clerk(actor, opened, 1.5)
	else:
		_say_clerk(actor, "You need %s jellybeans for that." % _bean_words(cost), 1.5)


## A question with two answers. The Toon stands still until one is picked. True is the first one.
func ask_choice(lines: PackedStringArray, first: String, second: String) -> bool:
	var was := _locked
	_locked = true
	if _body != null:
		_body.velocity = Vector3.ZERO
	var picked := await _yes_no(lines, first, second)
	if not was:
		_locked = false
	return picked


func _yes_no(lines: PackedStringArray, first := "Yes", second := "No") -> bool:
	# OTPDialog YesNo. A cream card, a dimmed street, and the check and X.
	var host := Control.new()
	host.name = "VaultChoice"
	host.mouse_filter = Control.MOUSE_FILTER_STOP
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.z_index = 60
	# The choice lives on the control. A local number is restored when the
	# wait resumes, so the click was thrown away and the buttons did nothing.
	host.set_meta("choice", 0)
	_hud().add_child(host)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(dim)
	var frame := TextureRect.new()
	frame.texture = _DIALOG
	frame.modulate = Color(1, 1, 0.75, 1)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(frame)
	# One label per sentence. A single wrapped block, centered in a short box,
	# drew its lines outside the card, so only the buttons were left.
	var labels: Array[Label] = []
	for line in lines:
		var words := Label.new()
		words.text = line
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		words.autowrap_mode = TextServer.AUTOWRAP_OFF
		words.clip_text = false
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.z_index = 2
		host.add_child(words)
		labels.append(words)
	# The card is only as big as the words on it. Two is the height of the screen.
	var view := host.get_viewport().get_visible_rect().size
	var px := maxi(int(round(0.052 * view.y * 0.5)), 1)
	var row := 0.085
	var wide := 0.0
	for line in lines:
		wide = maxf(wide, ToonGui.font().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / (view.y * 0.5))
	wide = clampf(wide + 0.34, 0.9, view.x / view.y * 1.9)
	var tall := 0.48 + row * labels.size()
	var top := tall * 0.5 - 0.14
	var low := top - row * labels.size() - 0.11
	var yes := _vault_button(host, first, Vector2(0.2, low), true)
	var no := _vault_button(host, second, Vector2(-0.2, low), false)
	yes.pressed.connect(func() -> void: host.set_meta("choice", 1))
	no.pressed.connect(func() -> void: host.set_meta("choice", 2))
	ToonGui.place(frame, view, 0.0, 0.0, wide, tall)
	for index in labels.size():
		var words := labels[index]
		ToonGui.style_label(words, Color(0.05, 0.05, 0.05), px, Color(0, 0, 0, 0), 0)
		ToonGui.place(words, view, 0.0, top - row * (float(index) + 0.5), wide - 0.2, row)
	while int(host.get_meta("choice")) == 0:
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(host):
			if is_instance_valid(host):
				host.queue_free()
			return false
		if Input.is_key_pressed(KEY_ESCAPE):
			host.set_meta("choice", 2)
	var bought := int(host.get_meta("choice")) == 1
	host.queue_free()
	return bought


func _vault_button(host: Control, text: String, at: Vector2, yes: bool) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = _OK_UP if yes else _NO_UP
	button.texture_pressed = _OK_DOWN if yes else _NO_DOWN
	button.texture_hover = _OK_HOVER if yes else _NO_HOVER
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ToonGui.button_sounds(button)
	host.add_child(button)
	var caption := Label.new()
	caption.text = text
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_STOP
	caption.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	caption.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			button.pressed.emit()
	)
	host.add_child(caption)
	var view := host.get_viewport().get_visible_rect().size
	ToonGui.style_label(caption, Color(0, 0, 0), maxi(int(round(0.04 * view.y * 0.5)), 1), Color(0, 0, 0, 0), 0)
	ToonGui.place(button, view, at.x, at.y, 0.12, 0.12)
	# The word is under the icon. A click on the word still presses the button.
	ToonGui.place(caption, view, at.x, at.y - 0.11, 0.28, 0.06)
	return button


func _bean_words(amount: int) -> String:
	var text := str(maxi(amount, 0))
	var grouped := ""
	var count := 0
	for index in range(text.length() - 1, -1, -1):
		if count == 3:
			grouped = "," + grouped
			count = 0
		grouped = text[index] + grouped
		count += 1
	return grouped


func _meet_tailor(clerk: Node3D) -> void:
	_npc_ready = false
	var actor := _clerk_actor(clerk)
	var line := "Welcome to the Clothing Shop!"
	if _tasks != null and _tasks.clothing_tickets > 0:
		line = "You have a clothing ticket! Call Clarabelle and pick a piece of clothing or a pair of gloves. It's on me."
	_say_clerk(actor, line, 1.6)


func _offer_from_npc(actor: Node3D, shop_offers: Array[Dictionary], npc_id: int) -> void:
	_start_hq_movie(actor, true)
	_say_clerk(actor, "Choose a ToonTask.", 30.0)
	var panel := _QUEST_CHOICE.new() as QuestChoice
	panel.name = "QuestChoice"
	_hud().add_child(panel)
	panel.show_quests(shop_offers)
	var picked: int = await panel.chosen
	if is_instance_valid(panel):
		panel.queue_free()
	_say_clerk(null, "", 0.0)
	if not is_inside_tree():
		return
	_start_hq_movie(actor, false)
	if picked != 0:
		_tasks.assign(picked, npc_id, _pay_of(shop_offers, picked))
		if _book != null:
			_book.refresh_tasks()
		await _speak_assign(actor, picked)


func _pay_of(offers: Array, picked: int) -> int:
	for offer in offers:
		if offer is Dictionary and int((offer as Dictionary).get("id", 0)) == picked:
			return int((offer as Dictionary).get("pay", 0))
	return 0


## 15, plus every MaxHpReward already in the journal. Fishing trophies sit on top of this.
func _quest_laff() -> int:
	if _tasks == null:
		return 15
	var total := 15
	for reward_id in _tasks.reward_history:
		var reward := int(reward_id)
		if reward >= 100 and reward <= 109:
			total += reward - 99
	return mini(total, ToonLoadout.MAX_LAFF)


## The journal fills the saved laff meter. The Toon being played has its own copy.
func _task_heal() -> void:
	if _loadout == null or _loadout.hp >= _loadout.max_hp:
		return
	_loadout.set_hp(_loadout.max_hp, _loadout.max_hp)
	_loadout.save()
	ToonNet.set_battle_laff(_loadout.hp, _loadout.max_hp)


## A choice made up for later opens its track at once.
func _after_track_choice() -> void:
	_task_heal()
	var track := _tasks.take_makeup_track()
	if track >= 0 and _loadout != null:
		_loadout.set_gag(track, 0, _loadout.count_of(track, 0), true)
		_loadout.save()


## DeliverGagQuest. The gags that were asked for come out of the pouch.
func _hand_over_gags(card: Dictionary) -> void:
	if _loadout == null or String(card.get("kind", "")) != ToonTasks.GAG:
		return
	var track := int(card.get("gag_track", 0))
	var level := int(card.get("gag_level", 0))
	for index in int(card.get("goal", 1)):
		_loadout.spend_gag(track, level)
	_loadout.save()


func _grant_task_reward(card: Dictionary, paid: int) -> void:
	_hand_over_gags(card)
	_task_heal()
	var laff := int(card.get("laff", 0))
	var carry := int(card.get("carry", 0))
	var beans := int(card.get("beans", 0))
	# MaxHpReward.sendRewardAI. The paid id is what the turn-in collected.
	# 100 is +1, 109 is +10. The new limit is filled, and it stops at MAX_LAFF.
	if paid >= 100 and paid <= 109:
		laff = paid - 99
	if laff > 0 and _loadout != null:
		var maximum := mini(_loadout.max_hp + laff, maxi(_loadout.max_hp, _loadout.most_laff()))
		# An Uber Toon who is full gets jellybeans for the Laff they cannot have.
		if _loadout.laff_cap > 0:
			_BEANS.add_beans(ToonTasks.doubled((laff - maxi(maximum - _loadout.max_hp, 0)) * ToonTasks.LAFF_BEANS))
		if maximum > _loadout.max_hp:
			_loadout.set_hp(maximum, maximum)
			_loadout.save()
			ToonNet.set_battle_laff(_loadout.hp, _loadout.max_hp)
	if carry > 0 and _loadout != null and _loadout.max_carry < carry:
		_loadout.max_carry = carry
		_loadout.save()
	if ToonTasks.BOOSTS.has(paid) and _loadout != null:
		_boost_gags(int(ToonTasks.BOOSTS[paid]))
	if beans > 0 and _BEANS.pouch_limit() < beans:
		_BEANS.set_pouch_limit(beans)
	if bool(card.get("unlock_track", false)) and _loadout != null and _tasks != null:
		var track := _tasks.training_track()
		if track >= 0:
			_loadout.set_gag(track, 0, _loadout.count_of(track, 0), true)
			_loadout.save()


## Experience for every gag track this Toon has, and any new gag that comes with it.
func _boost_gags(amount: int) -> void:
	var before: Dictionary = {}
	var earned: Dictionary = {}
	for track in ToonLoadout.TRACK_COUNT:
		if not _loadout.unlocked(track, 0):
			continue
		before[track] = _loadout.experience_of(track)
		earned[track] = _loadout.add_experience(track, amount)
	var panel := (load("res://scenes/battle/reward_panel.gd") as GDScript).new() as Node
	panel.call("grant_only", _loadout, before, earned)
	panel.free()
	_loadout.save()


## The gag pouch and jellybean jar hold more than they used to. A Toon who already did the
## tasks for a bigger one gets the new size without doing them again.
func _raise_limits() -> void:
	if _tasks == null or _loadout == null:
		return
	var earned := _tasks.limits_earned()
	if _loadout.max_carry < int(earned["carry"]):
		_loadout.max_carry = int(earned["carry"])
		_loadout.save()
	if _BEANS.pouch_limit() < int(earned["beans"]):
		_BEANS.set_pouch_limit(int(earned["beans"]))


func _nearest_quest_npc() -> Node3D:
	var host := get_parent()
	if host == null or _body == null:
		return null
	var best: Node3D = null
	var best_gap := _CLERK_REACH
	for node in host.find_children("*", "StaticBody3D", true, false):
		# The Toon Resistance starts its own talks. See resistance_toon.gd.
		if not node.has_meta("npc_id") or node.has_meta("resistance"):
			continue
		var body := node as Node3D
		var actor := _clerk_actor(body)
		var center := body.global_position + _clerk_forward(actor) * _CLERK_FORWARD
		var gap := Vector2(_body.global_position.x, _body.global_position.z).distance_to(Vector2(center.x, center.z))
		if gap < best_gap:
			best_gap = gap
			best = body
	return best


func _speak_assign(actor: Node3D, quest_id: int) -> void:
	if quest_id == 145:
		await _speak_tunnel(actor)
		return
	if quest_id == 150:
		await _speak_friends(actor)
		return
	await _speak_pages(actor, _tasks.quest_pages(quest_id))


func _speak_pages(actor: Node3D, lines: PackedStringArray) -> void:
	for line in lines:
		if not is_inside_tree():
			return
		if line.is_empty():
			continue
		await _confirm_line(actor, line)
		if _walked_off(actor):
			break
	if is_inside_tree():
		_say_clerk(null, "", 0.0)


func _confirm_line(actor: Node3D, line: String) -> void:
	_say_clerk(actor, line, 60.0)
	_quest_advance = false
	_quest_wait = true
	while not _quest_advance and not _walked_off(actor):
		await get_tree().process_frame
		if not is_inside_tree():
			_quest_wait = false
			return
	_quest_wait = false


## True when a toon at an outpost may start talking to this one.
func can_chat() -> bool:
	return _active and _body != null and not _locked and not _quest_wait and not _is_sad() and (_book == null or not _book.is_open())


## One page from a toon at an outpost. A click goes on. Walking farther away than
## leave, or being stopped by a Cog, ends the talk, and then this is false.
func chat_line(actor: Node3D, line: String, leave: float) -> bool:
	_say_clerk(actor, line, 60.0)
	_quest_advance = false
	_quest_wait = true
	_chat_dropped = false
	var stayed := true
	while not _quest_advance:
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		if _chat_dropped or _locked or _body == null or not is_instance_valid(actor) or _body.global_position.distance_to(actor.global_position) > leave:
			stayed = false
			break
	_quest_wait = false
	return stayed


## Ends the talk under way, because a nearer toon has something to say.
func drop_chat() -> void:
	_chat_dropped = true


## Puts the words away, unless somebody else has started talking.
func end_chat(actor: Node3D) -> void:
	if _clerk_mouth == actor:
		_say_clerk(null, "", 0.0)


## A Ranger's Sprocket stall. Somebody they haven't met gets to hear about Sprockets first. Gives back
## the files the shop had asked for and never used.
func sprocket_shop_with(actor: Node3D, dept: String, leave: float) -> Array[String]:
	var unread: Array[String] = []
	var who := String(actor.get_meta("called", ""))
	var words := ""
	if _REWARDS.has_met_ranger(dept):
		words = _RANGER_LORE.shop_line(who, "greeting")
	else:
		for page: String in _RANGER_LORE.first_visit(who):
			if not await chat_line(actor, page, leave):
				if is_inside_tree():
					end_chat(actor)
				return unread
			words = page
		_REWARDS.meet_ranger(dept)
	end_chat(actor)
	if not can_chat():
		return unread
	var toward := actor.global_position - _body.global_position
	toward.y = 0.0
	if toward.length_squared() > 0.0001:
		_heading = _heading_toward(toward)
		_face(_player, _heading)
	_pin_for_panel()
	var panel := _SPROCKET_SHOP.new()
	panel.name = "SprocketShop"
	panel.dept = dept
	panel.greeting = words
	_hud().add_child(panel)
	await panel.closed
	if not is_inside_tree():
		return unread
	if is_instance_valid(panel):
		unread = panel.unread()
	_locked = false
	if is_instance_valid(actor):
		_say_clerk(actor, _RANGER_LORE.shop_line(who, "goodbye"), 2.5)
	return unread


## Something said to nobody in particular. It never cuts off somebody who is talking.
func say_aside(actor: Node3D, line: String) -> void:
	if _clerk_left <= 0.0 and line != "":
		_say_clerk(actor, line, 5.0)


## A shop window, a quest poster, or a yes/no card stops walking. The line
## around it does not.
func _pin_for_panel() -> void:
	_locked = true
	if _body != null:
		_body.velocity = Vector3.ZERO
	if _player != null:
		_player.set_locomotion(0.0, false, false, 0.016)


func _quest_click(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_accept"):
		return true
	if event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		return click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	return false


## quest_assign_145. The tunnel card pops up after "through one of the tunnels like this:".
func _speak_tunnel(actor: Node3D) -> void:
	for line in _tasks.quest_pages(145):
		if not is_inside_tree():
			return
		if line.is_empty():
			continue
		await _confirm_line(actor, line)
		if line.ends_with("like this:"):
			_say_clerk(null, "", 0.0)
			await _show_tunnel_card()
	if is_inside_tree():
		_say_clerk(null, "", 0.0)


func _show_tunnel_card() -> void:
	var frame_tex := load("res://assets/gui/tutorial/FrameBlankA.png") as Texture2D
	var sign_tex := load("res://assets/gui/tutorial/tunnelSignA.png") as Texture2D
	if frame_tex == null or sign_tex == null:
		await get_tree().create_timer(3.0).timeout
		return
	var layer := Control.new()
	layer.name = "TunnelCard"
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud().add_child(layer)
	var view := get_viewport().get_visible_rect().size
	var side := view.y * 0.62
	var frame := TextureRect.new()
	frame.texture = frame_tex
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size = Vector2(side, side)
	frame.position = view * 0.5 - frame.size * 0.5
	frame.pivot_offset = frame.size * 0.5
	frame.scale = Vector2(0.1, 0.1)
	layer.add_child(frame)
	var the_sign := TextureRect.new()
	the_sign.texture = sign_tex
	the_sign.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	the_sign.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	the_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	the_sign.size = frame.size * 0.8
	the_sign.position = (frame.size - the_sign.size) * 0.5
	frame.add_child(the_sign)
	var grow := create_tween()
	grow.tween_property(frame, "scale", Vector2.ONE, 1.0).set_trans(Tween.TRANS_LINEAR)
	await grow.finished
	if not is_inside_tree():
		return
	var left := 1.0
	while left > 0.0:
		if Input.is_action_just_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			break
		await get_tree().process_frame
		if not is_inside_tree():
			return
		left -= get_process_delta_time()
	var shrink := create_tween()
	shrink.tween_property(frame, "scale", Vector2(0.1, 0.1), 0.5).set_trans(Tween.TRANS_LINEAR)
	await shrink.finished
	if is_instance_valid(layer):
		layer.queue_free()


## quest_assign_150. The friends list opens for the New Friend line, then closes.
func _speak_friends(actor: Node3D) -> void:
	var friends := _hud().get_node_or_null("FriendsList")
	var listed := false
	for line in _tasks.quest_pages(150):
		if not is_inside_tree():
			return
		if line.is_empty():
			continue
		if line.begins_with("To make friends"):
			if friends != null:
				friends.call("show_for_quest")
			listed = true
		await _confirm_line(actor, line)
		if listed and line.begins_with("To make friends"):
			if friends != null:
				friends.call("hide_for_quest")
			listed = false
	if friends != null and listed:
		friends.call("hide_for_quest")
	if is_inside_tree():
		_say_clerk(null, "", 0.0)


func _nearest_officer() -> Node3D:
	var host := get_parent()
	if host == null or _body == null:
		return null
	var best: Node3D = null
	var best_gap := _CLERK_REACH
	for node in host.find_children("*", "StaticBody3D", true, false):
		if not String(node.name).begins_with("Officer"):
			continue
		var body := node as Node3D
		var actor := _clerk_actor(body)
		var center := body.global_position + _clerk_forward(actor) * _CLERK_FORWARD
		var gap := Vector2(_body.global_position.x, _body.global_position.z).distance_to(Vector2(center.x, center.z))
		if gap < best_gap:
			best_gap = gap
			best = body
	return best


## The gag seller beside a street's Toon HQ, when the toon is in front of them.
func _street_clerk() -> Node3D:
	var clerk := get_tree().get_first_node_in_group(_STREET_CLERK.GROUP) as Node3D
	if clerk == null or not get_parent().is_ancestor_of(clerk):
		return null
	var center := clerk.global_position + _clerk_forward(clerk) * _CLERK_FORWARD
	var offset := center - _body.global_position
	if absf(offset.y) > 4.0 or Vector2(offset.x, offset.z).length() > _STREET_CLERK.REACH:
		return null
	return clerk


func _nearest_clerk() -> Node3D:
	var host := get_parent()
	if host == null:
		return null
	var best: Node3D = null
	var best_gap := _CLERK_REACH
	for node in host.find_children("*", "StaticBody3D", true, false):
		if not String(node.name).begins_with("Clerk"):
			continue
		var body := node as Node3D
		var center := body.global_position + _clerk_forward(body) * _CLERK_FORWARD
		var offset := center - _body.global_position
		var gap := Vector2(offset.x, offset.z).length()
		if gap <= best_gap:
			best_gap = gap
			best = body
	return best


func _clerk_forward(clerk: Node3D) -> Vector3:
	var ahead := _clerk_actor(clerk).global_basis * Vector3(0, 1, 0)
	ahead.y = 0.0
	if ahead.length_squared() < 0.0001:
		return Vector3(0, 0, -1)
	return ahead.normalized()


func _clerk_actor(clerk: Node3D) -> Node3D:
	for child in clerk.get_children():
		if child is ToonActor:
			return child as Node3D
	return clerk


func _shop_with(clerk: Node3D) -> void:
	var actor := _clerk_actor(clerk)
	var toward := actor.global_position - _body.global_position
	toward.y = 0.0
	if toward.length_squared() > 0.0001:
		_heading = _heading_toward(toward)
		_face(_player, _heading)
	if _BEANS.spendable() <= 0:
		_say_clerk(actor, "You need to ride the Trolley to get some jellybeans.", 3.2)
		return
	_say_clerk(actor, "Choose what you want to buy.", 1.0)
	_pin_for_panel()
	var panel := _SHOP_GUI.new()
	panel.name = "GagShop"
	panel.loadout = _loadout
	_hud().add_child(panel)
	var reason: String = await panel.finished
	if not is_inside_tree():
		return
	if _book != null:
		_book.refresh_gags()
		_book.refresh_jar()
	_locked = false
	if not is_instance_valid(actor):
		return
	var goodbye := "See you later!"
	var hold := 2.0
	if reason == "timeout":
		goodbye = "Need more time to think?"
		hold = 2.4
	_say_clerk(actor, goodbye, hold)


func _say_clerk(actor: Node3D, text: String, seconds: float) -> void:
	_hush_clerk(false)
	_clerk_mouth = actor
	_clerk_left = seconds
	if text.is_empty():
		if _clerk_line != null:
			_clerk_line.visible = false
		return
	if _clerk_line == null:
		_clerk_line = PanelContainer.new()
		_clerk_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_clerk_line.z_index = 16
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1, 1, 1, 0.98)
		box.border_color = Color(0.05, 0.05, 0.05)
		box.set_border_width_all(3)
		box.set_corner_radius_all(16)
		box.content_margin_left = 12
		box.content_margin_right = 16
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		_clerk_line.add_theme_stylebox_override("panel", box)
		_clerk_label = Label.new()
		_clerk_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ToonGui.style_label(_clerk_label, Color(0.05, 0.05, 0.08), 22, Color(0, 0, 0, 0), 0)
		_clerk_line.add_child(_clerk_label)
		Nametags.under(_hud()).add_child(_clerk_line)
		_clerk_arrow = ToonGui.attach_next_arrow(_clerk_line)
	ToonGui.show_speech(_clerk_label, text, 22)
	_clerk_line.visible = true
	ToonSpeech.npc(actor, text)


func _place_clerk_line(delta: float) -> void:
	if _clerk_line == null or _camera == null:
		return
	if not _quest_wait:
		_clerk_left = maxf(_clerk_left - delta, 0.0)
	if _clerk_left <= 0.0 or _clerk_mouth == null or not is_instance_valid(_clerk_mouth):
		_hush_clerk(false)
		_clerk_line.visible = false
		return
	_hush_clerk(true)
	# chatArrow. It only blinks while a click is what brings the next words.
	_clerk_arrow.visible = _quest_wait
	var card := _clerk_line.get_theme_stylebox("panel")
	var room := 30.0 if _quest_wait else 16.0
	if not is_equal_approx(card.content_margin_right, room):
		card.content_margin_right = room
	# In a scene that is watched through another camera, the words go where that one sees him.
	var eye := get_viewport().get_camera_3d()
	ToonGui.seat_over(_clerk_line, _clerk_mouth, eye if eye != null else _camera)


## Their words stand where their name was, so the name steps aside until they are done.
func _hush_clerk(on: bool) -> void:
	if is_instance_valid(_clerk_mouth):
		_clerk_mouth.set_meta("hush", on)


func _attach_jar() -> Node3D:
	# As full as this toon's own jar is.
	var jar: Node3D = _BEAN_JAR.model(float(_BEANS.pouch()) / maxi(_BEANS.pouch_limit(), 1))
	var hand := _find(_player, "def_joint_right_hold")
	if hand == null:
		_player.add_child(jar)
	else:
		hand.add_child(jar)
	_set_jar_scale(jar, 0.0)
	return jar


func _set_jar_scale(jar: Node3D, amount: float) -> void:
	jar.transform = Transform3D(_JAR_XFORM.basis.scaled(Vector3.ONE * amount), _JAR_XFORM.origin)


func _ease_in_out(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	if c < 0.5:
		return 2.0 * c * c
	return -2.0 * c * c + 4.0 * c - 1.0


func _ease_out(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return c * (2.0 - c)


func _ease_in(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return c * c


func _try_house_door() -> void:
	if _player == null or _body == null:
		return
	var scene_path := _scene_path()
	var inside := _PLACES.is_house(scene_path)
	if not inside and not _PLACES.is_estate(scene_path):
		return
	var slot := _estate_slot()
	var origin: Node3D
	var trigger := Vector3.ZERO
	if inside:
		origin = _DOORS.find_origin(get_parent())
		if origin == null:
			return
		trigger = _DOORS.inside_trigger(origin)
	else:
		slot = _nearest_house()
		var house := _DOORS.find_house(get_parent(), slot)
		if house == null:
			return
		origin = _DOORS.find_anchor(house)
		if origin == null:
			return
		trigger = _DOORS.outside_trigger(house, origin)
	var here := Vector2(_body.global_position.x, _body.global_position.z)
	var reach := _DOORS.OUTSIDE_REACH if not inside else 2.0
	var near := here.distance_to(Vector2(trigger.x, trigger.z)) <= reach
	if not near:
		_door_ready = true
		return
	if not _door_ready or not _KEYS.ahead():
		return
	_door_ready = false
	if inside:
		_leave_house()
	elif not _VISIT.lived_in(slot):
		_GUEST.notice(self, "Nobody lives in this house yet.")
	else:
		_enter_house(slot)


## Which of the estate's six houses this Toon is closest to.
func _nearest_house() -> int:
	if _estate_houses.is_empty():
		for seat in _VISIT.SEATS:
			_estate_houses.append(_DOORS.find_house(get_parent(), seat))
	var best := 0
	var best_gap := INF
	for seat in _estate_houses.size():
		if _estate_houses[seat] == null:
			continue
		var gap := _estate_houses[seat].global_position.distance_squared_to(_body.global_position)
		if gap < best_gap:
			best_gap = gap
			best = seat
	return best


func _try_gag_door() -> void:
	if _player == null or _body == null:
		return
	var scene_path := _scene_path()
	var inside := _PLACES.is_gag_shop(scene_path)
	var trigger := Vector3.ZERO
	var reach := 2.8
	if inside:
		var origin := _DOORS.find_origin(get_parent())
		if origin == null:
			return
		# The round door is the doorway. Standing against it is close enough.
		trigger = origin.global_position
	else:
		if not _gag_sought:
			_gag_sought = true
			_gag_building = _SHOP.find_building(get_parent())
			if _gag_building != null:
				_gag_door = _SHOP.find_exterior_door(_gag_building)
		elif _gag_building != null and not is_instance_valid(_gag_building):
			_gag_sought = false
			return
		if _gag_building == null or _gag_door == null or not is_instance_valid(_gag_door):
			return
		trigger = _SHOP.outside_trigger(_gag_building, _gag_door)
		reach = 2.4
	var here := Vector2(_body.global_position.x, _body.global_position.z)
	if here.distance_to(Vector2(trigger.x, trigger.z)) > reach:
		_door_ready = true
		return
	if not _door_ready or not _KEYS.ahead():
		return
	_door_ready = false
	if inside:
		_leave_shop()
	else:
		_enter_shop()


func _enter_shop() -> void:
	_locked = true
	var building := _SHOP.find_building(get_parent())
	var door: Node3D = null
	if building != null:
		door = _SHOP.find_exterior_door(building)
	_SHOP.open(self, door)
	if building != null and door != null:
		var frame: Dictionary = _SHOP.enter_frame(building, door)
		await _line_up_at_frame(frame)
		await _walk_into_door(_into_door(frame))
	else:
		await _walk_into_door(_body.global_position)
	_SHOP.hood = _hood
	_SHOP.trip = "in"
	ToonLoading.change_to(_PLACES.gag_shop_scene())


func _leave_shop() -> void:
	_locked = true
	var origin := _DOORS.find_origin(get_parent())
	_SHOP.open(self, _SHOP.find_interior_door(get_parent()))
	await _line_up_at_origin(origin)
	await _walk_into_door(_interior_door_goal(origin))
	_SHOP.trip = "out"
	ToonLoading.change_to(_PLACES.scene_for(_SHOP.hood))


func _try_pet_door() -> void:
	if _player == null or _body == null:
		return
	var scene_path := _scene_path()
	var inside := _PLACES.is_pet_shop(scene_path)
	var trigger := Vector3.ZERO
	var reach := 2.8
	if inside:
		var origin := _DOORS.find_origin(get_parent())
		if origin == null:
			return
		trigger = origin.global_position
	else:
		if not _pet_sought:
			_pet_sought = true
			_pet_building = _PET.find_building(get_parent())
			if _pet_building != null:
				_pet_door = _PET.find_exterior_door(_pet_building)
		elif _pet_building != null and not is_instance_valid(_pet_building):
			_pet_sought = false
			return
		if _pet_building == null or _pet_door == null or not is_instance_valid(_pet_door):
			return
		trigger = _PET.outside_trigger(_pet_building, _pet_door)
		reach = 2.4
	var here := Vector2(_body.global_position.x, _body.global_position.z)
	if here.distance_to(Vector2(trigger.x, trigger.z)) > reach:
		_pet_ready = true
		return
	if not _pet_ready or not _KEYS.ahead():
		return
	_pet_ready = false
	if inside:
		_leave_pet()
	else:
		_enter_pet()


func _enter_pet() -> void:
	_locked = true
	var building := _PET.find_building(get_parent())
	var door: Node3D = null
	if building != null:
		door = _PET.find_exterior_door(building)
	_PET.open(self, door)
	if building != null and door != null:
		var frame: Dictionary = _PET.enter_frame(building, door)
		await _line_up_at_frame(frame)
		await _walk_into_door(_into_door(frame))
	else:
		await _walk_into_door(_body.global_position)
	_PET.hood = _hood
	_PET.trip = "in"
	ToonLoading.change_to(_PLACES.pet_shop_scene())


func _leave_pet() -> void:
	_locked = true
	var origin := _DOORS.find_origin(get_parent())
	_PET.open(self, _PET.find_interior_door(get_parent()))
	await _line_up_at_origin(origin)
	await _walk_into_door(_interior_door_goal(origin))
	_PET.trip = "out"
	ToonLoading.change_to(_PLACES.scene_for(_PET.hood))


func _pet_inside_drop() -> Dictionary:
	var origin := _DOORS.find_origin(get_parent())
	if origin == null:
		return {"point": Vector3(0.0, 0.05, 0.0), "heading": 0.0}
	var drop: Dictionary = _DOORS.inside_drop(origin)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


func _pet_outside_drop() -> Dictionary:
	var building := _PET.find_building(get_parent())
	if building == null:
		return {"point": _snap_drop(_PLACES.drop_for(_hood)), "heading": _PLACES.heading_for(_hood)}
	var door := _PET.find_exterior_door(building)
	if door == null:
		return {"point": _snap_drop(_PLACES.drop_for(_hood)), "heading": _PLACES.heading_for(_hood)}
	var drop: Dictionary = _PET.outside_drop(building, door)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


func _try_kart_door() -> void:
	if _player == null or _body == null:
		return
	var scene_path := _scene_path()
	var inside := _PLACES.is_kart_shop(scene_path)
	var trigger := Vector3.ZERO
	var reach := 2.8
	var index := 1
	if inside:
		var nearest := 1000.0
		var found := false
		for door_index in [1, 2]:
			var origin := _KART.find_interior_origin(get_parent(), door_index)
			if origin == null:
				continue
			var there := origin.global_position
			var distance := Vector2(_body.global_position.x, _body.global_position.z).distance_to(Vector2(there.x, there.z))
			if distance < nearest:
				nearest = distance
				trigger = there
				index = door_index
				found = true
		if not found:
			return
	else:
		if not _kart_sought:
			_kart_sought = true
			_kart_building = _KART.find_building(get_parent())
		elif _kart_building != null and not is_instance_valid(_kart_building):
			_kart_sought = false
			return
		if _kart_building == null:
			return
		var nearest := 1000.0
		var found := false
		for door_index in [1, 2]:
			if _KART.find_exterior_door(_kart_building, door_index) == null:
				continue
			var there := _KART.outside_trigger(_kart_building, door_index)
			var distance := Vector2(_body.global_position.x, _body.global_position.z).distance_to(Vector2(there.x, there.z))
			if distance < nearest:
				nearest = distance
				trigger = there
				index = door_index
				found = true
		if not found:
			return
		reach = 2.4
	var here := Vector2(_body.global_position.x, _body.global_position.z)
	if here.distance_to(Vector2(trigger.x, trigger.z)) > reach:
		_kart_ready = true
		return
	if not _kart_ready or not _KEYS.ahead():
		return
	_kart_ready = false
	if inside:
		_leave_kart(index)
	else:
		_enter_kart(index)


func _enter_kart(index: int) -> void:
	_locked = true
	var building := _KART.find_building(get_parent())
	var door: Node3D = null
	if building != null:
		door = _KART.find_exterior_door(building, index)
	_KART.open(self, door)
	var goal := _body.global_position
	if building != null and door != null:
		goal = _into_door(_KART.enter_frame(building, index))
	await _walk_into_door(goal)
	_KART.door_index = index
	_KART.trip = "in"
	ToonLoading.change_to(_PLACES.kart_shop_scene())


func _leave_kart(index: int) -> void:
	_locked = true
	_KART.open(self, _KART.find_interior_door(get_parent(), index))
	var goal := _body.global_position
	if _KART.find_interior_origin(get_parent(), index) != null:
		goal = _KART.interior_enter_point(get_parent(), index)
		goal.y = _body.global_position.y
	await _walk_into_door(goal)
	_KART.door_index = index
	_KART.trip = "out"
	ToonLoading.change_to(_PLACES.scene_for(_KART.hood))


func _kart_inside_drop() -> Dictionary:
	var drop: Dictionary = _KART.inside_drop(get_parent(), _KART.door_index)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


func _kart_outside_drop() -> Dictionary:
	var building := _KART.find_building(get_parent())
	if building == null:
		return {"point": _snap_drop(_PLACES.drop_for(_hood)), "heading": _PLACES.heading_for(_hood)}
	var drop: Dictionary = _KART.outside_drop(building, _KART.door_index)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


func _settle_kart_exit() -> void:
	await get_tree().physics_frame
	var drop := _kart_outside_drop()
	var point: Vector3 = drop["point"]
	_body.global_position = point
	_heading = float(drop["heading"])
	_home = point
	_home_heading = _heading
	if _player != null:
		_face(_player, _heading)
	_place_camera()


func _try_hall_door() -> void:
	if _player == null or _body == null:
		return
	var scene_path := _scene_path()
	var inside := _PLACES.is_toon_hall(scene_path)
	var trigger := Vector3.ZERO
	var reach := 2.8
	if inside:
		var origin := _DOORS.find_origin(get_parent())
		if origin == null:
			return
		trigger = origin.global_position
	else:
		if not _hall_sought:
			_hall_sought = true
			_hall_building = _HALL.find_building(get_parent())
			if _hall_building != null:
				_hall_door = _HALL.find_exterior_door(_hall_building)
		elif _hall_building != null and not is_instance_valid(_hall_building):
			_hall_sought = false
			return
		if _hall_building == null or _hall_door == null or not is_instance_valid(_hall_door):
			return
		trigger = _HALL.outside_trigger(_hall_building, _hall_door)
		reach = 2.4
	var here := Vector2(_body.global_position.x, _body.global_position.z)
	if here.distance_to(Vector2(trigger.x, trigger.z)) > reach:
		_hall_ready = true
		return
	if not _hall_ready or not _KEYS.ahead():
		return
	_hall_ready = false
	if inside:
		_leave_hall()
	else:
		_enter_hall()


func _enter_hall() -> void:
	_locked = true
	var building := _HALL.find_building(get_parent())
	var door: Node3D = null
	if building != null:
		door = _HALL.find_exterior_door(building)
	if building != null and door != null:
		# avatarEnqueueTrack, then the right door, then avatarEnterDoorTrack.
		_HALL.open(self, door)
		var the_facing := _HALL.face_heading(building, door, true)
		await _hall_stride(_HALL.door_point(building, door, 1.5, -5.0), 0.45, the_facing)
		await _walk_into_door(_HALL.door_point(building, door, 1.5, 2.0), true)
	else:
		await _walk_into_door(_body.global_position)
	_HALL.trip = "in"
	ToonLoading.change_to(_PLACES.toon_hall_scene())


func _leave_hall() -> void:
	_locked = true
	var origin := _DOORS.find_origin(get_parent())
	var door := _HALL.find_interior_door(get_parent())
	if origin != null and door != null:
		_HALL.open(self, door)
		var the_facing := _origin_heading(origin, true)
		await _hall_stride(_origin_point(origin, 1.5, -5.0), 0.5, the_facing)
		await _walk_into_door(_origin_point(origin, 1.5, 2.0), true)
	else:
		await _walk_into_door(_interior_door_goal(origin))
	_HALL.trip = "out"
	ToonLoading.change_to(_PLACES.scene_for(_PLACES.TTC))


func _hall_inside_drop() -> Dictionary:
	# avatarExitTrack starts on the left jamb, facing into the room.
	var origin := _DOORS.find_origin(get_parent())
	if origin == null:
		return {"point": Vector3(0.0, 0.05, 0.0), "heading": 0.0}
	var point := _origin_point(origin, -1.5, 0.0)
	return {"point": _shop_floor(point), "heading": _origin_heading(origin, false)}


func _settle_hall_exit() -> void:
	# The doorway depth is a physics ray. It is not ready on the first placement,
	# so that drop lands in the entrance. Wait until the front wall is known,
	# then stand on the sidewalk beyond it.
	for _i in 8:
		await get_tree().physics_frame
		var building := _HALL.find_building(get_parent())
		if building == null:
			return
		var door := _HALL.find_exterior_door(building)
		if door == null:
			return
		if not door.has_meta("hall_shell"):
			_HALL.outside_trigger(building, door)
			continue
		var drop := _hall_outside_drop()
		var point: Vector3 = drop["point"]
		_body.global_position = point
		_heading = float(drop["heading"])
		_home = point
		_home_heading = _heading
		if _player != null:
			_face(_player, _heading)
		_place_camera()
		return


func _into_avatar(world: Vector3) -> Vector3:
	return _avatar_axes().inverse() * (world - _player.global_position)


func _from_avatar(local: Vector3) -> Vector3:
	return _player.global_position + _avatar_axes() * local


func _avatar_axes() -> Basis:
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	return upright.rotated(Vector3.UP, deg_to_rad(_heading))


func _hall_stride(goal: Vector3, duration: float, the_facing: float) -> void:
	if _player == null or _body == null:
		return
	_through_door = true
	var start := _body.global_position
	var from_heading := _heading
	_body.velocity = Vector3.ZERO
	var flat := Vector2(goal.x - start.x, goal.z - start.z).length()
	var clock := 0.0
	while clock < duration:
		var delta := minf(get_process_delta_time(), 0.05)
		if delta <= 0.0:
			delta = 0.016
		clock += delta
		var along := clampf(clock / duration, 0.0, 1.0)
		var next := start.lerp(goal, along)
		next.y = start.y
		_body.global_position = next
		_turn_in_stride(from_heading, the_facing, along * 1.6)
		var pace := maxf(flat / duration, 1.0)
		_player.set_locomotion(pace, false, false, delta)
		if _remotes != null:
			_remotes.note(_heading, pace, false, false, false)
		await get_tree().process_frame
	_heading = the_facing
	_face(_player, the_facing)
	_through_door = false


## How long it takes to line up with a door from here.
func _stride_time(goal: Vector3) -> float:
	return clampf(Vector2(goal.x - _body.global_position.x, goal.z - _body.global_position.z).length() / _DOOR_PACE, 0.2, 0.6)


func _origin_point(origin: Node3D, door_x: float, door_y: float) -> Vector3:
	return origin.to_global(Vector3(door_x, door_y, 0.025))


func _origin_heading(origin: Node3D, through: bool) -> float:
	var dir := origin.to_global(Vector3(0.0, 1.0, 0.0)) - origin.global_position
	if not through:
		dir = -dir
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		return _heading
	return rad_to_deg(atan2(-dir.x, -dir.z))


func _hall_outside_drop() -> Dictionary:
	var building := _HALL.find_building(get_parent())
	if building == null:
		return {"point": _snap_drop(_PLACES.drop_for(_hood)), "heading": _PLACES.heading_for(_hood)}
	var door := _HALL.find_exterior_door(building)
	if door == null:
		return {"point": _snap_drop(_PLACES.drop_for(_hood)), "heading": _PLACES.heading_for(_hood)}
	var point := _HALL.door_point(building, door, -1.5, 0.0)
	return {"point": _shop_floor(point), "heading": _HALL.face_heading(building, door, false)}


func _try_library_door() -> void:
	if _player == null or _body == null:
		return
	var scene_path := _scene_path()
	var inside := _PLACES.is_library(scene_path)
	var trigger := Vector3.ZERO
	var reach := 2.8
	if inside:
		var origin := _DOORS.find_origin(get_parent())
		if origin == null:
			return
		trigger = origin.global_position
	else:
		if not _lib_sought:
			_lib_sought = true
			_lib_building = _LIB.find_building(get_parent())
			if _lib_building != null:
				_lib_door = _LIB.find_exterior_door(_lib_building)
		elif _lib_building != null and not is_instance_valid(_lib_building):
			_lib_sought = false
			return
		if _lib_building == null or _lib_door == null or not is_instance_valid(_lib_door):
			return
		trigger = _LIB.outside_trigger(_lib_building, _lib_door)
		reach = 3.5
	var here := Vector2(_body.global_position.x, _body.global_position.z)
	if here.distance_to(Vector2(trigger.x, trigger.z)) > reach:
		_lib_ready = true
		return
	if not _lib_ready or not _KEYS.ahead():
		return
	_lib_ready = false
	if inside:
		_leave_library()
	else:
		_enter_library()


func _enter_library() -> void:
	_locked = true
	var building := _LIB.find_building(get_parent())
	var door: Node3D = null
	if building != null:
		door = _LIB.find_exterior_door(building)
	_LIB.open(self, door)
	if building != null and door != null:
		var frame: Dictionary = _LIB.enter_frame(building, door)
		await _line_up_at_frame(frame)
		await _walk_into_door(_into_door(frame))
	else:
		await _walk_into_door(_body.global_position)
	_LIB.trip = "in"
	ToonLoading.change_to(_PLACES.library_scene())


func _leave_library() -> void:
	_locked = true
	var origin := _DOORS.find_origin(get_parent())
	_LIB.open(self, _LIB.find_interior_door(get_parent()))
	await _line_up_at_origin(origin)
	await _walk_into_door(_interior_door_goal(origin))
	_LIB.trip = "out"
	ToonLoading.change_to(_PLACES.scene_for(_PLACES.TTC))


func _library_inside_drop() -> Dictionary:
	var origin := _DOORS.find_origin(get_parent())
	if origin == null:
		return {"point": Vector3(0.0, 0.05, 0.0), "heading": 0.0}
	var drop: Dictionary = _DOORS.inside_drop(origin)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


func _settle_library_exit() -> void:
	for _i in 8:
		await get_tree().physics_frame
		var building := _LIB.find_building(get_parent())
		if building == null:
			return
		var door := _LIB.find_exterior_door(building)
		if door == null:
			return
		if not door.has_meta("hall_shell"):
			_LIB.outside_trigger(building, door)
			continue
		var drop := _library_outside_drop()
		var point: Vector3 = drop["point"]
		_body.global_position = point
		_heading = float(drop["heading"])
		_home = point
		_home_heading = _heading
		if _player != null:
			_face(_player, _heading)
		_place_camera()
		return


func _library_outside_drop() -> Dictionary:
	var building := _LIB.find_building(get_parent())
	if building == null:
		return {"point": _snap_drop(_PLACES.drop_for(_hood)), "heading": _PLACES.heading_for(_hood)}
	var door := _LIB.find_exterior_door(building)
	if door == null:
		return {"point": _snap_drop(_PLACES.drop_for(_hood)), "heading": _PLACES.heading_for(_hood)}
	var drop: Dictionary = _LIB.outside_drop(building, door)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


func _try_teller_door() -> void:
	if _player == null or _body == null:
		return
	var scene_path := _scene_path()
	var inside := _PLACES.is_bank(scene_path)
	var trigger := Vector3.ZERO
	var reach := 2.8
	if inside:
		var origin := _DOORS.find_origin(get_parent())
		if origin == null:
			return
		trigger = origin.global_position
	else:
		if not _teller_sought:
			_teller_sought = true
			_teller_building = _TELLER.find_building(get_parent())
			if _teller_building != null:
				_teller_door = _TELLER.find_exterior_door(_teller_building)
		elif _teller_building != null and not is_instance_valid(_teller_building):
			_teller_sought = false
			return
		if _teller_building == null or _teller_door == null or not is_instance_valid(_teller_door):
			return
		trigger = _TELLER.outside_trigger(_teller_building, _teller_door)
		reach = 3.5
	var here := Vector2(_body.global_position.x, _body.global_position.z)
	if here.distance_to(Vector2(trigger.x, trigger.z)) > reach:
		_teller_ready = true
		return
	if not _teller_ready or not _KEYS.ahead():
		return
	_teller_ready = false
	if inside:
		_leave_bank()
	else:
		_enter_bank()


func _enter_bank() -> void:
	_locked = true
	var building := _TELLER.find_building(get_parent())
	var door: Node3D = null
	if building != null:
		door = _TELLER.find_exterior_door(building)
	_TELLER.open(self, door)
	if building != null and door != null:
		var frame: Dictionary = _TELLER.enter_frame(building, door)
		await _line_up_at_frame(frame)
		await _walk_into_door(_into_door(frame))
	else:
		await _walk_into_door(_body.global_position)
	_TELLER.trip = "in"
	ToonLoading.change_to(_PLACES.bank_scene())


func _leave_bank() -> void:
	_locked = true
	var origin := _DOORS.find_origin(get_parent())
	_TELLER.open(self, _TELLER.find_interior_door(get_parent()))
	await _line_up_at_origin(origin)
	await _walk_into_door(_interior_door_goal(origin))
	_TELLER.trip = "out"
	ToonLoading.change_to(_PLACES.scene_for(_PLACES.TTC))


func _teller_inside_drop() -> Dictionary:
	var origin := _DOORS.find_origin(get_parent())
	if origin == null:
		return {"point": Vector3(0.0, 0.05, 0.0), "heading": 0.0}
	var drop: Dictionary = _DOORS.inside_drop(origin)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


func _settle_teller_exit() -> void:
	# The drop is measured from the slab, so it does not wait on a facade ray.
	await get_tree().physics_frame
	if _body == null:
		return
	var drop := _teller_outside_drop()
	var point: Vector3 = drop["point"]
	_body.global_position = point
	_heading = float(drop["heading"])
	_home = point
	_home_heading = _heading
	if _player != null:
		_face(_player, _heading)
	_place_camera()


func _teller_outside_drop() -> Dictionary:
	var building := _TELLER.find_building(get_parent())
	if building == null:
		return {"point": _snap_drop(_PLACES.drop_for(_hood)), "heading": _PLACES.heading_for(_hood)}
	var door := _TELLER.find_exterior_door(building)
	if door == null:
		return {"point": _snap_drop(_PLACES.drop_for(_hood)), "heading": _PLACES.heading_for(_hood)}
	var drop: Dictionary = _TELLER.outside_drop(building, door)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


func _try_hq_door() -> void:
	if _player == null or _body == null:
		return
	var scene_path := _scene_path()
	var inside := _PLACES.is_toon_hq(scene_path)
	var trigger := Vector3.ZERO
	var reach := 2.8
	var index := 0
	if inside:
		var nearest := 1000.0
		var found := false
		for door_index in 2:
			var origin := _HQ.find_interior_origin(get_parent(), door_index)
			if origin == null:
				continue
			var there := origin.global_position
			var distance := Vector2(_body.global_position.x, _body.global_position.z).distance_to(Vector2(there.x, there.z))
			if distance < nearest:
				nearest = distance
				trigger = there
				index = door_index
				found = true
		if not found:
			return
	else:
		if not _hq_sought:
			_hq_sought = true
			_hq_building = _HQ.find_building(get_parent())
		elif _hq_building != null and not is_instance_valid(_hq_building):
			_hq_sought = false
			return
		if _hq_building == null:
			return
		var nearest := 1000.0
		var found := false
		for door_index in 2:
			if _HQ.find_exterior_door(_hq_building, door_index) == null:
				continue
			var there := _HQ.outside_trigger(_hq_building, door_index)
			var distance := Vector2(_body.global_position.x, _body.global_position.z).distance_to(Vector2(there.x, there.z))
			if distance < nearest:
				nearest = distance
				trigger = there
				index = door_index
				found = true
		if not found:
			return
		reach = 2.4
	var here := Vector2(_body.global_position.x, _body.global_position.z)
	if here.distance_to(Vector2(trigger.x, trigger.z)) > reach:
		_hq_ready = true
		return
	if not _hq_ready or not _KEYS.ahead():
		return
	_hq_ready = false
	if inside:
		_leave_hq(index)
	else:
		_enter_hq(index)


func _enter_hq(index: int) -> void:
	_locked = true
	var building := _HQ.find_building(get_parent())
	var door: Node3D = null
	if building != null:
		door = _HQ.find_exterior_door(building, index)
	_HQ.open(self, door)
	if building != null and door != null:
		var frame: Dictionary = _HQ.enter_frame(building, index)
		await _line_up_at_frame(frame)
		await _walk_into_door(_into_door(frame))
	else:
		await _walk_into_door(_body.global_position)
	_HQ.return_scene = _scene_path()
	_HQ.zone_id = _HQ.zone_for(_HQ.return_scene)
	_HQ.door_index = index
	_HQ.trip = "in"
	ToonLoading.change_to(_PLACES.toon_hq_scene())


func _leave_hq(index: int) -> void:
	_locked = true
	_HQ.open(self, _HQ.find_interior_door(get_parent(), index))
	var goal := _body.global_position
	if _HQ.find_interior_origin(get_parent(), index) != null:
		var lineup := _HQ.interior_lineup_point(get_parent(), index)
		lineup.y = _body.global_position.y
		goal = _HQ.interior_enter_point(get_parent(), index)
		goal.y = _body.global_position.y
		var into := goal - lineup
		into.y = 0.0
		var the_facing := _heading
		if into.length_squared() > 0.0001:
			the_facing = rad_to_deg(atan2(-into.x, -into.z))
		await _hall_stride(lineup, _stride_time(lineup), the_facing)
	await _walk_into_door(goal)
	_HQ.door_index = index
	_HQ.trip = "out"
	var back := _HQ.return_scene
	if back.is_empty():
		back = _PLACES.scene_for(_PLACES.TTC)
	ToonLoading.change_to(back)


func _hq_inside_drop() -> Dictionary:
	var drop: Dictionary = _HQ.inside_drop(get_parent(), _HQ.door_index)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


func _hq_outside_drop() -> Dictionary:
	var building := _HQ.find_building(get_parent())
	if building == null:
		return {"point": _snap_drop(_PLACES.drop_for(_hood)), "heading": _PLACES.heading_for(_hood)}
	var drop: Dictionary = _HQ.outside_drop(building, _HQ.door_index)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


## A Toon who arrives in a Cog HQ stands clear of where its Cogs walk. The Cogs' path is
## only there a moment after the Toon is.
func _step_off_path() -> void:
	if not _scene_path().begins_with("res://scenes/cog_hq/"):
		return
	await get_tree().physics_frame
	if is_inside_tree() and get_parent().has_node("StreetSuits"):
		await _step_aside()


## Out of the way of the Cogs on the road, and of anything that stands by the door.
func _step_aside() -> void:
	await get_tree().physics_frame
	var host := get_parent() as Node3D
	if host == null or _body == null or not is_inside_tree():
		return
	var skip: Array[RID] = [_body.get_rid()]
	var spot: Vector3 = _SAFE_SPOT.beside(host, _body.global_position, _heading, skip)
	if spot.distance_to(_body.global_position) > 0.3:
		place_at(spot + Vector3.UP * 0.05, _heading)


func _settle_hq_exit() -> void:
	await get_tree().physics_frame
	var drop := _hq_outside_drop()
	var point: Vector3 = drop["point"]
	_body.global_position = point
	_heading = float(drop["heading"])
	_home = point
	_home_heading = _heading
	if _player != null:
		_face(_player, _heading)
	_place_camera()


func _shop_inside_drop() -> Dictionary:
	var origin := _DOORS.find_origin(get_parent())
	if origin == null:
		return {"point": Vector3(0.0, 0.05, 0.0), "heading": 0.0}
	var drop: Dictionary = _DOORS.inside_drop(origin)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


func _shop_outside_drop() -> Dictionary:
	var building := _SHOP.find_building(get_parent())
	if building == null:
		return {"point": _snap_drop(_PLACES.drop_for(_hood)), "heading": _PLACES.heading_for(_hood)}
	var door := _SHOP.find_exterior_door(building)
	if door == null:
		return {"point": _snap_drop(_PLACES.drop_for(_hood)), "heading": _PLACES.heading_for(_hood)}
	var drop: Dictionary = _SHOP.outside_drop(building, door)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


func _shop_floor(point: Vector3) -> Vector3:
	# A tall ray lands on the awning or the shop ceiling. Start just overhead.
	var parent := get_parent() as Node3D
	if parent == null:
		return point
	var world := parent.get_world_3d()
	if world == null:
		return point
	var query := PhysicsRayQueryParameters3D.create(point + Vector3(0.0, 2.0, 0.0), point + Vector3(0.0, -6.0, 0.0))
	query.collision_mask &= ~_CAMERA_WALL.LAYER
	query.collide_with_areas = false
	var hit := world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return point
	var landed: Vector3 = hit["position"]
	if landed.y > point.y + 1.2:
		return point
	landed.y += 0.05
	return landed


func _try_building_door() -> void:
	if _player == null or _body == null:
		return
	var scene_path := _scene_path()
	var inside := _PLACES.is_shop(scene_path)
	var trigger := Vector3.ZERO
	var reach := 2.2
	# closest() is the door panel. A second circle around the sidewalk point
	# would open the door from the street again.
	var at_door := false
	if inside:
		var origin := _DOORS.find_origin(get_parent())
		if origin == null:
			return
		trigger = _DOORS.inside_trigger(origin)
	else:
		if _BLDG.street_zone(scene_path) == 0 and _BLDG.named_doors().is_empty():
			return
		var near: Dictionary = _BLDG.closest(_body.global_position)
		if near.is_empty():
			_bldg_ready = true
			return
		at_door = true
	if not at_door:
		var here := Vector2(_body.global_position.x, _body.global_position.z)
		if here.distance_to(Vector2(trigger.x, trigger.z)) > reach:
			_bldg_ready = true
			return
	if not _bldg_ready or not _KEYS.ahead():
		return
	_bldg_ready = false
	if inside:
		_leave_building()
	elif not _cogs_at_door():
		_enter_building()


## Some ToonTasks have Cogs waiting for a Toon who tries to walk in here.
func _cogs_at_door() -> bool:
	var events := get_parent().get_node_or_null("TaskEvents")
	var near: Dictionary = _BLDG.closest(_body.global_position)
	if events == null or near.is_empty():
		return false
	return bool(events.call("stops_at_door", _BLDG.interior_zone(near["building"])))


## The Cogs at the door are beaten, so the delivery goes straight in.
func enter_shop(zone_id: int) -> void:
	var building := _BLDG.find_for_zone(zone_id)
	if building == null or building.has_meta("cog_building") or building.has_meta("suit_approaching") or battle_busy():
		return
	var door := _BLDG.find_exterior_door(building)
	if door != null:
		_bldg_ready = false
		_enter_building({"building": building, "door": door})


## Something hot or fragile was spoiled. The ride back to whoever has a new one is free, and
## a Toon who says no still finds it on the ToonTasks page.
func offer_free_trip(words: String, trip: Dictionary) -> void:
	_pin_for_panel()
	var lines: PackedStringArray = [words, "Would you like a free teleport to %s?" % String(trip["place"]), "You can also find it later on your ToonTasks page."]
	var yes := await _yes_no(lines)
	if not is_inside_tree():
		return
	_locked = false
	if yes:
		teleport_to_task(trip)


func _enter_building(near: Dictionary = {}) -> void:
	_locked = true
	_TASK_EVENTS.keep_walking()
	if near.is_empty():
		near = _BLDG.closest(_body.global_position)
	if near.is_empty():
		_locked = false
		return
	var building: Node3D = near["building"]
	var door: Node3D = near["door"]
	var zone_id := _BLDG.interior_zone(building)
	var street_path := _scene_path()
	_BLDG.open(self, door)
	var frame: Dictionary = _BLDG.enter_frame(building, door)
	await _line_up_at_frame(frame)
	await _walk_into_door(_into_door(frame))
	if zone_id == 0:
		_locked = false
		_lift_blackout()
		return
	_BLDG.remember(zone_id, street_path)
	_BLDG.trip = "in"
	ToonLoading.change_to(_PLACES.shop_scene())


## Through the front door of a mini-boss's building, which is on this same street. go_in
## asks for the visit, and the screen stays dark until it has started.
func enter_place(near: Dictionary, go_in: Callable) -> void:
	_locked = true
	_TASK_EVENTS.keep_walking()
	var building: Node3D = near["building"]
	var door: Node3D = near["door"]
	var drop: Dictionary = _BLDG.outside_drop(building, door)
	_BLDG.open(self, door)
	var frame: Dictionary = _BLDG.enter_frame(building, door)
	await _line_up_at_frame(frame)
	await _walk_into_door(_into_door(frame))
	var skip: Array[RID] = [_body.get_rid()]
	var back: Vector3 = _SAFE_SPOT.beside(get_parent() as Node3D, _shop_floor(drop["point"]), float(drop["heading"]), skip)
	var there: bool = await go_in.call(back, float(drop["heading"]))
	if not is_inside_tree():
		return
	_BLDG.close(self, door)
	if not there:
		visit_friend(back, float(drop["heading"]))
	_locked = false
	_lift_blackout()


func _leave_building() -> void:
	_locked = true
	_TASK_EVENTS.keep_walking()
	var origin := _DOORS.find_origin(get_parent())
	_DOORS.open(self, _DOORS.find_door(get_parent()))
	await _line_up_at_origin(origin)
	await _walk_into_door(_interior_door_goal(origin))
	_BLDG.trip = "out"
	var back := _BLDG.street
	if back.is_empty():
		back = _PLACES.scene_for(_PLACES.TTC)
	ToonLoading.change_to(back)


func _building_inside_drop() -> Dictionary:
	var origin := _DOORS.find_origin(get_parent())
	if origin == null:
		return {"point": Vector3(0.0, 0.05, 0.0), "heading": 0.0}
	var drop: Dictionary = _DOORS.inside_drop(origin)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


## A playground's clothing shop has no measured door until prepare_landmarks,
## which runs after the Toon is placed. This stands them outside it.
func _settle_building_exit() -> void:
	await get_tree().physics_frame
	var drop := _building_outside_drop()
	var point: Vector3 = drop["point"]
	if point == Vector3.ZERO or _body == null:
		return
	plant(_snap_drop(point), float(drop["heading"]))
	_body.velocity = Vector3.ZERO


func _building_outside_drop() -> Dictionary:
	var building := _BLDG.find_for_zone(_BLDG.zone)
	if building == null:
		return {"point": Vector3.ZERO, "heading": 0.0}
	var door := _BLDG.find_exterior_door(building)
	if door == null:
		return {"point": Vector3.ZERO, "heading": 0.0}
	var drop: Dictionary = _BLDG.outside_drop(building, door)
	var point: Vector3 = drop["point"]
	return {"point": _shop_floor(point), "heading": float(drop["heading"])}


func _enter_house(slot: int) -> void:
	_locked = true
	var house := _DOORS.find_house(get_parent(), slot)
	var door := _DOORS.find_door(house if house != null else get_parent())
	if door == null and house != null:
		door = _DOORS.find_anchor(house)
	_DOORS.open(self, door)
	if house != null and door != null:
		var anchor := _DOORS.find_anchor(house)
		if anchor != null:
			var frame: Dictionary = _DOORS.enter_frame(house, anchor)
			await _line_up_at_frame(frame)
			await _walk_into_door(_into_door(frame))
		else:
			await _walk_into_door(_body.global_position)
	else:
		await _walk_into_door(_body.global_position)
	door_trip = "in"
	_VISIT.stay()
	ToonLoading.change_to(_PLACES.house_scene(slot))


func _leave_house() -> void:
	_locked = true
	var origin := _DOORS.find_origin(get_parent())
	_DOORS.open(self, _DOORS.find_door(get_parent()))
	await _line_up_at_origin(origin)
	await _walk_into_door(_interior_door_goal(origin))
	door_trip = "out"
	_VISIT.stay()
	ToonLoading.change_to(_PLACES.estate_scene(_VISIT.yard_seat()))


## DistributedDoor.avatarEnterDoorTrack. The Toon keeps the stride from lining up and goes
## straight through the doorway, and the circle closes on them as they do.
## hall_cam eases the camera to (0, -8, height) on the toon, the local enter shot.
func _walk_into_door(goal: Vector3, hall_cam := true) -> void:
	if _player == null or _body == null:
		await _fade_black()
		return
	_through_door = true
	var start := _body.global_position
	var flat := goal - start
	flat.y = 0.0
	var duration := clampf(flat.length() / _DOOR_PACE, 0.75, 1.2)
	var pace := flat.length() / duration
	var from_heading := _heading
	var to_heading := _heading
	if flat.length_squared() > 0.04:
		to_heading = rad_to_deg(atan2(-flat.x, -flat.z))
	_body.velocity = Vector3.ZERO
	var clock := 0.0
	var cover: ColorRect = null
	var cam_from := Vector3.ZERO
	var look_from := Vector3.ZERO
	var cam_height := 3.0
	if hall_cam and _camera != null:
		_door_cam = true
		cam_height = _npc_height(_player)
		cam_from = _into_avatar(_camera.global_position)
		look_from = _into_avatar(_camera.global_position - _camera.global_transform.basis.z * 8.0)
	while clock < duration:
		var delta := minf(get_process_delta_time(), 0.05)
		if delta <= 0.0:
			delta = 0.016
		clock += delta
		var along := clampf(clock / duration, 0.0, 1.0)
		var next := start.lerp(goal, along)
		next.y = start.y
		_body.global_position = next
		_turn_in_stride(from_heading, to_heading, along)
		_player.set_locomotion(pace, false, false, delta)
		if _remotes != null:
			_remotes.note(_heading, pace, false, false, false)
		# The iris follows this clock. A separate tween runs on real time, so a
		# hitch finishes it early and the scene change waits on a signal that
		# already fired. The screen stays black and the building never loads.
		if hall_cam and _door_cam and _camera != null:
			var blend := _ease_in_out(along)
			var local := cam_from.lerp(Vector3(0.0, -8.0, cam_height), blend)
			_camera.global_position = _from_avatar(local)
			var look := _from_avatar(look_from.lerp(Vector3(0.0, 0.0, cam_height), blend))
			if _camera.global_position.distance_squared_to(look) > 0.04:
				_camera.look_at(look, Vector3.UP)
		if along >= 0.4:
			if cover == null:
				cover = _blackout()
			_aim_iris(cover, _body.global_position + Vector3(0.0, cam_height * 0.6, 0.0))
			cover.color.a = clampf((along - 0.4) / 0.6, 0.0, 1.0)
		await get_tree().process_frame
	if hall_cam:
		_door_cam = false
	_through_door = false
	_player.set_locomotion(0.0, false, false, 0.0)
	if _remotes != null:
		_remotes.note(_heading, 0.0, false, false, false)
	if cover == null:
		cover = _blackout()
	cover.color.a = 1.0


## Turns over the first part of a walk, so nobody snaps round on the spot.
func _turn_in_stride(from_heading: float, to_heading: float, along: float) -> void:
	_heading = rad_to_deg(lerp_angle(deg_to_rad(from_heading), deg_to_rad(to_heading), smoothstep(0.0, 0.45, along)))
	_face(_player, _heading)


## Coming out of a door: it stands open, the Toon walks out toward the camera as the circle
## opens on them, and it shuts behind. Then the camera swings back round behind.
func _step_out() -> void:
	if _player == null or _body == null or _camera == null:
		_fade_in()
		return
	# A street has no solid ground until the curtain is ready to open, and the spots below need it.
	_through_door = true
	_body.velocity = Vector3.ZERO
	var home := _body.global_position
	var out := _forward(_heading)
	# Everyone else can see the Toon while this screen loads, so they wait in the doorway.
	_body.global_position = home - out * _STEP_OUT
	await _wait_for_curtain()
	if not is_inside_tree():
		return
	var low := _ground_under(home, 2.0, 6.0)
	if not is_nan(low):
		home.y = low + 0.05
	var door := _door_behind(home)
	home = _near_door(door, home, out)
	var start := home - out * _STEP_OUT
	if "out" in [_from_door, _shop_trip, _pet_trip, _kart_trip, _hall_trip, _lib_trip, _teller_trip, _hq_trip, _bldg_trip]:
		# They walk on to the sidewalk, clear of the scenery and of the Cogs on the road.
		var skip: Array[RID] = [_body.get_rid()]
		home = _SAFE_SPOT.beside(get_parent() as Node3D, home, _heading, skip)
	var kart := _kart_trip == "out"
	var swings: bool = _KART.stand_open(door) if kart else _BLDG.stand_open(door)
	_place_step(start, home)
	var tall := _npc_height(_player)
	var facing_us := _cam_view != _CAM_EYES
	if facing_us:
		_door_cam = true
		_place_exit_camera(home, out, tall)
	await _wait_for_curtain()
	if not is_inside_tree():
		return
	var cover := _blackout()
	# The safe spot can be further than the usual one. The legs keep the same pace.
	var far := start.distance_to(home)
	var duration := clampf(far / (_STEP_OUT / 0.8), 0.5, 1.6)
	var clock := 0.0
	var shut := false
	while clock < duration:
		var delta := clampf(get_process_delta_time(), 0.004, 0.05)
		clock += delta
		var along := clampf(clock / duration, 0.0, 1.0)
		_place_step(start.lerp(home, along), home)
		_player.set_locomotion(far / duration, false, false, delta)
		if _remotes != null:
			_remotes.note(_heading, far / duration, false, false, false)
		if is_instance_valid(cover):
			_aim_iris(cover, _body.global_position + Vector3(0.0, tall * 0.6, 0.0))
			cover.color.a = clampf(1.0 - along / 0.65, 0.0, 1.0)
		if along > 0.6 and not shut:
			shut = true
			if swings and kart:
				_KART.close(self, door)
			elif swings:
				_BLDG.close(self, door)
			else:
				_DOORS.play_close(self)
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if is_instance_valid(cover):
		cover.queue_free()
	_body.global_position = home
	_through_door = false
	_player.set_locomotion(0.0, false, false, 0.0)
	if _remotes != null:
		_remotes.note(_heading, 0.0, false, false, false)
	if facing_us:
		_door_cam = false
		_place_camera()
		_feel.recenter(158.0, 0.0)
		_place_camera()


## Some buildings leave a Toon far out past their steps, or right in the doorway. The walk
## always ends the same few feet in front of the door.
func _near_door(door: Node3D, home: Vector3, out: Vector3) -> Vector3:
	var leaf := _DOORS.leaf_of(door) if door != null else null
	if leaf == null:
		return home
	var gap := (home - leaf.global_position).dot(out)
	if gap > 3.5 and gap < 8.0:
		return home
	var spot := home + out * (_STEP_OUT + 1.2 - gap)
	var low := _ground_under(Vector3(spot.x, _DOORS.sill_of(door), spot.z), 1.6, 5.0)
	if is_nan(low):
		return home
	return Vector3(spot.x, low + 0.05, spot.z)


## Porches and steps are not flat, so the feet follow the ground.
func _place_step(point: Vector3, home: Vector3) -> void:
	var low := _ground_under(Vector3(point.x, home.y, point.z), 1.4, 2.5)
	point.y = home.y if is_nan(low) else low + 0.05
	_body.global_position = point
	_body.reset_physics_interpolation()


func _place_exit_camera(home: Vector3, out: Vector3, tall: float) -> void:
	var chest := home + Vector3(0.0, tall * 0.75, 0.0)
	var spot := chest + out.rotated(Vector3.UP, deg_to_rad(-22.0)) * 9.0 + Vector3(0.0, tall * 0.35, 0.0)
	var query := PhysicsRayQueryParameters3D.create(chest, spot)
	query.exclude = [_body.get_rid()]
	query.collide_with_areas = false
	var hit := _body.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		spot = chest.lerp(hit["position"], 0.88)
	_camera.global_position = spot
	_camera.look_at(chest - out * 1.5, Vector3.UP)


## The closest door to where the Toon will end up.
func _door_behind(home: Vector3) -> Node3D:
	if _PLACES.is_building_interior(_scene_path()) or _PLACES.is_house(_scene_path()):
		return _DOORS.find_door(get_parent())
	if _kart_trip == "out":
		var garage := _KART.find_building(get_parent())
		return _KART.find_exterior_door(garage, _KART.door_index) if garage != null else null
	if _bldg_trip == "out":
		var shop := _BLDG.door_left(home)
		if shop != null:
			return shop
	var found: Node3D = null
	var closest := 22.0
	for name_like: String in ["door_double_*", "door_0*", "*_Door*", "door_*_ur"]:
		for door: Node in get_parent().find_children(name_like, "Node3D", true, false):
			# Many doors keep their own spot at the middle of the building. The leaf is where the door is.
			var leaf := _DOORS.leaf_of(door as Node3D)
			if leaf == null:
				continue
			var away := leaf.global_position.distance_to(home)
			if away < closest:
				closest = away
				found = door as Node3D
	return found


## avatarEnqueueTrack. Stand on the right jamb, five units out, before the
## one-second walk through the door. Toon Hall does this in _enter_hall.
func _line_up_at_frame(frame: Dictionary) -> void:
	if _body == null or frame.is_empty():
		return
	var spot := _right_jamb(frame)
	spot.y = _body.global_position.y
	await _hall_stride(spot, _stride_time(spot), _frame_into_heading(frame))


func _line_up_at_origin(origin: Node3D) -> void:
	if _body == null or origin == null:
		return
	var spot := _origin_point(origin, 1.5, -3.6)
	spot.y = _body.global_position.y
	await _hall_stride(spot, _stride_time(spot), _origin_heading(origin, true))


func _right_jamb(frame: Dictionary) -> Vector3:
	var mouth: Vector3 = frame.get("mouth", _body.global_position)
	var outward: Vector3 = frame.get("outward", Vector3.ZERO)
	var side := _door_side(outward)
	return mouth + side * float(frame.get("side", 1.5)) + _flat_out(outward) * 3.6


func _frame_into_heading(frame: Dictionary) -> float:
	var outward := _flat_out(frame.get("outward", Vector3.ZERO))
	return rad_to_deg(atan2(outward.x, outward.z))


func _flat_out(outward: Vector3) -> Vector3:
	outward.y = 0.0
	if outward.length_squared() < 0.0001:
		return Vector3(0.0, 0.0, 1.0)
	return outward.normalized()


func _door_side(outward: Vector3) -> Vector3:
	var side := Vector3.UP.cross(_flat_out(outward))
	side.y = 0.0
	if side.length_squared() < 0.0001:
		return Vector3.RIGHT
	return side.normalized()


## doorX is 1.5 and the enter point sits two units through the doorway.
func _into_door(frame: Dictionary) -> Vector3:
	var mouth: Vector3 = frame.get("mouth", _body.global_position)
	var outward: Vector3 = frame.get("outward", Vector3.ZERO)
	var point := mouth - _flat_out(outward) * float(frame.get("deep", 2.0)) + _door_side(outward) * float(frame.get("side", 1.5))
	point.y = _body.global_position.y
	return point


func _interior_door_goal(origin: Node3D) -> Vector3:
	if origin == null or _body == null:
		return _body.global_position if _body != null else Vector3.ZERO
	var point := _DOORS.interior_enter_point(origin)
	point.y = _body.global_position.y
	return point


func _lift_blackout() -> void:
	var fade := _hud().get_node_or_null("TunnelFade") as ColorRect
	if fade == null:
		return
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 0.0, 0.25)


func _fade_black() -> void:
	var fade := _blackout()
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.45)
	await tween.finished


func _estate_drop() -> Dictionary:
	# Estate._teleportToHouse stands the toon at setPosHpr(house, 17, 3, 0, 125, 0, 0).
	var slot := 0
	var host := get_parent()
	if host != null and "estate_slot" in host:
		slot = clampi(int(host.get("estate_slot")), 0, 5)
	var house := _find_house(host, "esHouse_%d" % slot)
	var heading := _ESTATE_HEADING[slot] + 125.0
	if house == null:
		return {"point": _snap_drop(Vector3(23.875, 10.44, 13.052)), "heading": 7.52}
	var point := house.to_global(Vector3(17.0, 3.0, 0.0))
	return {"point": _snap_drop(point), "heading": heading}


func _find_house(node: Node, wanted: String) -> Node3D:
	if node == null:
		return null
	if str(node.name) == wanted and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _find_house(child, wanted)
		if found != null:
			return found
	return null


func _view_drop() -> Dictionary:
	var fly := get_parent().get_node_or_null("Camera") as Camera3D
	var point := Vector3(0.0, 0.35, 0.0)
	var heading := 0.0
	if fly == null:
		return {"point": point, "heading": heading}
	var look := -fly.global_basis.z
	look.y = 0.0
	if look.length_squared() > 0.0001:
		look = look.normalized()
		heading = rad_to_deg(atan2(-look.x, -look.z))
		point = fly.global_position + look * 8.0
	else:
		point = fly.global_position
	point.y = fly.global_position.y
	return {"point": _snap_drop(point), "heading": heading}


func _snap_drop(drop: Vector3) -> Vector3:
	var parent := get_parent() as Node3D
	if parent == null:
		return drop
	var world := parent.get_world_3d()
	if world == null:
		return drop
	# A roof above the authored height is not the floor. The central gazebo
	# drop points stand on its platform, and a ray from overhead hits the roof first.
	var ceiling := drop.y + 2.0
	var from := drop + Vector3(0.0, 30.0, 0.0)
	var to := drop + Vector3(0.0, -40.0, 0.0)
	var steps := 0
	while steps < 6:
		steps += 1
		var query := PhysicsRayQueryParameters3D.create(from, to)
		query.collision_mask &= ~_CAMERA_WALL.LAYER
		query.collide_with_areas = false
		var hit := world.direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return drop
		var landed: Vector3 = hit["position"]
		if landed.y <= ceiling:
			landed.y += 0.05
			return landed
		from = landed + Vector3(0.0, -0.15, 0.0)
		if from.y <= to.y:
			return drop
	return drop


func _spawn(underground: bool) -> void:
	var style := ToonRoster.selected_style()
	_body = CharacterBody3D.new()
	_body.name = "Player"
	_body.floor_snap_length = 0.6
	# Plaza stair faces run to about 54 degrees. Steeper than that stays a wall.
	_body.floor_max_angle = deg_to_rad(58.0)
	# A steep walkable face should not eat forward speed. GravityWalker keeps
	# the same pace and lets the floor ray take the height.
	_body.floor_constant_speed = true
	_body.floor_block_on_wall = false
	_body.safe_margin = 0.04
	_body.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	_body.up_direction = Vector3.UP
	# Where the ground stops over nothing, a toon meets a wall no one sees.
	_body.collision_mask |= _VOID_FENCES.LAYER
	_VOID_FENCES.place(get_parent(), get_parent().scene_file_path)
	var spot: Dictionary = _arrival_spot()
	var point: Vector3 = spot["point"]
	_heading = float(spot["heading"])
	_home = point
	_home_heading = _heading
	_body.position = point
	get_parent().add_child(_body)
	_player = ToonActor.new()
	_player.name = "Toon" if style == null else style.display_name()
	_body.add_child(_player)
	if style:
		_CLOSET.dress(style)
		_player.show_style(style)
		_player.wear_accessories(_CLOSET.accessory_ids())
	# The standing pose is only intact until the first step. Loading the clips
	# then is the hitch a moment after the hole closes, so load them now.
	_player.set_locomotion(0.0, false, false, 0.0)
	_player.set_meta("av", ToonRoster.avatar_id())
	_player.footsteps = true
	_player.paced = true
	_face(_player, _heading)
	_add_capsule()
	_camera = Camera3D.new()
	_camera.name = "ToonCamera"
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.fov = 52.0
	_camera.far = 4000.0
	_camera.current = true
	get_parent().add_child(_camera)
	_cache_eye_height()
	_add_world_tags(style)
	_remotes = RemoteToons.new()
	_remotes.name = "RemoteToons"
	add_child(_remotes)
	_remotes.bind(get_parent(), _body, _player, _nametags)
	_player.effect_grew.connect(_cache_eye_height)
	_tasks.effect_changed.connect(_show_effect.bind(true))
	_show_effect(false)
	var play := _LIQUID_PLAY.new()
	play.name = "LiquidPlay"
	add_child(play)
	play.bind(_player, _remotes.shown_toons)
	if underground:
		_player.visible = false


## DistributedCogHQDoorAI.requestExit sets the cog index when the lobby door
## opens. A finished Sellbot suit is the one they earned. The toon head rides
## the suit, and the card becomes SuitBaseNameWithLevel.
func wear_bossbot_suit() -> void:
	# putToonInCogSuit. The intro hides the toon and shows the Bossbot suit.
	if _cog_suit != null:
		return
	_wear_cog_suit(_bossbot_suit())


func wear_lawbot_suit() -> void:
	# putToonInCogSuit for the Chief Justice introduction.
	if _cog_suit != null:
		return
	var spec := _lawbot_suit()
	spec["dept"] = "l"
	_wear_cog_suit(spec)


func wear_cashbot_suit() -> void:
	# putToonInCogSuit for the Chief Financial Officer introduction.
	if _cog_suit != null:
		return
	var spec := _cashbot_suit()
	spec["dept"] = "m"
	_wear_cog_suit(spec)


func _cashbot_suit() -> Dictionary:
	var progress := DisguisePage.suit_progress(2)
	var cog_type := 0
	if DisguisePage.suit_complete(2):
		cog_type = clampi(int(progress.get("type", 0)), 0, _CASHBOT_SUITS.size() - 1)
	var spec: Dictionary = (_CASHBOT_SUITS[cog_type] as Dictionary).duplicate()
	spec["level"] = maxi(int(progress.get("level", 0)) + 1, 1)
	return spec


## A Protobot disguise, as crd_show.gd puts on the whole group.
static func protobot_suit(cog_type: int, level: int) -> Dictionary:
	var spec: Dictionary = (_PROTOBOT_SUITS[clampi(cog_type, 0, _PROTOBOT_SUITS.size() - 1)] as Dictionary).duplicate()
	spec["dept"] = "p"
	spec["level"] = maxi(level, 1)
	return spec


func _lawbot_suit() -> Dictionary:
	var progress := DisguisePage.suit_progress(1)
	var cog_type := 0
	if DisguisePage.suit_complete(1):
		cog_type = clampi(int(progress.get("type", 0)), 0, _LAWBOT_SUITS.size() - 1)
	var spec: Dictionary = (_LAWBOT_SUITS[cog_type] as Dictionary).duplicate()
	spec["level"] = maxi(int(progress.get("level", 0)) + 1, 1)
	return spec


func wear_waiter() -> void:
	# makeWaiter paints the Bossbot suit the toon has earned. A rental is a Flunky.
	if _cog_suit != null:
		clear_disguise()
	var spec := _bossbot_suit()
	spec["waiter"] = true
	_wear_cog_suit(spec)


func set_waiter_tray(carrying: bool) -> void:
	if _cog_suit != null and is_instance_valid(_cog_suit):
		_cog_suit.set_meta("tray", carrying)


func clear_disguise() -> void:
	if _cog_suit == null or not is_instance_valid(_cog_suit):
		_cog_suit = null
		return
	_WORN_SUIT.take_off(_cog_suit, _player)
	if _nametags != null and _player != null:
		_nametags.undress_suit(_player)
	if _remotes != null:
		_remotes.worn_suit = []
	_cog_suit = null
	_cache_eye_height()


func _bossbot_suit() -> Dictionary:
	var progress := DisguisePage.suit_progress(0)
	var cog_type := 0
	if DisguisePage.suit_complete(0):
		cog_type = clampi(int(progress.get("type", 0)), 0, _BOSSBOT_SUITS.size() - 1)
	var spec: Dictionary = (_BOSSBOT_SUITS[cog_type] as Dictionary).duplicate()
	spec["level"] = maxi(int(progress.get("level", 0)) + 1, 1)
	spec["dept"] = "c"
	return spec


## Every boss lobby does this at its door. A Toon who drops in through a hole climbs out of it
## first, because the hole is made for a Toon's own body. The event that lends suits can start or
## end while somebody is inside, so it keeps looking.
func _dress_for_lobby(by_hole: bool) -> void:
	var room := _scene_path()
	# The doors and Go To have already asked. This is for every other way in. Somebody who has just
	# connected again may not have heard yet that the event is on.
	for _try: int in 6:
		if _WORN_SUIT.kept_out(room) == "":
			break
		await get_tree().create_timer(0.5).timeout
		if not is_inside_tree():
			return
	turned_away = _WORN_SUIT.kept_out(room)
	if turned_away != "":
		_locked = true
		teleport_in = true
		ToonLoading.change_to(_WORN_SUIT.YARDS[_WORN_SUIT.lobby(room)])
		return
	while by_hole and _locked:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var arriving_now := true
	while is_inside_tree():
		var entitled := _WORN_SUIT.kept_out(room) == ""
		if not entitled:
			clear_disguise()
		elif _cog_suit == null and (arriving_now or not _locked):
			_wear_lobby_suit(_WORN_SUIT.lobby(room))
		arriving_now = false
		await get_tree().create_timer(1.0).timeout


## Outside the boss lobby they had no suit for.
func _say_turned_away() -> void:
	var why := turned_away
	turned_away = ""
	while _locked:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	show_popup(why)


func _wear_lobby_suit(dept: String) -> void:
	match dept:
		"s":
			_wear_sellbot_disguise()
		"m":
			wear_cashbot_suit()
		"l":
			wear_lawbot_suit()
		"c":
			wear_bossbot_suit()
		"p":
			var progress := DisguisePage.suit_progress(4)
			var cog_type := int(progress.get("type", 0)) if DisguisePage.suit_complete(4) else 0
			_wear_cog_suit(protobot_suit(cog_type, int(progress.get("level", 0)) + 1))


func _wear_sellbot_disguise() -> void:
	if _cog_suit != null or _player == null or _body == null:
		return
	var spec := _sellbot_disguise()
	spec["dept"] = "s"
	_wear_cog_suit(spec)


func _wear_cog_suit(spec: Dictionary) -> void:
	if _cog_suit != null or _player == null or _body == null:
		return
	var suit := _WORN_SUIT.put_on(_body, _player, spec)
	if suit == null:
		return
	_cog_suit = suit
	_cog_head = DisguisePage.cog_head()
	_WORN_HEAD.wear(suit, _cog_head)
	_shown_heading = _heading
	suit.position = Vector3.ZERO
	suit.rotation = Vector3(0.0, deg_to_rad(_heading), 0.0)
	suit.play_step(false, 0.0)
	# putOnSuit sets the avatar height to the suit. The camera sits on that.
	_cache_eye_height()
	if _nametags != null:
		_nametags.dress_suit(_player, _WORN_SUIT.card(_player, spec), float(spec["height"]) + 1.3, suit.find_child("joint_head", true, false) as Node3D)
	if _remotes != null and _WORN_SUIT.lobby(_scene_path()) != "":
		_remotes.worn_suit = [String(spec["dept"]), _WORN_SUIT.rank_of(spec), int(spec["level"])]
	_follow_disguise(0.0)


func _sellbot_disguise() -> Dictionary:
	var progress := DisguisePage.suit_progress(3)
	var cog_type := 0
	if DisguisePage.suit_complete(3):
		cog_type = clampi(int(progress.get("type", 0)), 0, _SELLBOT_SUITS.size() - 1)
	var spec: Dictionary = (_SELLBOT_SUITS[cog_type] as Dictionary).duplicate()
	spec["level"] = maxi(int(progress.get("level", 0)) + 1, 1)
	return spec


## The walk runs 60 times a second. Draw the toon and play its legs on every
## frame, on the way from the last step to this one.
func _glide(delta: float) -> void:
	if _player == null:
		return
	if not _feel.walking() or not _active or _locked or _battle_hold or _portaling or _filming or _squish_left > 0.0:
		if _gliding:
			_gliding = false
			_feel.settle()
			_player.position = Vector3.ZERO
		return
	_gliding = true
	_player.position = _feel.moved_behind()
	var the_facing := _shown_heading
	_face(_player, the_facing + _feel.faced_behind())
	_shown_heading = the_facing
	_player.set_locomotion(_gait_speed, _gait_turning, _gait_jumping, delta)


func _follow_disguise(delta: float) -> void:
	if _cog_suit == null or not is_instance_valid(_cog_suit) or _body == null or _player == null:
		return
	if _locked:
		var host := get_parent()
		var show := host.find_child("VpShow", true, false) if host != null else null
		if show != null and show.has_method("holds_camera") and bool(show.call("holds_camera")):
			return
	# The suit rides the body. look_at was flipping it against the walk cycle.
	_cog_suit.position = _player.position
	_cog_suit.rotation = Vector3(0.0, deg_to_rad(_shown_heading + _feel.faced_behind()), 0.0)
	if _cog_head != DisguisePage.cog_head():
		_cog_head = not _cog_head
		_WORN_HEAD.wear(_cog_suit, _cog_head)
	var stepping := absf(_player.gait_speed) > 0.5 or _player.gait_turning
	_cog_suit.play_step(stepping, delta)


## MapPage teleports throw the hole, then jump in. The scene changes when the
## track finishes, and the next place plays the jump back out.
func teleport_to_hood(hood: int, remember := true) -> void:
	if _is_sad():
		return
	if not await _play_teleport_out():
		return
	portal_in = true
	teleport_in = true
	keep_last_hood = not remember
	if remember and _tasks != null:
		_tasks.note_hood(hood)
	ToonLoading.change_to(_PLACES.scene_for(hood))


## Throws the hole, then runs `ready` to say which entrance the toon comes out of.
## It waits until the toon has left, so a trip that is refused changes nothing.
func teleport_by(path: String, hood: int, the_ready: Callable) -> void:
	if _is_sad():
		return
	if not await _play_teleport_out():
		return
	the_ready.call()
	if _tasks != null:
		_tasks.note_hood(hood)
	ToonLoading.change_to(path)


## Go To. The hole opens beside the friend. An empty path means they are in this same place.
## `the_ready` runs once the Toon is through, just before the place changes.
func teleport_to_friend(path: String, point: Vector3, heading: float, the_ready: Callable) -> void:
	if not await _play_teleport_out():
		return
	if path == "":
		# Out of a Cog building and onto its own street.
		var building := get_parent().get_node_or_null("CogBuilding")
		if building != null and bool(building.call("inside")):
			_player.visible = false
			building.call("walk_out")
			await get_tree().process_frame
			await get_tree().process_frame
			if not is_inside_tree():
				return
		var beside := _beside(_friend_now(point), heading)
		_player.visible = false
		place_at(beside["point"], float(beside["heading"]))
		await _portal_in()
		_locked = false
		_place_camera()
		return
	portal_in = true
	teleport_in = true
	ToonSocial.visit_on = true
	ToonSocial.visit_beside = true
	ToonSocial.visit_scene = path
	ToonSocial.visit_point = point
	ToonSocial.visit_heading = heading
	the_ready.call()
	ToonLoading.change_to(path)


## The ground is not solid on the first frames of a new place, so wait for it. A friend who
## is somewhere with no ground at all leaves the Toon at the usual way in.
func _settle_visit(point: Vector3, heading: float) -> void:
	_locked = true
	for frame in 150:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		# The list of battles comes from the server a moment after the street does.
		var battle := get_parent().get_node_or_null("StreetFight")
		if frame < 120 and battle != null and not bool(battle.call("knows_fights")):
			continue
		if not is_nan(_ground_under(point, 2.5, 30.0)):
			var beside := _beside(_friend_now(point), heading)
			place_at(beside["point"], float(beside["heading"]))
			return
	var usual := _arrival_spot()
	place_at(usual["point"], float(usual["heading"]))


## Where the friend is by the time the hole opens, if they are still in this place.
func _friend_now(point: Vector3) -> Vector3:
	var there := ToonSocial.lookup(ToonSocial.visit_av)
	if there.is_empty() or int(there.get("district", -1)) != ToonNet.district_id():
		return point
	if String(there.get("place", "")) != _VISIT.place_key(_scene_path()):
		return point
	# A friend on the Cog Nation train may be high up in the air. Wait for them on the next platform.
	var train := get_parent().get_node_or_null("CogTrain")
	if train != null and String(there.get("anim", "")).begins_with("ride-"):
		var platform: Vector3 = train.call("platform_for", String(there["anim"]))
		if platform != Vector3.INF:
			return platform
	var now := Vector3(float(there.get("x", 0.0)), float(there.get("y", 0.0)), float(there.get("z", 0.0)))
	return point if is_nan(_ground_under(now, 2.5, 30.0)) else now


## An open spot next to a Toon, facing them, with ground under it and no wall between.
## When there is none, right where they stand is always safe.
func _beside(point: Vector3, heading: float) -> Dictionary:
	var own := _ground_under(point, 2.5, 30.0)
	if is_nan(own):
		return {"point": point, "heading": heading}
	var middle := Vector3(point.x, own, point.z)
	var battle := get_parent().get_node_or_null("StreetFight")
	var fight: Vector3 = battle.call("fight_by", point) if battle != null else Vector3.INF
	if fight != Vector3.INF:
		return _beside_fight(battle, fight)
	var space := _body.get_world_3d().direct_space_state
	var room := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.9
	room.shape = ball
	room.collision_mask &= ~_CAMERA_WALL.LAYER
	room.exclude = [_body.get_rid()]
	for reach: float in [3.0, 2.0]:
		for around: float in [90.0, -90.0, 135.0, -135.0, 180.0, 45.0, -45.0, 0.0]:
			var way := _forward(heading + around)
			var spot := middle + way * reach
			var look := PhysicsRayQueryParameters3D.create(middle + Vector3(0.0, 1.5, 0.0), spot + way + Vector3(0.0, 1.5, 0.0))
			look.collision_mask &= ~_CAMERA_WALL.LAYER
			look.exclude = [_body.get_rid()]
			if not space.intersect_ray(look).is_empty():
				continue
			var low := _ground_under(spot, 1.2, 1.2)
			if is_nan(low):
				continue
			spot.y = low + 0.05
			room.transform = Transform3D(Basis.IDENTITY, spot + Vector3(0.0, 1.7, 0.0))
			if space.intersect_shape(room, 1).is_empty():
				return {"point": spot, "heading": rad_to_deg(atan2(way.x, way.z))}
	return {"point": middle + Vector3(0.0, 0.05, 0.0), "heading": heading}


## The height of the ground there, or NAN.
## A friend in a battle. The hole opens clear of the fight, facing it, so this Toon can
## watch or walk over to help. A battle takes in anyone who bumps into it.
func _beside_fight(battle: Node, fight: Vector3) -> Dictionary:
	var world := _body.get_world_3d()
	var room := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 1.2
	room.shape = ball
	room.collision_mask &= ~_CAMERA_WALL.LAYER
	room.exclude = [_body.get_rid()]
	for reach: float in [24.0, 28.0, 33.0, 39.0]:
		for step in 24:
			var way := _forward(step * 15.0)
			var spot := fight + way * reach
			var low := _ground_under(spot, 4.0, 4.0)
			if is_nan(low):
				continue
			spot.y = low + 0.05
			if battle.call("fight_by", spot, 3.0) != Vector3.INF:
				continue
			if Nametags.wall_between(world, fight + Vector3(0.0, 3.0, 0.0), spot + Vector3(0.0, 3.0, 0.0)):
				continue
			room.transform = Transform3D(Basis.IDENTITY, spot + Vector3(0.0, 2.0, 0.0))
			if world.direct_space_state.intersect_shape(room, 1).is_empty():
				return {"point": spot, "heading": rad_to_deg(atan2(-way.x, -way.z))}
	# No room anywhere near. The usual way in is always clear.
	var usual := _arrival_spot()
	return {"point": usual["point"], "heading": float(usual["heading"])}


func _ground_under(point: Vector3, above: float, below: float) -> float:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3(0.0, above, 0.0), point - Vector3(0.0, below, 0.0))
	query.collision_mask &= ~_CAMERA_WALL.LAYER
	query.exclude = [_body.get_rid()]
	query.collide_with_areas = false
	var hit := _body.get_world_3d().direct_space_state.intersect_ray(query)
	return NAN if hit.is_empty() else (hit["position"] as Vector3).y


func teleport_to_scene(path: String, point: Vector3, heading: float, hood: int) -> void:
	if _is_sad():
		return
	if not await _play_teleport_out():
		return
	portal_in = true
	teleport_in = true
	ToonSocial.visit_on = true
	ToonSocial.visit_scene = path
	ToonSocial.visit_point = point
	ToonSocial.visit_heading = heading
	if _tasks != null:
		_tasks.note_hood(hood)
	ToonLoading.change_to(path)


## The Teleport button on a ToonTask. The jellybeans are paid as the hole is
## thrown, and given back if the Toon could not leave.
## The last Cog of a building is beaten. The toon jumps into the hole here and out of
## it at the other end. The caller changes the place.
func leave_by_hole() -> void:
	for _frame: int in 180:
		if not battle_busy():
			break
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if await _play_teleport_out():
		_player.visible = false
		portal_in = true


func teleport_to_task(trip: Dictionary) -> void:
	if _is_sad() or _portaling:
		return
	var cost := int(trip.get("cost", 0))
	if not _BEANS.take_beans(cost):
		return
	if not await _play_teleport_out():
		_BEANS.add_beans(cost)
		return
	portal_in = true
	teleport_in = true
	task_trip = trip
	if _tasks != null:
		_tasks.note_hood(int(trip["hood"]))
	ToonLoading.change_to(String(trip["scene"]))


## Lands on the sidewalk, facing the door. The Toon is still hidden here.
func _stand_at_task(trip: Dictionary) -> void:
	_locked = true
	# The street is solid once the curtain is ready to open.
	await _wait_for_curtain()
	if not is_inside_tree():
		return
	var kind := String(trip.get("kind", ""))
	var drop := {}
	if kind == "hall":
		drop = _hall_outside_drop()
	elif kind == "library":
		drop = _library_outside_drop()
	elif kind == "bank":
		drop = _teller_outside_drop()
	elif kind == "hq" and _scene_path() == _PLACES.HIDEOUT:
		return
	elif kind == "hq":
		_HQ.door_index = 0
		drop = _hq_outside_drop()
	else:
		_BLDG.zone = int(trip.get("zone", 0))
		drop = _building_outside_drop()
	var point: Vector3 = drop["point"]
	if point == Vector3.ZERO:
		return
	place_at(point, float(drop["heading"]))
	# These two measure the front wall over a few frames, then stand clear of it.
	if kind == "hall":
		await _settle_hall_exit()
	elif kind == "library":
		await _settle_library_exit()
	elif kind == "bank":
		await _settle_teller_exit()
	else:
		await _step_aside()
	if _body != null:
		place_at(_body.global_position, wrapf(_heading + 180.0, -180.0, 180.0))


func facing() -> float:
	return _heading


func place_at(point: Vector3, heading: float) -> void:
	if _body == null:
		return
	_body.velocity = Vector3.ZERO
	_body.global_position = point
	_heading = heading
	_home = _body.global_position
	_home_heading = heading
	if _player != null:
		_face(_player, heading)


## DeathForceAcknowledge. The laff meter sits on the left of the card at 0.
func _death_ack(text := _DEATH_ACK) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 80
	_hud().add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.4)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var frame := TextureRect.new()
	frame.texture = _DIALOG
	frame.modulate = Color(1, 1, 0.75, 1)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)
	var message := Label.new()
	message.text = text
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(message)
	var button := TextureButton.new()
	button.texture_normal = _OK_UP
	button.texture_pressed = _OK_DOWN
	button.texture_hover = _OK_HOVER
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	ToonGui.button_sounds(button)
	root.add_child(button)
	var meter := LaffMeter.new()
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := ToonRoster.selected_style()
	if style == null:
		style = ToonStyle.new()
	meter.setup(style)
	var maximum := 1 if _loadout == null else _loadout.max_hp
	meter.set_hp(0, maximum)
	root.add_child(meter)
	var view := get_viewport().get_visible_rect().size
	ToonGui.place(frame, view, 0.0, 0.05, 2.2, 1.25)
	var px := maxi(int(round(0.055 * view.y * 0.5)), 1)
	ToonGui.style_label(message, Color(0.08, 0.08, 0.08), px, Color(0, 0, 0, 0), 0)
	ToonGui.place(message, view, 0.12, 0.12, 1.45, 0.7)
	ToonGui.place(button, view, 0.0, -0.38, 0.13, 0.13)
	var monkey := style.species() == "p"
	# The card is wider than the original, so the meter sits farther out, clear of the words.
	var meter_x := -0.80 if monkey else -0.82
	var meter_px := view.y * (0.085 if monkey else 0.1)
	meter.place(Vector2(view.x * 0.5 + meter_x * view.y * 0.5, view.y * 0.5 - 0.1 * view.y * 0.5), meter_px)
	await button.pressed
	if is_instance_valid(layer):
		layer.queue_free()
## Here the next screen is Pick a Toon.
func quit_to_chooser() -> void:
	if not await _play_teleport_out():
		return
	ToonLoading.change_to(_PICK_SCENE)


## The hole, for a Toon whose player is closing the game. False when this is no place for it,
## and then the game closes right away.
func quit_by_hole() -> bool:
	if _battle_hold or _filming or _bank_open or _is_sad():
		return false
	# Something else is moving the Toon, like a door.
	if _locked and (_book == null or not _book.is_open()):
		return false
	return await _play_teleport_out()


func _play_teleport_out() -> bool:
	if _portaling or not _active or _player == null or _body == null:
		return false
	if _book != null:
		_book.close()
	_locked = true
	_filming = true
	_portaling = true
	_FEATS.note("hole")
	# The hole is made for a Toon's own body, so a lobby's Cog suit comes off first.
	clear_disguise()
	_body.velocity = Vector3.ZERO
	_player.set_look_enabled(false)
	_show_shadow(false)
	# One of Clarabelle's wackiest does everything itself.
	var act := _ACTS.start(_player, true)
	var portal: Node3D = act
	if act == null:
		portal = _make_portal()
		var hand := _find(_player, "def_joint_right_hold")
		if hand == null:
			_player.add_child(portal)
		else:
			hand.add_child(portal)
		portal.transform = Transform3D.IDENTITY
		portal.call("pose_at", 0.0)
	var sounded := act != null
	var dropped := act != null
	var elapsed := 0.0
	var view := _hold_view()
	view["far"] = 1.75 if act == null else 2.5
	_pick_side(view)
	var size := _player.scale
	var cover: ColorRect = null
	while elapsed < _OUT_TIME:
		if _remotes != null:
			_remotes.note_clip(_heading, "teleport", elapsed)
		_portal_view(view, smoothstep(0.0, 1.1, elapsed))
		if elapsed > 3.0:
			if cover == null:
				cover = _blackout()
			_aim_iris(cover, act.focus() if act != null else _player.to_global(Vector3(0.0, 1.2, 0.6)))
			cover.color.a = clampf((elapsed - 3.0) / (_OUT_TIME - 3.0), 0.0, 1.0)
		if act != null:
			act.go(elapsed)
		else:
			_player.scale = size * _PORTAL.dive_shape(elapsed)
			_player.set_hole_clip(true, _player.global_position.y)
			_player.pose_action("teleport", elapsed)
			portal.call("pose_at", elapsed)
		if elapsed >= _SOUND_AT and not sounded:
			sounded = true
			_play_teleport_sound()
		if elapsed >= _DROP_AT and not dropped:
			dropped = true
			# reparentTo keeps the local transform, so the hole leaves the hand
			# and sits on the toon. The portal clip then opens where the jump lands.
			portal.reparent(_player, false)
			portal.transform = Transform3D.IDENTITY
		_place_camera()
		await get_tree().process_frame
		if not is_inside_tree():
			_cam_view = int(view["view"])
			return false
		elapsed += get_process_delta_time()
	if act != null:
		act.finish()
	elif is_instance_valid(portal):
		portal.queue_free()
	_player.set_hole_clip(false, 0.0)
	_player.scale = size
	_portal_view(view, 0.0)
	_cam_view = int(view["view"])
	if cover != null:
		cover.color.a = 1.0
	_open_again_later()
	return true


## A trip that is turned down at the last moment would leave the screen black.
func _open_again_later() -> void:
	await get_tree().create_timer(2.5).timeout
	if is_inside_tree() and not (get_node_or_null("/root/ToonLoadingScreen") as CanvasLayer).visible:
		_lift_blackout()


func _hold_view() -> Dictionary:
	var view := {"yaw": _cam_yaw, "pitch": _cam_pitch, "distance": _cam_distance, "view": _cam_view}
	# Looking through the Toon's eyes would miss the whole thing.
	if _cam_view == _CAM_EYES:
		_cam_view = 0
	return view


## The camera swings out to the side and back, far enough to see the hole on the ground.
func _portal_view(view: Dictionary, blend: float) -> void:
	_cam_yaw = lerpf(float(view["yaw"]), float(view.get("side", 38.0)), blend)
	_cam_pitch = lerpf(float(view["pitch"]), 17.0, blend)
	_cam_distance = lerpf(float(view["distance"]), maxf(float(view["distance"]), float(view.get("far", 1.75))), blend)


## Which side the camera swings out to, and how far: where the least is in front of the Toon. Walls
## stop the camera, but trees and signs do not, and one of those could hide everything.
func _pick_side(view: Dictionary) -> void:
	var seat := _CAM_VIEWS[_cam_view]
	var grown := _eye_height / 3.0
	var spot := Vector3(seat.x * grown, seat.y * grown, seat.z)
	var pitch := deg_to_rad(17.0) + atan2(spot.z, Vector2(spot.x, spot.y).length())
	var target := _player.global_position + Vector3(0.0, _eye_height, 0.0)
	var far := float(view.get("far", 1.75))
	var least := INF
	for near: float in [1.0, 0.7, 0.45]:
		for side: float in [38.0, -38.0]:
			var ahead := _forward(_heading + side + rad_to_deg(atan2(spot.x, -spot.y)))
			var out := (Vector3.UP * sin(pitch) - ahead * cos(pitch)) * spot.length() * far * near
			var room := minf(_open_way(target, out) / out.length(), 1.0)
			var bad := float(_things_between(target, target + out * room)) + (1.0 - room * near)
			if bad < least - 0.01:
				least = bad
				view["side"] = side
				view["far"] = far * near


## How many things hide a Toon from over there. What is around the Toon, or as big as the ground, doesn't count.
func _things_between(target: Vector3, eye: Vector3) -> int:
	var found := {}
	for low: float in [0.0, 0.6]:
		for id: int in RenderingServer.instances_cull_ray(eye, target - Vector3(0.0, _eye_height * low, 0.0), _body.get_world_3d().scenario):
			var thing := instance_from_id(id) as GeometryInstance3D
			if thing == null or not thing.is_visible_in_tree() or _player.is_ancestor_of(thing):
				continue
			var box := thing.global_transform * thing.get_aabb()
			if not box.has_point(target) and maxf(box.size.x, box.size.z) < 40.0:
				found[id] = true
	return found.size()


func _portal_in() -> void:
	if _player == null or _body == null:
		return
	_portaling = true
	_filming = true
	_locked = true
	_player.visible = false
	_player.set_look_enabled(false)
	_show_shadow(false)
	var view := _hold_view()
	var act := _ACTS.start(_player, false)
	if act != null:
		view["far"] = 2.5
	_pick_side(view)
	var size := _player.scale
	_portal_view(view, 1.0)
	_feel.snap_camera()
	_place_camera()
	await _wait_for_curtain()
	if not is_inside_tree():
		_cam_view = int(view["view"])
		return
	var cover := _blackout()
	if _remotes != null:
		_remotes.note_clip(_heading, "arrival", 0.0)
	var portal: Node3D = act
	if act == null:
		_player.pose_action("teleport", _player.action_length("teleport"))
		portal = _make_portal()
		_body.add_child(portal)
		portal.global_transform = _player.global_transform
		portal.global_position = _player.to_global(Vector3(0.0, -2.4, 0.0))
		portal.call("pose_at", _OUT_TIME)
	var leap := _player.action_length("leap")
	var total := _IN_OPEN + _IN_HOLD + _IN_OPEN
	if leap > _JUMP_FROM:
		total = maxf(total, _IN_OPEN + (leap - _JUMP_FROM))
	if act != null:
		total = _ACTS.BACK
	var elapsed := 0.0
	var shown := false
	while elapsed < total:
		if _remotes != null:
			_remotes.note_clip(_heading, "arrival", elapsed)
		_portal_view(view, 1.0 - smoothstep(total - 0.7, total, elapsed))
		if is_instance_valid(cover):
			_aim_iris(cover, act.focus() if act != null else _player.to_global(Vector3(0.0, 0.0, 1.5)))
			cover.color.a = clampf(1.0 - elapsed / 0.4, 0.0, 1.0)
		if act != null:
			act.go(elapsed)
		else:
			portal.call("pose_at", _arrival_hole_time(elapsed))
		if act == null and elapsed >= _IN_OPEN and not shown:
			shown = true
			_player.visible = true
		if shown:
			_player.pose_action("leap", _JUMP_FROM + (elapsed - _IN_OPEN))
			_player.scale = size * _PORTAL.pop_shape(elapsed - _IN_OPEN)
		_place_camera()
		await get_tree().process_frame
		if not is_inside_tree():
			_cam_view = int(view["view"])
			return
		elapsed += get_process_delta_time()
	if act != null:
		act.finish()
	elif is_instance_valid(portal):
		portal.queue_free()
	if is_instance_valid(cover):
		cover.queue_free()
	_player.scale = size
	_portal_view(view, 0.0)
	_cam_view = int(view["view"])
	_player.end_action("leap")
	_player.end_action("teleport")
	_player.visible = true
	_player.set_look_enabled(true)
	_show_shadow(true)
	_face(_player, _heading)
	if _remotes != null:
		_remotes.note(_heading, 0.0, false, false, false)
	_portaling = false
	_filming = false
	_cache_eye_height()


func _arrival_hole_time(elapsed: float) -> float:
	if elapsed < _IN_OPEN:
		return lerpf(_OUT_TIME, 3.1, elapsed / _IN_OPEN)
	if elapsed < _IN_OPEN + _IN_HOLD:
		return 3.1
	var shut := clampf((elapsed - _IN_OPEN - _IN_HOLD) / _IN_OPEN, 0.0, 1.0)
	return lerpf(3.1, _OUT_TIME, shut)


func _make_portal() -> Node3D:
	var portal: Node3D = _PORTAL.new() as Node3D
	portal.name = "TeleportPortal"
	portal.call("setup", _PORTAL.worn_by(_player))
	return portal


func _play_teleport_sound() -> void:
	var stream := load(_TELEPORT_SFX) as AudioStream
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _show_shadow(shown: bool) -> void:
	if _player != null:
		_player.show_shadow(shown)


func _fade_in() -> void:
	var fade := _blackout()
	fade.color.a = 1.0
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.finished.connect(fade.queue_free)


## Black until the loading screen has gone, so nothing plays behind it.
func _wait_for_curtain() -> void:
	_blackout().color.a = 1.0
	var loading := get_node_or_null("/root/ToonLoadingScreen") as CanvasLayer
	var give_up := Time.get_ticks_msec() + 5000
	while loading != null and is_instance_valid(loading) and loading.visible and Time.get_ticks_msec() < give_up:
		await get_tree().process_frame
		if not is_inside_tree():
			return


## The circle closes on this spot in the world.
func _aim_iris(cover: ColorRect, point: Vector3) -> void:
	var paint := cover.material as ShaderMaterial
	if paint == null or _camera == null or _camera.is_position_behind(point):
		return
	var view := get_viewport().get_visible_rect().size
	var at := _camera.unproject_position(point) / view
	paint.set_shader_parameter("at", at.clamp(Vector2(0.1, 0.1), Vector2(0.9, 0.9)))


func _ready_hud() -> void:
	_offer_gift.call_deferred()
	_loadout = ToonLoadout.for_selected()
	# Read this before the claim. A stored row can arrive without the journal's
	# reward list, and the laff those tasks already paid still has to land.
	var owed := _quest_laff()
	# Apply the district copy before either corner control is built. Doing it
	# between them left the book showing a journal the claim had already erased.
	ToonNet.claim_toon()
	if _loadout != null:
		_loadout.begin_cap()
	if _loadout != null and _loadout.max_hp < mini(owed, _loadout.most_laff()):
		_loadout.set_hp(owed, owed)
		_loadout.save()
	_raise_limits()
	_meter = LaffMeter.new()
	_meter.name = "LaffMeter"
	var style := ToonRoster.selected_style()
	if style:
		_meter.setup(style)
	else:
		_meter.setup(ToonStyle.new())
	_meter.follow(_loadout)
	_hud().add_child(_meter)
	_dock_laff()
	_hud().add_child(preload("res://scenes/quests/boost_hud.gd").new())
	var tracker = _TASK_TRACKER.new()
	tracker.name = "TaskTracker"
	_hud().add_child(tracker)
	tracker.setup(_tasks)
	var view_port := get_viewport()
	if view_port != null and not view_port.size_changed.is_connected(_dock_laff):
		view_port.size_changed.connect(_dock_laff)
	_book = ShtickerBook.new()
	_book.name = "ShtickerBook"
	_hud().add_child(_book)
	_book.setup(_tasks, _loadout)
	# The open book covers the street map. The map stays above the laff meter.
	_book.z_index = 20
	var street_zone := _BLDG.street_zone(_scene_path())
	if street_zone == 0 and _scene_path().ends_with("toontown_central.tscn"):
		street_zone = 2000
	# These have a map like any street, but no Toon shops.
	if street_zone == 0 and _scene_path().ends_with("pipeline_pass.tscn"):
		street_zone = 20100
	elif street_zone == 0 and _scene_path().ends_with("red_tape_row.tscn"):
		street_zone = 20200
	elif street_zone == 0 and _scene_path().ends_with("cog_city.tscn"):
		street_zone = 20400
	if street_zone != 0:
		# Loaded by path so the street script and the map script do not preload each other.
		var map_script := load("res://scenes/quests/quest_map.gd") as GDScript
		if map_script != null:
			_map = map_script.new() as Control
			_map.name = "QuestMap"
			_hud().add_child(_map)
			if not bool(_map.call("setup", _tasks, street_zone)):
				_map.queue_free()
				_map = null
	else:
		# A Cog facility has a map of its own rooms.
		var rooms_script := load("res://scenes/cog_hq/facility_map.gd") as GDScript
		if rooms_script != null and bool(rooms_script.call("fits", _scene_path())):
			_map = rooms_script.new() as Control
			_map.name = "QuestMap"
			_hud().add_child(_map)
			_map.call("setup", _scene_path())
	var chat := SpeedChat.new()
	chat.name = "SpeedChat"
	_hud().add_child(chat)
	chat.setup(_tasks)
	chat.phrase_said.connect(_on_phrase)
	var friends := FriendsList.new()
	friends.name = "FriendsList"
	_hud().add_child(friends)
	_hud().add_child((load("res://scenes/chat/unite_button.gd") as GDScript).new() as Control)
	var menu := (load("res://scenes/gui/toon_menu.gd") as GDScript).new() as Control
	menu.set("toon", self)
	_hud().add_child(menu)
	var avatar_panel := (load("res://scenes/toons/toon_avatar_panel.gd") as GDScript).new() as Control
	avatar_panel.name = "ToonAvatarPanel"
	_hud().add_child(avatar_panel)


func local_toon() -> ToonActor:
	return _player


## In a place with high spots over its own ground, a long drop still ends on that ground. See city_place.gd.
func _lands_below() -> bool:
	if not get_parent().has_meta("long_drops"):
		return false
	var feet := _body.global_position
	var query := PhysicsRayQueryParameters3D.create(feet, feet + Vector3.DOWN * 130.0)
	query.collision_mask &= ~_CAMERA_WALL.LAYER
	query.exclude = [_body.get_rid()]
	return not _body.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _leave_water() -> void:
	if _player != null and not _player.has_meta("party_fly"):
		_player.set_swimming(false)


func _fall_gravity() -> float:
	if _player != null and _player.under_water():
		return GRAVITY
	if _PLACES.is_estate(_scene_path()) and (_HOLIDAYS.running(29) or _HOLIDAYS.running(116) or (_tasks != null and _tasks.silly_day())):
		return _APRIL_GRAVITY
	return GRAVITY


## The big flower in the Daisy Gardens maze takes a toon standing on it along.
## Only the place changes. Turning the view as well makes people dizzy.
func _ride_flower() -> void:
	if _body == null or not _body.is_on_floor():
		return
	var flower := get_parent().get_node_or_null("DaisyFlower")
	if flower == null:
		return
	for index: int in _body.get_slide_collision_count():
		if bool(flower.call("is_petals", _body.get_slide_collision(index).get_collider())):
			_body.global_position += flower.call("carried", _body.global_position) as Vector3
			return


## Auto-Run goes on until a key for walking is pressed, or something stops the Toon. The key
## that was already down when it began has to be let go first.
func _mind_auto_run(back_held: bool) -> void:
	if not _KEYS.auto_run:
		return
	var pushing := _KEYS.held("forward")
	if back_held or (pushing and _auto_fresh) or _group_hold or _player.holding_book() or MagicWords.detached_camera():
		_KEYS.auto_run = false
	elif not pushing:
		_auto_fresh = true


func _walk(delta: float) -> void:
	if _player == null or _body == null:
		return
	_feel.begin()
	var back_held := _KEYS.held("back")
	_mind_auto_run(back_held)
	var forward_held := _KEYS.ahead()
	var left_held := _KEYS.held("left")
	var right_held := _KEYS.held("right")
	var aim_held := _KEYS.aim_held()
	# The book clips replace walking until the toon closes it.
	if _player != null and (_player.holding_book() or _player.holding_emote()):
		forward_held = false
		back_held = false
		left_held = false
		right_held = false
	# Right-click turns the side keys into a full run across the camera.
	if MagicWords.detached_camera() or _group_hold:
		forward_held = false
		back_held = false
		left_held = false
		right_held = false
	var strafe := 0.0
	if aim_held and not forward_held and not back_held:
		if left_held:
			strafe += 1.0
		if right_held:
			strafe -= 1.0
	var turn := 0.0
	if strafe == 0.0:
		if left_held:
			turn += _KEYS.amount("left")
		if right_held:
			turn -= _KEYS.amount("right")
	# A side key with forward or back walks on the slant and leaves the camera
	# where it is. Letting go of forward or back goes back to turning.
	var slant := 0.0
	if strafe == 0.0 and forward_held != back_held and left_held != right_held and _UI_SETTINGS.diagonal_on():
		if _KEYS.pressed("left" if left_held else "right"):
			slant = _feel.slant(1.0 if left_held else -1.0, forward_held)
			turn = 0.0
	_heading += _feel.turn(turn * TURN_SPEED, delta)
	var speed := 0.0
	var turning := turn != 0.0
	var running := forward_held and not back_held
	var reversing := back_held and not forward_held
	# A right-click orbit made while standing is the new forward or back.
	# Adopt it on the first step, without waiting for another drag.
	if (running and not _running) or (reversing and not _reversing):
		_adopt_right_aim()
	_running = running
	_reversing = reversing
	var move_heading := _heading
	var side_step := 0.0
	if strafe != 0.0:
		side_step = _cam_yaw + 90.0 * strafe
		move_heading = _heading + side_step
		speed = FORWARD_SPEED
	elif running:
		speed = FORWARD_SPEED
	elif reversing:
		speed = -REVERSE_SPEED
	if slant != 0.0:
		side_step = slant
		move_heading = _heading + slant
	speed *= 1.0 if _KEYS.auto_run else lerpf(STICK_CREEP, 1.0, _KEYS.stride())
	if speed > 0.0 and _UI_SETTINGS.run_on() and not _is_sad():
		speed *= RUN_BOOST
	if speed > 0.0 and not _is_sad():
		speed *= _KNOW.run_speed()
	speed *= MagicWords.run_scale()
	var forward := _forward(move_heading)
	var on_floor := _body.is_on_floor()
	var swim_top := _player.swim_top() if _cog_suit == null and not MagicWords.noclip() else INF
	var swimming := swim_top < INF
	if not swimming:
		_swim.out()
		# Wading is a little slower the deeper it gets.
		speed *= 1.0 - 0.2 * clampf(_LIQUID_PLAY.depth_at(_body.global_position) / 3.5, 0.0, 1.0)
	var wanted := Vector2(forward.x, forward.z) * speed
	var ground := _swim.glide(wanted, Vector2(_body.velocity.x, _body.velocity.z), delta) if swimming else _feel.move(wanted, on_floor, delta)
	if _remotes != null and not swimming and not MagicWords.ghosting():
		ground = _remotes.mind_others(_body.global_position, ground, delta)
	_body.velocity.x = ground.x
	_body.velocity.z = ground.y
	if on_floor and not swimming and speed != 0.0:
		var went := _body.get_real_velocity()
		_FEATS.ran(minf(Vector2(went.x, went.z).length(), ground.length()) * delta)
	var jumped := false
	var impact := _body.velocity.y
	if on_floor:
		if _jump_lock > 0.0:
			_jump_lock = maxf(_jump_lock - delta, 0.0)
	var may_jump := _cog_suit == null and not _is_sad() and not _player.holding_book() and not _group_hold
	var hop := _feel.wants_jump(_KEYS.held("jump"), may_jump, on_floor, _jump_lock > 0.0, _jumping, delta)
	if swimming:
		var free := not _player.holding_book() and not _group_hold
		_body.velocity.y = _swim.rise(_body.global_position.y, swim_top, _body.velocity.y, free and _KEYS.held("jump"), free and _KEYS.held("dive"), on_floor, delta)
		jumped = _body.velocity.y > 0.0
		_jumping = false
	elif hop:
		_body.velocity.y = JUMP_FORCE
		_FEATS.note("jump")
		jumped = true
		_jumping = true
	elif on_floor and _body.has_meta("spring") and may_jump:
		# The trampoline on an estate.
		_body.velocity.y = float(_body.get_meta("spring"))
		jumped = true
		_jumping = true
	elif on_floor:
		_body.velocity.y = -2.0
		_jumping = false
	else:
		_body.velocity.y -= _fall_gravity() * delta
		impact = _body.velocity.y
	if on_floor and _body.has_meta("spring"):
		_body.remove_meta("spring")
	if not jumped and (on_floor or (_body.is_on_wall() and _body.velocity.y <= 1.0)):
		_raise_onto_step()
	_body.floor_snap_length = 0.0 if _body.velocity.y > 0.0 else 0.6
	_body.move_and_slide()
	_catch_dock()
	if _body.is_on_floor():
		_ground_y = _body.global_position.y
	# The pond bed sits lower than a high spawn. Standing there, or jumping
	# in the water, is not a fall out of the world. Only a real drop with no
	# floor sends the toon home.
	var fallen := (not swimming or swim_top - _body.position.y > 24.0) and _body.position.y < _home.y - 8.0 and not _body.is_on_floor() and not MagicWords.noclip()
	if fallen:
		_void_time += delta
	else:
		_void_time = 0.0
	if _void_time > 0.85 and not _lands_below():
		_void_time = 0.0
		_body.velocity = Vector3.ZERO
		_body.position = _home
		_heading = _home_heading
		_feel.stop()
		_jumping = false
	elif not on_floor and _body.is_on_floor() and not jumped:
		_jumping = false
		if impact < HARD_LAND:
			_player.hard_land()
			_jump_lock = HARD_LOCK
		elif impact < -5.0:
			_jump_lock = JUMP_LOCK
			_player.soft_land()
	_face(_player, _heading + _feel.face(side_step, delta))
	_player.set_sad(_is_sad())
	_player.set_swimming(_player.under_water())
	_player.lean_flat(turn, speed)
	_gait_speed = speed
	_gait_turning = turning
	_gait_jumping = _jumping or jumped
	if _remotes != null:
		_remotes.note(_heading + side_step, speed, turning, _jumping or jumped, not _player.visible)


func _place_mailbox() -> void:
	if not _PLACES.is_estate(_scene_path()):
		return
	for seat in _VISIT.SEATS:
		var house := _find_house(get_parent(), "esHouse_%d" % seat)
		if house != null and _VISIT.lived_in(seat):
			_stand_mailbox(house, seat)


func _stand_mailbox(house: Node3D, seat: int) -> void:
	var box = _MAILBOX.new()
	box.name = "Mailbox"
	box.seat = seat
	house.add_child(box)
	# phase_5.5 mailboxHouse sits at house-local (19, -4, 0), heading 90. The
	# house keeps its own Z-up numbers and the mailbox model stands along Y,
	# so it is stood up first and turned after.
	box.position = Vector3(19.0, -4.0, 0.0)
	box.basis = Basis(Vector3(0.0, 0.0, 1.0), PI * 0.5) * Basis(Vector3(1.0, 0.0, 0.0), PI * 0.5)
	box.build()
	box.global_position = _snap_drop(box.global_position)
	_mail_boxes.append(box)


func _try_mailbox() -> void:
	_mail_box = null
	for box in _mail_boxes:
		if _body != null and is_instance_valid(box) and _body.global_position.distance_to(box.global_position) <= 4.0:
			_mail_box = box
	if _mail_box == null or not is_instance_valid(_mail_box) or _body == null:
		_mail_ready = true
		return
	if _body.global_position.distance_to(_mail_box.global_position) > 4.0:
		_mail_ready = true
		return
	if not _mail_ready or _locked or _is_sad():
		return
	if _book != null and _book.is_open():
		_mail_ready = false
		return
	_mail_ready = false
	if not _VISIT.mine(_mail_box.seat):
		_GUEST.notice(self, "Sorry, this is not your mailbox.")
		return
	_locked = true
	_body.velocity = Vector3.ZERO
	if _player != null:
		_player.set_locomotion(0.0, false, false, 0.016)
	_mail_box.open_screen(_hud())
	await _mail_box.done
	if not is_inside_tree():
		return
	_refresh_from_closet()
	_locked = false


## Shows what the closet says the Toon has on, after something else changed it.
func refresh_clothes() -> void:
	_refresh_from_closet()


func _refresh_from_closet() -> void:
	var style := ToonRoster.selected_style()
	if style != null and _player != null:
		_player.change_clothes(style, _CLOSET.accessory_ids())
	var host := get_tree().root
	for node in host.find_children("*", "SpeedChat", true, false):
		if node.has_method("apply_catalog"):
			node.call("apply_catalog")


func _start_hq_movie(actor: Node3D, choice: bool) -> void:
	# setupAvatars. Both turn to face, then the camera eases into the officer's frame.
	if actor != null and _hq_actor != actor:
		_hq_actor = actor
		_hq_face = actor.basis
	if actor != null and _body != null:
		var at_player := _body.global_position - actor.global_position
		at_player.y = 0.0
		if at_player.length_squared() > 0.0001:
			_face(actor, _heading_toward(at_player))
	_locked = true
	if _body != null:
		_body.velocity = Vector3.ZERO
	if _player != null:
		_player.set_locomotion(0.0, false, false, 0.016)
	_begin_quest_shot(actor, choice)


func _end_hq_movie() -> void:
	if _hq_actor != null and is_instance_valid(_hq_actor):
		_hq_actor.basis = _hq_face
	_hq_actor = null
	_quest_npc = null
	_quest_cam_on = false
	_locked = false


func _begin_quest_shot(actor: Node3D, choice: bool) -> void:
	if actor == null:
		return
	_quest_npc = actor
	_quest_choice = choice
	_quest_room = -1.0
	_quest_cam_age = 0.0
	_quest_cam_on = false
	# setupAvatars turns the toon to face the officer before either camera.
	if _player != null and _body != null:
		var toward := actor.global_position - _body.global_position
		toward.y = 0.0
		if toward.length_squared() > 0.0001:
			_heading = _heading_toward(toward)
			_face(_player, _heading)


func _aim_quest_camera(delta: float) -> void:
	if _camera == null or _quest_npc == null or not is_instance_valid(_quest_npc):
		return
	if not _quest_cam_on:
		_quest_cam_from = _camera.global_position
		_quest_cam_look = _camera.global_position - _camera.global_basis.z
		_quest_cam_on = true
	_quest_cam_age += delta
	var along := clampf(_quest_cam_age, 0.0, 1.0)
	var the_ease := 1.0 - pow(1.0 - along, 2.0)
	var height := _npc_height(_quest_npc)
	# setupCamera. Choice stands at (5, 9) with HPR (155, -2, 0). Talk uses (-5, 9) and (-150, -2, 0).
	# Those look back along the officer's forward, so the toon in front of them stays in frame.
	var forward := _clerk_forward(_quest_npc)
	var right := forward.cross(Vector3.UP)
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	var side := 5.0 if _quest_choice else -5.0
	var eyes := _quest_npc.global_position + Vector3.UP * (height - 0.5)
	if _quest_room < 0.0:
		_quest_room = _quest_space(eyes, right * side + forward * 9.0)
	var dest := eyes + (right * side + forward * 9.0) * _quest_room
	var look_local := Vector3(-0.422361, -0.905756, -0.034899) if _quest_choice else Vector3(0.499695, -0.865498, -0.034899)
	var focus := dest + right * look_local.x + forward * look_local.y + Vector3.UP * look_local.z
	var where := _quest_cam_from.lerp(dest, the_ease)
	var look_at := _quest_cam_look.lerp(focus, the_ease)
	_camera.global_position = where
	if where.distance_squared_to(look_at) > 0.04:
		_camera.look_at(look_at, Vector3.UP)


## How much of the way out to the camera's spot is open. Some shops are smaller than others.
func _quest_space(eyes: Vector3, out: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(eyes, eyes + out * 1.08)
	query.collision_mask = 1
	query.collide_with_areas = false
	var skip: Array[RID] = [_body.get_rid()]
	var talker := _quest_npc.get_parent() as CollisionObject3D
	if talker != null:
		skip.append(talker.get_rid())
	query.exclude = skip
	var hit := _body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return 1.0
	return clampf((eyes.distance_to(hit["position"] as Vector3) - 0.8) / out.length(), 0.55, 1.0)


func _npc_height(actor: Node3D) -> float:
	if actor.has_method("clamped_height"):
		return float(actor.call("clamped_height"))
	return 3.0


func _place_camera() -> void:
	if _camera == null or _player == null:
		return
	# LocalAvatar camera 0 sits at the clamped toon height and 3 heights
	# behind, looking level. A drag rides that same sphere, so the default
	# view grows with a tall toon and stays put for a short one.
	var feet := _player.global_position
	var now := Time.get_ticks_usec()
	var was_placed := _cam_tick
	var step := clampf(float(now - _cam_tick) / 1000000.0, 0.0, 0.1)
	_cam_tick = now
	if step >= 0.1 and _cam_tip != 0 and now - was_placed > 500000:
		# A battle or a screen had the camera. It comes back to the normal view.
		_end_tip()
	# The toon glides between physics steps, so the camera can ease on every
	# drawn frame and the toon, the camera and the name card move together.
	if is_nan(_cam_feet_y) or absf(feet.y - _cam_feet_y) > 4.0:
		# A teleport, a new place or a long fall: no easing.
		_cam_feet_y = feet.y
		_cam_room = 1.0
	else:
		_cam_feet_y = lerpf(_cam_feet_y, feet.y, 1.0 - exp(-12.0 * step))
	feet.y = _cam_feet_y + _swim.camera_lift(step)
	var zoom := _feel.zoom(_cam_distance)
	var orbit := _heading + _feel.turned_behind() + _cam_yaw + _feel.glide_yaw
	var forward := _forward(orbit)
	var target := feet + Vector3(0.0, _eye_height, 0.0)
	_cam_follow_frame = Engine.get_process_frames()
	if _cam_view == _CAM_EYES:
		_look_through_eyes(target, forward)
		_tip_through_eyes(step)
		return
	var seat := _CAM_VIEWS[_cam_view]
	var grown := _eye_height / 3.0
	var spot := Vector3(seat.x * grown, seat.y * grown, seat.z)
	var flat := Vector2(spot.x, spot.y).length()
	# A seat off to one side or in front swings the same orbit around.
	forward = _forward(orbit + rad_to_deg(atan2(spot.x, -spot.y)))
	var distance := spot.length() * zoom
	var pitch := clampf(deg_to_rad(_cam_pitch + _feel.glide_pitch) + atan2(spot.z, flat), deg_to_rad(_CAM_PITCH_MIN), deg_to_rad(80.0))
	var horizontal := distance * cos(pitch)
	_camera.global_position = target - forward * horizontal + Vector3(0.0, distance * sin(pitch), 0.0)
	_rise_over_maze(target, forward)
	_keep_camera_inside(target, step)
	if _camera.global_position.distance_squared_to(target) > 0.04:
		_camera.look_at(target, Vector3.UP)
	_tip_camera(target, step)


## LocalAvatar.clearPageUpDown, which the original ran as soon as the avatar moved.
func _tip_ends_by_walking() -> void:
	if _cam_tip != 0 and (_KEYS.ahead() or _KEYS.held("back") or _KEYS.held("left") or _KEYS.held("right")):
		_cam_tip = 0


## LocalAvatar.pageUp and pageDown. Either key again, or walking off, ends the look.
## Both see a little wider, as they did.
func _tip_camera(target: Vector3, step: float) -> void:
	_tip_ends_by_walking()
	# Up to a firework show is a long way, so it takes its time and nobody gets dizzy.
	_tip_up = move_toward(_tip_up, 1.0 if _cam_tip == 1 else 0.0, step / (1.2 if is_instance_valid(_show_seen) else 0.6))
	_tip_down = move_toward(_tip_down, 1.0 if _cam_tip == -1 else 0.0, step / 0.6)
	var most := maxf(_tip_up, _tip_down)
	if most <= 0.0:
		if _tip_wide:
			_tip_wide = false
			_camera.fov = 52.0
		return
	_tip_wide = true
	var show := _FIREWORKS.playing(get_parent())
	if _cam_tip == 1 and show != _show_seen:
		_show_seen = show
		if show != null:
			_find_show_seat(show, target)
	elif _tip_up <= 0.0:
		_show_seen = null
	var watching := is_instance_valid(_show_seen)
	_camera.fov = lerpf(52.0, _show_fov if watching and _tip_up > 0.0 else 70.0, smoothstep(0.0, 1.0, most))
	if _tip_up > 0.0 and watching:
		_tip_toward(_show_seat, (_show_seen.call("heart") as Vector3) - _show_seat, _tip_up)
	elif _tip_up > 0.0:
		var ahead := -_camera.global_basis.z
		ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
		# Low behind the toon, so their head shows at the bottom and the sky fills the rest.
		var back := -ahead * 8.0 - Vector3.UP * _eye_height * 0.3
		var room := _open_way(target, back)
		if room < back.length():
			back = back.normalized() * maxf(room - 0.7, 0.8)
		_tip_toward(target + back, ahead * cos(0.7) + Vector3.UP * sin(0.7), _tip_up)
	if _tip_down > 0.0:
		var flat := -_camera.global_basis.z
		flat = Vector3(flat.x, 0.0, flat.z).normalized()
		var over := Vector3.UP * 13.0 - flat * 6.0
		var free := _open_way(target, over)
		if free < over.length():
			over = over.normalized() * maxf(free - 0.7, 1.5)
		_tip_toward(target + over, flat * 2.0 - over, _tip_down)


## The lowest spot over the toon with a clear view of the whole show. It rises past roofs
## and treetops only as far as it has to, and backs away when the show is too close to fit.
func _find_show_seat(show: Node3D, target: Vector3) -> void:
	var heart := show.call("heart") as Vector3
	var flat := Vector3(heart.x - target.x, 0.0, heart.z - target.z)
	var ahead := flat.normalized() if flat.length() > 1.0 else Vector3.FORWARD
	var away := maxf(flat.length() + 9.0, _SHOW_NEAR * show.scale.x)
	var reach := _SHOW_WIDE * show.scale.x
	var side := ahead.cross(Vector3.UP)
	var spots := PackedVector3Array()
	for across: float in [-0.8, -0.4, 0.0, 0.4, 0.8]:
		for up: float in [-0.34, 0.0, 0.4]:
			spots.append(heart + side * reach * across + Vector3.UP * reach * up)
	var things := _view_blockers(target, heart, reach)
	var space := _body.get_world_3d().direct_space_state
	var best := -INF
	for height: float in [2.0, 7.0, 13.0, 20.0, 28.0, 38.0, 50.0, 64.0, 80.0]:
		var seat := Vector3(heart.x, target.y + height, heart.z) - ahead * away
		var blocked := 0.0
		for spot: Vector3 in spots:
			var query := PhysicsRayQueryParameters3D.create(seat, spot, 1)
			query.hit_from_inside = true
			if not space.intersect_ray(query).is_empty():
				blocked += 1.0
				continue
			for box: AABB in things:
				if box.intersects_segment(seat, spot):
					blocked += 0.7
					break
		var worth := -blocked - height * 0.012
		if worth > best:
			best = worth
			_show_seat = seat
		if blocked <= 0.0:
			break
	_show_fov = clampf(rad_to_deg(2.0 * atan(reach / _show_seat.distance_to(heart))), 34.0, 78.0)


## Trees, signs and towers near the way to the show. Many can be walked through, so the
## physics alone would miss them. Hills and whole neighborhoods are too big to be boxes.
func _view_blockers(target: Vector3, heart: Vector3, reach: float) -> Array[AABB]:
	var found: Array[AABB] = []
	var middle := (target + heart) * 0.5
	var range_out := target.distance_to(heart) * 0.5 + reach
	for node: Node in get_parent().find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree() or _body.is_ancestor_of(mesh) or _show_seen.is_ancestor_of(mesh):
			continue
		var box := mesh.global_transform * mesh.get_aabb()
		var longest := maxf(maxf(box.size.x, box.size.y), box.size.z)
		if longest < 5.0 or longest > 90.0 or box.size.y < 3.0 or box.get_center().distance_to(middle) > range_out:
			continue
		found.append(box)
	return found


func _tip_toward(seat: Vector3, way: Vector3, share: float) -> void:
	var ease_in := smoothstep(0.0, 1.0, share)
	var turned := Basis.looking_at(way, Vector3.UP).get_rotation_quaternion()
	var was := _camera.global_basis.orthonormalized().get_rotation_quaternion()
	_camera.global_transform = Transform3D(Basis(was.slerp(turned, ease_in)), _camera.global_position.lerp(seat, ease_in))


## The Test Chamber's maze is seen from above, or the walls would fill the picture.
func _rise_over_maze(target: Vector3, forward: Vector3) -> void:
	var host := get_parent()
	if host == null or host.name != &"ProtobotChamber":
		return
	var up := float(host.get_node("Geometry").call("maze_view", -target.z))
	if up > 0.0:
		var seat := target - forward * 13.0 + Vector3(0.0, 17.0, 0.0)
		# The walls over the two doorways are 4 units thick, and only as far as this.
		var ends: Vector2 = host.get_node("Geometry").call("maze_ends")
		seat.z = clampf(seat.z, ends.x, ends.y)
		_camera.global_position = _camera.global_position.lerp(seat, up)


## The VP's cage hangs right by a wall. A toon throwing pies from there has it
## at their back, and the camera ended up inside it, looking at nothing. A toon
## who has just come in has the front door at their back in the same way.
func _keep_camera_inside(target: Vector3, step: float) -> void:
	var host := get_parent()
	if host == null or _body == null:
		return
	var in_yard: bool = _PLACES.is_estate(host.scene_file_path)
	if host.name != &"SellbotVp" and host.name != &"ProtobotLobby" and host.name != &"ProtobotBlueprint" and host.name != &"ProtobotWorks" and host.name != &"ProtobotChamber" and host.name != &"ProtobotConcept" and not in_yard and not _PLACES.is_house(host.scene_file_path):
		_step_off_walls(target, step)
		return
	var query := PhysicsRayQueryParameters3D.create(target, _camera.global_position)
	var skip: Array[RID] = [_body.get_rid()]
	if host.name == &"ProtobotChamber":
		var maze := host.get_node("Geometry").call("camera_skips") as CollisionObject3D
		if maze != null:
			skip.append(maze.get_rid())
	query.exclude = skip
	query.collision_mask = 1
	query.collide_with_areas = false
	var hit := _body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	# Out in the yard only the house counts. A tree or a flower bed passing
	# behind the toon should not tug the camera.
	if in_yard and not _part_of_house(hit["collider"] as Node):
		return
	var out := _camera.global_position - target
	var room := maxf(target.distance_to(hit["position"] as Vector3) - 0.6, 1.0)
	_camera.global_position = target + out.normalized() * minf(room, out.length())


## A toon can arrive, or back up, with a fence or a building right behind them. The
## camera used to end up on the other side of it. It comes closer at once, and
## eases back out when there is room again.
func _step_off_walls(target: Vector3, step: float) -> void:
	var out := _camera.global_position - target
	var far := out.length()
	if far < 1.5:
		return
	var aside := out.cross(Vector3.UP).normalized() * 1.2
	var open := _open_way(target, out)
	# A lamp or a post only gets in the way of the middle. Passing one should not tug the camera.
	if open < far and _open_way(target, out + aside) >= far and _open_way(target, out - aside) >= far:
		open = far
	var room := 1.0 if open >= far else clampf((open - 0.7) / far, 1.6 / far, 1.0)
	_cam_room = room if room < _cam_room else lerpf(_cam_room, room, 1.0 - exp(-5.0 * step))
	if _cam_room < 0.999:
		# Up close it looks over the toon's head instead of into the back of it.
		var over := clampf(1.0 - far * _cam_room / 6.0, 0.0, 1.0) * 1.6
		_camera.global_position = target + out * _cam_room + Vector3.UP * over


## How far it is to the first solid thing that way. Toons, Cogs and areas don't count.
func _open_way(from: Vector3, way: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(from, from + way, 1, [_body.get_rid()])
	var space := _body.get_world_3d().direct_space_state
	var door := _CAMERA_WALL.reach(space, from, way)
	var hit := space.intersect_ray(query)
	if hit.is_empty() or not hit["collider"] is StaticBody3D:
		return door
	return minf(from.distance_to(hit["position"] as Vector3), door)


func _part_of_house(node: Node) -> bool:
	while node != null:
		if String(node.name).begins_with("esHouse_"):
			return true
		node = node.get_parent()
	return false


func _look_through_eyes(eyes: Vector3, forward: Vector3) -> void:
	var tilt := deg_to_rad(_cam_pitch + _feel.glide_pitch)
	_camera.global_position = eyes + forward * _CAM_VIEWS[_CAM_EYES].y
	_camera.look_at(_camera.global_position + forward * cos(tilt) - Vector3(0.0, sin(tilt), 0.0), Vector3.UP)
	_camera.cull_mask &= ~_SELF_LAYER
	# A hat or a gag picked up since then has to go too.
	_self_tick -= 1
	if not _self_hidden or _self_tick <= 0:
		_self_hidden = true
		_self_tick = 20
		_move_self(_body, true)


## From behind the toon's own eyes there is nowhere to move, so only the view tips.
func _tip_through_eyes(step: float) -> void:
	_tip_ends_by_walking()
	_tip_up = move_toward(_tip_up, 1.0 if _cam_tip == 1 else 0.0, step / 0.6)
	_tip_down = move_toward(_tip_down, 1.0 if _cam_tip == -1 else 0.0, step / 0.6)
	var ahead := -_camera.global_basis.z
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	var show := _FIREWORKS.playing(get_parent())
	if show != null and _tip_up > 0.0:
		var there := (show.call("heart") as Vector3) - _camera.global_position
		ahead = Vector3(there.x, 0.0, there.z).normalized()
	if _tip_up > 0.0:
		_tip_toward(_camera.global_position, ahead * 0.8 + Vector3.UP * 0.6, _tip_up)
	if _tip_down > 0.0:
		_tip_toward(_camera.global_position, ahead * 0.6 - Vector3.UP * 0.8, _tip_down)


## Everyone else still sees the toon. Only this camera stops drawing it, and
## only while it is behind the toon's eyes, so battles and movies show it.
func _show_self() -> void:
	if not _self_hidden or _camera == null:
		return
	_camera.cull_mask |= _SELF_LAYER
	if _cam_view != _CAM_EYES:
		_self_hidden = false
		_move_self(_body, false)


func _move_self(node: Node, hidden: bool) -> void:
	if node == null:
		return
	if node is VisualInstance3D:
		var visual := node as VisualInstance3D
		if hidden and visual.layers != _SELF_LAYER:
			visual.set_meta("seen_layers", visual.layers)
			visual.layers = _SELF_LAYER
		elif not hidden and visual.layers == _SELF_LAYER:
			visual.layers = int(visual.get_meta("seen_layers", 1))
			visual.remove_meta("seen_layers")
	for child in node.get_children():
		_move_self(child, hidden)


## Straight back to the normal view, without the glide.
func _end_tip() -> void:
	_cam_tip = 0
	_tip_up = 0.0
	_tip_down = 0.0
	_show_seen = null
	if _tip_wide and _camera != null:
		_camera.fov = 52.0
	_tip_wide = false


func _set_cam_view(index: int) -> void:
	_cam_view = posmod(index, _CAM_VIEWS.size())
	_end_tip()
	_feel.snap_camera()
	_cam_yaw = 0.0
	_right_yaw = 0.0
	_cam_pitch = _CAM_PITCH_HOME
	_cam_distance = 1.0


func _tilt_camera(amount: float) -> void:
	if _cam_tip != 0:
		# It can't be seen up there, and would be a surprise once the view comes back.
		return
	if _cam_view == _CAM_EYES:
		_cam_pitch = clampf(_cam_pitch + amount, -_CAM_EYES_PITCH, _CAM_EYES_PITCH)
	else:
		_cam_pitch = clampf(_cam_pitch + amount, _CAM_PITCH_MIN, _CAM_PITCH_MAX)


func _stick_look(delta: float) -> void:
	var look := _KEYS.look_eased()
	if look.length_squared() < 0.0001:
		return
	var yaw := -look.x * 110.0 * delta
	_tilt_camera(look.y * 70.0 * delta)
	var steering := _KEYS.ahead() or _KEYS.held("back")
	if _KEYS.aim_held() and steering:
		if not _cam_steering:
			_heading += _cam_yaw
			_feel.heading_jumped(_cam_yaw)
			_cam_yaw = 0.0
			_cam_steering = true
		_heading += yaw
		_right_yaw = 0.0
	else:
		_cam_steering = false
		_cam_yaw += yaw
		if _KEYS.aim_held():
			_right_yaw += yaw


## The street map and the gags and tasks that are held up lie over the middle of the screen.
## A drag that starts on one, or passes under it, still turns the camera.
func _input(event: InputEvent) -> void:
	if not (event is InputEventMouse) or not _active or _casting or _through_door:
		return
	if _cam_dragging:
		if event is InputEventMouseMotion:
			_steer_camera(event)
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and not event.is_pressed():
			_steer_camera(event)
		return
	if event is InputEventMouseButton and event.is_pressed() and _over_sheet(event as InputEventMouseButton):
		_steer_camera(event)
		get_viewport().set_input_as_handled()


func _over_sheet(event: InputEventMouseButton) -> bool:
	var under := get_viewport().gui_get_hovered_control()
	if under == null or under is BaseButton and event.button_index == MOUSE_BUTTON_LEFT:
		return false
	if _map != null and _map.is_ancestor_of(under):
		return true
	# With the ToonTasks held open, a click on one of them is for tracking it.
	if event.button_index == MOUSE_BUTTON_LEFT and under.has_signal("track_pressed"):
		return false
	return _book != null and bool(_book.call("peeking")) and _book.is_ancestor_of(under)


func _steer_camera(event: InputEvent) -> void:
	if _locked or _filming or _portaling or _bank_open or _battle_hold or (_book != null and _book.is_open()):
		_release_camera_mouse(true)
		return
	if event is InputEventJoypadButton:
		var pad := event as InputEventJoypadButton
		if pad.pressed and pad.button_index == JOY_BUTTON_RIGHT_STICK:
			_cam_tip = 0
			_feel.recenter(_cam_yaw, _cam_pitch - _CAM_PITCH_HOME)
			_cam_yaw = 0.0
			_right_yaw = 0.0
			_cam_pitch = _CAM_PITCH_HOME
			_cam_distance = 1.0
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		var drag := button.button_index == MOUSE_BUTTON_LEFT or button.button_index == MOUSE_BUTTON_RIGHT
		if drag and button.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_cam_dragging = true
		elif drag:
			_release_camera_mouse()
		if not button.pressed:
			return
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_distance = maxf(_CAM_DIST_MIN, _cam_distance - 0.14)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_distance = minf(_CAM_DIST_MAX, _cam_distance + 0.14)
		elif button.button_index == MOUSE_BUTTON_MIDDLE:
			_cam_tip = 0
			_feel.recenter(_cam_yaw, _cam_pitch - _CAM_PITCH_HOME)
			_cam_yaw = 0.0
			_right_yaw = 0.0
			_cam_pitch = _CAM_PITCH_HOME
			_cam_distance = 1.0
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var left := (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		var right := (motion.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0
		if not left and not right:
			return
		var drag := _KEYS.drag(motion.screen_relative)
		var yaw := -drag.x * 0.18
		# Down looks down. The camera climbs the sphere and stays aimed at the toon.
		_tilt_camera(drag.y * 0.1)
		var steering := _KEYS.ahead() or _KEYS.held("back")
		if right and steering:
			# Forward and back keep the camera behind the toon and follow the drag.
			if not _cam_steering:
				_heading += _cam_yaw
				_feel.heading_jumped(_cam_yaw)
				_cam_yaw = 0.0
				_cam_steering = true
			_heading += yaw
			_right_yaw = 0.0
		else:
			_cam_steering = false
			_cam_yaw += yaw
			if right:
				_right_yaw += yaw


func _adopt_right_aim() -> void:
	if absf(_right_yaw) < 0.01:
		return
	_heading += _right_yaw
	_feel.heading_jumped(_right_yaw)
	_cam_yaw -= _right_yaw
	_right_yaw = 0.0


func _release_camera_mouse(force := false) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if not force and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		return
	_cam_dragging = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _shown_camera() -> Camera3D:
	# The introduction watches through its own camera. Name cards have to
	# unproject with that view, or they drift off the heads as it moves.
	var shown := get_viewport().get_camera_3d()
	if shown != null:
		return shown
	return _camera


func _place_nametag() -> void:
	var shown := _shown_camera()
	if _nametags == null or shown == null:
		return
	_nametags.camera = shown
	_nametags.place()
	# These cards sit still at the edges of the screen, so they can wait their turn.
	if _margins != null and Time.get_ticks_msec() >= _margins_at:
		_margins_at = Time.get_ticks_msec() + 66
		_margins.set("arrows", not _battle_hold)
		_tag_doodles()
		var people: Array = _nametags.cards()
		var host := get_parent()
		if host != null:
			var suits := host.get_node_or_null("StreetSuits")
			if suits != null:
				var board := suits.get_node_or_null("Nametags")
				if board != null and board.has_method("cards"):
					var extra: Variant = board.call("cards")
					if extra is Array:
						people.append_array(extra)
		_margins.call("place", shown, host, people)


## The local toon, plus any clerk already standing in this area.
func _add_world_tags(style: ToonStyle) -> void:
	_nametags = Nametags.new()
	_nametags.name = "Nametags"
	add_child(_nametags)
	_nametags.camera = _camera
	_nametags.layer = Nametags.under(_hud())
	_margins = _MARGINS.new()
	_margins.name = "MarginTags"
	add_child(_margins)
	_margins.call("setup", Nametags.under(_hud()))
	_margins.connect("picked", _nametags.click_toon)
	_nametags.occlude = _name_blocked
	var spoken := "Toon" if style == null else style.display_name()
	_player.set_meta("my_tag", true)
	_nametags.add(_player, spoken, "player")
	_tag_neighbors()


## A building hides the name of a Toon who lives here. Other players' names still show.
func _name_blocked(actor: Node3D, point: Vector3) -> bool:
	if actor == _player or int(actor.get_meta("av", 0)) > 0:
		return false
	var shown := _shown_camera()
	return shown != null and not shown.is_position_behind(point) and Nametags.behind_wall(actor, point, shown)


## Every Toon standing in this area gets a name. The gag sellers and the Resistance
## arrive after the first look, so this runs again once they are in place.
func _tag_neighbors() -> void:
	var host := get_parent()
	if host == null or _nametags == null:
		return
	for node in host.find_children("*", "ToonActor", true, false):
		var actor := node as ToonActor
		if actor == null or actor == _player or is_ancestor_of(actor) or _nametags.has_tag(actor):
			continue
		_nametags.add(actor, ToonActor.name_of(actor), "npc")


## A Doodle comes and goes with its Toon, so this looks again and again.
func _tag_doodles() -> void:
	var host := get_parent()
	for node: Node in get_tree().get_nodes_in_group("doodles"):
		var doodle := node as Node3D
		if doodle == null or bool(doodle.get("tagged")) or not doodle.visible or host == null or not host.is_ancestor_of(doodle):
			continue
		var called := String(doodle.call("pet_title"))
		if called.is_empty():
			continue
		doodle.set_meta("nametag_lift", 2.6 * doodle.global_basis.get_scale().y)
		_nametags.add(doodle, called, "pet")
		doodle.call("carry_tag")


func _place_line(delta: float) -> void:
	_line_left = maxf(_line_left - delta, 0.0)
	var talking := _line != null and _line_left > 0.0 and not (_book != null and _book.is_open())
	# This Toon's words take the place of its name, like everyone else's.
	if _player != null:
		_player.set_meta("hush", talking)
	_place_nametag()
	_place_clerk_line(delta)
	var shown := _shown_camera()
	if _line == null or shown == null or _player == null:
		return
	if not talking or not _player.visible:
		_line.visible = false
		return
	var point := _player.global_position + Vector3(0.0, 3.6, 0.0)
	var head := _find(_player, "def_head")
	if head:
		point = head.global_position + Vector3(0.0, 0.7, 0.0)
	if shown.is_position_behind(point):
		_line.visible = false
		return
	_line.visible = true
	_line.reset_size()
	var screen := shown.unproject_position(point)
	ToonGui.seat_bubble(_line, screen, _camera.get_viewport().get_visible_rect())


func _add_capsule() -> void:
	var height := 3.0
	var head := _find(_player, "def_head")
	if head:
		height = maxf(head.global_position.y - _body.global_position.y + 0.5, 2.4)
	var shape := CapsuleShape3D.new()
	shape.radius = BODY_RADIUS
	shape.height = maxf(height, shape.radius * 2.0 + 0.2)
	var collision := CollisionShape3D.new()
	collision.name = "BodyCapsule"
	collision.shape = shape
	collision.position = Vector3(0.0, shape.height * 0.5, 0.0)
	_body.add_child(collision)


## The plank is below the bank. A toon who steps off onto it should land
## on the dock instead of falling past the thin floor.
func _catch_dock() -> void:
	if _body == null or _body.is_on_floor() or _casting:
		return
	var world := _body.get_world_3d()
	if world == null:
		return
	var feet := _body.global_position
	var query := PhysicsRayQueryParameters3D.create(feet + Vector3(0.0, 0.3, 0.0), feet + Vector3(0.0, -2.4, 0.0))
	query.collision_mask &= ~_CAMERA_WALL.LAYER
	query.exclude = [_body.get_rid()]
	query.collide_with_areas = false
	var hit := world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider := hit.get("collider") as Node
	if collider == null or String(collider.name) != "PierSolid":
		return
	var landed: Vector3 = hit["position"]
	if feet.y - landed.y < 0.2:
		return
	_body.global_position.y = landed.y
	_body.velocity.y = 0.0


## A curb or stair lip is not a floor. Lift onto the flat surface past it.
## The old ankle test missed a beveled curb, whose face is not vertical.
func _raise_onto_step() -> void:
	var ahead := Vector3(_body.velocity.x, 0.0, _body.velocity.z)
	if ahead.length() < 0.2:
		return
	var world := _body.get_world_3d()
	if world == null:
		return
	var space := world.direct_space_state
	var dir := ahead.normalized()
	var feet := _body.global_position
	var exclude: Array[RID] = [_body.get_rid()]
	var onto := 0.25
	var highest := STEP_HEIGHT
	var beside := false
	if not _ledge_ahead(space, feet, dir, exclude):
		# Nearly alongside a curb, straight ahead never reaches it. Step onto it sideways.
		dir = _curb_beside(dir)
		if dir == Vector3.ZERO:
			return
		beside = true
		onto = SIDE_STEP
		highest = SIDE_RISE
	var rise := _tread_ahead(space, feet, dir, exclude)
	if rise < 0.05 or rise > highest:
		return
	var up := PhysicsTestMotionParameters3D.new()
	up.from = _body.global_transform
	up.motion = Vector3(0.0, rise + 0.04, 0.0)
	up.margin = _body.safe_margin
	up.recovery_as_collision = false
	var lifted := PhysicsTestMotionResult3D.new()
	# A riser graze is not a ceiling. Only a blocked rise cancels the step.
	if PhysicsServer3D.body_test_motion(_body.get_rid(), up, lifted) and lifted.get_travel().y < rise * 0.5:
		return
	var raised := _body.global_transform
	raised.origin.y += rise + 0.04
	var forward := PhysicsTestMotionParameters3D.new()
	forward.from = raised
	forward.motion = dir * onto
	forward.margin = _body.safe_margin
	if PhysicsServer3D.body_test_motion(_body.get_rid(), forward):
		return
	_body.global_position.y += rise
	if beside:
		_body.global_position += dir * onto
	_body.velocity.y = 0.0


## The way onto a low wall the toon is brushing along, or ZERO when it is not pressing on one.
func _curb_beside(dir: Vector3) -> Vector3:
	for index in _body.get_slide_collision_count():
		var touched := _body.get_slide_collision(index)
		for hit in touched.get_collision_count():
			var normal := touched.get_normal(hit)
			if normal.y > cos(_body.floor_max_angle) or normal.y < -0.1:
				continue
			var into := -Vector3(normal.x, 0.0, normal.z).normalized()
			if into.dot(dir) > 0.05:
				return into
	return Vector3.ZERO


func _ledge_ahead(space: PhysicsDirectSpaceState3D, feet: Vector3, dir: Vector3, exclude: Array[RID]) -> bool:
	# Steeper than floor_max_angle is a wall. A walkable stair slope is not.
	var limit := cos(_body.floor_max_angle)
	for height in PackedFloat32Array([0.12, 0.28, 0.46]):
		var from := feet + Vector3(0.0, height, 0.0)
		var query := PhysicsRayQueryParameters3D.create(from, from + dir * (BODY_RADIUS + 0.55))
		query.collision_mask &= ~_CAMERA_WALL.LAYER
		query.exclude = exclude
		query.collide_with_areas = false
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var normal: Vector3 = hit["normal"]
		if normal.y < limit:
			return true
	return false


func _tread_ahead(space: PhysicsDirectSpaceState3D, feet: Vector3, dir: Vector3, exclude: Array[RID]) -> float:
	# The nearest tread only. A farther sample can see the step after this one,
	# and taking the higher of the two made every stair after the first too tall.
	for reach in PackedFloat32Array([BODY_RADIUS + 0.08, BODY_RADIUS + 0.35, BODY_RADIUS + 0.7]):
		var origin := feet + Vector3(0.0, STEP_HEIGHT + 0.05, 0.0) + dir * reach
		var query := PhysicsRayQueryParameters3D.create(origin, origin + Vector3(0.0, -(STEP_HEIGHT + 0.25), 0.0))
		query.collision_mask &= ~_CAMERA_WALL.LAYER
		query.exclude = exclude
		query.collide_with_areas = false
		var tread := space.intersect_ray(query)
		if tread.is_empty():
			continue
		var normal: Vector3 = tread["normal"]
		# The library's steps are a slope of 52 degrees. A Toon can walk up that, so the lip
		# at the foot of it is a step like any other.
		if normal.y < cos(_body.floor_max_angle):
			continue
		var point: Vector3 = tread["position"]
		var rise := point.y - feet.y
		if rise >= 0.05 and rise <= STEP_HEIGHT:
			return rise
	return -1.0


func _cache_eye_height() -> void:
	_eye_height = 3.0
	if _player == null:
		return
	if _cog_suit != null and is_instance_valid(_cog_suit):
		_eye_height = maxf(_cog_suit.height, 3.0)
		return
	_eye_height = _player.clamped_height()


func turn_toon(heading: float) -> void:
	# The follow camera orbits _heading. Turning in the wardrobe only changes
	# the pose, so the view stays where it was when the closet opened.
	if _player != null:
		_face(_player, heading)


func _hold_closet_camera() -> void:
	if _camera == null or not _closet_open:
		return
	_camera.top_level = true
	_camera.global_transform = _closet_cam


func _adopt_facing() -> void:
	if _player == null:
		return
	var forward := _player.transform.basis.orthonormalized().y
	_heading = rad_to_deg(atan2(forward.x, -forward.z))


func _face(actor: Node3D, heading: float) -> void:
	if actor == _player:
		_shown_heading = heading
	var body_scale := actor.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	actor.transform.basis = upright.scaled(Vector3.ONE * body_scale)


func _forward(heading: float) -> Vector3:
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	return upright * Vector3(0, 1, 0)


func _dock_laff() -> void:
	if _meter == null:
		return
	_meter.dock(get_viewport().get_visible_rect().size)


func table_lock(holding: bool) -> void:
	_locked = holding
	if _body == null:
		return
	_body.velocity = Vector3.ZERO
	if holding:
		_table_layer = _body.collision_layer
		_body.collision_layer = 0
	else:
		_body.collision_layer = _table_layer


func _cannon_cam() -> bool:
	var yard := get_parent().get_node_or_null("EstateCannons")
	if yard == null or not yard.has_method("holds_camera"):
		return false
	if not bool(yard.call("holds_camera")):
		return false
	yard.call("aim", _camera)
	return true


func _table_cam() -> bool:
	var tables := get_parent().get_node_or_null("PicnicTables")
	if tables == null or not tables.has_method("holds_camera"):
		return false
	if not bool(tables.call("holds_camera")):
		return false
	tables.call("aim", _camera)
	return true


func furniture_lock(holding: bool) -> void:
	_locked = holding
	if _body != null:
		_body.velocity = Vector3.ZERO
		if holding:
			_furniture_layer = _body.collision_layer
			_body.collision_layer = 0
		else:
			_body.collision_layer = _furniture_layer
	if _player != null:
		_player.visible = not holding


func _furniture_cam() -> bool:
	var editor := get_node_or_null("HouseEditor")
	if editor == null or not editor.has_method("holds_camera") or not bool(editor.call("holds_camera")):
		return false
	# The house scene camera stays current unless this one is claimed again.
	if _camera != null:
		_camera.current = true
	editor.call("aim", _camera)
	return true


func _hud() -> CanvasLayer:
	var layer := get_node_or_null("Hud") as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = "Hud"
		add_child(layer)
	return layer


## LocalToon.tunnelOut plays getTunnelOutToonTrack, then Place loads the
## other zone with how = tunnelIn. +Y of tunnel_origin points out of the shaft.
func _try_tunnel() -> void:
	if _filming or _body == null:
		return
	var best := -1
	var best_gap := 20.0
	for i in _tunnels.size():
		var entry: Dictionary = _tunnels[i]
		var origin: Node3D = entry["origin"]
		if not is_instance_valid(origin):
			continue
		var local := _LINKS.local_on(origin, _body.global_position)
		if not _LINKS.in_mouth(local):
			continue
		var gap := Vector2(local.x, local.y).length()
		if gap < best_gap:
			best_gap = gap
			best = i
	# HoodMgr listens for enter on the sphere, not overlap, and not for which
	# way the toon is facing. Coming out of the shaft leaves them on the
	# sidewalk, and the trip cannot start again until they have stepped clear.
	# Backing in is still an enter.
	if best < 0:
		_tunnel_ready = true
		return
	# A side step or a glide carries a toon in just as well as walking does.
	var moving := Vector2(_body.velocity.x, _body.velocity.z).length() > 1.0
	if not _tunnel_ready or not (moving or _KEYS.ahead() or _KEYS.held("back")):
		return
	_tunnel_ready = false
	var chosen: Dictionary = _tunnels[best]
	_filming = true
	_locked = true
	_body.velocity = Vector3.ZERO
	_leave_tunnel(chosen)


func _leave_tunnel(entry: Dictionary) -> void:
	var origin: Node3D = entry["origin"]
	var scene_path := String(entry["scene"])
	_LINKS.request_scene(scene_path)
	var lateral := _LINKS.local_on(origin, _body.global_position).x
	await _tunnel_out(origin, lateral)
	if not is_inside_tree():
		return
	var from_zone := int(entry["from_zone"])
	_LINKS.depart(from_zone, _LINKS.code_for_zone(from_zone), lateral)
	_TASK_EVENTS.keep_walking()
	if _tasks != null:
		_tasks.note_hood(_LINKS.hood_of(int(entry["dest_zone"])))
	ToonLoading.change_to(scene_path)


## LocalToon.tunnelOut is a short straight run plus a 2 second pivot. The
## clock is wall time, so a slow frame skips ahead instead of stretching the
## movie. The follow camera stays off; the shot is the tunnel mouth.
func _tunnel_out(origin: Node3D, lateral: float) -> void:
	var start := _LINKS.local_on(origin, _body.global_position)
	var start_x := clampf(lateral * 0.95, -10.0, 10.0)
	var straight := maxf(absf(start.y - (-6.0)) / _LINKS.run_speed(), 0.15)
	var total := straight + 2.0
	var fade := _blackout()
	fade.color.a = 0.0
	_begin_shot(origin, _camera.global_position if _camera != null else Vector3.ZERO)
	var started := Time.get_ticks_msec()
	while true:
		await get_tree().process_frame
		if not is_instance_valid(origin) or _body == null:
			_shot = false
			return
		var elapsed := float(Time.get_ticks_msec() - started) / 1000.0
		var done := elapsed >= total
		if done:
			elapsed = total
		_body.global_position = _out_point(origin, start, start_x, straight, elapsed)
		_heading = _heading_toward(_out_facing(origin, start, start_x, straight, elapsed))
		_face(_player, _heading)
		_shot_blend = clampf(elapsed / 1.0, 0.0, 1.0)
		if elapsed >= total - 0.5:
			fade.color.a = clampf((elapsed - (total - 0.5)) / 0.4, 0.0, 1.0)
		if done:
			break
	_shot = false


## getTunnelInToonTrack is 0.8 seconds already swung, a 2 second unwind, then
## 0.55 seconds straight out to local Y 5.
func _tunnel_in(origin: Node3D, lateral: float) -> void:
	var end_x := clampf(lateral * 0.8, -10.0, 10.0)
	var fade := _blackout()
	fade.color.a = 1.0
	_body.global_position = _in_point(origin, end_x, 0.0)
	_heading = _heading_toward(origin.global_basis.y)
	_face(_player, _heading)
	_begin_shot(origin, _camera.global_position if _camera != null else Vector3.ZERO)
	_shot_blend = 1.0
	var total := _LINKS.in_length()
	var started := Time.get_ticks_msec()
	while true:
		await get_tree().process_frame
		if not is_instance_valid(origin) or _body == null:
			_shot = false
			return
		var elapsed := float(Time.get_ticks_msec() - started) / 1000.0
		var done := elapsed >= total
		if done:
			elapsed = total
		_body.global_position = _in_point(origin, end_x, elapsed)
		_heading = _heading_toward(_in_facing(origin, end_x, elapsed))
		_face(_player, _heading)
		fade.color.a = 1.0 - clampf(elapsed / 0.4, 0.0, 1.0)
		if done:
			break
	_shot = false
	fade.queue_free()
	_home = _body.global_position
	_home_heading = _heading
	_snap_feet()


func _begin_shot(origin: Node3D, cam_from: Vector3) -> void:
	_shot = true
	_shot_origin = origin
	_shot_from = cam_from
	_shot_blend = 0.0
	_aim_tunnel_camera(origin, cam_from, 0.0)


func _wait_scene(path: String) -> PackedScene:
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 20000:
		var packed := _LINKS.take_scene(path)
		if packed != null:
			return packed
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			return null
		await get_tree().process_frame
	return null


## Hood.doSpawnTitleText. A tunnel or a teleport into a street, playground, or
## Cog HQ shows the two-line sign. A door that stays in the same playground
## does not load this scene again, so it does not show the title.
func _show_zone_title() -> void:
	var scene_path := ""
	var current := get_tree().current_scene
	if current != null:
		scene_path = current.scene_file_path
	if scene_path.is_empty() and get_parent() != null:
		scene_path = get_parent().scene_file_path
	_FEATS.note_once("in:%d" % _LINKS.zone_for_scene(scene_path))
	var info := _TITLE.caption(scene_path)
	# EstateHood.spawnTitleText does nothing. Go Home still uses the map line.
	if info.is_empty() or _PLACES.is_estate(scene_path) or _PLACES.is_house(scene_path) or _hud().get_node_or_null("ZoneTitle") != null:
		return
	var title := _TITLE.new() as Control
	title.name = "ZoneTitle"
	_hud().add_child(title)
	var tint: Color = info["color"]
	title.call("open", String(info["text"]), tint)


func _out_point(origin: Node3D, start: Vector3, start_x: float, straight: float, elapsed: float) -> Vector3:
	return _LINKS.world_on(origin, _LINKS.out_local(start, start_x, straight, elapsed))


func _out_facing(origin: Node3D, start: Vector3, start_x: float, straight: float, elapsed: float) -> Vector3:
	var ahead := _out_point(origin, start, start_x, straight, elapsed + 0.05)
	var here := _out_point(origin, start, start_x, straight, elapsed)
	var step := ahead - here
	step.y = 0.0
	if step.length_squared() < 0.0001:
		return -origin.global_basis.y
	return step.normalized()


func _in_point(origin: Node3D, end_x: float, elapsed: float) -> Vector3:
	return _LINKS.world_on(origin, _LINKS.in_local(end_x, elapsed))


func _in_facing(origin: Node3D, end_x: float, elapsed: float) -> Vector3:
	var ahead := _in_point(origin, end_x, elapsed + 0.05)
	var here := _in_point(origin, end_x, elapsed)
	var step := ahead - here
	step.y = 0.0
	if step.length_squared() < 0.0001:
		return origin.global_basis.y
	return step.normalized()


func _aim_tunnel_camera(origin: Node3D, cam_from: Vector3, blend: float) -> void:
	if _camera == null:
		return
	var settle := _LINKS.world_on(origin, Vector3(0.0, 20.0, 12.0))
	var focus := _LINKS.world_on(origin, Vector3(0.0, 0.0, 3.0))
	var eased := blend * blend * (3.0 - 2.0 * blend)
	_camera.global_position = cam_from.lerp(settle, eased)
	if _camera.global_position.distance_squared_to(focus) > 0.01:
		_camera.look_at(focus, Vector3.UP)


func plant_feet() -> void:
	if _body == null:
		return
	_body.velocity = Vector3.ZERO
	var space := _body.get_world_3d().direct_space_state
	if space == null:
		return
	var x := _body.global_position.x
	var z := _body.global_position.z
	var top := _home.y + 40.0
	var query := PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, _home.y - 40.0, z))
	query.collision_mask &= ~_CAMERA_WALL.LAYER
	query.exclude = [_body.get_rid()]
	query.collide_with_areas = false
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		_snap_feet()
		return
	var point: Vector3 = hit["position"]
	_body.global_position = Vector3(x, point.y + 0.05, z)
	_home = _body.global_position


func _snap_feet() -> void:
	var space := _body.get_world_3d().direct_space_state
	var from := _body.global_position + Vector3(0.0, 2.0, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(0.0, -8.0, 0.0))
	query.collision_mask &= ~_CAMERA_WALL.LAYER
	query.exclude = [_body.get_rid()]
	query.collide_with_areas = false
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return
	var point: Vector3 = hit["position"]
	_body.global_position.y = point.y + 0.05
	_home = _body.global_position


func _blackout() -> ColorRect:
	var existing := _hud().get_node_or_null("TunnelFade") as ColorRect
	if existing != null:
		return existing
	var fade := ColorRect.new()
	fade.name = "TunnelFade"
	fade.color = Color(0, 0, 0, 0)
	var circle := ShaderMaterial.new()
	circle.shader = _IRIS
	fade.material = circle
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	# SpeedChat++ draws at 20–50. The iris has to cover that window.
	fade.z_index = 80
	_hud().add_child(fade)
	return fade


func _collect_tunnels(root: Node) -> void:
	_walk_tunnels(root)


func _walk_tunnels(node: Node) -> void:
	var parsed := _parse_link(String(node.name))
	if not parsed.is_empty():
		var origin := _LINKS.origin_under(node)
		var scene := _LINKS.scene_for_zone(int(parsed["zone"]))
		var from_zone := _zone_above(node)
		if from_zone < 1000 and node.has_meta("link_from_zone"):
			from_zone = int(node.get_meta("link_from_zone"))
		# Sleep Street is a copy of Lullaby Lane and keeps its cell numbers. Leaving
		# by those, the far side looks for a tunnel from Lullaby Lane.
		if _LINKS.zone_for_scene(_scene_path()) == 9300:
			from_zone = 9300
		if origin != null and scene != "" and from_zone >= 1000:
			_LINKS.request_scene(scene)
			_tunnels.append({
				"origin": origin,
				"dest_zone": int(parsed["zone"]),
				"from_zone": from_zone,
				"scene": scene,
			})
	for child in node.get_children():
		_walk_tunnels(child)


func _match_arrival(code: String, zone: int) -> Node3D:
	var link := _LINKS.find_link(get_parent(), code, zone)
	if link == null:
		return null
	return _LINKS.origin_under(link)


func _parse_link(node_name: String) -> Dictionary:
	if not node_name.begins_with("linktunnel_"):
		return {}
	var parts := node_name.split("_")
	if parts.size() < 3:
		return {}
	var zone_text := parts[2].split("@")[0]
	if not zone_text.is_valid_int():
		return {}
	return {"code": parts[1], "zone": int(zone_text)}


func _zone_above(node: Node) -> int:
	var cursor := node.get_parent()
	while cursor != null:
		var part := String(cursor.name).split("_")[0]
		if part.is_valid_int():
			return int(part)
		cursor = cursor.get_parent()
	return 0


func _heading_toward(dir: Vector3) -> float:
	return _LINKS.heading_of(dir)


func _find(root: Node, node_name: String) -> Node3D:
	if root.name == node_name and root is Node3D:
		return root as Node3D
	for child in root.get_children():
		var found := _find(child, node_name)
		if found:
			return found
	return null
