class_name ToonLoading
extends CanvasLayer

## ToontownLoadingScreen, shown by ToontownLoader.beginBulkLoad whenever a
## hood, street, or playground is loaded. Ours paints a cartoon sky in the
## colors of the area, a round picture of it cut from the Shticker Book's map,
## a Toon Tip on toon_council's diploma, and a striped bar with a pie rolling
## along it.

const _LOGO := preload("res://assets/gui/loading/toontown_logo.png")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _TIP_ICON := preload("res://assets/gui/quests/icons/scroll.png")
const _PIE := preload("res://assets/gui/loading/pie.png")
const _MAP := preload("res://assets/gui/worldmap/whole.jpg")
const _PLACES_ON_MAP := preload("res://scenes/shticker/map_places.gd")
const _SKY_PAINT := preload("res://scenes/gui/loading_sky.gdshader")
const _PHOTO_PAINT := preload("res://scenes/gui/loading_photo.gdshader")
const _BAR_PAINT := preload("res://scenes/gui/loading_bar.gdshader")

const _TIP := Color(0.4, 0.3, 0.2, 1.0)
const _TIP_TINT := Color(0.15, 0.62, 0.98, 1.0)
const _HEADING := Color(1.0, 0.93, 0.2, 1.0)
const _HEADING_INK := Color(0.1, 0.1, 0.32, 1.0)
## Half the bar's length over half its height.
const _BAR_SHAPE := 17.0
## Top of the sky, bottom of the sky, far hills, near hills.
const _COLORS: Dictionary = {
	1000: [Color(0.13, 0.52, 0.86), Color(0.72, 0.93, 1.0), Color(0.2, 0.62, 0.86), Color(0.95, 0.83, 0.55)],
	2000: [Color(0.16, 0.5, 0.95), Color(0.7, 0.91, 1.0), Color(0.5, 0.82, 0.36), Color(0.31, 0.69, 0.26)],
	3000: [Color(0.2, 0.56, 0.92), Color(0.82, 0.95, 1.0), Color(0.68, 0.86, 0.98), Color(0.95, 0.98, 1.0)],
	4000: [Color(0.55, 0.3, 0.82), Color(1.0, 0.76, 0.9), Color(0.96, 0.55, 0.76), Color(0.7, 0.38, 0.76)],
	5000: [Color(0.25, 0.66, 0.92), Color(0.98, 0.97, 0.72), Color(0.66, 0.86, 0.32), Color(0.93, 0.5, 0.68)],
	6000: [Color(0.2, 0.6, 0.8), Color(0.86, 0.96, 0.74), Color(0.34, 0.64, 0.34), Color(0.55, 0.4, 0.24)],
	7000: [Color(0.26, 0.6, 0.93), Color(1.0, 0.9, 0.62), Color(0.95, 0.78, 0.28), Color(0.45, 0.7, 0.24)],
	8000: [Color(0.95, 0.45, 0.16), Color(1.0, 0.9, 0.5), Color(0.35, 0.72, 0.42), Color(0.42, 0.44, 0.52)],
	9000: [Color(0.13, 0.08, 0.36), Color(0.56, 0.4, 0.78), Color(0.4, 0.28, 0.66), Color(0.26, 0.18, 0.5)],
	10000: [Color(0.2, 0.17, 0.16), Color(0.72, 0.56, 0.42), Color(0.44, 0.33, 0.26), Color(0.27, 0.2, 0.17)],
	11000: [Color(0.2, 0.14, 0.2), Color(0.78, 0.48, 0.54), Color(0.5, 0.27, 0.36), Color(0.3, 0.17, 0.24)],
	12000: [Color(0.12, 0.2, 0.18), Color(0.5, 0.74, 0.58), Color(0.27, 0.45, 0.37), Color(0.16, 0.28, 0.24)],
	13000: [Color(0.12, 0.16, 0.28), Color(0.54, 0.66, 0.86), Color(0.3, 0.39, 0.56), Color(0.18, 0.23, 0.36)],
	14000: [Color(0.13, 0.25, 0.44), Color(0.98, 0.7, 0.42), Color(0.3, 0.44, 0.62), Color(0.2, 0.27, 0.36)],
	16000: [Color(0.2, 0.56, 0.95), Color(0.8, 0.95, 0.98), Color(0.55, 0.84, 0.42), Color(0.36, 0.72, 0.32)],
	17000: [Color(0.2, 0.6, 0.8), Color(0.86, 0.96, 0.74), Color(0.34, 0.64, 0.34), Color(0.48, 0.8, 0.34)],
	19000: [Color(0.2, 0.55, 0.9), Color(1.0, 0.88, 0.58), Color(0.93, 0.55, 0.2), Color(0.52, 0.7, 0.26)],
	20000: [Color(0.16, 0.13, 0.2), Color(0.92, 0.6, 0.36), Color(0.38, 0.4, 0.5), Color(0.42, 0.29, 0.2)],
	18000: [Color(0.42, 0.24, 0.82), Color(1.0, 0.72, 0.86), Color(0.98, 0.72, 0.26), Color(0.26, 0.7, 0.76)],
}
const _TUNNELS := preload("res://scenes/places/tunnel_links.gd")
## How many visited places stay in memory.
const _RECENT_PLACES := 3
const _HOLD := 0.6

