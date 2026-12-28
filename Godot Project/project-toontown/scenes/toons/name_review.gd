extends RefCounted

## Type-A-Name review, the way the original did it. A typed name goes to the
## Toon Council and waits. The toon plays under a color and an animal, like
## "Red Cat", until somebody approves or rejects the wish. The original asked
## an account server. Here the Developer page's Names tab is the Toon Council.
## It is off until that page turns it on, and then typed names are used at once.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _PATH := "user://name_review.json"

## The states of WishNameState that a toon can be in.
const PENDING := "pending"
const APPROVED := "approved"
const REJECTED := "rejected"
## A rejected toon whose player has read the news. It may still be named.
const OPEN := "open"

const COUNCIL := "The Toon Council\nwill review your\nname.  Review may\ntake a few days.\nWhile you wait\nyour name will be\n\"%s\""
const ACCEPTED := "Congratulations!\nThe name you\nsubmitted has\nbeen accepted!"
const TURNED_DOWN := "The name you\nsubmitted has\nbeen rejected."
const _COLORS: PackedStringArray = [
	"White", "Peach", "Bright Red", "Red", "Maroon", "Sienna", "Brown", "Tan", "Coral", "Orange", "Yellow", "Cream", "Citrine", "Lime",
	"Sea Green", "Green", "Light Blue", "Aqua", "Blue", "Periwinkle", "Royal Blue", "Slate Blue", "Purple", "Lavender", "Pink", "Plum", "Black",
]

static var _on := false
static var _read := false


static func on() -> bool:
	if not _read:
		_read = true
		if _SAFE.has(_PATH):
			var saved: Variant = JSON.parse_string(_SAFE.read(_PATH))
			if saved is Dictionary:
				_on = bool((saved as Dictionary).get("on", false))
	return _on


static func turn(wanted: bool) -> void:
	_read = true
	_on = wanted
	_SAFE.write(_PATH, JSON.stringify({"on": wanted}))


## NameShop.findTempName: the head's color, then the animal.
static func temp_name(style: ToonStyle) -> String:
	var at := clampi(style.head_color, 0, _COLORS.size() - 1)
	var hex := style.custom_hex("head")
	if hex != "":
		# A mixed color has no name of its own, so it takes the nearest one.
		var mixed := Color(hex)
		var best := INF
		for index in mini(_COLORS.size(), ToonStyle.FUR.size()):
			var fur := ToonStyle.FUR[index]
			var far := Vector3(fur.r - mixed.r, fur.g - mixed.g, fur.b - mixed.b).length_squared()
			if far < best:
				best = far
				at = index
	return "%s %s" % [_COLORS[at], style.species_name()]


## Hands a finished toon's typed name to the Council.
static func submit(style: ToonStyle, wish: String) -> void:
	style.wish_name = wish
	style.wish_state = PENDING
	style.first_name = temp_name(style)
	style.last_name = ""


## The slots whose names are waiting for an answer.
static func waiting() -> Array[int]:
	var found: Array[int] = []
	for index in ToonRoster.SLOT_COUNT:
		var style := ToonRoster.get_slot(index)
		if style != null and style.wish_state == PENDING:
			found.append(index)
	return found


static func answer(slot: int, approved: bool) -> void:
	var style := ToonRoster.get_slot(slot)
	if style == null or style.wish_state != PENDING:
		return
	style.wish_state = APPROVED if approved else REJECTED
	ToonRoster.update_slot(slot, style)


## Takes back an answer the player has not read yet.
static func reopen(slot: int) -> void:
	var style := ToonRoster.get_slot(slot)
	if style == null or style.wish_state not in [APPROVED, REJECTED]:
		return
	style.wish_state = PENDING
	ToonRoster.update_slot(slot, style)


## The player has read the answer. An approved name goes on the toon.
static func acknowledge(slot: int) -> void:
	var style := ToonRoster.get_slot(slot)
	if style == null:
		return
	if style.wish_state == APPROVED:
		var words := style.wish_name.split(" ", false)
		style.first_name = words[0] if not words.is_empty() else style.first_name
		style.last_name = " ".join(words.slice(1))
		style.wish_state = ""
		style.name_seen = true
	elif style.wish_state == REJECTED:
		style.wish_state = OPEN
	else:
		return
	style.wish_name = ""
	ToonRoster.update_slot(slot, style)


