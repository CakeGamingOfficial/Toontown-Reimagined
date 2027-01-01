extends "res://scenes/gui/bright_screen.gd"

## Playing the slot machine. Pull the lever, press Spin or use the space bar. The reels stop one
## at a time, and the last one takes longer when the first two match. slot_odds.gd decides what
## comes up and pays it out; this only shows it. Three Cogs start the pie throw in slot_bonus.gd.

const _ODDS := preload("res://scenes/slots/slot_odds.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _BONUS := preload("res://scenes/slots/slot_bonus.gd")
const _VAULT := preload("res://scenes/slots/slot_vault.gd")
const _PARTY := preload("res://scenes/slots/slot_party.gd")
const _SIGN := preload("res://scenes/slots/slot_sign.gd")
const _POT := preload("res://scenes/slots/slot_pot.gd")
const _ROUND := preload("res://scenes/slots/slot_button.gd")
const _JAR := preload("res://scenes/gui/bean_jar.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _PICTURES: Array[Texture2D] = [
	preload("res://assets/gui/tutorial/gags/inventory_wedding.png"),
	preload("res://assets/gui/quests/icons/trolley.png"),
	preload("res://assets/gui/quests/icons/package.png"),
	preload("res://assets/gui/quests/jellybean.png"),
	preload("res://assets/gui/tutorial/gags/inventory_creampie.png"),
	preload("res://assets/gui/tutorial/gags/inventory_squirt_flower.png"),
	preload("res://assets/gui/tutorial/gags/inventory_bannana_peel.png"),
	preload("res://assets/gui/quests/icons/cog.png"),
]
## What is behind each picture on the reels.
const _GLOWS: Array[Color] = [
	Color(1.0, 0.8, 0.2), Color(0.35, 0.8, 1.0), Color(0.95, 0.5, 0.9), Color(0.6, 0.9, 0.35),
	Color(1.0, 0.92, 0.7), Color(1.0, 0.65, 0.5), Color(1.0, 0.95, 0.45), Color(0.62, 0.64, 0.72),
]
const _RED := Color(0.86, 0.16, 0.2)
const _GOLD := Color(1.0, 0.8, 0.3)
const _DEEP := Color(0.4, 0.05, 0.14)
const _NIGHT := Color(0.16, 0.05, 0.2)
const _REEL := Rect2(62.0, 172.0, 200.0, 236.0)
const _GAP := 210.0
const _ROW := 156.0
## Where the lever turns, and the part of the card that it can reach.
const _LEVER := Vector2(742.0, 356.0)
const _LEVER_BOX := Rect2(718.0, 140.0, 100.0, 300.0)
## The round top of the machine, and how wide and high it is from there.
const _DOME_HUB := Vector2(372.0, 152.0)
const _DOME := Vector2(316.0, 130.0)
## The middle of everything that flies out of the reels.
const _MIDDLE := Vector2(372.0, 290.0)
const _STOPS_AT: PackedFloat32Array = [1.0, 1.55, 2.1]
## How much longer the last reel takes when the first two match.
const _TEASE := 1.7
## The order of the prizes on the board.
const _BOARD: PackedInt32Array = [_ODDS.CAKE, _ODDS.TROLLEY, _ODDS.GIFT, _ODDS.COG, _ODDS.BEAN, _ODDS.PIE, _ODDS.FLOWER, _ODDS.BANANA]
const _CHIPS: Array[Color] = [Color(0.25, 0.6, 0.95), Color(0.3, 0.72, 0.35), Color(0.6, 0.35, 0.85), Color(0.9, 0.2, 0.25)]
const _SFX := "res://assets/audio/sfx/"
const _BATTLE := "res://assets/audio/battle/"
const _COG_LINES: PackedStringArray = ["The Cogs gobbled up your bet!", "The Cogs call that a service fee!", "Those Cogs took a big bite!"]
const _MISS_LINES: PackedStringArray = ["So close! Spin again!", "No luck. Try again!", "Almost! One more spin?", "The reels are warming up!"]

## The slot machine in the room. Its lights go wild on a jackpot.
var machine: Node3D
var _bet := 1
var _strips: Array[PackedInt32Array] = []
var _spots: PackedFloat32Array = [1.0, 1.0, 1.0]
var _last_tick: PackedInt32Array = [0, 0, 0]
var _stopped: PackedByteArray = [1, 1, 1]
var _bounce: PackedFloat32Array = [0.0, 0.0, 0.0]
var _result: Dictionary = {}
## The spin that is still waiting to be counted, and how the pie throw is going.
var _uncounted: Dictionary = {}
var _pies := Vector2i(-1, 0)
var _run := -1.0
var _tease := false
var _clock := 0.0
var _pull := 0.0
var _line := "Match the pictures to win jellybeans!"
var _line_age := 9.0
var _shown_beans := 0.0
## The jellybeans from before this win.
var _had := 0.0
var _beans := 0
var _shown_win := 0.0
var _win := 0
var _lit := -1
var _shake := 0.0
var _free_won := 0
var _tray := 0
var _wait := 0.0
## What the sign says, which climbs up to the real jackpot.
var _shown_pot := 0.0
var _bets: Array[_ROUND] = []
var _spin: _ROUND
var _close: Button
var _rays := Control.new()
var _glass: Array[Control] = []
var _front := Control.new()
var _air := _PARTY.new()
var _game: Control
var _vault: Control
var _sounds: Dictionary = {}


func _init() -> void:
	super()
	name = "SlotMachine"
	wide = 1124.0
	tall = 696.0
	dim = 0.62


func _build() -> void:
	_rays.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rays.draw.connect(_draw_rays)
	add_child(_rays)
	move_child(_rays, card.get_index())
	for reel in 3:
		_strips.append(PackedInt32Array([_ODDS.draw_reel(), [_ODDS.CAKE, _ODDS.BEAN, _ODDS.CAKE][reel], _ODDS.draw_reel()]))
		var glass := Control.new()
		glass.clip_contents = true
		glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glass.draw.connect(_draw_reel.bind(reel, glass))
		card.add_child(glass)
		_glass.append(glass)
	_front.mouse_filter = Control.MOUSE_FILTER_STOP
	_front.gui_input.connect(_on_lever)
	_front.draw.connect(_draw_lever)
	card.add_child(_front)
	for index in _ODDS.BETS.size():
		var bet := _round(str(_ODDS.BETS[index]), _CHIPS[index], _choose.bind(index))
		bet.chip = true
		bet.tooltip_text = "%d jellybeans a spin" % _ODDS.BETS[index]
		_bets.append(bet)
	_spin = _round("SPIN!", LOOK.GREEN, pull)
	_close = BUTTON.make(card, "no", "", LOOK.RED, _escape, "Close")
	_air.set_anchors_preset(Control.PRESET_FULL_RECT)
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_air)
	var took := _ODDS.collect()
	_beans = _BEANS.spendable()
	_shown_beans = float(_beans)
	if took > 0:
		_say("You took %s jellybeans out of the tray!" % commas(took))
	_bet = 1 if _beans >= _ODDS.BETS[1] else 0
	_look_over_bets()


