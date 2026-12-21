extends Node2D
## ONE MORE TAP — game flow: modes, input, states, camera, feedback, saving.
## Each mode has its rules (Track, Tower, Runner) and its drawing (WorldView,
## TowerView, RunnerView); sparks and labels in Fx, UI in Hud, sounds in Sfx
## and Music, ads in Ads, purchases in Shop, sharing and store reviews in Social.
## AIR HOCKEY, played in teams on the local network, runs in HockeyGame. The
## daily challenge (Daily) plays any mode on the track of the day.

## AD: a full-screen ad is on top. REVIVE: back in the game after a continue,
## waiting for a tap. NO_LIVES: a run was asked for, none left. SHOP: the shop
## is open, from the start screen or the game over panel. HOCKEY: AIR HOCKEY
## is open, its lobbies or a match: HockeyGame has the screen and the input.
## COUNTDOWN: the 3-2-1 after a pause, the run frozen and visible.
enum State { READY, PLAYING, DYING, OVER, PAUSED, AD, REVIVE, NO_LIVES, SHOP, HOCKEY, COUNTDOWN }

signal quit_asked  ## Back on the start screen: the game closes, as any Android app

## Per mode: points between colour changes, the score that makes a run worth
## a "continue" video, and the playlist (see Music).
const MODES := {
	"zigzag": {"theme_every": 12, "continue_min": 5, "music": "neon"},
	"tower": {"theme_every": 12, "continue_min": 5, "music": "neon"},
	"runner": {"theme_every": 100, "continue_min": 150, "music": "retro"},
	# A test, not a run: 24 trains, mistakes counted, an IQ at the end. The
	# colour changes every few trains, never on right or wrong answers.
	"intruso": {"theme_every": 4, "continue_min": 9999, "music": "neon", "test": true},
}
const PLAYFIELD_WIDTH := 720.0
const SHOP_CAMERA_SHIFT := 0.2  ## shop open: the game behind slides down, below the cards
const DEATH_PAUSE := 0.6  ## seconds of slow fall before the game over panel
const TEST_END_PAUSE := 0.8  ## INTRUSO: a beat after the last train, before the IQ
const RESTART_LOCK := 0.35  ## ignore taps right after game over (no accidental restarts)
const STILL_FPS := 30  ## frames a second on still screens (see _frame_cap); never lower: delta is clamped at 1/30
const RESULT_LOCK := 1.0  ## INTRUSO: RETRY waits this long; a tap on the screen never restarts
const REVIVE_LOCK := 0.5  ## after the video: time for the camera to settle on the ball
const REVIEW_DELAY := 1.2  ## the player sees the new record before the review dialog
const REFUND_TIME := 5.0  ## a run lost this soon gives its life back: a fumble is free
const COUNT_STEP := 0.6  ## seconds per number of the 3-2-1 before a paused run goes on
## Frames to wait, after Android asks to go back, for the Back key that came
## with it: only the key says whether it is the repeat Android sends for a
## Back held down (it may come a frame after the request).
const BACK_KEY_WAIT := 2
const SAVE_PATH := "user://save.cfg"

var mode := "zigzag"
var run: RunRules
var state := State.READY
var best := {"zigzag": 0, "tower": 0, "runner": 0, "intruso": 0}  ## INTRUSO: the best IQ
## SOUND cycles these: everything, the effects without the music (for those
## who play with their own music on), nothing.
enum Sound { ON, EFFECTS, OFF }

var sound := Sound.ON
var vibrate_on := true  ## VIBRATION on the menus
var lives := Lives.new()
var lives_on := false  ## only where ads run: the lost lives come back with a video
var reviews := ReviewPacing.new()
var daily := Daily.new()
var daily_on := false  ## the start screen plays the daily challenge, not a random track

var _state_time := 0.0
var _new_record := false  ## the run just lost set a new record
var day_shift := 0  ## added to the phone's day: tests move the date with it
var tip_high_seen := false  ## the first high bird's DON'T JUMP has been shown and met: never again
var _milestone := 0  ## days in a row to celebrate at the end of this run, 0 for none
var _day_check := 0.0  ## seconds since the day was last compared with the phone's
var _beat_best := false  ## and it beat an earlier best above 0 (not a first score)
var _end_sounded := false  ## the game over's sound and pop played (not again back from the shop)
var _best_before := 0  ## the record before that run (INTRUSO's result shows it on the scale)
var _unlocked_looks := PackedStringArray()  ## names of the looks that record unlocked
var trauma := Feel.Trauma.new()  ## the camera's shake (see Feel)
var _cam := Vector2.ZERO
var _hue := 0.0
var _preview := {}  ## kind -> look picked in the shop, shown until it closes
var _shop_from := State.READY  ## where the shop was opened, to go back there
var _sharing := false  ## the picture of the run is being drawn
var _run_day := -1  ## the day of the daily challenge the run plays, -1 for a random track
var _cap := 0  ## the frame cap last asked for: applied, unless headless (see _apply_frame_cap)
var _review_closed_at := -1.0  ## _state_time when INTRUSO's review closed: MODES waits a moment after it
var _run_best := 0  ## the best when the run started (today's in the daily): the next goal counts from it
## The run counts for the daily challenge: false for a retry in the modes
## where only the first attempt of the day counts (Daily.FIRST_ONLY).
var _run_counts := true
var _run_time := 0.0  ## seconds played in this run, pauses left out
var _life_spent := false  ## this run used a life (not a free run with no video to watch)
var _combo := 0  ## the streak at the last turn or jump
var _reward_score := 0  ## the score at the last turn or jump: the next PERFECT shows what it added
var _frame := 0  ## frames played, for matching Back's key with its request
var _back_asked := -1  ## the frame Android asked to go back; -1 when nothing waits
var _back_key_frame := -100  ## the frame of the last Back key pressed
var _back_key_echo := false  ## that key was a repeat: Back held down
var _resume_revive := false  ## paused from REVIVE: a tap goes back to "tap when ready"
var _count_shown := 0  ## the number of the 3-2-1 on screen