const _GENERAL: PackedStringArray = [
	"Quickly check your ToonTask progress by holding down the \"End\" key.",
	"Quickly check your Gag page by holding down the \"Home\" key.",
	"Open your Friends List by pressing the \"F7\" key.",
	"Open or close your Shticker Book by pressing the \"F8\" key.",
	"You can look up by pressing the \"Page Up\" key and look down by pressing the \"Page Down\" key.",
	"Press the \"Control\" key to jump.",
	"Press the \"F9\" key to take a screenshot, which will be saved in your Pictures folder.",
	"You can change your screen resolution, adjust audio, and control other options on the Options Page in the Shticker Book.",
	"Try on your friend's clothing at the closet in their house.",
	"You can go to your house using the \"Go Home\" button on your map.",
	"Every time you turn in a completed ToonTask your Laff points are automatically refilled.",
	"You can browse the selection at Clothing Stores even without a clothing ticket.",
	"Rewards for some ToonTasks allow you to carry more gags and jellybeans.",
	"You can have up to 50 friends on your Friends List.",
	"Some ToonTask rewards let you teleport to playgrounds in Toontown by using the Map Page in the Shticker Book.",
	"Increase your Laff points in the Playgrounds by collecting treasures like stars and ice cream cones.",
	"To heal quickly after a battle, go to your estate and play with your Doodle.",
	"Change to different views of your Toon by pressing the Tab Key.",
	"Sometimes you can find several different ToonTasks offered for the same reward. Shop around!",
	"Finding friends with similar ToonTasks is a fun way to progress through the game.",
	"You never need to save your Toontown progress. The Toontown servers continually save all the necessary information.",
	"You can whisper to other Toons either by clicking on them or by selecting them from your Friends List.",
	"Some SpeedChat phrases play emotion animations on your Toon.",
	"If the area you are in is crowded, try changing Districts. Go to the District Page in the Shticker Book and select a different one.",
	"If you actively rescue buildings you will get a bronze, silver, or gold star above your Toon.",
	"If you rescue enough buildings to get a star above your head you may find your name on the blackboard in a Toon HQ.",
	"Rescued buildings are sometimes recaptured by the Cogs. The only way to keep your star is to go out and rescue more buildings!",
	"The names of your True Friends will appear in Blue.",
	"See if you can collect all the fish in Toontown!",
	"Different ponds hold different fish. Try them all!",
	"When your fishing bucket is full sell your fish to the Fishermen in the Playgrounds.",
	"You can sell your fish to the Fishermen, inside Pet Shops or at the bucket by your Estate's pond.",
	"Stronger fishing rods catch heavier fish but cost more jellybeans to use.",
	"You can purchase stronger fishing rods in the Cattlelog.",
	"Heavier fish are worth more jellybeans to the Pet Shop.",
	"Rare fish are worth more jellybeans to the Pet Shop.",
	"You can sometimes find bags of jellybeans while fishing.",
	"Some ToonTasks require fishing items out of the ponds.",
	"Fishing ponds in the Playgrounds have different fish than ponds on the streets.",
	"Some fish are really rare. Keep fishing until you collect them all!",
	"The pond at your estate has fish that can only be found there.",
	"For every 10 species you catch, you will get a fishing trophy!",
	"You can see what fish you have collected in your Shticker Book.",
	"Some fishing trophies reward you with a Laff boost.",
	"Fishing is a good way to earn more jellybeans.",
	"Adopt a Doodle at the Pet Shop!",
	"Pet Shops get new Doodles to sell every day.",
	"Visit the Pet Shops every day to see what new Doodles they have.",
	"Different neighborhoods have different Doodles offered for adoption.",
	"Show off your stylin' ride and turbo-boost your Laff limit at Goofy Speedway.",
	"Enter Goofy Speedway through the tire-shaped tunnel in Toontown Central Playground.",
	"Earn Laff points at Goofy Speedway.",
	"Goofy Speedway has six different race tracks.",
	"Clothing, accessories, and gloves from Clarabelle's Cattlelog are account-bound. All of your Toons can wear them.",
	"Character-bound clothing, accessories, and gloves are earned. Only the Toon who earned them can wear them.",
]
const _STREET: PackedStringArray = [
	"There are five types of Cogs: Lawbots, Cashbots, Sellbots, Bossbots, and Protobots.",
	"Each Gag Track has different amounts of accuracy and damage.",
	"Sound gags will affect all Cogs but will wake up any lured Cogs.",
	"Defeating Cogs in strategic order can greatly increase your chances of winning battles.",
	"The Toon-Up Gag Track lets you heal other Toons in battle.",
	"Gag experience points are doubled during a Cog Invasion!",
	"Multiple Toons can team up and use the same Gag Track in battle to get bonus Cog damage.",
	"In battle, gags are used in order from top to bottom as displayed on the Gag Menu.",
	"The row of circular lights over Cog Building elevators show how many floors will be inside.",
	"Click on a Cog to see more details.",
	"Using high level gags against low level Cogs will not earn any experience points.",
	"A gag that will earn experience has a blue background on the Gag Menu in battle.",
	"Gag experience is multiplied when used inside Cog Buildings. Higher floors have higher multipliers.",
	"When a Cog is defeated, each Toon in that round will get credit for the Cog when the battle is over.",
	"Each street in Toontown has different Cog levels and types.",
	"Sidewalks are safe from Cogs.",
	"On the streets, side doors tell knock-knock jokes when approached.",
	"Some ToonTasks train you for new Gag Tracks. You only get to choose six of the seven Gag Tracks, so choose carefully!",
	"Traps are only useful if you or your friends coordinate using Lure in battle.",
	"Higher level Lures are less likely to miss.",
	"Lower level gags have a lower accuracy against high level Cogs.",
	"Cogs cannot attack once they have been lured in battle.",
	"When you and your friends defeat a Cog building you are rewarded with portraits inside the rescued Toon Building.",
	"Using a Toon-Up gag on a Toon with a full Laff meter will not earn Toon-Up experience.",
	"Cogs will be briefly stunned when hit by any gag. This increases the chance that other gags in the same round will hit.",
	"Drop gags have low chance of hitting, but accuracy is increased when Cogs are first hit by another gag in the same round.",
	"When you've defeated enough Cogs, use the \"Cog Radar\" by clicking the Cog icons on the Cog Gallery page in your Shticker Book.",
	"During a battle, you can tell which Cog your teammates are attacking by looking at the dashes (-) and Xs.",
	"During a battle, Cogs have a light on them that displays their health; green is healthy, red is nearly destroyed.",
	"A maximum of four Toons can battle at once.",
	"On the street, Cogs are more likely to join a fight against multiple Toons than just one Toon.",
	"The two most difficult Cogs of each type are only found in buildings.",
	"Drop gags never work against lured Cogs.",
	"Cogs tend to attack the Toon that has done them the most damage.",
	"Sound gags do not get bonus damage against lured Cogs.",
	"If you wait too long to attack a lured Cog, it will wake up. Higher level lures last longer.",
	"There are fishing ponds on every street in Toontown. Some streets have unique fish.",
]
const _MINIGAME: PackedStringArray = [
	"After you fill up your jellybean jar, any jellybeans you get from Trolley Games automatically spill over into your bank.",
	"You can use the arrow keys instead of the mouse in the \"Match Minnie\" Trolley Game.",
	"In the Cannon Game you can use the arrow keys to move your cannon and press the \"Control\" key to fire.",
	"In the Ring Game, bonus points are awarded when the entire group successfully swims through its rings.",
	"A perfect game of Match Minnie will double your points.",
	"In the Tug-of-War you are awarded more jellybeans if you play against a tougher Cog.",
	"Trolley Game difficulty varies by neighborhood; Toontown Central has the easiest and Donald's Dreamland has the hardest.",
	"Certain Trolley Games can only be played in a group.",
]
const _COGHQ: PackedStringArray = [
	"You must complete your Sellbot Disguise before visiting the V.P.",
	"You must complete your Cashbot Disguise before visiting the C.F.O.",
	"You must complete your Lawbot Disguise before visiting the Chief Justice.",
	"You can jump on Cog Goons to temporarily disable them.",
	"Collect Cog Merits by defeating Sellbot Cogs in battle.",
	"Collect Cogbucks by defeating Cashbot Cogs in battle.",
	"Collect Jury Notices by defeating Lawbot Cogs in battle.",
	"Collect Stock Options by defeating Bossbot Cogs in battle.",
	"You get more Merits, Cogbucks, Jury Notices, or Stock Options from higher level Cogs.",
	"When you collect enough Cog Merits to earn a promotion, go see the Sellbot V.P.!",
	"When you collect enough Cogbucks to earn a promotion, go see the Cashbot C.F.O.!",
	"When you collect enough Jury Notices to earn a promotion, go see the Lawbot Chief Justice!",
	"When you collect enough Stock Options to earn a promotion, go see the Bossbot C.E.O.!",
	"You can talk like a Cog when you are wearing your Cog Disguise.",
	"Up to eight Toons can join together to fight the Sellbot V.P.",
	"Up to eight Toons can join together to fight the Cashbot C.F.O.",
	"Up to eight Toons can join together to fight the Lawbot Chief Justice.",
	"Up to eight Toons can join together to fight the Bossbot C.E.O.",
	"Inside Cog Headquarters follow stairs leading up to find your way.",
	"Each time you battle through a Sellbot HQ factory, you will gain one part of your Sellbot Cog Disguise.",
	"You can check the progress of your Cog Disguise in your Shticker Book.",
	"You can check your promotion progress on your Disguise Page in your Shticker Book.",
	"Make sure you have full gags and a full Laff Meter before going to Cog Headquarters.",
	"As you get promoted, your Cog disguise updates.",
	"You must defeat the Factory Foreman to recover a Sellbot Cog Disguise part.",
	"Earn Cashbot disguise suit parts as rewards for completing ToonTasks in Donald's Dreamland.",
	"Cashbots manufacture and distribute their currency, Cogbucks, in three Mints - Coin, Dollar and Bullion.",
	"Wait until the C.F.O. is dizzy to throw a safe, or he will use it as a helmet! Hit the helmet with another safe to knock it off.",
	"Earn Lawbot disguise suit parts as rewards for completing ToonTasks for Professor Flake.",
	"It pays to be puzzled: the virtual Cogs in Lawbot HQ won't reward you with Jury Notices.",
]
const _ESTATE: PackedStringArray = [
	"Doodles can understand some SpeedChat phrases. Try them!",
	"Your Doodle follows you around the playgrounds and streets. Click on it to send it home.",
	"A happy Doodle likes to dig at your estate. It finds jellybeans, treasures, and sometimes a surprise for your mailbox!",
	"Press the \"X\" key to keep running without holding anything down. Press it again, or walk, to stop.",
	"Water your whole garden at once with the \"Water All\" button on any plant.",
	"Call Clarabelle and press \"Send a Gift\" to mail something from the Cattlelog to a friend.",
	"Every Doodle trick but the jump helps your group for the rest of the round.",
	"Use the \"Pets\" SpeedChat menu to ask your Doodle to do tricks.",
	"Training lessons from Clarabelle's Cattlelog give your Doodle a head start on a trick.",
	"Reward your Doodle for doing tricks.",
	"If you visit a friend's estate, your Doodle will come too.",
	"Feed your Doodle a jellybean when it is hungry.",
	"Click on your Doodle to Feed, Scratch or Call him, or to train his Tricks.",
	"Doodles love company. Invite your friends over to play!",
	"All Doodles have unique personalities.",
	"You can return your Doodle and adopt a new one at the Pet Shops.",
	"When a Doodle performs a trick, the Toons around it heal.",
	"Train your Doodle by tossing treats at just the right moment!",
	"More advanced Doodle tricks heal Toons faster.",
	"Experienced Doodles can perform more tricks before getting tired.",
	"You can see a list of nearby Doodles in your Friends List.",
	"Purchase furniture from Clarabelle's Cattlelog to decorate your house.",
	"The bank inside your house holds extra jellybeans.",
	"The closet inside your house holds extra clothes.",
	"Go to your friend's house and try on his clothes.",
	"Purchase better fishing rods from Clarabelle's Cattlelog.",
	"Call Clarabelle using the phone inside your house.",
	"Clarabelle sells a larger closet that holds more clothing.",
	"Make room in your closet before using a Clothing Ticket.",
	"A Clothing Ticket works on custom gloves, too.",
	"Change the main color and the trim of your custom gloves in the wardrobe in your house.",
	"Clarabelle sells everything you need to decorate your house.",
	"Check your mailbox for deliveries after ordering from Clarabelle.",
	"Clothing from Clarabelle's Cattlelog takes one hour to be delivered.",
	"Wallpaper and flooring from Clarabelle's Cattlelog take one hour to be delivered.",
	"Furniture from Clarabelle's Cattlelog takes a full day to be delivered.",
	"Store extra furniture in your attic.",
	"You will get a notice from Clarabelle when a new Cattlelog is ready.",
	"You will get a notice from Clarabelle when a Cattlelog delivery arrives.",
	"New Cattlelogs are delivered each week.",
	"Look for limited-edition holiday items in the Cattlelog.",
	"Move unwanted furniture to the trash can.",
	"Some fish, like the Holey Mackerel, are more commonly found in Toon Estates.",
	"You can invite your friends to your Estate using SpeedChat.",
	"Did you know the color of your house matches the color of your Pick-A-Toon panel?",
	"Clothing, accessories, and gloves from Clarabelle's Cattlelog are account-bound. All of your Toons can wear them.",
	"Character-bound clothing, accessories, and gloves are earned. Only the Toon who earned them can wear them.",
]
const _KARTING: PackedStringArray = [
	"Buy a Roadster, TUV, or Cruiser kart in Goofy's Auto Shop.",
	"Customize your kart with decals, rims and more in Goofy's Auto Shop.",
	"Earn tickets by kart racing at Goofy Speedway.",
	"Tickets are the only currency accepted at Goofy's Auto Shop.",
	"Tickets are required as deposits to race.",
	"A special page in the Shticker Book allows you to customize your kart.",
	"A special page in the Shticker Book allows you to view records on each track.",
	"Racing, golf and fishing each have a level. Levels 5, 10 and 20 give you a Laff boost!",
	"Screwball Stadium is the easiest track at Goofy Speedway.",
	"Airborne Acres has the most hills and jumps of any track at Goofy Speedway.",
	"Blizzard Boulevard is the most challenging track at Goofy Speedway.",
]
const _GOLF: PackedStringArray = [
	"Press the Tab key to see a top view of the golf course.",
	"Press the Up Arrow key to point yourself towards the golf hole.",
	"Swinging the club is just like throwing a pie.",
]

