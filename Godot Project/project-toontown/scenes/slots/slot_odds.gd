extends RefCounted

## What the slot machine's reels hold and what each line pays. Every reel has 36 stops, and each
## stop comes up as often as any other, so the odds are the same as on a real machine. Over a
## long time it pays back about 90 of every 100 jellybeans, and a present now and then.

const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _EDITS := preload("res://scenes/catalog/catalog_edits.gd")
const _FURNITURE := preload("res://scenes/interiors/house_furniture.gd")
const _SAVES := preload("res://scenes/toons/toon_saves.gd")
const _FEATS := preload("res://scenes/achievements/achievements.gd")
const _SIGN := preload("res://scenes/slots/slot_sign.gd")
const _PRIZES := preload("res://scenes/slots/slot_prizes.gd")
const _PATH := "user://slots.json"
const _ISSUE := "res://assets/catalog/issue.json"
enum { CAKE, TROLLEY, GIFT, BEAN, PIE, FLOWER, BANANA, COG }
## How many of a reel's 36 stops each picture has.
const STOPS: PackedInt32Array = [3, 3, 5, 4, 5, 5, 4, 7]
const ALL_STOPS := 36
## How many times the bet three of a kind and two of a kind pay. Three presents give a prize,
## three Cogs start the pie throw, and Trolleys give free games.
const THREE: PackedInt32Array = [250, 0, 0, 40, 20, 12, 8, 0]
const TWO: PackedInt32Array = [4, 0, 1, 3, 2, 2, 1, 0]
const FREE_THREE := 15
const FREE_TWO := 3
## The pie throw. Each Cog pays the bet, the gold one three times that, and hitting every one
## of them has a chance at a present.
const COGS := 12
const GOLD_PAYS := 3
## Every time this many are hit in a row, the bet is paid once more.
const COMBO := 4
const PERFECT_GIFT := 0.1
## How often two presents give a casino prize, for each bet.
const PAIR_GIFT: PackedFloat32Array = [0.04, 0.07, 0.1, 0.15]
const BETS: PackedInt32Array = [10, 25, 50, 100]
## The slot machine itself in Clarabelle's list, and what it costs.
const ITEM := 11000
const PRICE := 1500
## Three presents give something worth up to this many times the bet, and beans when the Toon
## already has everything like that.
const GIFT_WORTH := 20
## How often the two biggest bets look through the dearest things in the whole Cattlelog.
const _RARE: PackedFloat32Array = [0.0, 0.0, 0.1, 0.25]
const _KINDS: PackedStringArray = ["furniture", "clothing", "accessory", "window"]


## What the next spin comes up with, for testing. See the ~slots magic word.
static var rigged := PackedInt32Array()


static func for_sale() -> Dictionary:
	return {"kind": "furniture", "id": ITEM, "name": "Slot Machine", "price": PRICE, "gender": ""}


static func draw_reel() -> int:
	var at := randi_range(1, ALL_STOPS)
	for picture in STOPS.size():
		at -= STOPS[picture]
		if at <= 0:
			return picture
	return COG


## The picture two or three reels share, or -1.
static func match_of(reels: PackedInt32Array) -> int:
	if reels[0] == reels[1] or reels[0] == reels[2]:
		return reels[0]
	return reels[1] if reels[1] == reels[2] else -1


static func same(reels: PackedInt32Array) -> int:
	var picture := match_of(reels)
	return 1 if picture < 0 else reels.count(picture)


## What three cakes pay with this bet. The biggest one goes for the Mega Jackpot.
static func jackpot(bet: int) -> int:
	return _SIGN.mega() if bet == BETS[-1] and _SIGN.shared() else bet * THREE[CAKE]


static func pays(reels: PackedInt32Array, bet: int) -> int:
	var picture := match_of(reels)
	if picture < 0:
		return 0
	return bet * (THREE[picture] if same(reels) == 3 else TWO[picture])


## Takes the bet and settles everything at once, so closing the game in the middle of a spin
## loses nothing. The screen shows it bit by bit. Empty when the Toon cannot pay.
static func spin(bet: int) -> Dictionary:
	var kept := free_games()
	var free := not kept.is_empty()
	if free:
		bet = int(kept["bet"])
		_keep_free(int(kept["many"]) - 1, bet)
	elif not BETS.has(bet) or not _BEANS.take_beans(bet):
		return {}
	collect()
	var reels := PackedInt32Array([draw_reel(), draw_reel(), draw_reel()])
	# A picked spin is only for looking at, so it stays away from the Mega Jackpot.
	var picked := rigged.size() == 3
	if picked:
		reels = rigged
		rigged = PackedInt32Array()
	var after := _BEANS.spendable()
	var won := pays(reels, bet)
	var cakes := same(reels) == 3 and reels[0] == CAKE
	var mega := cakes and bet == BETS[-1] and not picked and _SIGN.shared()
	if mega:
		won = _SIGN.mega()
	if not picked:
		_SIGN.spun(bet, free)
		if cakes:
			_SIGN.won(bet, won, mega)
	var item := {}
	if same(reels) == 3 and reels[0] == GIFT:
		# Casino prizes come first. A Toon who has them all gets something of Clarabelle's.
		item = _PRIZES.give(BETS.find(bet))
		if item.is_empty():
			item = pick_item(bet)
			if item.is_empty():
				won = bet * GIFT_WORTH
			else:
				_CLOSET.order(item, true)
	elif match_of(reels) == GIFT and randf() < PAIR_GIFT[BETS.find(bet)]:
		item = _PRIZES.give(BETS.find(bet))
	var golden := {}
	if mega and not _CLOSET.owns(_PRIZES.golden()):
		golden = _PRIZES.golden()
		_CLOSET.order(golden, true)
	var more := 0
	if match_of(reels) == TROLLEY:
		more = FREE_THREE if same(reels) == 3 else FREE_TWO
		_keep_free(int(free_games().get("many", 0)) + more, bet)
	_pay(won)
	return {
		"reels": reels, "bet": bet, "won": won, "item": item, "games": more, "free": free, "after": after, "mega": mega, "picked": picked, "golden": golden,
		"bonus": same(reels) == 3 and reels[0] == COG,
	}