@onready var camera: Camera2D = $Camera2D
@onready var views := {"zigzag": $World, "tower": $Tower, "runner": $Runner, "intruso": $Intruso}
@onready var fx: Fx = $Fx
@onready var sfx: Sfx = $Sfx
@onready var music: Music = $Music
@onready var hud: Hud = $HUD
@onready var ads: Ads = $Ads
@onready var shop: Shop = $Shop
@onready var social: Social = $Social
@onready var rink: HockeyView = $Rink
@onready var net: Net = $Net
@onready var hockey: HockeyGame = $Hockey


func _ready() -> void:
	camera.make_current()
	quit_asked.connect(func() -> void: get_tree().quit())
	hockey.setup(net, rink, hud.lobby_panel, sfx, music)
	_load_save()
	_apply_settings()
	hud.shop_panel.setup(shop, best)
	_hue = Catalog.theme_hue(_look("colors"), 0, 1, _now())
	for m in views:
		views[m].fx = fx
	rink.fx = fx
	hud.retry_pressed.connect(_on_retry_pressed)
	hud.mute_pressed.connect(_on_mute_pressed)
	hud.vibrate_pressed.connect(_on_vibrate_pressed)
	hud.continue_pressed.connect(_on_continue_pressed)
	hud.mode_pressed.connect(_on_mode_pressed)
	hud.menu_pressed.connect(_on_modes_pressed)
	hud.refill_pressed.connect(_on_refill_pressed)
	hud.privacy_pressed.connect(ads.open_privacy_policy)
	hud.consent_pressed.connect(ads.show_consent_options)
	hud.share_pressed.connect(_on_share_pressed)
	hud.app_pressed.connect(social.open_site)
	hud.shop_pressed.connect(_on_shop_pressed)
	hud.hockey_pressed.connect(_on_hockey_pressed)
	hud.daily_pressed.connect(_on_daily_pressed)
	hud.pause_pressed.connect(_on_pause_pressed)
	hud.resume_pressed.connect(_on_resume_pressed)
	hud.end_pressed.connect(_on_end_pressed)
	hockey.closed.connect(_on_hockey_closed)
	hockey.changed.connect(_save)
	hockey.phase_changed.connect(_apply_frame_cap)
	hud.shop_panel.closed.connect(_on_shop_closed)
	hud.mistakes_pressed.connect(_on_mistakes_pressed)
	hud.review_panel.closed.connect(_on_review_closed)
	hud.shop_panel.look_previewed.connect(_on_look_previewed)
	hud.shop_panel.wear_pressed.connect(_on_wear_pressed)
	hud.shop_panel.buy_pressed.connect(shop.buy)
	hud.shop_panel.restore_pressed.connect(shop.restore)
	ads.changed.connect(_on_ads_changed)
	shop.changed.connect(_on_shop_changed)
	shop.finished.connect(_on_shop_finished)
	shop.start()
	if not shop.inventory.no_ads():
		ads.start()
	lives_on = ads.available()
	_set_mode(mode)
	_visit_today()


func _process(delta: float) -> void:
	_check_day(delta)  # real time, before the cap below
	delta = minf(delta, 1.0 / 30.0)  # a hitch must never teleport the ball off the track
	_frame += 1
	if _back_asked >= 0 and _frame - _back_asked >= BACK_KEY_WAIT:
		var asked := _back_asked
		_back_asked = -1
		# A Back held down repeats: one press, not "pause" and then "leave".
		var repeat := _back_key_echo and absi(_back_key_frame - asked) <= 1
		if not repeat:
			_back(true)
	_state_time += delta
	if state == State.HOCKEY:
		_process_hockey(delta)
		return

	match state:
		State.PLAYING:
			run.update(delta)
			_run_time += delta
			if run is Runner:
				_update_high_bird_tip()
		State.DYING:
			if _state_time >= (TEST_END_PAUSE if _is_test() else DEATH_PAUSE):
				_show_over()
		State.COUNTDOWN:
			var n := 3 - floori(_state_time / COUNT_STEP)
			if n <= 0:
				_set_state(State.PLAYING)
				hud.show_playing()
			elif n != _count_shown:
				_count_shown = n
				hud.show_countdown(n)
				sfx.tick()
		State.NO_LIVES:
			lives.update(_now())
			if lives.count > 0 or not lives_on:
				_back_to_start()  # one came back while waiting, or ads were removed
			elif ads.video_missing():
				_back_to_start(tr("FREE_RUN"))  # no video to win them back: the next run is free
	if state in [State.READY, State.OVER, State.NO_LIVES]:
		_show_lives()

	var view: ModeView = views[mode]
	var size := get_viewport_rect().size
	var after_fall := (
		state in [State.DYING, State.OVER] or (state == State.SHOP and _shop_from == State.OVER)
	)
	var target := view.camera_target(size, after_fall)
	if state == State.SHOP:
		target.y -= size.y * SHOP_CAMERA_SHIFT
	match state:
		State.PLAYING, State.READY:
			# The views ask for a target that moves smoothly: hard follow. Back
			# from the shop, glide there first.
			if state == State.READY and _state_time < 0.5:
				_cam = _cam.lerp(target, minf(1.0, delta * 10.0))
			else:
				_cam = target
		State.DYING, State.OVER, State.SHOP:
			if not view.holding():  # the death holds still a moment, the camera too
				_cam = _cam.lerp(target, minf(1.0, delta * 5.0))
		State.REVIVE:
			_cam = _cam.lerp(target, minf(1.0, delta * 10.0))
	camera.position = _cam

	trauma.tick(delta)
	var shake_offset := trauma.offset(run.unit)
	camera.offset = shake_offset

	var every: int = MODES[mode]["theme_every"]
	var theme := Catalog.theme_hue(_look("colors"), run.score, every, _now())
	_hue = _lerp_hue(_hue, theme, minf(1.0, delta * 3.0))
	view.hue = _hue
	view.ball_look = _look("ball")
	if view is IntrusoView:
		# No studying the train in a pause, nor in the 3-2-1 after it.
		(view as IntrusoView).paused = state == State.PAUSED or state == State.COUNTDOWN
	hud.set_hue(_hue)

	view.view_rect = Rect2(camera.position + shake_offset - size * 0.5, size)
	fx.view_rect = view.view_rect
	view.tick(delta)
	fx.tick(delta)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and (key.keycode == KEY_BACK or key.physical_keycode == KEY_BACK):
		_back_key_frame = _frame
		_back_key_echo = key.echo


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel", false, true):
		get_viewport().set_input_as_handled()
		_back(false)
		return
	if state == State.HOCKEY:
		hockey.handle_input(event)
		return
	if _is_tap(event):
		get_viewport().set_input_as_handled()
		_press()


