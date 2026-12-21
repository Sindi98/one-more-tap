extends SceneTree
## Headless tests for the music (Music): the playlists' files, the fades
## between tracks and between modes, a list that goes on where it was left,
## and the moods. Run from the project folder:
##   godot --headless --path . --script res://tests/test_music.gd
## Exit code 0 = all passed.

var _fails := 0


func _initialize() -> void:
	_test_playlist_files()
	var music := Music.new()
	root.add_child(music)
	await process_frame
	await _test_switching_crossfades(music)
	await _test_a_list_resumes(music)
	await _test_moods_pause_both(music)
	music.queue_free()
	await process_frame
	# Each with its own Music, the shared one gone: background loads of the
	# same file are shared between nodes.
	await _test_no_load_on_a_mode_tap()
	await _test_quick_switches()
	await _test_requests_collected_at_exit()
	# The audio server lets go of stopped players a moment later: quitting at
	# once would report their tracks as still in use (the game waits too, in
	# Music._quit).
	await create_timer(0.3).timeout
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


## A typo in PLAYLISTS, or a track imported to loop, silenced the music for
## the whole session. DINO's runs last minutes: at least 5 of them before a
## track comes back.
func _test_playlist_files() -> void:
	for list in Music.PLAYLISTS:
		var total := 0.0
		for name in Music.PLAYLISTS[list]:
			var path: String = Music.FOLDER + name + ".ogg"
			var s = load(path)
			_check(s is AudioStreamOggVorbis, "%s loads" % path)
			if s is AudioStreamOggVorbis:
				_check(not (s as AudioStreamOggVorbis).loop, "%s does not loop (the list goes on)" % path)
				total += (s as AudioStreamOggVorbis).get_length()
		if list == "retro":
			_check(total >= 300.0, "DINO's music lasts 5 minutes or more (%.0f s)" % total)


func _playing(music: Music) -> int:
	var n := 0
	for p in [music._a, music._b]:
		if p.playing and not p.stream_paused:
			n += 1
	return n


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


## A mode switch cut the track in one frame and started another from its
## intro: now one fades into the other.
func _test_switching_crossfades(music: Music) -> void:
	music.set_mood(Music.Mood.RUN)
	music.set_playlist("neon")
	await _wait(0.2)
	music.set_playlist("retro")
	await process_frame
	_check(_playing(music) == 2, "switching: both tracks play for a moment (%d)" % _playing(music))
	await _wait(Music.CROSSFADE + 0.2)
	_check(_playing(music) == 1, "then only the new one (%d)" % _playing(music))
	_check(music._active.stream.resource_path.begins_with(Music.FOLDER + "retro_"), "and it is DINO's music")


## DINO, then ZIGZAG, then DINO again: the same DINO track, where it was.
func _test_a_list_resumes(music: Music) -> void:
	music.set_playlist("neon")
	await _wait(Music.CROSSFADE + 0.1)
	music._resume["retro"] = [0, 12.0]
	music.set_playlist("retro")
	await process_frame
	var first: String = Music.FOLDER + Music.PLAYLISTS["retro"][0] + ".ogg"
	_check(music._active.stream.resource_path == first, "back to the track it left (%s)" % music._active.stream.resource_path)
	_check(is_equal_approx(music._last_from, 12.0), "from where it was (%.1f)" % music._last_from)
	await _wait(Music.CROSSFADE + 0.1)


func _test_moods_pause_both(music: Music) -> void:
	music.set_playlist("neon")
	await process_frame
	music.set_mood(Music.Mood.AD)
	await process_frame
	_check(_playing(music) == 0, "over an ad: no music at all")
	music.set_mood(Music.Mood.RUN)
	await _wait(Music.CROSSFADE + 0.1)
	_check(_playing(music) == 1, "after it: one track again")
	music.muted = true
	_check(_playing(music) == 0, "muted: none")
	music.muted = false


func _fresh_music() -> Music:
	var m := Music.new()
	root.add_child(m)
	await process_frame
	return m


## Up to `frames` frames, until nothing Music asked for is still loading.
func _settle(m: Music, frames := 300) -> void:
	for i in frames:
		var loading := false
		for path in m._requested:
			if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				loading = true
		if not loading:
			return
		await process_frame


## A mode tap after the first seconds loads nothing on its frame: the first
## track of each list is ready, and a list left keeps its track.
func _test_no_load_on_a_mode_tap() -> void:
	var m := await _fresh_music()
	m.set_playlist("neon")
	await _settle(m)
	var loads: int = m.sync_loads
	m.set_playlist("retro")
	_check(m.sync_loads == loads, "a first visit to DINO's music loads nothing on the tap (%d loads)" % (m.sync_loads - loads))
	await _settle(m)
	m.set_playlist("neon")
	_check(m.sync_loads == loads, "and coming back to a list neither (%d loads)" % (m.sync_loads - loads))
	m.queue_free()
	await process_frame


## DINO, ZIGZAG, DINO... quickly: nothing loads on a switch's frame, at most
## one request per list is on its way, and a list taken up again goes on with
## the same track from where it was, even once no player holds it.
func _test_quick_switches() -> void:
	var m := await _fresh_music()
	m.set_playlist("retro")
	await _settle(m)
	m.set_playlist("neon")
	await _settle(m)
	var loads: int = m.sync_loads
	var most := 0
	for i in 10:
		m.set_playlist("retro")
		m.set_playlist("neon")
		most = maxi(most, m._requested.size())
	_check(m.sync_loads == loads, "quick switches load nothing on their frames (%d loads)" % (m.sync_loads - loads))
	_check(most <= 2, "at most one request per list on its way (%d)" % most)
	await _settle(m)
	m.set_playlist("retro")
	var at: Array = m._resume["neon"]
	# Two tracks of DINO's list on both players: ZIGZAG's is held by nothing else.
	m._start(m._take_next(), 0.0, 0.0)
	m._start(m._take_next(), 0.0, 0.0)
	await _settle(m)
	loads = m.sync_loads
	m.set_playlist("neon")
	_check(m._active.stream == at[2] and m._index == int(at[0]), "ZIGZAG goes on with the same track")
	_check(is_equal_approx(m._last_from, float(at[1])), "from where it was (%.2f, %.2f)" % [m._last_from, float(at[1])])
	_check(m.sync_loads == loads, "and loads nothing (%d loads)" % (m.sync_loads - loads))
	m.queue_free()
	await process_frame


## Nothing Music asked for in the background is left holding a track when it
## goes: a request asked twice and taken once would.
func _test_requests_collected_at_exit() -> void:
	var m := await _fresh_music()
	m.set_playlist("neon")
	m.set_playlist("retro")
	m.set_playlist("neon")
	await _settle(m)
	var paths := []
	for list in Music.PLAYLISTS:
		for t in Music.PLAYLISTS[list]:
			paths.append(Music.FOLDER + t + ".ogg")
	m.queue_free()
	await process_frame
	for path in paths:
		var status := ResourceLoader.load_threaded_get_status(path)
		_check(status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "%s: no request left (%d)" % [path.get_file(), status])
