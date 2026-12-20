extends SceneTree
## Headless tests for the sound and vibration settings in the whole game:
## SOUND cycles sound on, effects only, sound off; vibration can be turned
## off; both are saved, and an old save's "muted" still counts. The save files
## are put aside and restored. Run from the project folder:
##   godot --headless --path . --script res://tests/test_settings.gd
## Exit code 0 = all passed.

const SAVE := "user://save.cfg"
const SAVE_FILES := ["user://save.cfg", "user://save.cfg.bak", "user://save.cfg.tmp", "user://save.cfg.bak.tmp", "user://save.broken.cfg"]

var _fails := 0
var _aside := {}


func _initialize() -> void:
	await process_frame
	_put_saves_aside()
	await _test_sound_cycles()
	await _test_settings_survive_a_restart()
	await _test_old_save_migrates()
	_test_vibration_goes_through_one_place()
	_test_new_texts_fit()
	_restore_saves()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


func _remove_saves() -> void:
	for path in SAVE_FILES:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _put_saves_aside() -> void:
	for path in SAVE_FILES:
		if FileAccess.file_exists(path):
			_aside[path] = FileAccess.get_file_as_bytes(path)
	_remove_saves()


func _restore_saves() -> void:
	_remove_saves()
	for path in _aside:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(_aside[path])
		f.close()


func _game() -> Node:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	return game


func _drop(game) -> void:
	game.queue_free()
	await process_frame


func _sfx_bus_muted() -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX"))


## Many play with their own music on: they can keep the game's effects, which
## carry the timing, and drop its music.
func _test_sound_cycles() -> void:
	_remove_saves()
	var game = await _game()
	_check(AudioServer.get_bus_index(&"Music") > 0 and AudioServer.get_bus_index(&"SFX") > 0, "Music and SFX buses exist")
	_check(game.sound == game.Sound.ON and not game.music.muted and not _sfx_bus_muted(), "first launch: sound on")
	game._on_mute_pressed()
	_check(game.sound == game.Sound.EFFECTS, "one press: effects only")
	_check(game.music.muted and not _sfx_bus_muted(), "the music off, the effects on")
	_check(game.hud._mute.text == tr("EFFECTS_ONLY"), "the button says so (%s)" % game.hud._mute.text)
	game._on_mute_pressed()
	_check(game.sound == game.Sound.OFF and game.music.muted and _sfx_bus_muted(), "two: all off")
	_check(game.hud._mute.text == tr("SOUND_OFF"), "the button says so")
	game._on_mute_pressed()
	_check(game.sound == game.Sound.ON and not game.music.muted and not _sfx_bus_muted(), "three: back on")
	_check(game.vibrate_on, "vibration on at first")
	game._on_vibrate_pressed()
	_check(not game.vibrate_on and game.hud._vibrate_button.text == tr("VIBRATION_OFF"), "VIBRATION turns it off")
	_check(not game.hockey.vibrate_on, "AIR HOCKEY too")
	game._on_vibrate_pressed()
	_check(game.vibrate_on and game.hockey.vibrate_on, "and on again")
	_check(game.hud._vibrate_button.is_visible_in_tree(), "VIBRATION shows on the start screen")
	game._press()
	_check(not game.hud._vibrate_button.is_visible_in_tree(), "but not over a run")
	var frames := 0
	while game.state != game.State.OVER and frames < 3600:
		game._process(1.0 / 60.0)
		frames += 1
	_check(not game.hud._vibrate_button.is_visible_in_tree(), "nor on the game over, where a long title can reach the corner")
	await _drop(game)


func _test_settings_survive_a_restart() -> void:
	_remove_saves()
	var game = await _game()
	game._on_mute_pressed()
	game._on_vibrate_pressed()
	await _drop(game)
	game = await _game()
	_check(game.sound == game.Sound.EFFECTS and game.music.muted and not _sfx_bus_muted(), "effects only after a restart")
	_check(not game.vibrate_on and not game.hockey.vibrate_on, "vibration still off")
	game._on_mute_pressed()
	game._on_mute_pressed()
	game._on_vibrate_pressed()
	await _drop(game)


## A save from before: "muted" was the only setting.
func _test_old_save_migrates() -> void:
	_remove_saves()
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "muted", true)
	SaveFile.write(cfg, SAVE)
	var game = await _game()
	_check(game.sound == game.Sound.OFF and _sfx_bus_muted() and game.music.muted, "an old save with sound off opens with sound off")
	_check(game.vibrate_on, "and vibration on")
	game._on_mute_pressed()
	await _drop(game)
	_remove_saves()
	cfg = ConfigFile.new()
	cfg.set_value("score", "best", 4)
	SaveFile.write(cfg, SAVE)
	game = await _game()
	_check(game.sound == game.Sound.ON and game.vibrate_on, "a save with no settings: sound and vibration on")
	await _drop(game)


## Every vibration goes through the setting.
func _test_vibration_goes_through_one_place() -> void:
	var dir := DirAccess.open("res://scripts")
	var found := []
	for f in dir.get_files():
		if not f.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string("res://scripts/" + f)
		var lines := text.split("\n")
		for i in lines.size():
			if "vibrate_handheld" in lines[i]:
				found.append(f)
				var guarded := false
				for j in range(maxi(0, i - 4), i):
					guarded = guarded or "vibrate_on" in lines[j]
				_check(guarded, "%s:%d: the vibration is checked against the setting" % [f, i + 1])
	found.sort()
	_check(found == ["game.gd", "hockey_game.gd"], "only the two _vibrate helpers vibrate (found %s)" % [found])


func _test_new_texts_fit() -> void:
	var font: Font = UiKit.load_font(UiKit.DISPLAY_FONT)
	for locale in ["en", "it", "es", "pt", "de", "fr"]:
		TranslationServer.set_locale(locale)
		for key in ["SOUND_ON", "EFFECTS_ONLY", "SOUND_OFF", "VIBRATION_ON", "VIBRATION_OFF"]:
			var w := font.get_string_size(tr(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			_check(tr(key) != key, "%s: %s is translated" % [locale, key])
			_check(w <= 190.0 - 24.0, "%s: %s (%s) fits the corner button: %.0f of 166" % [locale, key, tr(key), w])
	TranslationServer.set_locale("en")