func _notification(what: int) -> void:
	# Phone call, notification shade, app switch: pause instead of losing the run.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if state == State.PLAYING or state == State.COUNTDOWN:
			_resume_revive = false
			_set_state(State.PAUSED)
			hud.show_pause()
	# Android Back (button or edge swipe): one step back, never out of a run.
	# Decided in _process, once the Back key that came with it is in too.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back_asked = _frame
	# Back after midnight, with the game left open: that is another day too.
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_visit_today()


# --- flow ------------------------------------------------------------------


func _press() -> void:
	match state:
		State.READY:
			_start_run()
		State.PLAYING:
			run.tap()
		State.PAUSED:
			if _resume_revive:
				_resume_revive = false
				_set_state(State.REVIVE)  # the camera settles again before the run goes on
				hud.show_revive()
			else:
				# A 3-2-1 with the run frozen and visible: back in at full speed
				# with no warning could lose the run anyway.
				_count_shown = 3
				_set_state(State.COUNTDOWN)
				hud.show_countdown(3)
				sfx.tick()
		State.OVER:
			# An INTRUSO result is not thrown away by a tap: RETRY only.
			if not _is_test() and _state_time >= RESTART_LOCK:
				_restart()
		State.REVIVE:
			if _state_time >= REVIVE_LOCK:
				_set_state(State.PLAYING)
				hud.show_playing()


## Back (Android) or Esc (desktop, web): what the on-screen way back does on
## each screen. A run pauses first; Back again leaves it. On the start screen
## only Android's Back closes the game: Esc there does nothing.
func _back(system: bool) -> void:
	match state:
		State.READY:
			if system:
				quit_asked.emit()
		State.PLAYING, State.REVIVE, State.COUNTDOWN:
			_pause()
		State.PAUSED:
			_leave_paused_run()
		State.OVER when hud.review_panel.visible:
			hud.review_panel.go_back()  # the review of INTRUSO's mistakes: back to the result
		State.OVER, State.NO_LIVES:
			_on_menu_pressed()  # as MODES: waits the same moment after a fall or a result
		State.SHOP:
			hud.shop_panel.go_back()
		State.HOCKEY:
			hud.lobby_panel.go_back()
		# DYING lasts a moment; an AD is on its own screen, which handles Back.


## Into the pause screen, from a run, the moment after a continue (the token or
## the video is not thrown away) or the 3-2-1.
func _pause() -> void:
	_resume_revive = state == State.REVIVE
	_set_state(State.PAUSED)
	hud.show_pause()


## The pause button (top left, in a run).
func _on_pause_pressed() -> void:
	if state == State.PLAYING or state == State.REVIVE:
		_pause()


func _on_resume_pressed() -> void:
	if state == State.PAUSED:
		_press()


## END RUN (END TEST), pressed twice: as Back twice, the run is left.
func _on_end_pressed() -> void:
	if state == State.PAUSED:
		_leave_paused_run()


## The run is left from the pause screen; a fresh one waits on the start
## screen. A daily run left halfway has been played too, and a milestone it
## reached shows there, since no game over will.
func _leave_paused_run() -> void:
	_daily_played()
	var milestone := _milestone
	_set_mode(mode)
	if milestone > 0:
		hud.show_start(_shown_best(), tr("STREAK_MILESTONE") % milestone)
		sfx.record()


## Shows the mode's start screen with a fresh run behind it.
func _set_mode(m: String) -> void:
	mode = m
	music.set_playlist(MODES[mode]["music"])
	for k in views:
		views[k].visible = k == mode
	hud.set_mode(mode, _daily_number())
	hud.set_best(0 if _is_test() else _shown_best())
	_refresh_daily_hud()
	_new_run()
	_set_state(State.READY)
	hud.show_start(_shown_best())


func _new_run() -> void:
	var size := get_viewport_rect().size
	_run_day = daily.day if daily_on else -1
	var run_seed := Daily.seed_for(mode, _run_day) if daily_on else 0  # 0: a random track
	match mode:
		"tower":
			var tower := Tower.new(PLAYFIELD_WIDTH, run_seed)
			tower.jumped.connect(_on_jumped)
			tower.landed.connect(func(_cleared: bool) -> void: _on_landed())
			run = tower
		"runner":
			var runner := Runner.new(PLAYFIELD_WIDTH, run_seed)
			runner.jumped.connect(_on_runner_jumped)
			runner.landed.connect(_on_landed)
			runner.milestone.connect(_on_milestone)
			run = runner
		"intruso":
			var test := Intruso.new(PLAYFIELD_WIDTH, run_seed)
			test.judged.connect(_on_judged)
			test.finished.connect(_on_finished)
			run = test
		_:
			var track := Track.new(PLAYFIELD_WIDTH, size.y, run_seed)
			track.turned.connect(_on_turned)
			run = track
	run.scored.connect(_on_scored)
	run.died.connect(_on_died)
	fx.reset(run.unit)
	_reward_score = 0
	_combo = 0
	_end_sounded = false
	_milestone = 0
	views[mode].reset(run)
	_cam = views[mode].camera_target(size, false)
	hud.set_score(0)
	if _is_test():
		hud.set_progress(0, Intruso.TRAINS)
	hud.hide_combo()


func _start_run() -> void:
	if daily_on and _run_day != daily.day:
		_new_run()  # midnight came while away (shop, no lives, AIR HOCKEY): today's track
	_life_spent = false
	if lives_on:
		if lives.use(_now()):
			_life_spent = true
		elif not ads.video_missing():
			_set_state(State.NO_LIVES)
			hud.show_no_lives(ads.rewarded_ready())
			return
		# Else no lives and no video to win them back (offline, no ad to show):
		# the game promises to play offline, so the run starts anyway, for free.
	_run_time = 0.0
	_run_counts = true
	var first_only := _run_day >= 0 and mode in Daily.FIRST_ONLY
	if first_only:
		# Used as soon as it starts: quitting halfway, after seeing answers,
		# must not give a new first attempt.
		_run_counts = daily.start_attempt(mode, _run_day)
		if _run_counts:
			_daily_played()  # the attempt is used: today's challenge is played
	if lives_on or first_only:
		_save()
	# A continue does not start a run: a record its first death made is not
	# the next goal of the death after it.
	_run_best = daily.best_of(mode) if _run_day >= 0 else best[mode]
	run.start()
	_set_state(State.PLAYING)
	hud.show_playing()