## The places that were visited last, oldest first.
var _recent: Array[PackedScene] = []
var _sky: ColorRect
var _photo: ColorRect
var _logo: TextureRect
var _card: Control
var _tip: Label
var _heading: Label
var _heading_ink: Array[Label] = []
var _bar: ColorRect
var _pie: TextureRect
var _age := 0.0
var _shown := 0.0
var _ratio := 0.0
var _switching := false


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_sky = _painted(_SKY_PAINT)
	_sky.mouse_filter = Control.MOUSE_FILTER_STOP
	_logo = _picture(_LOGO)
	_card = Control.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_draw_card)
	add_child(_card)
	_photo = _painted(_PHOTO_PAINT)
	(_photo.material as ShaderMaterial).set_shader_parameter("map", _MAP)
	_tip = _words()
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# The sign font is a picture of its letters, so it has no outline of its own.
	for _side in 9:
		_heading = _words()
		_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_heading.autowrap_mode = TextServer.AUTOWRAP_OFF
		_heading_ink.append(_heading)
	_heading_ink.pop_back()
	_bar = _painted(_BAR_PAINT)
	(_bar.material as ShaderMaterial).set_shader_parameter("shape", _BAR_SHAPE)
	_pie = _picture(_PIE)
	var view := get_viewport()
	if view != null and not view.size_changed.is_connected(_layout):
		view.size_changed.connect(_layout)


