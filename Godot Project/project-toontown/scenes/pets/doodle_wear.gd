extends RefCounted

## What a doodle can wear: a hat, a collar and a bow on its tail. Each piece was made on
## the doodle's own shape by tools/doodles/outfits.py. The place in a list is saved and
## sent to other players, so new pieces go at the end. One without a price only comes from the slot machine.

const SLOTS: PackedStringArray = ["Hats", "Collars", "Tail Bows"]
const _BONES: PackedStringArray = ["head", "neck", "tail"]
const _FOLDER := "res://assets/pets/wear/"
const ITEMS: Array[Array] = [
	[
		["hat_bow", "Polka Dot Bow", 150], ["hat_party", "Party Hat", 150], ["hat_straw", "Straw Hat", 200],
		["hat_flowers", "Flower Crown", 250], ["hat_propeller", "Propeller Beanie", 250], ["hat_cowboy", "Cowboy Hat", 300],
		["hat_top", "Top Hat", 350], ["hat_pirate", "Pirate Hat", 400], ["hat_wizard", "Wizard Hat", 500], ["hat_crown", "Royal Crown", 800],
		["hat_dealer", "Doodle Dealer Visor", 0],
	],
	[
		["collar_red", "Red Collar", 150], ["collar_bone", "Bone Tag Collar", 150], ["collar_bell", "Jingle Bell Collar", 200],
		["collar_bow_tie", "Bow Tie", 200], ["collar_bandana", "Bandana", 250], ["collar_heart", "Heart Collar", 250],
		["collar_studs", "Studded Collar", 300], ["collar_lei", "Flower Lei", 350], ["collar_star", "Star Collar", 500],
		["collar_chip", "Poker Chip Collar", 0],
	],
	[
		["bow_pink", "Pink Bow", 150], ["bow_dots", "Blue Dot Bow", 150], ["bow_stripes", "Sunny Bow", 200],
		["bow_plaid", "Plaid Bow", 200], ["bow_rainbow", "Rainbow Bow", 350], ["bow_gold", "Golden Bow", 500],
	],
]

static var _models: Dictionary[String, PackedScene] = {}
## Kept here, because a picture that nothing holds on to turns white.
static var _pictures: Dictionary[String, Texture2D] = {}


static func has_item(slot: int, pick: int) -> bool:
	return slot >= 0 and slot < ITEMS.size() and pick >= 0 and pick < ITEMS[slot].size()


static func title(slot: int, pick: int) -> String:
	return String(ITEMS[slot][pick][1]) if has_item(slot, pick) else ""


static func cost(slot: int, pick: int) -> int:
	return int(ITEMS[slot][pick][2]) if has_item(slot, pick) else 0


static func picture(slot: int, pick: int) -> Texture2D:
	if not has_item(slot, pick):
		return null
	var called := String(ITEMS[slot][pick][0])
	if not _pictures.has(called):
		_pictures[called] = load(_FOLDER + "icons/%s.png" % called) as Texture2D
	return _pictures[called]


## Everything there is, the way Clarabelle's Catalog lists things. The number is the slot
## times a hundred, plus the place in its list.
static func for_sale() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for slot: int in ITEMS.size():
		for pick: int in ITEMS[slot].size():
			if cost(slot, pick) <= 0:
				continue
			found.append({"kind": "doodle", "id": slot * 100 + pick, "name": title(slot, pick), "price": cost(slot, pick), "gender": ""})
	return found


## The part of the doodle it rides on.
static func bone_of(slot: int, _pick: int) -> String:
	return _BONES[clampi(slot, 0, _BONES.size() - 1)]


## One piece, standing where it sits on a doodle that is holding still. Null for nothing.
static func make(slot: int, pick: int) -> Node3D:
	if not has_item(slot, pick):
		return null
	var path := _FOLDER + String(ITEMS[slot][pick][0]) + ".glb"
	if not _models.has(path):
		_models[path] = load(path) as PackedScene
	if _models[path] == null:
		return null
	var holder := Node3D.new()
	var thing := _models[path].instantiate() as Node3D
	holder.add_child(thing)
	for piece: Node in thing.find_children("*", "MeshInstance3D", true, false):
		var mesh := piece as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for at: int in mesh.mesh.get_surface_count():
			var paint := mesh.mesh.surface_get_material(at) as BaseMaterial3D
			if paint == null:
				continue
			# Its light and shade are painted on already.
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return holder