func _restart() -> void:
	_new_run()
	_start_run()


## The run has ended and the game is still: the only moment an interstitial
## may show (when one is due), before the results.
func _show_over() -> void:
	var beat_record := false
	var value := _result()
	_unlocked_looks.clear()
	_best_before = best[mode]
	if _run_day >= 0 and _is_test():
		# Today's INTRUSO counts once. The first attempt is a test seen for the
		# first time, so its IQ is a record like any other; a retry is practice.
		_new_record = false
		if _run_counts and daily.record_first(mode, _run_day, value) and value > best[mode]:
			_new_record = true
			best[mode] = value
		_beat_best = _new_record and _best_before > 0
	elif _run_day >= 0:
		# The daily challenge has a best of the day of its own: the records,
		# and the looks they unlock, are for random tracks.
		var day_before := daily.best_of(mode)
		_new_record = daily.record(mode, _run_day, value)
		_beat_best = _new_record and day_before > 0
	else:
		_new_record = value > best[mode]
		beat_record = _new_record and best[mode] > 0  # the first run always sets one
		_beat_best = beat_record
		if _new_record:
			for id in Catalog.LOOKS:
				var unlock: Array = Catalog.LOOKS[id].get("unlock", [])
				if (
					not unlock.is_empty()
					and unlock[0] == mode
					and best[mode] < unlock[1]
					and value >= unlock[1]
				):
					_unlocked_looks.append(tr(Catalog.LOOKS[id]["name"]))
			best[mode] = value
	# The sound waits for the panel: never under an interstitial.
	reviews.run_finished()
	_save()
	hud.set_best(0 if _is_test() else _shown_best())
	ads.run_finished()
	# INTRUSO's IQ never waits behind an ad: the interstitial, if due, comes
	# when the player leaves the result (see _leave_result).
	if not _is_test() and ads.show_interstitial_if_due(_show_over_panel):
		_set_state(State.AD)
		hud.show_overlay(null)
		return
	_show_over_panel()
	# A record that beats an earlier one is a good moment to ask for a review,
	# once the panel has been seen. Never right after an interstitial.
	var happy := beat_record and (not _is_test() or value >= 100)  # never after a poor IQ
	if social.can_review() and reviews.should_ask(happy, _now()):
		social.prepare_review()
		get_tree().create_timer(REVIEW_DELAY).timeout.connect(_ask_review)


func _show_over_panel() -> void:
	_set_state(State.OVER)
	var first := not _end_sounded  # back from the shop: no count, pop or jingle again
	_end_sounded = true
	if _is_test():
		var test := run as Intruso
		hud.show_result(
			test.iq,
			_best_before,
			_new_record,
			test.correct,
			_result_note(),
			social.can_share(),
			_review_picks().size()
		)
		if first:
			_end_sound(test.iq)
		_show_daily_line()
		_apply_frame_cap()
		return
	hud.show_over(
		run.score,
		_shown_best(),
		_new_record,
		run.reason,
		_stats(),
		_unlocked_looks,
		_continue_offer(),
		shop.inventory.tokens,
		social.can_share(),
		first
	)
	# A daily run that ended after midnight counts for nothing: no goal for it.
	var stale := _run_day >= 0 and _run_day != daily.day
	hud.show_goal(0 if _new_record or stale else Goal.gap(run.score, _run_best), _look_goal())
	_show_daily_line()
	if first:
		# The pop and its sound come once the score has counted up (and the
		# panel stopped re-sorting, which would reset the pop's scale).
		var r := run
		hud.after_count(
			func() -> void:
				if state == State.OVER and run == r:
					_end_sound(r.score)
				hud.after_pop(_apply_frame_cap)  # still once NEW RECORD has popped
		)
	_apply_frame_cap()  # the display's rate while the score counts up


## The game over's sound, when its panel shows (after an interstitial, if one
## came), once per run. The record jingle only for a beaten best above 0: a
## first score gets a smaller pop and a lighter sound. INTRUSO without a beaten
## best: a sound that fits the IQ's band.
func _end_sound(value: int) -> void:
	# A milestone of the days in a row: the record sound is the end's only
	# sound, and the line says what it celebrates.
	var milestone := _milestone > 0
	if _is_test():
		if _beat_best:
			sfx.record()
			if value >= 130:
				sfx.sparkle()
		elif milestone:
			sfx.record()
		else:
			sfx.result(Intruso.band_for(value))
		return
	if milestone or _beat_best:
		sfx.record()
	elif _new_record:
		sfx.milestone()
	if not _new_record:
		return
	hud.record_pop(_beat_best)
	_record_burst(_beat_best)


## Sparks behind the NEW RECORD line, once the panel has been laid out (the
## frame it shows, its rows are not placed yet).
func _record_burst(big: bool) -> void:
	await get_tree().process_frame
	if state != State.OVER:
		return
	var neon := Color.from_hsv(_hue / 360.0, 0.78, 1.0)
	var screen := get_viewport_rect().size
	var at := camera.get_screen_center_position() - screen * 0.5 + hud.record_center()
	fx.burst(at, 24 if big else 10, neon, 1.2)


## Only while the results are still on screen: never over a run.
func _ask_review() -> void:
	if state == State.OVER and social.launch_review():
		reviews.asked(_now())
		_save()


## What a run is worth for records and sharing: INTRUSO's IQ, or the score.
func _result() -> int:
	return (run as Intruso).iq if run is Intruso else run.score


## INTRUSO in the daily challenge: whether this attempt counts (see Daily).
func _result_note() -> String:
	if _run_day < 0:
		return ""
	return "daily" if _run_counts else "practice"


## The mistakes of the INTRUSO test just played that its review shows: none
## in the daily challenge, counted attempt or practice, whose trains are the
## same for everyone all day.
func _review_picks() -> PackedInt32Array:
	if not _is_test() or _run_day >= 0:
		return PackedInt32Array()
	return (run as Intruso).mistakes()


