extends RefCounted

## The Mega Jackpot, which every slot machine on the server shares. A little of each spin goes
## into it, and the next Toon to get three cakes with the biggest bet takes it all. The server
## keeps it on the disk and tells everyone who won. Messages travel through toon_social.gd with
## the kind "slots". The game's own side is slot_sign.gd.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _PATH := "user://slot_pot.json"
const BETS: PackedInt32Array = [10, 25, 50, 100]
## What three cakes pay with the biggest bet, so the Mega Jackpot is never less than that.
const LEAST := 25000
const MOST := 1000000
## How many of every 100 jellybeans bet go into it.
const _SHARE := 5
## The reels can't go faster than this.
const _SPIN_MS := 1500
## A win has to follow a spin, and nobody wins twice this soon.
const _WIN_MS := 20000
## The winner's reels are still turning when the news gets here.
const _HOLD := 4.5

var _social: ToonSocial
## In hundredths of a jellybean, because a share of a small bet is not a whole one.
var _pot := LEAST * 100
var _loaded := false
var _dirty := false
var _wait := 0.0
## By peer: when they last spun and with what bet, and when they last won.
var _spun: Dictionary[int, Array] = {}
var _won: Dictionary[int, int] = {}
var _news: Array[Dictionary] = []


func _init(social: ToonSocial) -> void:
	_social = social


func beans() -> int:
	_open()
	return _pot / 100


func handle(msg: Dictionary, peer: int) -> void:
	_open()
	var now := Time.get_ticks_msec()
	var bet := int(msg.get("bet", 0))
	match String(msg.get("do", "")):
		"spin":
			if not BETS.has(bet) or _spun.has(peer) and now - int(_spun[peer][0]) < _SPIN_MS:
				return
			_spun[peer] = [now, bet]
			# A free game costs nothing, so nothing goes in.
			if not bool(msg.get("free", false)):
				_pot = mini(_pot + bet * _SHARE, MOST * 100)
				_dirty = true
		"won":
			_win(msg, peer, bet, now)
	_social._tell(peer, {"kind": "slots", "do": "pot", "beans": beans()})


func _win(msg: Dictionary, peer: int, bet: int, now: int) -> void:
	var spun: Array = _spun.get(peer, [])
	if spun.is_empty() or int(spun[1]) != bet or now - int(spun[0]) > _WIN_MS or _won.has(peer) and now - _won[peer] < _WIN_MS:
		return
	_won[peer] = now
	var mega := bool(msg.get("mega", false)) and bet == BETS[-1]
	var won := bet * (LEAST / BETS[-1])
	if mega:
		won = clampi(int(msg.get("beans", 0)), LEAST, beans())
		_pot = LEAST * 100
		_dirty = true
		_save()
	var called := String(ToonNet.latest("toon:%d" % peer).get("name", "")).strip_edges().left(40)
	_news.append({"wait": _HOLD, "text": line("A Toon" if called == "" else called, won, mega)})


static func line(called: String, won: int, mega: bool) -> String:
	var many := commas(won)
	if mega:
		return "%s won the MEGA JACKPOT of %s jellybeans on a slot machine!" % [called, many]
	return "%s hit the slot machine jackpot and won %s jellybeans!" % [called, many]


static func commas(amount: int) -> String:
	var words := str(amount)
	for at in range(words.length() - 3, 0, -3):
		words = words.insert(at, ",")
	return words


func tick(delta: float) -> void:
	for row: Dictionary in _news.duplicate():
		row["wait"] = float(row["wait"]) - delta
		if float(row["wait"]) <= 0.0:
			_news.erase(row)
			_social.announce(String(row["text"]))
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 10.0
	if _dirty:
		_save()


func _open() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH)) if _SAFE.has(_PATH) else null
	if parsed is Dictionary:
		_pot = clampi(int((parsed as Dictionary).get("pot", 0)), LEAST * 100, MOST * 100)


func _save() -> void:
	if _SAFE.write_soon(_PATH, JSON.stringify({"pot": _pot})):
		_dirty = false
