class_name SaveFile
extends RefCounted
## The save file, written so that a phone dying halfway through, or a full
## phone, never loses it. A save goes to a temporary file first, and is read
## back: only when it is whole does it take the place of the old one, in one
## step (a rename over it), so there is never a moment without a save. The
## save before it stays as a copy (.bak), but only if it was a good one and the
## copy came out whole. The
## save's version is written last, so a file cut short has none. Reading takes
## the save, else a finished temporary file, else the copy. A save that cannot
## be used is kept aside (save.broken.cfg), never written over, so what it held
## can still be looked at.

const VERSION := 1  ## raise it when what the save holds changes, and read the old one here


## Writes cfg to path through a temporary file. cfg's "meta" section is
## replaced. Returns OK, or the error that stopped it: the save and its copy
## are then as they were.
static func write(cfg: ConfigFile, path: String) -> Error:
	if cfg.has_section("meta"):
		cfg.erase_section("meta")
	cfg.set_value("meta", "version", VERSION)  # the last section: a cut file has none
	var tmp := path + ".tmp"
	var err := cfg.save(tmp)
	if err != OK:
		_remove(tmp)
		return err
	return _install(tmp, path)


## The finished temporary file takes the place of the save. It is read back
## first: on a full phone the system can say a file was written and leave it
## empty, and then nothing is touched.
static func _install(tmp: String, path: String) -> Error:
	if not _usable(tmp, true):
		_remove(tmp)
		return ERR_FILE_CANT_WRITE
	var bak := path + ".bak"
	# Only a whole save becomes the copy: a broken one is kept aside, and one
	# cut between lines still parses. A save from before versions does too,
	# while there is no copy yet.
	if _usable(path, true) or (_usable(path, false) and not _usable(bak, true)):
		_copy_over(path, bak)
	return DirAccess.rename_absolute(_abs(tmp), _abs(path))  # replaces it in one step


## A copy, not a rename: the save stays in place until the new one replaces
## it. Made beside the old copy, which it replaces only once it is whole: with
## no room for it, the old copy stays as it was.
static func _copy_over(from: String, to: String) -> void:
	var part := to + ".tmp"
	var bytes := FileAccess.get_file_as_bytes(from)
	if DirAccess.copy_absolute(_abs(from), _abs(part)) == OK and FileAccess.get_file_as_bytes(part) == bytes:
		DirAccess.rename_absolute(_abs(part), _abs(to))
	else:
		_remove(part)


## The save at path, or its temporary file or its copy when the save is cut or
## empty; null when there is nothing usable (a first launch).
static func read(path: String) -> ConfigFile:
	var loose: ConfigFile = null  # parses, but has no version: a save from before, or one cut
	var loose_path := ""
	for p in [path, path + ".tmp", path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var cfg := ConfigFile.new()
		if cfg.load(p) != OK:
			continue
		if cfg.has_section_key("meta", "version"):
			if p != path:
				_keep_broken(path)
				if p == path + ".tmp" and not FileAccess.file_exists(path):
					# The save went missing with the new one finished: put it back,
					# so the next save does not write over the only copy of it.
					DirAccess.rename_absolute(_abs(p), _abs(path))
			return cfg
		if loose == null and not cfg.get_sections().is_empty():
			loose = cfg
			loose_path = p
	if loose != null:
		if loose_path != path:
			_keep_broken(path)
		return loose
	_keep_broken(path)
	return null


## The file loads and is whole: it has the save's version, or (not strict) it
## is a save from before versions, with something in it.
static func _usable(path: String, strict: bool) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	if cfg.has_section_key("meta", "version"):
		return true
	return not strict and not cfg.get_sections().is_empty()


## The save could not be used: a copy of it, before anything writes over it.
## The first broken file is kept; later ones are not copied over it. A copy
## that did not come out whole (a full phone) is not kept.
static func _keep_broken(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var broken := path.get_base_dir().path_join(path.get_file().get_basename() + ".broken.cfg")
	if FileAccess.file_exists(broken):
		return
	var bytes := FileAccess.get_file_as_bytes(path)
	var f := FileAccess.open(broken, FileAccess.WRITE)
	if f == null:
		return
	f.store_buffer(bytes)
	f.close()
	if FileAccess.get_file_as_bytes(broken) != bytes:
		_remove(broken)
		return
	push_warning("SaveFile: %s could not be read, kept as %s" % [path, broken])


static func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(_abs(path))


static func _abs(path: String) -> String:
	return ProjectSettings.globalize_path(path)
