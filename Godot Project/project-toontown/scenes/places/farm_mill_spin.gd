extends MeshInstance3D

## The blades of a windmill behind the playground fence.

var axis := Vector3.BACK
var speed := 0.7


func _process(delta: float) -> void:
	basis = Basis(axis, delta * speed) * basis