func _round(said: String, tint: Color, action: Callable) -> _ROUND:
	var made := _ROUND.new()
	made.words = said
	made.tint = tint
	made.pressed.connect(action)
	card.add_child(made)
	return made


## Three cakes would win the jackpot that everyone shares.
func _is_mega() -> bool:
	return _ODDS.BETS[_bet] == _ODDS.BETS[-1] and _SIGN.shared()


func _seat() -> void:
	for reel in 3:
		_glass[reel].position = (_REEL.position + Vector2(_GAP * float(reel), 0.0)) * k
		_glass[reel].size = _REEL.size * k
	_front.position = _LEVER_BOX.position * k
	_front.size = _LEVER_BOX.size * k
	for index in _bets.size():
		_bets[index].seat(229.0 + 71.0 * float(index), 584.0, 66.0, 66.0, k)
		_bets[index].letters = 23.0
	_spin.seat(528.0, 490.0, 172.0, 172.0, k)
	_spin.letters = 40.0
	_close.call("seat", wide - 42.0, 20.0, 42.0, 42.0, k)
	_air.by = k


func _play(path: String, pitch := 1.0) -> void:
	var speaker := _sounds.get(path) as AudioStreamPlayer
	if speaker == null:
		speaker = ToonAudio.effect_player()
		speaker.stream = load(path) as AudioStream
		speaker.max_polyphony = 4
		add_child(speaker)
		_sounds[path] = speaker
	speaker.pitch_scale = pitch
	speaker.play()


func busy() -> bool:
	return _run >= 0.0 or _game != null or _vault != null or _wait > 0.0


func _choose(index: int) -> void:
	if busy() or not _ODDS.free_games().is_empty():
		return
	_bet = index
	_look_over_bets()


## The chosen bet is gold. Bets the Toon cannot pay are grey.
func _look_over_bets() -> void:
	_tray = _ODDS.tray() if _run < 0.0 else _tray
	var free := _ODDS.free_games()
	if not free.is_empty():
		_bet = maxi(_ODDS.BETS.find(int(free["bet"])), 0)
	for index in _bets.size():
		var off := not free.is_empty() and index != _bet or free.is_empty() and _beans < _ODDS.BETS[index]
		_bets[index].chosen = index == _bet
		_bets[index].disabled = off
		_bets[index].queue_redraw()
	_spin.more = "" if free.is_empty() else "%d free" % int(free["many"])
	_spin.tint = LOOK.GREEN if free.is_empty() else LOOK.PURPLE
	_spin.disabled = busy() or free.is_empty() and _beans < _ODDS.BETS[_bet]
	_spin.queue_redraw()
	card.queue_redraw()


