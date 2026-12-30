extends RefCounted

const PATH := "user://savegame.json"
const VERSION := 1


static func load_progress() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if data is Dictionary and data.get("version") == VERSION:
		return data
	push_warning("Cream & Crumble could not read the saved game.")
	return {}


static func write_progress(data: Dictionary) -> bool:
	var pending_path := "%s.%d.tmp" % [PATH, OS.get_process_id()]
	var pending := FileAccess.open(pending_path, FileAccess.WRITE)
	if not pending:
		push_warning("Cream & Crumble could not open the autosave.")
		return false
	var written := pending.store_string(JSON.stringify(data, "\t"))
	pending.flush()
	var write_error := pending.get_error()
	pending.close()
	if written and write_error == OK and DirAccess.rename_absolute(pending_path, PATH) == OK:
		return true
	DirAccess.remove_absolute(pending_path)
	push_warning("Cream & Crumble could not finish the autosave.")
	return false
