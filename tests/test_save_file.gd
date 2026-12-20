extends SceneTree
## Headless tests for the save file: written so that a phone dying halfway
## never loses it, read back from the copy when the file is cut or empty.
## Works in user://test_save_file/, never on the real save. Run from the
## project folder:
##   godot --headless --path . --script res://tests/test_save_file.gd
## Exit code 0 = all passed.

const DIR := "user://test_save_file"
const PATH := "user://test_save_file/save.cfg"
const BAK := PATH + ".bak"
const TMP := PATH + ".tmp"
const BROKEN := "user://test_save_file/save.broken.cfg"
const BAK_PART := BAK + ".tmp"

var _fails := 0


func _init() -> void:
	_test_written_and_read_back()
	_test_the_end_mark_is_last()
	_test_the_last_save_is_kept_as_a_copy()
	_test_an_empty_file_falls_back_to_the_copy()
	_test_a_cut_file_falls_back_to_the_copy()
	_test_a_file_cut_between_lines_falls_back_to_the_copy()
	_test_a_crash_between_the_renames()
	_test_a_finished_temporary_file_is_put_back()
	_test_an_unfinished_temporary_file_never_replaces_the_save()
	_test_a_broken_save_is_not_made_the_copy()
	_test_a_save_cut_between_lines_is_not_made_the_copy()
	_test_a_copy_that_cannot_be_made_keeps_the_old_one()
	_test_a_half_written_new_file_is_ignored()
	_test_an_old_save_still_loads()
	_test_nothing_saved_yet()
	_test_all_broken_is_kept_aside()
	_test_android_backs_the_save_up()
	_clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


func _clear() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for p in [PATH, BAK, TMP, BROKEN, BAK_PART]:
		if FileAccess.file_exists(p) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(p)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _cfg(best: int) -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.set_value("score", "best", best)
	cfg.set_value("shop", "tokens", 27)
	cfg.set_value("hockey", "name", "SINDI")
	return cfg


func _put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _best(cfg: ConfigFile) -> int:
	return -1 if cfg == null else int(cfg.get_value("score", "best", -1))


func _test_written_and_read_back() -> void:
	_clear()
	_check(SaveFile.write(_cfg(57), PATH) == OK, "written")
	var cfg := SaveFile.read(PATH)
	_check(_best(cfg) == 57 and int(cfg.get_value("shop", "tokens", 0)) == 27, "read back as written")
	_check(int(cfg.get_value("meta", "version", 0)) == SaveFile.VERSION, "with the save's version")
	_check(not FileAccess.file_exists(TMP), "no temporary file left")


## A file cut short has lost its end: the version is written last, so a cut
## file has none.
func _test_the_end_mark_is_last() -> void:
	_clear()
	var cfg := _cfg(57)
	cfg.set_value("meta", "version", 0)  # already there: it still goes last
	cfg.set_value("zzz", "after", 1)
	SaveFile.write(cfg, PATH)
	var lines := _text(PATH).strip_edges().split("\n")
	_check(lines[lines.size() - 1] == "version=%d" % SaveFile.VERSION, "the version is the last line (got %s)" % lines[lines.size() - 1])
	_check(lines[lines.size() - 2] == "[meta]" or lines[lines.size() - 3] == "[meta]", "in the last section")


func _test_the_last_save_is_kept_as_a_copy() -> void:
	_clear()
	SaveFile.write(_cfg(10), PATH)
	_check(not FileAccess.file_exists(BAK), "a first save has no copy yet")
	SaveFile.write(_cfg(20), PATH)
	var bak := ConfigFile.new()
	_check(bak.load(BAK) == OK and _best(bak) == 10, "the save before is the copy")
	_check(_best(SaveFile.read(PATH)) == 20, "the new one is read")


## The phone died while the system was writing it: an empty file.
func _test_an_empty_file_falls_back_to_the_copy() -> void:
	_clear()
	SaveFile.write(_cfg(10), PATH)
	SaveFile.write(_cfg(20), PATH)
	_put(PATH, "")
	_check(_best(SaveFile.read(PATH)) == 10, "an empty save: the copy is read")


func _test_a_cut_file_falls_back_to_the_copy() -> void:
	_clear()
	SaveFile.write(_cfg(10), PATH)
	SaveFile.write(_cfg(20), PATH)
	var text := _text(PATH)
	_put(PATH, text.substr(0, text.find("tokens") + 3))  # cut in the middle of a line
	_check(_best(SaveFile.read(PATH)) == 10, "a save cut in a line: the copy is read")
	_check(FileAccess.file_exists(BROKEN), "the cut file is kept aside, not lost")
	_check(_text(BROKEN) == text.substr(0, text.find("tokens") + 3), "as it was")


func _test_a_file_cut_between_lines_falls_back_to_the_copy() -> void:
	_clear()
	SaveFile.write(_cfg(10), PATH)
	SaveFile.write(_cfg(20), PATH)
	var text := _text(PATH)
	_put(PATH, text.substr(0, text.find("[hockey]")))  # whole lines, the end lost
	_check(_best(SaveFile.read(PATH)) == 10, "a save without its end: the copy is read")


## Cut between "the old save becomes the copy" and "the new one takes its
## place": no save, the new one still in the temporary file.
func _test_a_crash_between_the_renames() -> void:
	_clear()
	SaveFile.write(_cfg(10), PATH)
	SaveFile.write(_cfg(20), PATH)
	DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(TMP))
	_check(_best(SaveFile.read(PATH)) == 20, "the finished temporary file is read")