func _say(words: String) -> void:
	_line = words
	_line_age = 0.0
	card.queue_redraw()


func pull() -> void:
	if busy():
		return
	var free := not _ODDS.free_games().is_empty()
	_result = _ODDS.spin(_ODDS.BETS[_bet])
	if _result.is_empty():
		_say("You need %d jellybeans for that bet." % _ODDS.BETS[_bet])
		return
	_uncounted = _result
	_pull = 1.0
	_run = 0.0
	_lit = -1
	_win = 0
	_shown_win = 0.0
	_tease = false
	_beans = int(_result["after"])
	_shown_beans = float(_beans)
	_say("Free game! Good luck!" if free else "Good luck!")
	_play(_SFX + "MG_pairing_card_flip_face_up.ogg", 0.7)
	var reels: PackedInt32Array = _result["reels"]
	for reel in 3:
		# What is showing now, a long run of pictures, and then the one it stops on.
		var old := _strips[reel]
		var at := roundi(_spots[reel])
		var strip := PackedInt32Array([old[at - 1], old[at], old[at + 1]])
		for _more in 15 + reel * 9:
			strip.append(_ODDS.draw_reel())
		strip.append(reels[reel])
		strip.append(_ODDS.draw_reel())
		_strips[reel] = strip
		_spots[reel] = 1.0
		_last_tick[reel] = 1
		_stopped[reel] = 0
	_look_over_bets()


func _process(delta: float) -> void:
	_clock += delta
	_line_age += delta
	_SIGN.look()
	# It stays where it was while the reels turn, so it can't give the win away.
	if _run < 0.0:
		var pot := float(_ODDS.jackpot(_ODDS.BETS[_bet]))
		_shown_pot = pot if _shown_pot <= 0.0 or absf(pot - _shown_pot) > 2000.0 else move_toward(_shown_pot, pot, delta * 40.0)
	_pull = maxf(_pull - delta * 1.6, 0.0)
	_shake = maxf(_shake - delta, 0.0)
	for reel in 3:
		_bounce[reel] = maxf(_bounce[reel] - delta * 3.2, 0.0)
	if _run >= 0.0:
		_roll(delta)
	elif _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_look_over_bets()
	if _shown_win < float(_win):
		_shown_win = minf(_shown_win + maxf(float(_win) * delta / 1.2, 12.0 * delta), float(_win))
		_shown_beans = lerpf(_had, float(_beans), _shown_win / float(_win))
	card.position = _home(get_viewport().get_visible_rect().size) + Vector2(sin(_clock * 71.0), cos(_clock * 57.0)) * _shake * 9.0 * k
	card.queue_redraw()
	_rays.queue_redraw()
	_front.queue_redraw()
	for glass in _glass:
		glass.queue_redraw()


func _roll(delta: float) -> void:
	_run += delta
	var reels: PackedInt32Array = _result["reels"]
	for reel in 3:
		if _stopped[reel] == 1:
			continue
		var ends := _STOPS_AT[reel] + (_TEASE if reel == 2 and _tease else 0.0)
		var goal := float(_strips[reel].size() - 2)
		if reel == 2 and _tease:
			# From where it was when the second reel stopped, slower and slower.
			var part := clampf((_run - _STOPS_AT[1]) / (ends - _STOPS_AT[1]), 0.0, 1.0)
			_spots[2] = lerpf(_slow_from, goal, 1.0 - pow(1.0 - part, 2.6))
		else:
			_spots[reel] = lerpf(1.0, goal, 1.0 - pow(1.0 - clampf(_run / ends, 0.0, 1.0), 1.7))
		if floori(_spots[reel]) != _last_tick[reel]:
			_last_tick[reel] = floori(_spots[reel])
			if reel == 2 or _stopped[reel + 1] == 1 or reel == 0:
				_play(_SFX + "tick_counter.ogg", 1.5 if _tease else 1.0)
		if _run < ends:
			continue
		_spots[reel] = goal
		_stopped[reel] = 1
		_bounce[reel] = 1.0
		_play(_SFX + "MG_pairing_card_flip_face_down.ogg", 0.8 + 0.15 * float(reel))
		if reel == 1 and reels[0] == reels[1] and reels[0] != _ODDS.BANANA:
			_tease = true
			_slow_from = _spots[2]
			_play(_SFX + "m_match_drums.ogg")
			_say(["ONE MORE CAKE FOR THE JACKPOT!", "One more Trolley!", "One more present!", "One more jellybean!", "One more pie!", "One more flower!", "", "One more Cog for the pie throw!"][reels[0]])
		if reel == 2:
			_run = -1.0
			_show_result()

var _slow_from := 1.0


func _exit_tree() -> void:
	_count(false, false)


