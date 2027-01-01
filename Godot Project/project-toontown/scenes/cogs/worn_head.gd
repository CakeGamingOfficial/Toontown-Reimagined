extends RefCounted

## The head on a Cog suit that a Toon is wearing: the Toon's own, as putOnSuit leaves it, or
## the Cog's. DisguisePage keeps what each Toon chose. Only the look changes.

const _PIECES := &"cog_head_pieces"


## Takes the Cog's head off a new suit, before the Toon's head goes on it.
static func clear(suit: Node3D, joint: Node3D) -> void:
	var pieces: Array[Node3D] = []
	for child in joint.get_children():
		var piece := child as Node3D
		if piece != null and piece.visible:
			piece.visible = false
			pieces.append(piece)
	suit.set_meta(_PIECES, pieces)


static func wear(suit: Node3D, cog: bool) -> void:
	if not suit.has_meta(_PIECES):
		return
	var covered := cog and not (suit.get_meta(_PIECES) as Array).is_empty()
	for piece: Variant in suit.get_meta(_PIECES):
		if is_instance_valid(piece):
			(piece as Node3D).visible = covered
	var head: Variant = suit.get_meta(&"toon_head", null)
	if is_instance_valid(head):
		(head as Node3D).visible = not covered