## MISTAKES on the result: the review opens over it. The game stays on the
## result (State.OVER): its wait, its sound and the ad between tests are not
## touched.
func _on_mistakes_pressed() -> void:
	var picks := _review_picks()
	if state == State.OVER and not picks.is_empty():
		hud.show_review((run as Intruso).trains, picks)


func _on_review_closed() -> void:
	if state == State.OVER:
		_review_closed_at = _state_time
		hud.close_review()


## MODES on screen. Right after the review closes it waits a moment: the
## review's BACK sits where MODES is, and a double tap on it must not leave
## the result. Android Back, pressed on purpose, does not wait (see _back).
func _on_modes_pressed() -> void:
	if state == State.OVER and _review_closed_at >= 0.0 and _state_time - _review_closed_at < RESTART_LOCK:
		return
	_on_menu_pressed()


## Leaving INTRUSO's result: the interstitial, if one is due, comes now, after
## the IQ was seen; then `then` (a new test, or the mode menu).
func _leave_result(then: Callable) -> void:
	if ads.show_interstitial_if_due(then):
		_set_state(State.AD)
		hud.show_overlay(null)
	else:
		then.call()


## One line about the run for the game over panel.
func _stats() -> String:
	if run is Intruso:
		return tr("STATS_INTRUSO") % [(run as Intruso).correct, Intruso.TRAINS]
	if run is Tower:
		var t := run as Tower
		return tr("STATS_TOWER") % [t.cleared, t.perfects, t.best_combo]
	if run is Runner:
		var r := run as Runner
		return tr("STATS_RUNNER") % [r.cleared, r.jumps]
	var k := run as Track
	return tr("STATS_ZIGZAG") % [k.seg, k.perfects, k.best_combo]


## One continue per run, for runs worth it, never in the daily challenge.
## What CONTINUA does: "token" (spends one, no video), "video", "shop" (an
## ad-free player out of tokens buys more), or "" (no continue).
func _continue_offer() -> String:
	if _run_day >= 0 or not run.can_revive() or run.score < int(MODES[mode]["continue_min"]):
		return ""
	if shop.inventory.tokens > 0:
		return "token"
	if shop.inventory.no_ads():
		return "shop"
	return "video" if ads.rewarded_ready() else ""


func _set_state(s: State) -> void:
	state = s
	_state_time = 0.0
	_review_closed_at = -1.0  # a new screen: no review was just closed on it
	# The banner is for the start screen (the mode menu) only.
	ads.set_banner_visible(state == State.READY)
	hud.set_banner_height(ads.banner_height())
	# Full music while a run is on, softer around it, none over an ad.
	match state:
		State.PLAYING, State.REVIVE, State.COUNTDOWN:
			# A test is for thinking: the music stays at the menu's volume.
			music.set_mood(Music.Mood.MENU if _is_test() else Music.Mood.RUN)
		State.AD:
			music.set_mood(Music.Mood.AD)
		_:
			music.set_mood(Music.Mood.MENU)
	_apply_frame_cap()


## Frames a second for what is on screen: 0, the display's rate, while
## something moves that a player follows (a run, the 3-2-1, an AIR HOCKEY
## match, the game over's score counting up and NEW RECORD popping); STILL_FPS on still screens (the
## start screen, a game over, INTRUSO's result and review, the shop, pause,
## the lives wait, an ad, AIR HOCKEY's lobbies). It saves battery and heat.
func _frame_cap() -> int:
	match state:
		State.PLAYING, State.DYING, State.REVIVE, State.COUNTDOWN:
			return 0
		State.HOCKEY:
			return 0 if hockey.phase == HockeyGame.Phase.PLAY else STILL_FPS
		State.OVER:
			return 0 if not hud.settled() else STILL_FPS
	return STILL_FPS


## Headless (the tests) is never capped: the suite runs flat out.
func _apply_frame_cap() -> void:
	_cap = _frame_cap()
	if DisplayServer.get_name() != "headless":
		Engine.max_fps = _cap


func _show_lives() -> void:
	if lives_on:
		hud.set_lives(lives.count, Lives.MAX, lives.seconds_to_next(_now()))
	else:
		hud.set_lives(0, 0, 0)


# --- rules events ----------------------------------------------------------


func _on_scored(score: int) -> void:
	if _is_test():
		hud.set_progress(score, Intruso.TRAINS)
		return
	# DINO counts every step it runs: the score only pops on each hundred.
	hud.set_score(score, not (run is Runner))


## INTRUSO: a train was answered. A mistake is counted, never fatal: a word
## where it happened and a soft sound, no shake (the next train is coming).
func _on_judged(_index: int, result: String, right: bool) -> void:
	var at: Vector2 = views[mode].ball_position()
	var view := views[mode] as IntrusoView
	var word := view.word_position()  # beside the train, shrunk to fit there
	var room := view.word_room()
	if right:
		var neon := Color.from_hsv(_hue / 360.0, 0.78, 1.0)
		fx.burst(at, 8, neon, 0.8)
		fx.float_text(tr("RIGHT"), word, neon, room)
		sfx.perfect((run as Intruso).streak)
		_vibrate(10)
	else:
		fx.burst(at, 6, ModeView.HOT, 0.6)
		fx.float_text(tr(Intruso.RESULT_WORDS.get(result, "RESULT_WRONG")), word, ModeView.HOT, room)
		sfx.wrong()
		_vibrate(20)


## INTRUSO: the last train was answered. Not a death: no fall, no shake, no
## death sound, just a beat before the IQ.
func _on_finished(_iq: int) -> void:
	_set_state(State.DYING)


func _on_turned(perfect: bool, combo: int, snap: Vector2) -> void:
	var world := views[mode] as WorldView
	if perfect:
		world.snap_ball(snap)
	world.on_turned(Track.DIRS[(run as Track).ball_dir ^ 1])
	_reward(perfect, combo, sfx.tick)


func _on_jumped(perfect: bool, combo: int) -> void:
	views[mode].on_jumped()
	_reward(perfect, combo, sfx.jump)


## TORRE and DINO: back down. Small: a squash, a little dust, a soft thud.
func _on_landed() -> void:
	var view: ModeView = views[mode]
	view.on_landed()
	var neon := Color.from_hsv(_hue / 360.0, 0.78, 1.0)
	fx.burst(view.ball_position() + Vector2(0.0, 8.0 * run.unit), 5, Color(neon, 0.6), 0.4)
	sfx.thud()