## Writes down what just happened, also when the Toon walks off in the middle of it.
func _count(perfect: bool, present: bool) -> void:
	_ODDS.settle(_uncounted)
	_uncounted = {}
	if _pies.x >= 0 and not bool(_result["picked"]):
		_ODDS.settle_pies(_pies.y, _pies.x, perfect, present)
	_pies = Vector2i(-1, 0)


func _show_result() -> void:
	_count(false, false)
	var reels: PackedInt32Array = _result["reels"]
	var bet := int(_result["bet"])
	var won := int(_result["won"])
	var item: Dictionary = _result["item"]
	var games := int(_result["games"])
	var three := _ODDS.same(reels) == 3
	_lit = _ODDS.match_of(reels) if won > 0 or games > 0 or not item.is_empty() or bool(_result["bonus"]) else -1
	_win = won
	_had = float(_beans)
	_beans = _BEANS.spendable()
	_wait = 0.25
	if bool(_result["free"]):
		_free_won += won
	var middle := card.position + _MIDDLE * k
	if bool(_result["bonus"]):
		_say("PIE THROW! Splat every Cog you can!")
		_play(_SFX + "MG_pairing_bonus_moves.ogg")
		_wait = 1.5
		get_tree().create_timer(1.3).timeout.connect(_start_bonus.bind(bet))
	elif three and reels[0] == _ODDS.CAKE:
		_say("%s   %s jellybeans!" % ["M E G A   J A C K P O T !" if bool(_result["mega"]) else "J A C K P O T !", commas(won)])
		if bool(_result["picked"]) or ToonNet.is_authority() and not ToonNet.online():
			# Nobody else hears about this one.
			_tell_myself(won, bet)
		_wait = 3.0
		_shake = 1.2
		get_tree().create_timer(2.6).timeout.connect(_open_vault.bind(won))
		_air.jackpot()
		_play(_SFX + "MG_win.ogg")
		_play(_SFX + "SZ_trolley_bell.ogg")
		for cheer in 3:
			get_tree().create_timer(0.4 + 1.3 * float(cheer)).timeout.connect(_play.bind(_SFX + "KART_Applause_%d.ogg" % (cheer + 1)))
		if is_instance_valid(machine) and machine.get_node_or_null("Lights") != null:
			machine.get_node("Lights").set("party", 12.0)
	elif not item.is_empty():
		_say("%s: %s! It's in your mailbox." % ["CASINO PRIZE" if item.has("casino") else "You won a present", _MODEL.title(item)])
		_wait = 1.2
		_air.burst(middle, 70, 8)
		_play(_SFX + "MG_pairing_all_matched.ogg")
	elif games > 0:
		_say("%d FREE GAMES! All aboard!" % games)
		_wait = 0.9
		_air.burst(middle, 60 if three else 24, 0)
		_play(_SFX + "SZ_trolley_bell.ogg")
	elif won >= bet * 8:
		_say("BIG WIN!  %s jellybeans!" % commas(won))
		_wait = 1.0
		_shake = 0.35
		_air.burst(middle, 60, mini(won / bet, 40))
		_play(_SFX + "MG_pairing_all_matched.ogg")
		_play(_SFX + "KART_Applause_4.ogg")
	elif won > bet:
		_say("You won %s jellybeans!" % commas(won))
		_air.burst(middle, 14, 8)
		_play(_SFX + "MG_pairing_match.ogg")
	elif won > 0:
		_say("You won your bet back!")
		_air.burst(middle, 0, 3)
		_play(_SFX + "MG_pairing_match.ogg", 0.85)
	elif reels.count(_ODDS.COG) == 2:
		_say(_COG_LINES[randi() % _COG_LINES.size()])
		_play(_BATTLE + "AA_sound_bikehorn.ogg", 0.7)
		_shake = 0.2
		for reel in 3:
			if reels[reel] == _ODDS.COG:
				_bounce[reel] = 1.6
	else:
		_say(_MISS_LINES[randi() % _MISS_LINES.size()])
	if bool(_result["free"]) and _ODDS.free_games().is_empty() and games == 0:
		var total := _free_won
		_free_won = 0
		_wait = maxf(_wait, 1.6)
		get_tree().create_timer(1.4).timeout.connect(func() -> void: _say("Your free games won %s jellybeans!" % commas(total)))
	_look_over_bets()


static func commas(amount: int) -> String:
	return _POT.commas(amount)


func _tell_myself(won: int, bet: int) -> void:
	var social := ToonSocial.live()
	var style := ToonRoster.selected_style()
	if social != null and style != null:
		social.call("_show_notice", _POT.line(style.display_name(), won, bet == _ODDS.BETS[-1] and bool(_result["picked"])))


