extends RefCounted

const DIRECTORY := "user://custom_music"


static func import_track(source: String) -> Dictionary:
	var stream := _load_track(source)
	if stream == null or stream.get_length() <= 0.0:
		return {}

	var folder := ProjectSettings.globalize_path(DIRECTORY)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return {}
	var filename := source.get_file()
	var title := filename.get_basename()
	var suffix := filename.get_extension().to_lower()
	var target := DIRECTORY.path_join(filename)
	var duplicate := 2
	while FileAccess.file_exists(target):
		target = DIRECTORY.path_join("%s (%d).%s" % [title, duplicate, suffix])
		duplicate += 1
	if DirAccess.copy_absolute(source, ProjectSettings.globalize_path(target)) != OK:
		return {}

	stream.resource_name = title
	stream.set_meta(&"library_path", target)
	return {"stream": stream, "track": {"path": target, "title": title}}


static func restore_track(track: Dictionary) -> AudioStream:
	var path: String = track.get("path", "")
	if path.get_base_dir() != DIRECTORY or not FileAccess.file_exists(path):
		return null
	var stream := _load_track(path)
	if stream == null or stream.get_length() <= 0.0:
		return null
	stream.resource_name = track.get("title", path.get_file().get_basename())
	stream.set_meta(&"library_path", path)
	return stream


static func _load_track(path: String) -> AudioStream:
	match path.get_extension().to_lower():
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
	return null