## Feedback for a turn or a jump: a perfect one climbs the combo scale.
func _reward(perfect: bool, combo: int, plain_sound: Callable) -> void:
	var neon := Color.from_hsv(_hue / 360.0, 0.78, 1.0)
	var at: Vector2 = views[mode].ball_position()
	var gained := maxi(1, run.score - _reward_score)
	_reward_score = run.score
	if perfect:
		# The streak grows: more and stronger sparks up to x10 (Feel), the ball
		# look's boost on top, and at every fifth a ring, a flash, a nudge.
		var boost := BallLook.perfect_boost(_look("ball"))
		fx.burst(at, roundi(Feel.streak_particles(combo) * boost), neon, Feel.streak_power(boost, combo))
		if boost > 2.0:
			fx.burst(at, 10, Color.WHITE, 1.6)
			sfx.sparkle()
		if Feel.is_streak_step(combo):
			fx.ring(at, neon, 2 if combo >= 10 else 1)
			views[mode].flash_reached()
			trauma.add(Feel.STEP_TRAUMA)
		# The words are in the HUD; by the ball, what it gave.
		fx.float_text("+%d" % gained, at + Vector2(0.0, -26.0 * run.unit), neon)
		hud.show_combo(combo)
		sfx.perfect(combo)
		_vibrate(14)
	else:
		fx.burst(at, 4, neon, 0.5)
		if _combo >= 5:
			hud.break_combo()
		else:
			hud.hide_combo()
		plain_sound.call()
		_vibrate(8)
	_combo = combo


func _on_runner_jumped() -> void:
	views[mode].on_jumped()
	var neon := Color.from_hsv(_hue / 360.0, 0.78, 1.0)
	var runner := run as Runner
	fx.burst(Vector2(runner.x + 18.0 * run.unit, 0.0), 5, neon, 0.4)  # dust from the feet
	sfx.jump()


func _on_milestone(score: int) -> void:
	var neon := Color.from_hsv(_hue / 360.0, 0.78, 1.0)
	var at: Vector2 = views[mode].ball_position()
	fx.float_text(str(score), at + Vector2(0.0, -40.0 * run.unit), neon)
	hud.set_score(score, true)
	sfx.milestone()
	_vibrate(10)


func _on_died(_reason: String) -> void:
	if _life_spent and _run_time < REFUND_TIME:
		lives.give_back()  # saved with the game over
		_life_spent = false
	if run is Runner:
		_update_high_bird_tip()  # hitting the labelled bird counts as meeting it
	if not _is_test():
		_daily_played()  # INTRUSO's day counted when its attempt started
	_set_state(State.DYING)
	views[mode].start_fall()
	trauma.add(Feel.DEATH_TRAUMA)
	sfx.die()
	_vibrate(45)


func _on_retry_pressed() -> void:
	if state != State.OVER:
		return
	if _is_test():
		if _state_time >= RESULT_LOCK:
			_leave_result(_restart)
	elif _state_time >= RESTART_LOCK:
		_restart()


func _on_mode_pressed(m: String) -> void:
	if state != State.READY or m == mode:
		return
	_set_mode(m)
	_save()


func _on_menu_pressed() -> void:
	if state == State.NO_LIVES:
		_set_mode(mode)
	elif state == State.OVER and _is_test():
		if _state_time >= RESULT_LOCK:
			_leave_result(func() -> void: _set_mode(mode))
	elif state == State.OVER and _state_time >= RESTART_LOCK:
		_set_mode(mode)


func _on_continue_pressed() -> void:
	if state != State.OVER:
		return
	match _continue_offer():
		"token":
			if run.revive() and shop.inventory.spend_token():
				_save()
				_revived()
		"video":
			_set_state(State.AD)
			hud.show_overlay(null)
			ads.show_rewarded(_on_rewarded_closed)
		"shop":
			_open_shop("extra", "tokens_10")


func _on_rewarded_closed(earned: bool) -> void:
	if not earned or not run.revive():
		_show_over_panel()  # closed early: no reward, back to the game over panel
		return
	_revived()


func _revived() -> void:
	_end_sounded = false  # the next game over is a new end: its count, pop and sound
	views[mode].revive()
	_vibrate(20)
	_set_state(State.REVIVE)
	hud.show_revive()


## Out of lives: a rewarded video gives them all back.
func _on_refill_pressed() -> void:
	if state != State.NO_LIVES or not ads.rewarded_ready():
		return
	_set_state(State.AD)
	hud.show_overlay(null)
	ads.show_rewarded(_on_refill_closed)


func _on_refill_closed(earned: bool) -> void:
	if not earned:
		_set_state(State.NO_LIVES)  # closed early: no reward
		hud.show_no_lives(ads.rewarded_ready())
		return
	lives.refill()
	_save()
	_vibrate(20)
	_back_to_start()  # the run behind the panel is fresh: start when ready


func _on_ads_changed() -> void:
	hud.set_consent_available(ads.consent_options_required())
	hud.set_banner_height(ads.banner_height())
	if state == State.OVER:
		hud.set_continue_offer(_continue_offer(), shop.inventory.tokens)
	elif state == State.NO_LIVES:
		hud.show_no_lives(ads.rewarded_ready())


# --- shop ------------------------------------------------------------------


func _on_shop_pressed() -> void:
	if state == State.READY:
		_open_shop("colors")


func _open_shop(tab: String, pick := "") -> void:
	_shop_from = state
	_set_state(State.SHOP)
	shop.refresh()
	hud.show_overlay(hud.shop_panel)
	hud.shop_panel.open(tab, pick)


func _on_shop_closed() -> void:
	if state != State.SHOP:
		return
	_preview.clear()
	if _shop_from == State.OVER:
		_show_over_panel()
	else:
		_back_to_start()


## Back on the start screen with the run that waited behind (from the shop or
## the no-lives panel, a refill included). The start line is refreshed (a daily
## run just ended may have changed the count), and if midnight came meanwhile
## the daily's track is today's.
func _back_to_start(notice := "") -> void:
	if daily_on and _run_day != daily.day:
		_new_run()
	_set_state(State.READY)
	_refresh_daily_hud()
	hud.show_start(_shown_best(), notice)


