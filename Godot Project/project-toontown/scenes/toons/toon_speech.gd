class_name ToonSpeech
extends RefCounted

## DistributedToon.playDialogueForString. A speech bubble pops
## GUI_balloon_popup, then the species clip for that line: howl when the
## text says "ooo", exclaim on "!", question on "?", otherwise short, med,
## or long from the character count. Mickey uses one clip for every length.

const _POP := "res://assets/audio/sfx/GUI_balloon_popup.mp3"
const _DIAL := "res://assets/audio/dial/"
const _ANIMAL := {
	"d": "dog",
	"c": "cat",
	"h": "horse",
	"m": "mouse",
	"r": "rabbit",
	"f": "duck",
	"p": "monkey",
	"b": "bear",
	"s": "pig",
	"w": "sheep",
	"g": "frog",
	"mk": "mickey",
}

static var _voice: AudioStreamPlayer
static var _cog: AudioStreamPlayer
static var _noted := ""
static var _noted_at := 0
## The orange of an NPC's name tag, a little darker so it reads on the log.
const _NPC_INK := Color(0.8, 0.36, 0.08)


static func speak(actor: Node, text: String) -> void:
	if text.is_empty():
		return
	var species := ""
	if actor is Mickey:
		species = "mk"
	elif actor is ToonActor:
		species = (actor as ToonActor).species()
	play(species, text)


## An NPC says a line. It sounds the same as speak, and it is also kept in
## SpeedChat++ under the NPC tab.
static func npc(actor: Node, text: String) -> void:
	speak(actor, text)
	note_npc(actor, text)


## Only the chat log. The walking characters have no voice clips.
static func note_npc(actor: Node, text: String) -> void:
	if text.strip_edges().is_empty() or actor == null or not is_instance_valid(actor):
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	var who := _npc_name(tree, actor)
	# Two parts of a scene can hand over the same line at once.
	var now := Time.get_ticks_msec()
	var stamp := who + "|" + text
	if stamp == _noted and now - _noted_at < 1500:
		return
	_noted = stamp
	_noted_at = now
	var chat: Node = null
	if tree.current_scene != null:
		chat = tree.current_scene.find_child("SpeedChat", true, false)
	if chat == null:
		chat = tree.root.find_child("SpeedChat", true, false)
	if chat != null and chat.has_method("log_npc_line"):
		chat.call("log_npc_line", who, text, _NPC_INK)


## The name on their tag, since a node name cannot hold every character.
static func _npc_name(tree: SceneTree, actor: Node) -> String:
	if bool(actor.get_meta("mystery", false)):
		return "???"
	if actor.has_meta("called"):
		return String(actor.get_meta("called"))
	for board in tree.get_nodes_in_group("nametag_boards"):
		if not board.has_method("cards"):
			continue
		for card: Dictionary in board.call("cards"):
			var held: Variant = card.get("actor")
			if is_instance_valid(held) and held == actor:
				var plain := String(card.get("plain", "")).get_slice("\n", 0)
				if plain != "":
					return plain
	return ToonActor.name_of(actor)


static func play(species: String, text: String) -> void:
	if text.is_empty():
		return
	ToonGui.play_sfx(null, _POP)
	var path := _clip(species, text)
	if path.is_empty():
		return
	_play(_speaker("ToonSpeech"), "ToonSpeech", path)


## Suit.playDialogueForString. Cogs do not pop the toon balloon. Short lines
## grunt, medium lines murmur, and long lines, shouts, and "ooo" use the
## statement. A question uses the question clip.
static func cog(text: String) -> void:
	if text.is_empty():
		return
	_play(_speaker("CogSpeech"), "CogSpeech", _cog_clip(text))


## A zone change frees the player that was parented to the old scene. The
## static still points at it, and a typed argument rejects that freed player
## before the function body can notice.
static func _speaker(player_name: String) -> AudioStreamPlayer:
	var raw: Variant = _cog
	if player_name == "ToonSpeech":
		raw = _voice
	if typeof(raw) == TYPE_OBJECT and is_instance_valid(raw):
		return raw as AudioStreamPlayer
	if player_name == "ToonSpeech":
		_voice = null
	else:
		_cog = null
	return null


static func _clip(species: String, text: String) -> String:
	var animal := String(_ANIMAL.get(species, ""))
	if animal.is_empty():
		return ""
	if animal == "mickey":
		return _DIAL + "mickey.mp3"
	var kind := "long"
	var folded := text.to_lower()
	if folded.contains("ooo"):
		kind = "howl"
	elif folded.contains("!"):
		kind = "exclaim"
	elif folded.contains("?"):
		kind = "question"
	else:
		var count := text.length()
		if count <= 6:
			kind = "short"
		elif count <= 12:
			kind = "med"
	return "%sAV_%s_%s.mp3" % [_DIAL, animal, kind]


static func _cog_clip(text: String) -> String:
	var folded := text.to_lower()
	var kind := "statement"
	if folded.contains("?") and not folded.contains("ooo") and not folded.contains("!"):
		kind = "question"
	elif not folded.contains("ooo") and not folded.contains("!"):
		var count := text.length()
		if count <= 6:
			kind = "grunt"
		elif count <= 12:
			kind = "murmur"
	return _DIAL + "COG_VO_" + kind + ".mp3"


static func _play(player: AudioStreamPlayer, player_name: String, path: String) -> void:
	if path.is_empty():
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	if player == null or not is_instance_valid(player):
		player = ToonAudio.effect_player()
		player.name = player_name
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null or tree.root == null:
			return
		# Keep it on the root. Parenting to the current street frees it on the
		# next tunnel, and the next line then passes that freed player in.
		tree.root.add_child(player)
		if player_name == "CogSpeech":
			_cog = player
		else:
			_voice = player
	else:
		player.stop()
	player.stream = stream
	player.play()