func _process(delta: float) -> void:
	if not visible:
		return
	# A long stall would make the clouds jump.
	_age += minf(delta, 0.05)
	_shown = _ratio if _ratio >= 1.0 else maxf(_shown, lerpf(_shown, _ratio, minf(delta * 9.0, 1.0)))
	_move()


static func change_to(path: String) -> void:
	if not BoardingParty.allow_scene(path):
		BoardingParty.warn_leave()
		return
	var screen := _screen()
	if screen == null:
		return
	screen._change(path)


## Whether a place is loading behind the loading screen.
static func busy() -> bool:
	var screen := _screen()
	return screen != null and screen._switching


static func _screen() -> ToonLoading:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.root.get_node_or_null("ToonLoadingScreen") as ToonLoading


## PlayGame.handleWaitForSetZoneResponse shows this, then the next scene loads.
func _change(path: String) -> void:
	if path.is_empty() or _switching:
		return
	_switching = true
	_present(path)
	var started := Time.get_ticks_msec()
	var packed := await _load(path, started)
	_ratio = 1.0
	_shown = 1.0
	_move()
	await get_tree().process_frame
	var leaving := get_tree().current_scene
	if packed != null:
		get_tree().change_scene_to_packed(packed)
	else:
		get_tree().change_scene_to_file(path)
	# The street's first draw compiles its materials, and that stall is the
	# hitch when the tunnel opens. The old loop hid this screen on the first
	# frame the new scene existed, which is the frame that stalls. Stay up
	# until a few frames in a row come back cheap.
	var calm := 0
	var last := Time.get_ticks_usec()
	for _wait in 180:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var cost := now - last
		last = now
		var arrived := get_tree().current_scene
		if arrived == null or arrived == leaving:
			calm = 0
			continue
		# A street folds its blocks a few at a time. Opening the view before
		# that finishes is the hitch in the tunnel.
		if not bool(arrived.get_meta("street_ready", true)):
			calm = 0
			continue
		if cost < 70000:
			calm += 1
			if calm >= 4:
				break
		else:
			calm = 0
	if ToonSocial.visit_on and ToonSocial.visit_scene == path:
		ToonSocial.visit_on = false
	visible = false
	_switching = false