## What the start line needs to know of today's challenge.
func _refresh_daily_hud() -> void:
	hud.daily_used = daily_on and mode in Daily.FIRST_ONLY and daily.attempted_today(mode)
	hud.daily_streak = daily.streak_now()


## A card was picked: its look shows on the game behind, owned or not.
func _on_look_previewed(id: String) -> void:
	if Catalog.LOOKS.has(id):
		_preview[Catalog.LOOKS[id]["kind"]] = id


func _on_wear_pressed(id: String) -> void:
	if shop.inventory.wear(id, best):
		sfx.buy()
		_save()
		hud.shop_panel.refresh()


func _on_shop_changed() -> void:
	_save()
	if shop.inventory.no_ads():
		ads.turn_off()
		lives_on = false  # lives come back with videos: without ads, play is unlimited
	match state:
		State.SHOP:
			hud.shop_panel.refresh()
		State.OVER:
			hud.set_continue_offer(_continue_offer(), shop.inventory.tokens)


func _on_shop_finished(id: String, outcome: String) -> void:
	if outcome == "ok" and id != "restore":
		sfx.buy()
		if Catalog.LOOKS.has(id) and shop.inventory.wear(id, best):
			_preview.erase(Catalog.LOOKS[id]["kind"])
			_save()
	if state == State.SHOP:
		hud.shop_panel.show_result(id, outcome)


# --- air hockey ------------------------------------------------------------


func _on_hockey_pressed() -> void:
	if state != State.READY:
		return
	if not hockey.available():
		hud.show_start(_shown_best(), tr("HOCKEY_WEB"))
		return
	_set_state(State.HOCKEY)
	for k in views:
		views[k].visible = false
	rink.visible = true
	hud.show_overlay(hud.lobby_panel)
	hockey.open()


func _on_hockey_closed() -> void:
	rink.visible = false
	_set_mode(mode)  # the start screen, with a fresh run behind it


## HockeyGame plays; the camera frames the table, which fits every screen.
func _process_hockey(delta: float) -> void:
	var size := get_viewport_rect().size
	camera.position = rink.camera_target()
	camera.offset = Vector2.ZERO
	rink.view_rect = Rect2(camera.position - size * 0.5, size)
	fx.view_rect = rink.view_rect
	hockey.tick(delta)
	fx.tick(delta)


# --- daily challenge -------------------------------------------------------


## DAILY CHALLENGE on the start screen: the same track for everyone today, or
## back to random tracks.
func _on_daily_pressed() -> void:
	if state != State.READY:
		return
	daily_on = not daily_on
	_set_mode(mode)
	if daily_on:
		hud.show_start(_shown_best(), _daily_notice())


## What turning the daily challenge on says, for this mode and today.
func _daily_notice() -> String:
	if not mode in Daily.FIRST_ONLY:
		return tr("DAILY_ON")
	if not daily.attempted_today(mode):
		return tr("DAILY_ON_INTRUSO")
	var today := daily.best_of(mode)
	return tr("DAILY_DONE_IQ") % today if today > 0 else tr("DAILY_USED")


## The record shown with the mode: the best of today in the daily challenge.
## The look a random track's game over still offers to earn ("ICE AT 25: 22
## TO GO"), or "": not in the daily, not on a record or when a look was just
## unlocked, and not when the best line already shows a gap.
func _look_goal() -> String:
	if _run_day >= 0 or _new_record or not _unlocked_looks.is_empty():
		return ""
	if Goal.gap(run.score, _run_best) > 0:
		return ""
	var id := Goal.next_look(mode, best[mode])
	if id.is_empty():
		return ""
	var at := int(Catalog.LOOKS[id]["unlock"][1])
	return tr("LOOK_GOAL") % [tr(Catalog.LOOKS[id]["name"]), at, at - run.score]


func _shown_best() -> int:
	return daily.best_of(mode) if daily_on else best[mode]


## Today's challenge number for the start screen, 0 when it is off.
func _daily_number() -> int:
	return Daily.number(daily.day) if daily_on else 0


# --- days in a row ---------------------------------------------------------


## INTRUSO is a test: no continue, an IQ instead of a score.
func _is_test() -> bool:
	return MODES[mode].get("test", false)


## DON'T JUMP over the first high bird the player ever meets, once per install.
## The bird counts as met when it reaches the dino (passed, or hit); a run lost
## to something else before that leaves the label for the next high bird.
func _update_high_bird_tip() -> void:
	var view := views["runner"] as RunnerView
	var r := run as Runner
	if tip_high_seen or r == null:
		view.tip_index = -1
		return
	for o in r.obstacles:
		if o.index == view.tip_index and (o.passed or o == r.hit):
			tip_high_seen = true
			view.tip_index = -1
			_save()
			return
	view.tip_index = -1
	for o in r.obstacles:
		if o.kind == Runner.Kind.BIRD_HIGH and not o.passed:
			view.tip_index = o.index
			return


## A new day (at launch, on resume, at midnight): a new daily challenge.
func _visit_today() -> void:
	if daily.visit(_today()) and daily_on and state == State.READY:
		_set_mode(mode)  # the track behind the start screen is today's
	_save()
	hud.set_mode(mode, _daily_number())
	_show_daily_dot()


## The phone's day, as a day number (plus day_shift).
func _today() -> int:
	return Daily.day_number(Time.get_date_dict_from_system()) + day_shift


## About once a second: has midnight come with the app open?
func _check_day(delta: float) -> void:
	_day_check += delta
	if _day_check < 1.0:
		return
	_day_check = 0.0
	if _today() != daily.day:
		_visit_today()
	_show_daily_line()  # the hours left stay true while a daily game over is open


## The daily game over's line: when the next challenge comes (or that it is
## ready, once midnight has passed), and the days in a row.
func _show_daily_line() -> void:
	if state != State.OVER or _run_day < 0:
		return
	if _milestone > 0:
		hud.show_daily_line(tr("STREAK_MILESTONE") % _milestone, true)
		return
	var left := Daily.seconds_to_midnight(Time.get_time_dict_from_system())
	hud.show_daily_line(hud.next_challenge_text(left, daily.streak_now(), _run_day != daily.day))


## A daily run ended, however it ended (or INTRUSO's attempt started): its day
## is played. A milestone of the days in a row waits for the run's end.
func _daily_played() -> void:
	if _run_day < 0:
		return
	if daily.play(_run_day) and Daily.is_milestone(daily.streak):
		_milestone = daily.streak
	_save()
	_show_daily_dot()


