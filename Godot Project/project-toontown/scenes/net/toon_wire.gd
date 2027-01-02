extends RefCounted

## What travels for each Toon. The whole card of a Toon is about 2.4 KB, and it used to go to
## every player five times a second. Now it goes once, and after that only what changed on it.
## Everybody still keeps the whole card, so nothing that reads one has to know.

## The server has this channel when it understands the short form. An older one gets whole cards.
const CHANNEL := "wire"
## Ahead of a whole card, and of only the changes to one. Older games know neither.
const WHOLE := "toon="
const STEP := "toon+"
## The server lost its copy, or changed it. The next thing sent is the whole card.
const AGAIN := "toon?"
## These change with every step. Only the players in the same place get them right away.
const MOVES: PackedStringArray = ["x", "y", "z", "heading", "speed", "anim", "clip_pose", "pose", "pet_x", "pet_y", "pet_z", "pet_yaw", "pet_anim"]
## Everybody else hears where a Toon is this often, for the friends who teleport to them.
const _FAR := 2000
## A Toon who stands still says so this often. The server takes a long silence for a crash.
const _PULSE := 1000

## What the server was last told about this game's own Toon.
var _told: Dictionary = {}
var _told_at := 0
## The players whose games know the short form, and the ones whose whole card is here.
var _knows: Dictionary = {}
var _based: Dictionary = {}
## Peer to {channel: when it last heard where that Toon is}. Negative while it is behind.
var _far: Dictionary = {}


func start_over() -> void:
	_told = {}


## What to send the server about this game's Toon: [channel, card], or nothing at all.
func outgoing(card: Dictionary) -> Array:
	for key: String in MOVES:
		if card.get(key) is float:
			card[key] = snappedf(card[key], 0.001 if key == "heading" or key == "pet_yaw" else 0.01)
	var now := Time.get_ticks_msec()
	if _told.is_empty():
		_told = card
		_told_at = now
		return [WHOLE, card]
	var step := changes(_told, card)
	if step.is_empty() and now - _told_at < _PULSE:
		return []
	_told = card
	_told_at = now
	return [STEP, step]


## What is new on this card. A clip that is held or played by its time is always told, because
## the other games let it run on between two messages.
static func changes(before: Dictionary, card: Dictionary) -> Dictionary:
	var step := {}
	for key: Variant in card:
		if not before.has(key) or typeof(before[key]) != typeof(card[key]) or before[key] != card[key]:
			step[key] = card[key]
	if float(card.get("clip_pose", -1.0)) >= 0.0 or float(card.get("pose", -1.0)) >= 0.0:
		for key: String in ["anim", "clip_pose", "pose"]:
			if card.has(key):
				step[key] = card[key]
	return step


static func merged(before: Dictionary, step: Dictionary) -> Dictionary:
	var card := before.duplicate()
	card.merge(step, true)
	return card


## The whole card after a player's message, or nothing when it only has changes to a card that
## is not here.
func incoming(peer: int, channel: String, state: Dictionary, before: Dictionary) -> Dictionary:
	if channel == STEP:
		return merged(before, state) if _based.has(peer) and not before.is_empty() else {}
	if channel == WHOLE:
		_knows[peer] = true
		_based[peer] = true
	return state


## The server wrote on this player's card itself, so their next changes would not fit it.
func unbase(peer: int) -> void:
	_based.erase(peer)


func drop(peer: int) -> void:
	_knows.erase(peer)
	_based.erase(peer)
	_far.erase(peer)
	for other: int in _far:
		(_far[other] as Dictionary).erase("toon:%d" % peer)


## Gives everybody what they need of one Toon's card. `send` takes a peer, a channel and a card.
func share(channel: String, before: Dictionary, card: Dictionary, peers: PackedInt32Array, cards: Dictionary, send: Callable) -> void:
	var step := changes(before, card)
	var whole := before.is_empty() or before.keys().any(func(key: Variant) -> bool: return not card.has(key))
	var left := step.has("place") or step.has("district")
	var now := Time.get_ticks_msec()
	var still := {}
	var steady := {}
	var place := {}
	for key: String in MOVES:
		if card.has(key):
			place[key] = card[key]
	for key: Variant in step:
		if not MOVES.has(String(key)):
			steady[key] = step[key]
	var moved := steady.size() < step.size()
	for peer: int in peers:
		if not _knows.has(peer):
			send.call(peer, channel, card)
			continue
		var heard: Dictionary = _far.get_or_add(peer, {})
		if whole:
			heard[channel] = now
			send.call(peer, channel, card)
			continue
		var told := steady
		var own := channel == "toon:%d" % peer
		if not own and _together(card, cards.get("toon:%d" % peer, still)):
			if int(heard.get(channel, -1)) < 0:
				told = merged(steady, place)
			else:
				told = step
			heard[channel] = now
		else:
			var last := absi(int(heard.get(channel, 0)))
			if left or (now - last >= _FAR and (moved or int(heard.get(channel, -1)) < 0)):
				told = merged(steady, place)
				heard[channel] = now
			elif moved:
				heard[channel] = -maxi(last, 1)
		if not told.is_empty():
			send.call(peer, STEP + channel, told)
	if left:
		_catch_up(channel.trim_prefix("toon:").to_int(), card, cards, peers, send)


## Somebody walked into a new place. They hear where everybody there is standing now.
func _catch_up(peer: int, card: Dictionary, cards: Dictionary, peers: PackedInt32Array, send: Callable) -> void:
	if not _knows.has(peer) or not peers.has(peer):
		return
	var heard: Dictionary = _far.get_or_add(peer, {})
	for channel: String in heard.keys():
		var other: Dictionary = cards.get(channel, {})
		if int(heard[channel]) >= 0 or channel == "toon:%d" % peer or not _together(card, other):
			continue
		var place := {}
		for key: String in MOVES:
			if other.has(key):
				place[key] = other[key]
		heard[channel] = Time.get_ticks_msec()
		send.call(peer, STEP + channel, place)


static func _together(one: Dictionary, other: Dictionary) -> bool:
	return not other.is_empty() and int(one.get("district", -1)) == int(other.get("district", -2)) and String(one.get("place", "")) == String(other.get("place", ""))
