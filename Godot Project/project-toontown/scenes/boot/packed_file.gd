extends RefCounted

## Reads an animation file. These are squeezed to about a fifth of their size,
## and this opens them up again. A plain file works the same way.
## "tools/squeeze_anims.gd" squeezes new ones in the project, and
## "tools/pack_phases.gd" catches any it missed when a release is made. Both only
## squeeze the kinds of files that are read through here.

## A squeezed file starts with this, then its full size, then its contents.
const MARK := "TTSQ"
const _HEAD := 8

var _bytes := PackedByteArray()
var _at := 0


## The whole file, opened up if it was squeezed. It is empty if there is no such file.
static func bytes_of(path: String) -> PackedByteArray:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() <= _HEAD or bytes.slice(0, 4).get_string_from_ascii() != MARK:
		return bytes
	var full := bytes.slice(_HEAD).decompress(bytes.decode_u32(4), FileAccess.COMPRESSION_ZSTD)
	if full.is_empty():
		push_error("Could not open up %s." % path)
	return full


static func squeeze(bytes: PackedByteArray) -> PackedByteArray:
	var out := MARK.to_ascii_buffer()
	out.resize(_HEAD)
	out.encode_u32(4, bytes.size())
	out.append_array(bytes.compress(FileAccess.COMPRESSION_ZSTD))
	return out


## Opens a file to be read from the start, or gives null if it is not there.
static func open(path: String) -> RefCounted:
	var bytes := bytes_of(path)
	if bytes.is_empty():
		return null
	var file := new()
	file._bytes = bytes
	return file


## These have the same names as the ones in FileAccess and do the same things.
func get_8() -> int:
	_at += 1
	return _bytes[_at - 1] if _at <= _bytes.size() else 0


func get_16() -> int:
	_at += 2
	return _bytes.decode_u16(_at - 2) if _at <= _bytes.size() else 0


func get_32() -> int:
	_at += 4
	return _bytes.decode_u32(_at - 4) if _at <= _bytes.size() else 0


func get_float() -> float:
	_at += 4
	return _bytes.decode_float(_at - 4) if _at <= _bytes.size() else 0.0


func get_buffer(length: int) -> PackedByteArray:
	_at += length
	return _bytes.slice(_at - length, _at)


func close() -> void:
	_bytes = PackedByteArray()