func _show_daily_dot() -> void:
	hud.set_daily_dot(not daily.played_today())


## A picture of the run for a friend, with the link to the game.
func _on_share_pressed() -> void:
	if state != State.OVER or _sharing:
		return
	_sharing = true
	var riddle: IntrusoGrammar.Train = (run as Intruso).card if _is_test() else null
	var counted := _run_day < 0 or _run_counts
	var image: Image = await hud.share_image(
		get_viewport().world_2d, camera.position, riddle, counted
	)
	_sharing = false
	if state != State.OVER:
		return  # the player started again meanwhile: no share sheet over a run
	social.share(image, _share_text())


## The text sent with the picture. INTRUSO says IQ and invites to the riddle;
## a daily retry, which counts for nothing, is shared as a plain test.
func _share_text() -> String:
	var mode_name := tr(Hud.MODE_NAMES[mode])
	# The days in a row, from 2, go before the link of a daily that counts.
	var days := daily.streak_now()
	var link := (tr("STREAK_SHARE") % days + " " if days >= 2 else "") + Social.SITE_URL
	if _is_test():
		if _run_day >= 0 and _run_counts:
			return tr("DAILY_SHARE_TEXT_INTRUSO") % [Daily.number(_run_day), _result(), link]
		return tr("SHARE_TEXT_INTRUSO") % [_result(), Social.SITE_URL]
	if _run_day >= 0:
		var number := Daily.number(_run_day)
		return tr("DAILY_SHARE_TEXT") % [number, _result(), mode_name, link]
	return tr("SHARE_TEXT") % [_result(), mode_name, Social.SITE_URL]


func _on_mute_pressed() -> void:
	sound = ((sound + 1) % Sound.size()) as Sound
	_apply_settings()
	_save()


func _on_vibrate_pressed() -> void:
	vibrate_on = not vibrate_on
	_apply_settings()
	_save()


func _apply_settings() -> void:
	music.muted = sound != Sound.ON
	sfx.muted = sound == Sound.OFF
	hud.set_sound(sound)
	hud.set_vibrate(vibrate_on)
	hockey.vibrate_on = vibrate_on


# --- helpers ---------------------------------------------------------------


func _is_tap(event: InputEvent) -> bool:
	# Count every finger, so a tap still works while another finger rests on the
	# glass. The left click that Godot emulates from the first touch (device -1)
	# is skipped: that touch was already counted. Real mouse clicks still count.
	var st := event as InputEventScreenTouch
	if st:
		return st.pressed
	var mb := event as InputEventMouseButton
	if mb:
		return mb.device != -1 and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	var key := event as InputEventKey
	if key:
		return key.pressed and not key.echo and key.keycode in [KEY_SPACE, KEY_ENTER, KEY_UP]
	return false


func _vibrate(ms: int) -> void:
	if vibrate_on and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


## The look shown for a kind: the one picked in the shop, or the one worn.
func _look(kind: String) -> String:
	return _preview.get(kind, shop.inventory.wearing[kind])


func _now() -> float:
	return Time.get_unix_time_from_system()


func _lerp_hue(from: float, to: float, t: float) -> float:
	var d := fposmod(to - from + 180.0, 360.0) - 180.0
	return fposmod(from + d * t, 360.0)


## The first mode keeps the key it had before there were modes: old records stay.
func _best_key(m: String) -> String:
	return "best" if m == "zigzag" else "best_" + m


func _load_save() -> void:
	var cfg := SaveFile.read(SAVE_PATH)  # the copy if the save was cut (see SaveFile)
	if cfg != null:
		for m in MODES:
			best[m] = int(cfg.get_value("score", _best_key(m), 0))
		var iq: int = best["intruso"]
		if iq != 0 and (iq < Intruso.IQ_MIN or iq > Intruso.IQ_MAX):
			best["intruso"] = 0  # not an IQ this game could give
		if cfg.has_section_key("settings", "music"):
			if not bool(cfg.get_value("settings", "sfx", true)):
				sound = Sound.OFF
			elif not bool(cfg.get_value("settings", "music", true)):
				sound = Sound.EFFECTS
		elif bool(cfg.get_value("settings", "muted", false)):
			sound = Sound.OFF  # a save from before: "muted" was the only setting
		vibrate_on = bool(cfg.get_value("settings", "vibrate", true))
		tip_high_seen = bool(cfg.get_value("tips", "high_bird", false))
		var saved := str(cfg.get_value("settings", "mode", mode))
		if MODES.has(saved):
			mode = saved
		lives = Lives.new(
			int(cfg.get_value("lives", "count", Lives.MAX)),
			float(cfg.get_value("lives", "since", 0.0))
		)
		reviews = ReviewPacing.new(
			int(cfg.get_value("review", "runs", 0)),
			int(cfg.get_value("review", "asks", 0)),
			float(cfg.get_value("review", "last_ask", 0.0))
		)
		daily.load_from(cfg, MODES.keys())
		shop.inventory.load_from(cfg, best)
		var player_name := str(cfg.get_value("hockey", "name", ""))
		if not player_name.is_empty():
			hockey.player_name = Lobby.clean_name(player_name)


func _save() -> void:
	var cfg := ConfigFile.new()
	for m in MODES:
		cfg.set_value("score", _best_key(m), best[m])
	cfg.set_value("settings", "music", sound == Sound.ON)
	cfg.set_value("settings", "sfx", sound != Sound.OFF)
	cfg.set_value("settings", "vibrate", vibrate_on)
	cfg.set_value("settings", "mode", mode)
	cfg.set_value("tips", "high_bird", tip_high_seen)
	cfg.set_value("lives", "count", lives.count)
	cfg.set_value("lives", "since", lives.since)
	cfg.set_value("review", "runs", reviews.runs)
	cfg.set_value("review", "asks", reviews.asks)
	cfg.set_value("review", "last_ask", reviews.last_ask)
	daily.save_to(cfg)
	shop.inventory.save_to(cfg)
	cfg.set_value("hockey", "name", hockey.player_name)
	var err := SaveFile.write(cfg, SAVE_PATH)
	if err != OK:
		push_warning("Save failed: %s" % error_string(err))