## Counts a spin for the My Stats page and the achievements. The screen calls this once the reels have
## stopped, so an achievement does not give away how the spin ends.
static func settle(result: Dictionary) -> void:
	if result.is_empty() or bool(result["picked"]):
		return
	var reels: PackedInt32Array = result["reels"]
	var three := same(reels) == 3
	_FEATS.note_all({
		"slot:spins": 1, "slot:free": int(result["free"]), "slot:spent": 0 if result["free"] else int(result["bet"]), "slot:won": int(result["won"]),
		"slot:jackpots": int(three and reels[0] == CAKE), "slot:mega": int(result["mega"]), "slot:aboard": int(three and reels[0] == TROLLEY),
		"slot:cogs": int(reels.count(COG) == 2), "slot:gifts": int(not (result["item"] as Dictionary).is_empty()) + int(not (result["golden"] as Dictionary).is_empty()),
	}, {"slot:best": int(result["won"])})


## The same for a pie throw that is over, or that the Toon walked out of.
static func settle_pies(won: int, hits: int, perfect: bool, present: bool) -> void:
	_FEATS.note_all({"slot:pies": 1, "slot:pied": hits, "slot:won": won, "slot:perfect": int(perfect), "slot:gifts": int(present)}, {"slot:best": won})


## A Cog was hit in the pie throw.
static func pay_hit(bet: int, gold: bool) -> int:
	var won := bet * (GOLD_PAYS if gold else 1)
	_pay(won)
	return won


## Beans that do not fit in the jar, the bank or the vault stay in the machine's tray, so a
## jackpot is never wasted.
static func _pay(won: int) -> void:
	if won <= 0:
		return
	var had := _BEANS.spendable()
	_BEANS.add_beans(won, false)
	var left := won - (_BEANS.spendable() - had)
	if left > 0:
		_keep({"tray": tray() + left})


static func tray() -> int:
	return int(_row().get("tray", 0))


## Takes what fits out of the tray.
static func collect() -> int:
	var waiting := tray()
	if waiting <= 0:
		return 0
	var had := _BEANS.spendable()
	_BEANS.add_beans(waiting, false)
	var took := _BEANS.spendable() - had
	if took > 0:
		_keep({"tray": waiting - took})
	return took


## Every Cog was hit, which gives a casino prize. A Toon who has them all gets a present now and then.
static func perfect_gift(bet: int) -> Dictionary:
	var prize := _PRIZES.give(BETS.find(bet))
	if not prize.is_empty():
		return prize
	if randf() >= PERFECT_GIFT:
		return {}
	var item := pick_item(bet)
	if not item.is_empty():
		_CLOSET.order(item, true)
	return item


## The free games this Toon still has, as {"many", "bet"}. They wait until the Toon comes back.
static func free_games() -> Dictionary:
	var row := _row()
	return row if int(row.get("many", 0)) > 0 else {}


static func _keep_free(many: int, bet: int) -> void:
	_keep({"many": maxi(many, 0), "bet": bet})


static func _row() -> Dictionary:
	return _SAVES.row(_PATH, ToonRoster.selected_index())


static func _keep(changed: Dictionary) -> void:
	_SAVES.keep(_PATH, ToonRoster.selected_index(), _row().merged(changed, true))


## Something from any week or season of the Cattlelog that this Toon does not have. A bigger
## bet gives something dearer.
static func pick_item(bet: int) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_ISSUE))
	if not parsed is Dictionary:
		return {}
	var style := ToonRoster.selected_style()
	var rows: Array = []
	for week: Array in (parsed as Dictionary).get("weeks", []):
		rows.append_array(week)
	for month: Dictionary in (parsed as Dictionary).get("months", []):
		rows.append_array(month.get("items", []))
	var most := bet * GIFT_WORTH
	var fits := rows.filter(func(item: Variant) -> bool: return item is Dictionary and _would_do(item, style))
	var found: Array = []
	if randf() < _RARE[BETS.find(bet)]:
		found = fits.filter(func(item: Dictionary) -> bool: return int(item["price"]) > 2000)
	for least: float in [0.4, 0.0]:
		if found.is_empty():
			found = fits.filter(func(item: Dictionary) -> bool: return int(item["price"]) <= most and int(item["price"]) >= most * least)
	if found.is_empty():
		return {}
	var item: Dictionary = (found.pick_random() as Dictionary).duplicate(true)
	item["name"] = _MODEL.title(item)
	return item


static func _would_do(item: Dictionary, style: ToonStyle) -> bool:
	var kind := String(item.get("kind", ""))
	if not _KINDS.has(kind) or int(item.get("price", 0)) <= 0:
		return false
	var gender := String(item.get("gender", ""))
	if gender != "" and (style == null or gender != style.gender):
		return false
	if kind == "furniture":
		var piece := str(int(item.get("id", -1)))
		if not _FURNITURE.known(piece) or _FURNITURE.is_trunk(piece):
			return false
	elif kind != "window" and _CLOSET.toon_bound(item):
		return false
	return not _EDITS.taken_over(item) and not _CLOSET.owns(item)
