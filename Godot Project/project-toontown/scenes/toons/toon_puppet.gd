extends Node3D

## Spawned by ToonNet's MultiplayerSpawner. The dedicated server keeps this
## node and nothing else. A playing client asks RemoteToons to build the toon.


func _ready() -> void:
	var found := get_tree().get_first_node_in_group("remote_toons")
	if found != null and found.has_method("claim_puppet"):
		found.call("claim_puppet", self)