func _present(path: String) -> void:
	_ratio = 0.0
	_shown = 0.0
	_heading.text = _heading_for(path)
	_tip.text = _tip_for(path)
	_dress(_hood_for(path))
	visible = true
	_layout()


func _load(path: String, started: int) -> PackedScene:
	await get_tree().process_frame
	if not ResourceLoader.has_cached(path):
		var state := ResourceLoader.load_threaded_get_status(path)
		if state != ResourceLoader.THREAD_LOAD_IN_PROGRESS and state != ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_request(path)
	var progress := []
	while true:
		var elapsed := float(Time.get_ticks_msec() - started) / 1000.0
		var loaded := 1.0
		var the_ready := ResourceLoader.has_cached(path)
		if not the_ready:
			var state := ResourceLoader.load_threaded_get_status(path, progress)
			if state == ResourceLoader.THREAD_LOAD_FAILED or state == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				break
			if progress.size() > 0:
				loaded = float(progress[0])
			the_ready = state == ResourceLoader.THREAD_LOAD_LOADED
		if elapsed < _HOLD:
			loaded = minf(loaded, elapsed / _HOLD)
		_ratio = clampf(loaded, 0.0, 1.0)
		if the_ready and elapsed >= _HOLD:
			break
		await get_tree().process_frame
	# A place loaded in the background has to be picked up here. Godot holds on
	# to one that never is, so every place visited would stay in memory.
	var place: PackedScene = null
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
		place = ResourceLoader.load_threaded_get(path) as PackedScene
	elif ResourceLoader.has_cached(path):
		place = load(path) as PackedScene
	if place != null:
		_remember(place)
	_TUNNELS.drop_unused(path)
	return place