# --------------------------------------------------------------- the vault
func _open_vault(won: int) -> void:
	_vault = _VAULT.new()
	_vault.set("won", won)
	_vault.set("mega", bool(_result["mega"]))
	_vault.connect("sound", _play)
	_vault.connect("splash", func(at: Vector2) -> void: _air.burst(at, 0, 70))
	_vault.connect("finished", _close_vault)
	add_child(_vault)
	move_child(_air, -1)


func _close_vault() -> void:
	_vault.queue_free()
	_vault = null
	if (_result["golden"] as Dictionary).is_empty():
		_say("What a win! Spin again?")
	else:
		_say("You also won the GOLDEN SLOT MACHINE! It's in your mailbox.")
	_look_over_bets()


# --------------------------------------------------------------- the pie throw
func _start_bonus(bet: int) -> void:
	_game = _BONUS.new()
	_pies = Vector2i.ZERO
	_game.set("bet", bet)
	_game.connect("hit", _on_hit)
	_game.connect("done", _on_bonus_done)
	_game.connect("sound", _play)
	add_child(_game)
	move_child(_air, -1)


func _on_hit(won: int, at: Vector2) -> void:
	_pies += Vector2i(1, won)
	_beans = _BEANS.spendable()
	_shown_beans = float(_beans)
	_air.burst(at, 10, clampi(won / int(_result["bet"]) * 3, 3, 12))


func _on_bonus_done(won: int, hits: int, perfect: bool) -> void:
	_game.queue_free()
	_game = null
	_win = won
	_shown_win = float(won)
	_wait = 0.8
	if bool(_result["free"]):
		_free_won += won
	_say("You splatted %d Cogs and won %s jellybeans!" % [hits, commas(won)])
	var item := _ODDS.perfect_gift(int(_result["bet"])) if perfect else {}
	_count(perfect, not item.is_empty())
	if perfect:
		_say("PERFECT! Every Cog got pied! You won %s jellybeans!" % commas(won))
		if not item.is_empty():
			_say("PERFECT! You also won: %s! It's in your mailbox." % _MODEL.title(item))
		_air.burst(card.position + _MIDDLE * k, 120, 20)
		_play(_SFX + "MG_win.ogg")
	_play(_SFX + "KART_Applause_2.ogg")
	_look_over_bets()


# --------------------------------------------------------------- drawing
func _draw_rays() -> void:
	var hub := card.position + _MIDDLE * k
	var far := _rays.size.length()
	var strong := 0.16 + (0.3 if _lit == _ODDS.CAKE and _wait > 0.0 else 0.0)
	for ray in 14:
		var turn := TAU * float(ray) / 14.0 + _clock * 0.18
		var tint := Color(1.0, 0.78, 0.25, strong) if ray % 2 == 0 else Color(1.0, 0.3, 0.45, strong)
		var clear := Color(tint, 0.0)
		_rays.draw_polygon(PackedVector2Array([hub, hub + Vector2.from_angle(turn) * far, hub + Vector2.from_angle(turn + 0.26) * far]), PackedColorArray([tint, clear, clear]))


func _paint() -> void:
	var free := not _ODDS.free_games().is_empty()
	_draw_cabinet(free)
	_draw_deck(free)
	_draw_board()