## A typed name made only of words from the name lists needs no review.
static func from_lists(typed: String, gender: String) -> bool:
	var said := typed.strip_edges().to_lower()
	if said.is_empty():
		return false
	var titles := ToonNames.titles(gender)
	titles.append("")
	var firsts := ToonNames.firsts(gender)
	firsts.append("")
	for title in titles:
		var after_title := _after(said, title)
		if after_title == "" or after_title == "-":
			# A title alone is not a name.
			continue
		for first in firsts:
			var rest := _after(after_title, first)
			if rest == "-":
				continue
			if rest == "" or _is_last_name(rest):
				return true
	return false


## What is left after a word, or "-" when it does not start with that word.
static func _after(said: String, word: String) -> String:
	if word.is_empty():
		return said
	var start := word.strip_edges().to_lower()
	if said == start:
		return ""
	return said.substr(start.length() + 1) if said.begins_with(start + " ") else "-"


static func _is_last_name(said: String) -> bool:
	for prefix in ToonNames.prefixes():
		if said.begins_with(prefix.to_lower()):
			var tail := said.substr(prefix.length())
			for suffix in ToonNames.suffixes():
				if tail == suffix.to_lower():
					return true
	return false


## NameCheck.checkName. Returns what is wrong with a name, or nothing.
static func problem(typed: String, own_slot: int) -> String:
	var said := typed.strip_edges()
	if said.length() < 2:
		return "That name is too short."
	var words := said.split(" ", false)
	for word in words:
		var letters := _letters(word)
		if letters.is_empty():
			return "Each word in your name must contain some letters."
	for word in words:
		var letters := _letters(word).to_lower()
		if letters.length() > 2 and not word.contains("."):
			var vowels := 0
			for letter in letters:
				vowels += int("aeiouy".contains(letter))
			if vowels == 0:
				return "Each word in your name must contain some vowels."
	for word in words:
		var letters := _letters(word).to_lower()
		if letters.length() > 2 and letters.count(letters[0]) == letters.length():
			return "Sorry, that name will not work."
	for index in said.length():
		if said[index] == "-" and (index == 0 or index == said.length() - 1 or _letters(said[index - 1]).is_empty() or _letters(said[index + 1]).is_empty()):
			return "Dashes may only be used to connect two words together (like in 'Boo-Boo')."
	for word in words:
		var dots := word.count(".")
		if dots > 0 and (not word.ends_with(".") or dots > 2 or (dots == 2 and not (word.length() == 4 and word[1] == "."))):
			return "That name does not use periods properly. Periods are only allowed in words like \"Mr.\", \"Mrs.\", \"J.T.\", etc."
	for word in words:
		if word.count("'") > 2:
			return "That name has too many apostrophes."
	if said.count("'") > 3:
		return "That name has too many apostrophes."
	if words.size() > 4:
		return "Your name cannot be more than four words long."
	var all_letters := _letters(said)
	if all_letters.length() > 2 and all_letters == all_letters.to_upper():
		return "Your name cannot be all capital letters."
	for word in words:
		var capitals := 0
		for letter in _letters(word):
			capitals += int(letter == letter.to_upper())
		if word.length() > 2 and capitals > 2:
			return "That name has too many capital letters."
	for index in range(2, said.length()):
		if said[index] == said[index - 1] and said[index] == said[index - 2]:
			return "Your name has too many of the character '%s'" % said[index]
	for index in ToonRoster.SLOT_COUNT:
		var other := ToonRoster.get_slot(index)
		if other != null and index != own_slot and (other.display_name().nocasecmp_to(said) == 0 or other.wish_name.nocasecmp_to(said) == 0):
			return "You already have a toon named %s!" % said
	return ""


static func _letters(word: String) -> String:
	var kept := ""
	for letter in word:
		if letter.to_upper() != letter.to_lower():
			kept += letter
	return kept
