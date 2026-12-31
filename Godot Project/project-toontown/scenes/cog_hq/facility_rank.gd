extends RefCounted

## How hard each Cog facility is next to the others in the same HQ, from 1 for the easiest to 4
## for the hardest. It is worked out from the Laff that boarding_party.gd says each one is made
## for, so changing the numbers there moves the plaques too.

const WORDS: Array[String] = ["Easiest", "Medium", "Hard", "Hardest"]
const COLORS: Array[Color] = [Color(0.2, 0.62, 0.16), Color(0.76, 0.54, 0.0), Color(0.88, 0.4, 0.04), Color(0.82, 0.12, 0.1)]
const _PLAQUES: Array[Texture2D] = [
	preload("res://assets/cog_hq/difficulty_1.png"), preload("res://assets/cog_hq/difficulty_2.png"),
	preload("res://assets/cog_hq/difficulty_3.png"), preload("res://assets/cog_hq/difficulty_4.png"),
]
## Where the four gears are on a plaque.
const _GEARS := Rect2(94.0, 42.0, 580.0, 124.0)


## lobby is the scene the elevators stand in, and which is the number of the elevator. 0 means
## there is nothing to compare it with.
static func rank(lobby: String, which: int) -> int:
	var laff: Array = BoardingParty.zone_info(lobby).get("laff", [])
	if laff.size() < 2 or which < 0 or which >= laff.size():
		return 0
	var easier := laff.filter(func(need: Variant) -> bool: return int(need) < int(laff[which])).size()
	return clampi(1 + easier, 1, WORDS.size())


static func word(of: int) -> String:
	return WORDS[of - 1] if of > 0 else ""


## Only the gears, for a menu.
static func gears(of: int) -> Texture2D:
	var part := AtlasTexture.new()
	part.atlas = _PLAQUES[clampi(of, 1, _PLAQUES.size()) - 1]
	part.region = _GEARS
	return part


## A plaque this wide, or nothing. It looks along its own Z.
static func plaque(lobby: String, which: int, wide: float) -> Sprite3D:
	var level := rank(lobby, which)
	if level == 0:
		return null
	var card := Sprite3D.new()
	card.name = "DifficultySign"
	card.texture = _PLAQUES[level - 1]
	card.pixel_size = wide / float(card.texture.get_width())
	card.shaded = false
	card.double_sided = false
	card.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	card.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return card


## Hangs one in a lobby, facing the same way as the sign it belongs to. shift is across, up and
## toward the Toons.
static func hang(host: Node, lobby: String, which: int, wide: float, at: Transform3D, shift: Vector3) -> void:
	var card := plaque(lobby, which, wide)
	if card == null:
		return
	host.add_child(card)
	card.global_transform = at.orthonormalized() * Transform3D(Basis.IDENTITY, shift)