## Blue and purple for as long as there are free games.
func _draw_cabinet(free: bool) -> void:
	var shade := Color(0.0, 0.0, 0.0, 0.4)
	var high := Color(0.36, 0.34, 0.95) if free else _RED.lightened(0.12)
	var low := Color(0.2, 0.07, 0.42) if free else _DEEP
	# The round top, with the star and the sign.
	_dome(_DOME.x + 10.0, _DOME.y + 10.0, Color(0.8, 0.48, 0.1), 5.0)
	_dome(_DOME.x + 10.0, _DOME.y + 10.0, _GOLD.lightened(0.2), 0.0)
	_dome(_DOME.x, _DOME.y, _NIGHT, 0.0)
	var hub := _DOME_HUB * k
	for ray in 9:
		var turn := PI + PI * (float(ray) * 2.0 + 0.5) / 18.0
		var near := Vector2.from_angle(turn) * _DOME * k
		var far := Vector2.from_angle(turn + PI / 18.0) * _DOME * k
		card.draw_colored_polygon(PackedVector2Array([hub, hub + near, hub + far]), Color(0.45, 0.16, 0.52, 0.8))
	LOOK.ART.blob(card, Rect2(box(20.0, 138.0, 704.0, 552.0).position + Vector2(0.0, 6.0 * k), Vector2(704.0, 552.0) * k), 30.0 * k, shade, shade)
	LOOK.ART.blob(card, box(20.0, 138.0, 704.0, 552.0), 30.0 * k, _GOLD.lightened(0.25), Color(0.8, 0.48, 0.1))
	LOOK.ART.blob(card, box(28.0, 146.0, 688.0, 536.0), 24.0 * k, high, low)
	var step := int(_clock * (9.0 if _lit >= 0 or _tease else 3.5))
	for bulb in 23:
		var turn := PI + PI * (float(bulb) + 0.5) / 23.0
		_bulb(hub + Vector2.from_angle(turn) * (_DOME + Vector2.ONE * 5.0) * k, (bulb + step) % 3 == 0)
	var glow := 0.5 + 0.5 * sin(_clock * 3.0)
	var ink := Color(1.0, 0.86, 0.3).lerp(Color.WHITE, glow * 0.4)
	if free:
		var many := int(_ODDS.free_games()["many"])
		LOOK.ART.write(card, "FREE GAMES", Vector2(_DOME_HUB.x, 52.0) * k, int(30.0 * k), 360.0 * k, Color(0.6, 0.95, 1.0), Color(0.1, 0.1, 0.5), int(8.0 * k))
		_digits("%d LEFT" % many, 98.0, Color(0.75, 1.0, 1.0))
	else:
		var mega := _is_mega()
		LOOK.ART.write(card, "MEGA JACKPOT" if mega else "JACKPOT", Vector2(_DOME_HUB.x, 50.0) * k, int(30.0 * k), 360.0 * k, ink, Color(0.6, 0.05, 0.2), int(9.0 * k))
		_digits(commas(roundi(_shown_pot)), 98.0, ink)
	# The window the reels are behind.
	LOOK.ART.blob(card, box(44.0, 156.0, 656.0, 268.0), 22.0 * k, _GOLD.lightened(0.35), Color(0.78, 0.44, 0.08))
	LOOK.ART.blob(card, box(54.0, 166.0, 636.0, 248.0), 14.0 * k, _NIGHT, Color(0.08, 0.02, 0.1))
	for bulb in 16:
		var x := 62.0 + 41.3 * float(bulb)
		_bulb(Vector2(x, 161.0) * k, (bulb + step) % 3 == 0, 0.75)
		_bulb(Vector2(x, 419.0) * k, (bulb - step) % 3 == 0, 0.75)
	# An arrow on each side shows which line counts.
	var beat := 3.0 * sin(_clock * 4.0)
	for side: float in [-1.0, 1.0]:
		var tip := Vector2(372.0 + side * (312.0 - beat), 290.0) * k
		card.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(side * 26.0, -20.0) * k, tip + Vector2(side * 26.0, 20.0) * k]), Color(1.0, 0.9, 0.35))


func _dome(rx: float, ry: float, tint: Color, down: float) -> void:
	var points := PackedVector2Array()
	for step in 41:
		points.append((_DOME_HUB + Vector2.from_angle(PI + PI * float(step) / 40.0) * Vector2(rx, ry) + Vector2(0.0, down)) * k)
	card.draw_colored_polygon(points, tint)


func _bulb(at: Vector2, lit: bool, by := 1.0) -> void:
	if lit:
		card.draw_circle(at, 10.0 * by * k, Color(1.0, 0.9, 0.4, 0.3))
	card.draw_circle(at, 5.2 * by * k, Color(1.0, 0.98, 0.78) if lit else Color(0.72, 0.36, 0.1))


## A number on the sign, one dark tile for each digit.
func _digits(words: String, y: float, ink: Color) -> void:
	var step := minf(46.0, 420.0 / float(words.length()))
	var total := 0.0
	for index in words.length():
		total += step * (0.45 if words[index] in [",", " "] else 1.0)
	var x := _DOME_HUB.x - total * 0.5
	for index in words.length():
		var thin := words[index] in [",", " "]
		var w := step * (0.45 if thin else 1.0)
		if not thin:
			LOOK.ART.blob(card, box(x + 1.5, y - 29.0, w - 3.0, 58.0), 8.0 * k, Color(0.03, 0.01, 0.06), Color(0.2, 0.07, 0.25))
		LOOK.ART.write(card, words[index], Vector2(x + w * 0.5, y + (8.0 if thin else 0.0)) * k, int(50.0 * k), w * 1.1 * k, ink)
		x += w