func _test_a_half_written_new_file_is_ignored() -> void:
	_clear()
	SaveFile.write(_cfg(20), PATH)
	_put(TMP, "[score]\nbest=99\n")
	_check(_best(SaveFile.read(PATH)) == 20, "an unfinished temporary file is ignored")


## Saves from before this file had a version.
func _test_an_old_save_still_loads() -> void:
	_clear()
	_put(PATH, "[score]\n\nbest=33\n\n[shop]\n\ntokens=4\n")
	_check(_best(SaveFile.read(PATH)) == 33, "a save without a version loads")
	_check(not FileAccess.file_exists(BROKEN), "and is not called broken")


func _test_nothing_saved_yet() -> void:
	_clear()
	_check(SaveFile.read(PATH) == null, "no save: nothing to read")
	_check(not FileAccess.file_exists(BROKEN), "and nothing kept aside")


func _test_all_broken_is_kept_aside() -> void:
	_clear()
	_put(PATH, "[score\nbest=")
	_check(SaveFile.read(PATH) == null, "a broken save and no copy: start again")
	_check(_text(BROKEN) == "[score\nbest=", "the broken file is kept aside, to look at")
	_put(PATH, "")
	SaveFile.read(PATH)
	_check(_text(BROKEN) == "[score\nbest=", "the first broken file is not overwritten by a later one")


## With backup off, a reinstall or a new phone restored from Google's backup
## starts from zero: records, tokens bought, DINO.
func _test_android_backs_the_save_up() -> void:
	var presets := ConfigFile.new()
	_check(presets.load("res://export_presets.cfg") == OK, "export_presets.cfg loads")
	for section in presets.get_sections():
		if section.ends_with(".options") or presets.get_value(section, "platform", "") != "Android":
			continue
		var allow = presets.get_value(section + ".options", "user_data_backup/allow", false)
		_check(allow == true, "the Android preset lets Android back the save up")


## Read from the temporary file because the save was missing: it goes back in
## place, so the next save does not write over the only copy of it.
func _test_a_finished_temporary_file_is_put_back() -> void:
	_clear()
	SaveFile.write(_cfg(10), PATH)
	DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(TMP))
	SaveFile.read(PATH)
	_check(FileAccess.file_exists(PATH) and not FileAccess.file_exists(TMP), "it is the save again")
	_check(_best(SaveFile.read(PATH)) == 10, "with what it held")


## A full phone: the system says the file was written, and it is empty. It
## must never take the place of the save or of its copy.
func _test_an_unfinished_temporary_file_never_replaces_the_save() -> void:
	_clear()
	SaveFile.write(_cfg(10), PATH)
	SaveFile.write(_cfg(20), PATH)
	_put(TMP, "")
	_check(SaveFile._install(TMP, PATH) != OK, "an empty new file is refused")
	_check(_best(SaveFile.read(PATH)) == 20, "the save is untouched")
	var bak := ConfigFile.new()
	_check(bak.load(BAK) == OK and _best(bak) == 10, "and so is its copy")
	_check(not FileAccess.file_exists(TMP), "the empty file is gone")
	_put(TMP, "[score]\nbest=99\n")
	_check(SaveFile._install(TMP, PATH) != OK, "a new file without its end is refused too")
	_check(_best(SaveFile.read(PATH)) == 20, "the save is still untouched")


## After the save was found cut and the copy read instead, the next save must
## keep that good copy, not put the cut save in its place.
func _test_a_broken_save_is_not_made_the_copy() -> void:
	_clear()
	SaveFile.write(_cfg(10), PATH)
	SaveFile.write(_cfg(20), PATH)
	_put(PATH, "")
	var cfg := SaveFile.read(PATH)
	_check(_best(cfg) == 10, "the copy is read")
	cfg.set_value("score", "best", 11)
	SaveFile.write(cfg, PATH)
	var bak := ConfigFile.new()
	_check(bak.load(BAK) == OK and _best(bak) == 10, "the good copy stays the copy (got %d)" % _best(bak))
	_check(_best(SaveFile.read(PATH)) == 11, "the new save is read")


## A save cut between two lines still parses, with its end lost. After the
## copy was read in its place, the next save must keep that good copy.
func _test_a_save_cut_between_lines_is_not_made_the_copy() -> void:
	_clear()
	SaveFile.write(_cfg(10), PATH)
	SaveFile.write(_cfg(20), PATH)
	var text := _text(PATH)
	_put(PATH, text.substr(0, text.find("[shop]")))
	var cfg := SaveFile.read(PATH)
	_check(_best(cfg) == 10, "the copy is read")
	SaveFile.write(cfg, PATH)
	var bak := ConfigFile.new()
	_check(bak.load(BAK) == OK and int(bak.get_value("shop", "tokens", -1)) == 27, "the copy is still whole (tokens in it)")


## No room for the copy (a phone full to the last block): the save goes ahead,
## and the old copy stays as it was instead of being emptied.
func _test_a_copy_that_cannot_be_made_keeps_the_old_one() -> void:
	_clear()
	SaveFile.write(_cfg(10), PATH)
	SaveFile.write(_cfg(20), PATH)
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(BAK_PART))  # the copy cannot be written there
	_check(SaveFile.write(_cfg(30), PATH) == OK, "the save itself goes ahead")
	_check(_best(SaveFile.read(PATH)) == 30, "and is read")
	var bak := ConfigFile.new()
	_check(bak.load(BAK) == OK and _best(bak) == 10, "the old copy is untouched (got %d)" % _best(bak))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BAK_PART))