## Keeps the last few places ready, so stepping back into one is quick.
func _remember(place: PackedScene) -> void:
	_recent.erase(place)
	_recent.append(place)
	while _recent.size() > _RECENT_PLACES:
		_recent.pop_front()


func _heading_for(path: String) -> String:
	if path.ends_with("pick_a_toon.tscn") or path.ends_with("make_a_toon.tscn"):
		return "Loading..."
	if path.ends_with("toontorial.tscn"):
		return "Heading to the Toon-torial..."
	if path.contains("trolley"):
		return "Heading to the Trolley..."
	var places = _places()
	if places.is_estate(path) or places.is_house(path):
		var visit = load("res://scenes/estate/estate_visit.gd")
		if visit.leaving_for_visit():
			return "Heading to %s estate..." % visit.possessive(visit.owner_name())
		return "Heading to your estate..."
	var info: Dictionary = _titles().caption(path)
	if info.is_empty():
		return "Loading..."
	var lines := String(info["text"]).split("\n")
	var hood := lines[0]
	var place := ""
	if lines.size() > 1:
		place = lines[1]
	# A map teleport names the neighborhood. A tunnel back to the safe zone
	# says playground, and a tunnel onto a street names that street.
	if _teleporting():
		return "Heading to %s..." % hood
	if place == "Playground":
		return "Heading to the Playground..."
	if place.is_empty():
		return "Heading to %s..." % hood
	return "Heading to %s..." % place