func _draw_deck(free: bool) -> void:
	# What just happened.
	var pop := 1.0 + 0.16 * maxf(0.0, 1.0 - _line_age * 4.0)
	LOOK.ART.blob(card, box(44.0, 432.0, 656.0, 44.0), 18.0 * k, _GOLD.lightened(0.1), Color(0.78, 0.44, 0.08))
	LOOK.ART.blob(card, box(48.0, 436.0, 648.0, 36.0), 14.0 * k, Color(0.08, 0.02, 0.1), Color(0.24, 0.09, 0.3))
	LOOK.ART.write(card, _line, Vector2(372.0, 454.0) * k, int(23.0 * pop * k), 620.0 * k, LOOK.YELLOW if _lit >= 0 else Color.WHITE)
	# The jellybeans this Toon has.
	LOOK.ART.blob(card, box(44.0, 490.0, 168.0, 178.0), 20.0 * k, SHEET.PAPER, Color(0.98, 0.9, 0.72))
	card.draw_texture_rect(_JAR.art(clampf(_shown_beans / 12000.0, 0.08, 1.0)), box(73.0, 494.0, 110.0, 110.0), false)
	put(commas(roundi(_shown_beans)), 128.0, 622.0, 29.0, 152.0)
	# The jar, the bank and the vault are all full.
	put("%s in the tray" % commas(_tray) if _tray > 0 else "jellybeans", 128.0, 649.0, 15.0, 152.0, Color(0.75, 0.3, 0.1))
	# What this spin won.
	LOOK.ART.blob(card, box(226.0, 490.0, 284.0, 66.0), 16.0 * k, _GOLD.lightened(0.1), Color(0.78, 0.44, 0.08))
	LOOK.ART.blob(card, box(231.0, 495.0, 274.0, 56.0), 12.0 * k, Color(0.02, 0.07, 0.05), Color(0.05, 0.17, 0.11))
	put("WIN", 246.0, 523.0, 22.0, 60.0, _GOLD, 0.0)
	var won := Color(0.45, 1.0, 0.5) if _win > 0 else Color(0.25, 0.45, 0.33)
	put(commas(roundi(_shown_win)), 494.0, 523.0, 42.0, 180.0, won, 1.0)
	var bet := _ODDS.BETS[_bet]
	put("FREE GAMES, BET %d" % bet if free else "CHOOSE YOUR BET", 368.0, 574.0, 18.0, 280.0, Color(1.0, 0.92, 0.6))
	var tip := "%d jellybeans a spin" % bet
	if _ODDS.BETS[-1] != bet and _SIGN.shared() and not free:
		tip = "Bet %d for the Mega Jackpot!" % _ODDS.BETS[-1]
	put(tip, 368.0, 665.0, 16.0, 284.0, Color(1.0, 0.92, 0.6))


func _draw_reel(reel: int, glass: Control) -> void:
	var size := glass.size
	glass.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.98, 0.92))
	var spot := _spots[reel]
	var hop := sin(_bounce[reel] * PI * 2.0) * _bounce[reel] * 14.0 * k
	var strip := _strips[reel]
	var moving := _stopped[reel] == 0
	for index in range(maxi(floori(spot) - 1, 0), mini(floori(spot) + 3, strip.size())):
		var hub := Vector2(size.x * 0.5, size.y * 0.5 - (float(index) - spot) * _ROW * k + hop)
		var picture := strip[index]
		var chosen := not moving and index == roundi(spot) and picture == _lit
		_draw_picture(glass, picture, hub, (70.0 + (7.0 * sin(_clock * 9.0) if chosen else 0.0)) * k, chosen)
	# Darker at the top and bottom, so the reel looks round.
	var dark := Color(0.15, 0.04, 0.2, 0.75)
	var clear := Color(dark, 0.0)
	for top: bool in [true, false]:
		var from := 0.0 if top else size.y
		var to := size.y * (0.24 if top else 0.76)
		glass.draw_polygon(PackedVector2Array([Vector2(0.0, from), Vector2(size.x, from), Vector2(size.x, to), Vector2(0.0, to)]), PackedColorArray([dark, dark, clear, clear]))
	# The light on the glass.
	glass.draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.1, 0.0), Vector2(size.x * 0.34, 0.0), Vector2(size.x * 0.12, size.y), Vector2(-size.x * 0.12, size.y)]), Color(1.0, 1.0, 1.0, 0.13))
	if _tease and reel == 2 and moving:
		glass.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.3, 0.2, 0.55 + 0.45 * sin(_clock * 18.0)), false, 12.0 * k)
	elif _lit >= 0 and not moving and strip[roundi(spot)] == _lit:
		glass.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.85, 0.2, 0.6 + 0.4 * sin(_clock * 12.0)), false, 10.0 * k)


static func _draw_picture(on: CanvasItem, picture: int, hub: Vector2, r: float, chosen := false) -> void:
	var glow := _GLOWS[picture]
	if picture == 0 or chosen:
		for ray in 10:
			var turn := TAU * float(ray) / 10.0 + Time.get_ticks_msec() * 0.0006
			on.draw_colored_polygon(PackedVector2Array([hub, hub + Vector2.from_angle(turn) * r * 1.35, hub + Vector2.from_angle(turn + 0.3) * r * 1.35]), Color(glow, 0.55))
	on.draw_circle(hub, r * 1.02, glow.darkened(0.25), true, -1.0, true)
	on.draw_circle(hub, r * 0.94, glow.lightened(0.45), true, -1.0, true)
	var art := _PICTURES[picture]
	var shape := art.get_size()
	var fit_size := shape * (r * 1.6 / maxf(shape.x, shape.y))
	on.draw_texture_rect(art, Rect2(hub - fit_size * 0.5, fit_size), false)


