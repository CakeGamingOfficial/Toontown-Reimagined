extends Node

## Tells the launcher whether the district is open and how many Toons are on.
## Anyone who connects over TCP, on the same port number the game uses for UDP,
## gets one short line back and is let go. It never reads what they send.

const _WAITING := 8

var _door := TCPServer.new()
var _count := Callable()


## count gives the number of Toons online.
func open(port: int, count: Callable) -> bool:
	_count = count
	return _door.listen(port) == OK


static func line_for(toons: int) -> String:
	return JSON.stringify({"toontown": 1, "toons": toons}) + "\n"


func _process(_delta: float) -> void:
	for turn in _WAITING:
		if not _door.is_connection_available():
			return
		var guest := _door.take_connection()
		if guest == null:
			return
		guest.put_data(line_for(int(_count.call())).to_utf8_buffer())
		guest.disconnect_from_host()


func _exit_tree() -> void:
	_door.stop()