## Which neighborhood's colors and picture to use.
func _hood_for(path: String) -> int:
	if path.contains("trolley"):
		return 0
	if path.contains("minigolf"):
		return 17000
	if path.ends_with("shop_interior.tscn"):
		return int(load("res://scenes/interiors/shop_door.gd").hood_id())
	var places = _places()
	if places.is_estate(path) or places.is_house(path):
		return 16000
	var zone := int(_titles().zone_of(path))
	return zone - posmod(zone, 1000)


func _dress(hood: int) -> void:
	var colors: Array = _COLORS.get(hood, _COLORS[2000])
	var sky := _sky.material as ShaderMaterial
	sky.set_shader_parameter("high", colors[0])
	sky.set_shader_parameter("low", colors[1])
	sky.set_shader_parameter("far_hill", colors[2])
	sky.set_shader_parameter("near_hill", colors[3])
	sky.set_shader_parameter("city", 1.0 if (hood >= 10000 and hood < 15000) or hood == 20000 else 0.0)
	sky.set_shader_parameter("stars", 1.0 if hood == 9000 else 0.0)
	var place := _PLACES_ON_MAP.area(hood)
	_photo.visible = not place.is_empty()
	if _photo.visible:
		var sheet := _PLACES_ON_MAP.SHEET
		var wide := float(place["size"])
		var middle: Vector2 = ((place["at"] as Vector2) - Vector2(0.0, wide * 0.13)) / sheet
		var photo := _photo.material as ShaderMaterial
		photo.set_shader_parameter("middle", middle)
		photo.set_shader_parameter("reach", Vector2(wide, wide) * 0.56 / sheet)
		photo.set_shader_parameter("haze", colors[1])


func _teleporting() -> bool:
	var arrival = load("res://scenes/playgrounds/playground_toon.gd")
	return arrival != null and bool(arrival.teleport_in)


func _places():
	return load("res://scenes/places/hood_places.gd")


func _titles():
	return load("res://scenes/places/zone_title.gd")