func _draw_lever() -> void:
	var at := (_LEVER - _LEVER_BOX.position) * k
	# Down while it is pulled, and back up.
	var down := sin(clampf(_pull, 0.0, 1.0) * PI)
	var ball := at + Vector2(14.0, lerpf(-170.0, 40.0, down)) * k
	LOOK.ART.blob(_front, Rect2(at - Vector2(26.0, 44.0) * k, Vector2(46.0, 88.0) * k), 14.0 * k, _GOLD.lightened(0.3), Color(0.72, 0.42, 0.1))
	_front.draw_line(at, ball, Color(0.35, 0.35, 0.42), 17.0 * k, true)
	_front.draw_line(at, ball, Color(0.85, 0.87, 0.93), 9.0 * k, true)
	_front.draw_circle(at, 16.0 * k, Color(0.5, 0.28, 0.08), true, -1.0, true)
	var hot := 0.12 * sin(_clock * 5.0) if not busy() else 0.0
	_front.draw_circle(ball + Vector2(0.0, 4.0) * k, 32.0 * k, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
	_front.draw_circle(ball, 32.0 * k, _DEEP, true, -1.0, true)
	_front.draw_circle(ball, 29.0 * k, _RED.lightened(0.1 + hot), true, -1.0, true)
	_front.draw_circle(ball - Vector2(9.0, 11.0) * k, 9.0 * k, Color(1.0, 1.0, 1.0, 0.75), true, -1.0, true)


## The prizes for this bet, best first. The one that was just won lights up.
func _draw_board() -> void:
	var shade := Color(0.0, 0.0, 0.0, 0.4)
	LOOK.ART.blob(card, box(824.0, 34.0, 292.0, 652.0), 26.0 * k, shade, shade)
	LOOK.ART.blob(card, box(824.0, 28.0, 292.0, 652.0), 26.0 * k, _GOLD.lightened(0.25), Color(0.8, 0.48, 0.1))
	LOOK.ART.blob(card, box(831.0, 35.0, 278.0, 638.0), 20.0 * k, SHEET.PAPER, Color(0.98, 0.9, 0.72))
	_FORM.ribbon(card, "PRIZES", Vector2(970.0, 34.0) * k, int(32.0 * k), _FORM.RED)
	var bet := _ODDS.BETS[_bet]
	put("Three of a kind, bet %d" % bet, 970.0, 74.0, 17.0, 250.0, Color(0.7, 0.3, 0.1))
	for row in _BOARD.size():
		var picture := _BOARD[row]
		var y := 90.0 + 57.0 * float(row)
		var lit := picture == _lit
		if lit:
			LOOK.ART.blob(card, box(839.0, y, 262.0, 54.0), 14.0 * k, Color(1.0, 0.87, 0.35), Color(1.0, 0.7, 0.2))
		elif row % 2 == 0:
			LOOK.ART.blob(card, box(839.0, y, 262.0, 54.0), 14.0 * k, Color(1.0, 0.93, 0.74), Color(0.99, 0.88, 0.64))
		for copy in 3:
			_draw_picture(card, picture, Vector2(864.0 + 31.0 * float(copy), y + 27.0) * k, 18.0 * k)
		var said := commas(bet * _ODDS.THREE[picture])
		match picture:
			_ODDS.CAKE:
				said = "MEGA!" if _is_mega() else said
			_ODDS.TROLLEY:
				said = "%d free games" % _ODDS.FREE_THREE
			_ODDS.GIFT:
				said = "Casino prize!"
			_ODDS.COG:
				said = "Pie throw!"
		put(said, 1094.0, y + 27.0, 25.0 if picture == _ODDS.CAKE else 22.0, 136.0, Color(0.75, 0.1, 0.2) if picture == _ODDS.CAKE else SHEET.RIM, 1.0)
	# Two of a kind.
	card.draw_line(Vector2(850.0, 556.0) * k, Vector2(1090.0, 556.0) * k, Color(0.85, 0.6, 0.3), 2.0 * k)
	for copy in 2:
		_draw_picture(card, _ODDS.TROLLEY, Vector2(868.0 + 34.0 * float(copy), 582.0) * k, 16.0 * k)
	put("%d free games" % _ODDS.FREE_TWO, 1094.0, 582.0, 20.0, 160.0, SHEET.RIM, 1.0)
	put("Other pairs win a little too.", 970.0, 615.0, 16.0, 250.0)
	put("Two Cogs eat your bet!", 970.0, 639.0, 16.0, 250.0, Color(0.7, 0.3, 0.1))


# --------------------------------------------------------------- keys
func _on_lever(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		pull()


func _escape() -> void:
	# The pie throw pays as it goes, so leaving early only gives up the Cogs that are left.
	queue_free()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and (key.keycode == KEY_SPACE or key.keycode == KEY_ENTER):
		get_viewport().set_input_as_handled()
		if not key.echo:
			pull()
		return
	super(event)
