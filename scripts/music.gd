class_name Music
extends Node
## Background music, free for games: Pixabay (Pixabay Content License, no
## credit required) and OpenGameArt (CC0); titles and authors in README.md.
## Each mode plays a playlist, one track after the other, fading into the next
## a little before the end. Switching modes fades between the lists, and a
## list left goes on where it was when it comes back. Full volume during a
## run, softer on the start screen and the panels, paused during an ad and
## while the game is in the background.

enum Mood { RUN, MENU, AD }

const FOLDER := "res://assets/music/"
## The bass tracks go with the neon modes, the 8-bit ones with DINO's pixel art.
const PLAYLISTS := {
	"neon":
	[
		"speed_racing_bass",
		"bass_heavy_deep_drop",
		"electronic_future_beats",
		"arcade_game",
		"spaceship_arcade_shooter",
	],
	"retro":
	[
		"retro_old_school",
		"retro_action_level1",
		"retro_adventure_stage1",
		"retro_casual",
		"retro_action_level2",
		"retro_adventure_stage2",
	],
}
const RUN_DB := -6.0  ## the files are levelled to -14 LUFS: under the sound effects
const MENU_DB := -12.0
const SILENT_DB := -60.0  ## where a fade starts and ends
const FADE := 0.5  ## seconds to move between the two volumes
const CROSSFADE := 0.6  ## seconds from one list to another
const TAIL := 1.5  ## seconds before a track ends: the next one fades in under it
const QUIT_DELAY := 0.1  ## seconds between stopping the music and quitting

var muted := false:
	set(value):
		muted = value
		_apply()

## Two players: the one playing (_active) and the one fading in or out.
var _a := AudioStreamPlayer.new()
var _b := AudioStreamPlayer.new()
var _active := _a
var _playlist := ""
var _index := 0  ## the active track in its list
var _next := {}  ## playlist -> index of its next track; each starts at a random one
var _resume := {}  ## playlist -> [index, seconds, stream]: where a list was when it was left
var _requested := {}  ## path -> true: asked for in the background, not taken yet
var sync_loads := 0  ## tracks loaded on the frame they were needed (tests read it)
var _last_from := 0.0  ## where the last track started, in seconds
var _tailing := false  ## the next track is already fading in
var _mood := Mood.MENU
var _away := false  ## app in the background, browser tab hidden
var _fade: Tween
var _out: Tween


func _ready() -> void:
	for p in [_a, _b]:
		p.volume_db = SILENT_DB
		p.bus = &"Music"
		# The web plays sounds as samples by default: fine for the short
		# effects, not for minutes of music.
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		p.finished.connect(_on_finished.bind(p))
		add_child(p)
	for list in PLAYLISTS:
		_next[list] = randi() % PLAYLISTS[list].size()
		# Each list's first track loads in the background: a mode tap that
		# switches lists finds it ready.
		_request(FOLDER + PLAYLISTS[list][_next[list]] + ".ogg")
	get_tree().auto_accept_quit = false  # closing the window goes through _quit()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			_away = true
			_apply()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			_away = false
			_apply()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_quit()


func _process(_delta: float) -> void:
	# A little before the end, the next track fades in under this one.
	var s := _active.stream
	if _tailing or s == null or not _active.playing or _active.stream_paused:
		return
	if _active.get_playback_position() >= s.get_length() - TAIL:
		_tailing = true
		_start(_take_next(), 0.0, TAIL)


## A mode with the same playlist lets the track go on. Another list fades in,
## from where it was left, or from its next track.
func set_playlist(list: String) -> void:
	if list == _playlist:
		return
	if not _playlist.is_empty() and _active.stream != null:
		# The stream is kept: coming back only seeks, it loads nothing.
		_resume[_playlist] = [_index, _active.get_playback_position(), _active.stream]
	_playlist = list
	if _resume.has(list):
		var at: Array = _resume[list]
		_resume.erase(list)
		_start(int(at[0]), float(at[1]), CROSSFADE, at[2] if at.size() > 2 else null)
	else:
		_start(_take_next(), 0.0, CROSSFADE)


func set_mood(mood: Mood) -> void:
	_mood = mood
	_apply()


## The index of the list's next track, and the one after it on the way.
func _take_next() -> int:
	var tracks: Array = PLAYLISTS[_playlist]
	var i: int = _next[_playlist]
	_next[_playlist] = (i + 1) % tracks.size()
	return i


## Track `i` of the current list on the other player, from `from` seconds,
## fading in over `fade` while the one playing fades out. stream: the track
## already in memory (a list taken up again), or null to load it.
func _start(i: int, from: float, fade: float, stream: AudioStream = null) -> void:
	var tracks: Array = PLAYLISTS[_playlist]
	_index = i
	_last_from = from
	var old := _active
	_active = _b if _active == _a else _a
	_active.stop()
	_active.stream = stream if stream != null else _load(FOLDER + tracks[i] + ".ogg")
	_active.volume_db = SILENT_DB if fade > 0.0 else _target_db()
	if _on():
		_active.play(from)
	_active.stream_paused = not _on()
	_tailing = false
	if _out:
		_out.kill()
	if old.stream != null and old.playing:
		_out = create_tween()
		_out.tween_property(old, "volume_db", SILENT_DB, maxf(fade, 0.05))
		_out.tween_callback(old.stop)
	_apply(fade)
	# The next track loads in the background, not on the frame it is needed.
	_request(FOLDER + tracks[_next[_playlist]] + ".ogg")


## Asks for a track in the background, once: not again while it is on its way,
## nor when it is already in memory. A request asked twice and taken once
## would hold the track for good.
func _request(path: String) -> void:
	if _requested.has(path) or ResourceLoader.has_cached(path):
		return
	if ResourceLoader.load_threaded_request(path) == OK:
		_requested[path] = true


## A track loaded in the background if it is ready, one in memory as it is;
## else loaded now, on this frame (the web export has no threads).
func _load(path: String) -> AudioStream:
	if _requested.has(path):
		_requested.erase(path)
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_LOADED:
			sync_loads += 1  # still on its way: this frame waits for it
		return ResourceLoader.load_threaded_get(path) as AudioStream
	if not ResourceLoader.has_cached(path):
		sync_loads += 1
	return load(path) as AudioStream


## Leaving: the requests not taken are collected, so none holds a track.
func _exit_tree() -> void:
	for path in _requested:
		ResourceLoader.load_threaded_get(path)
	_requested.clear()


## A track ended without the fade (shorter than TAIL, or the fade was missed).
func _on_finished(p: AudioStreamPlayer) -> void:
	if p == _active and not _tailing:
		_start(_take_next(), 0.0, 0.0)


func _on() -> bool:
	return not (muted or _away or _mood == Mood.AD)


func _target_db() -> float:
	return RUN_DB if _mood == Mood.RUN else MENU_DB


## Paused, not stopped: the track goes on from where it was.
func _apply(fade := FADE) -> void:
	if _active.stream == null:
		return
	var on := _on()
	if on and not _active.has_stream_playback():
		_active.play(_last_from)
	_active.stream_paused = not on
	var other := _b if _active == _a else _a
	other.stream_paused = not on or not other.playing
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_active, "volume_db", _target_db(), maxf(fade, 0.05))


## The audio server frees a stopped track over the next frames, and leaves a
## playing one behind when the game quits (a leak warning in the terminal):
## stop first, quit a moment later.
func _quit() -> void:
	_a.stop()
	_b.stop()
	await get_tree().create_timer(QUIT_DELAY).timeout
	get_tree().quit()