func _tip_for(path: String) -> String:
	var tips := _GENERAL
	var places = _places()
	if path.contains("trolley"):
		tips = _MINIGAME
	elif places.is_estate(path) or places.is_house(path):
		tips = _ESTATE
	elif path.contains("goofy_speedway") or path.contains("kart_shop") or path.contains("kart_race"):
		tips = _KARTING
	elif path.contains("minigolf"):
		tips = _GOLF
	elif path.contains("cog_hq"):
		tips = _COGHQ
	elif path.contains("/streets/"):
		tips = _STREET
	return tips[randi() % tips.size()]


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 2.0:
		return
	_sky.position = Vector2.ZERO
	_sky.size = view
	(_sky.material as ShaderMaterial).set_shader_parameter("aspect", view.x / view.y)
	# The picture and the tip card share the middle. A place that is not on the
	# map has only the card.
	var card_x := 0.36 if _photo.visible else 0.0
	_place(_card, view, card_x, -0.19, 1.16, 0.72)
	_card.queue_redraw()
	_place(_photo, view, -0.62, -0.19, 0.72, 0.72)
	ToonGui.style_label(_tip, _TIP, _px(view, 0.068), Color(0, 0, 0, 0), 0)
	_place(_tip, view, card_x, -0.27, 1.02, 0.46)
	_place(_bar, view, 0.0, -0.86, 0.12 * _BAR_SHAPE, 0.12)
	_pie.size = Vector2.ONE * float(_px(view, 0.21))
	_pie.pivot_offset = _pie.size * 0.5
	var heading_px := _px(view, 0.12)
	var room := view.x * 0.94
	var wide := ToonGui.sign_font().get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, heading_px).x
	if wide > room:
		heading_px = int(float(heading_px) * room / wide)
	ToonGui.style_sign(_heading, _HEADING, heading_px, _HEADING_INK, 0)
	_heading.size = Vector2(view.x, float(_px(view, 0.17)))
	_heading.position = Vector2(0.0, _point(view, 0.0, -0.675).y - _heading.size.y * 0.5)
	var thick := maxf(float(heading_px) * 0.075, 1.5)
	for index: int in _heading_ink.size():
		var ink := _heading_ink[index]
		ink.text = _heading.text
		ToonGui.style_sign(ink, _HEADING_INK, heading_px, _HEADING_INK, 0)
		ink.size = _heading.size
		# A little lower than it is wide, so the words stand off the hills.
		ink.position = _heading.position + Vector2.from_angle(TAU * float(index) / 8.0) * thick + Vector2(0.0, thick * 0.5)
	_move()


## The tip sits on the same bright card as a ToonTask, with its gold medal.
func _draw_card() -> void:
	var box := _card.size
	if box.y < 20.0:
		return
	var tall := box.y
	var edge := tall * 0.026
	_ART.card(_card, Rect2(Vector2.ZERO, box), tall * 0.1, _TIP_TINT, edge)
	var band := Rect2(edge * 2.0, edge * 2.0, box.x - edge * 4.0, tall * 0.17)
	_ART.blob(_card, band, tall * 0.075, _TIP_TINT.lightened(0.3), _TIP_TINT.darkened(0.12))
	_ART.write(_card, "Toon Tip", band.get_center(), int(tall * 0.135), box.x * 0.6, Color.WHITE, _ART.INK, maxi(int(tall * 0.034), 3), 0.5, ToonGui.sign_font())
	_ART.medal(_card, Vector2(tall * 0.17, tall * 0.13), tall * 0.155, Color(1.0, 0.62, 0.3), _TIP_ICON, 0.0)


## The parts that change every frame.
func _move() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 2.0:
		return
	(_sky.material as ShaderMaterial).set_shader_parameter("age", _age)
	_place(_logo, view, 0.0, 0.565 + sin(_age * 1.6) * 0.008, 1.02, 1.02)
	var bar := _bar.material as ShaderMaterial
	bar.set_shader_parameter("age", _age)
	bar.set_shader_parameter("ratio", _shown)
	# The pie rolls without slipping: once round for each trip of its own rim.
	var reach := _bar.size.x * 0.5 * (1.0 - 0.24 / _BAR_SHAPE)
	var along := lerpf(-reach, reach, _shown)
	_pie.position = _bar.position + _bar.size * 0.5 + Vector2(along, 0.0) - _pie.size * 0.5
	_pie.rotation = along / maxf(_pie.size.x * 0.5, 1.0)


func _painted(paint: Shader) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = paint
	rect.material = material
	add_child(rect)
	return rect


func _picture(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect


func _words() -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label


func _place(control: Control, view: Vector2, x: float, z: float, width: float, height: float) -> void:
	ToonGui.place(control, view, x, z, width, height)


func _point(view: Vector2, x: float, z: float) -> Vector2:
	var unit := view.y * 0.5
	return Vector2(view.x * 0.5 + x * unit, view.y * 0.5 - z * unit)


func _px(view: Vector2, amount: float) -> int:
	return maxi(int(round(amount * view.y * 0.5)), 1)
