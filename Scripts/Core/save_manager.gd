extends RefCounted
class_name SaveManager

const DEFAULT_SAVE_PATH: String = "user://save_data.json"


static func save_game(data: Dictionary, path: String = DEFAULT_SAVE_PATH) -> Error:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		var err: Error = FileAccess.get_open_error()
		push_error("SaveManager: no se pudo abrir '%s' para escritura (Error %d)." % [path, err])
		return err

	var json_text: String = JSON.stringify(data, "\t")
	file.store_string(json_text)
	file.close()
	return OK


static func load_game(path: String = DEFAULT_SAVE_PATH, defaults: Dictionary = {}) -> Dictionary:
	var fallback: Dictionary = defaults.duplicate(true)
	if not FileAccess.file_exists(path):
		return fallback

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("SaveManager: no se pudo abrir '%s' para lectura (Error %d)." % [path, FileAccess.get_open_error()])
		return fallback

	var json_text: String = file.get_as_text()
	file.close()

	if json_text.strip_edges().is_empty():
		return fallback

	var parsed: Variant = JSON.parse_string(json_text)
	if not (parsed is Dictionary):
		push_warning("SaveManager: el archivo '%s' no contiene un objeto JSON válido." % path)
		return fallback

	var parsed_dict: Dictionary = parsed
	return _merge_defaults(fallback, parsed_dict)


static func _merge_defaults(defaults: Dictionary, loaded: Dictionary) -> Dictionary:
	var result: Dictionary = defaults.duplicate(true)
	for key: Variant in loaded.keys():
		var val: Variant = loaded[key]
		if result.has(key) and result[key] is Dictionary and val is Dictionary:
			result[key] = _merge_defaults(result[key], val)
		else:
			result[key] = val
	return result
