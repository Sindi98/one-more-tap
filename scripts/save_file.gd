class_name SaveFile
extends RefCounted
## The save file, written so that a phone dying halfway through never loses it.
## A save goes to a temporary file first; only once it is whole does it take
## the place of the old one, which stays as a copy (.bak). The save's version
## is written last, so a file cut short has none. Reading takes the save, else
## a finished temporary file (a crash between the two renames), else the copy.
## A save that cannot be used is kept aside (save.broken.cfg), never written
## over, so what it held can still be looked at.

const VERSION := 1  ## raise it when what the save holds changes, and read the old one here


## Writes cfg to path through a temporary file. cfg's "meta" section is
## replaced. Returns OK, or the error that stopped it: the old save is then
## still there.
static func write(cfg: ConfigFile, path: String) -> Error:
	if cfg.has_section("meta"):
		cfg.erase_section("meta")
	cfg.set_value("meta", "version", VERSION)  # the last section: a cut file has none
	var tmp := path + ".tmp"
	var err := cfg.save(tmp)
	if err != OK:
		return err
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(_abs(path + ".bak"))
		err = DirAccess.rename_absolute(_abs(path), _abs(path + ".bak"))
		if err != OK:
			return err
	return DirAccess.rename_absolute(_abs(tmp), _abs(path))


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


## The save could not be used: a copy of it, before anything writes over it.
## The first broken file is kept; later ones are not copied over it.
static func _keep_broken(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var broken := path.get_base_dir().path_join(path.get_file().get_basename() + ".broken.cfg")
	if FileAccess.file_exists(broken):
		return
	var f := FileAccess.open(broken, FileAccess.WRITE)
	if f == null:
		return
	f.store_buffer(FileAccess.get_file_as_bytes(path))
	f.close()
	push_warning("SaveFile: %s could not be read, kept as %s" % [path, broken])


static func _abs(path: String) -> String:
	return ProjectSettings.globalize_path(path)
