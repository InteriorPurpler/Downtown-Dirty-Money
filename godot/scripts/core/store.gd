## Store — замена localStorage: строки по ключам в файле user://storage.json
## (на Windows это %APPDATA%/Godot/app_userdata/Downtown Dirty Money/).
extends Node

const PATH := "user://storage.json"
var _data := {}

func _init() -> void:
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary: _data = d

func get_item(k: String):
	return _data.get(k)

func set_item(k: String, v) -> void:
	_data[k] = str(v)
	_flush()

func remove_item(k: String) -> void:
	_data.erase(k)
	_flush()

func _flush() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(_data))
