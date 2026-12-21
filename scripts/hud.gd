class_name Hud
extends CanvasLayer
## On-screen UI, built in code: score, combo, start / game over / pause / continue
## / no lives panels, the mode picker, the daily challenge, the lives, the shop,
## the AIR HOCKEY lobbies, the sound toggle, the share button, the privacy links
## and, on the web version, the link to the app. Panels never block taps; only
## the buttons do.

signal retry_pressed
signal continue_pressed
signal mute_pressed
signal vibrate_pressed  ## VIBRATION on the menus
signal privacy_pressed
signal consent_pressed
signal mode_pressed(mode: String)
signal menu_pressed  ## back to the start screen, to pick another mode
signal refill_pressed  ## out of lives: watch a video to get them all back
signal share_pressed  ## game over: send a picture of the run to a friend
signal app_pressed  ## web version: go to the page with the store links
signal shop_pressed  ## STILI on the start screen
signal hockey_pressed  ## AIR HOCKEY on the start screen: its lobbies
signal daily_pressed  ## DAILY on the start screen: today's track, or back to random ones
signal pause_pressed  ## the pause button, in a run
signal resume_pressed  ## RESUME on the pause screen
signal end_pressed  ## END RUN (END TEST) on the pause screen, pressed twice
signal mistakes_pressed  ## MISTAKES on a normal INTRUSO result: the review of its wrong answers

const INK := UiKit.INK
const MUTED := UiKit.MUTED
const HOT := UiKit.HOT
const SHADE := UiKit.SHADE
const BUTTON_W := 380.0
const BUTTON_PAIR_W := 310.0  ## CONTINUE and RETRY side by side
const MODE_BUTTON_W := 206.0
const PICKER_BUTTON_W := 160.0  ## four modes in one row on a 720 wide screen
const PICKER_FONT := 26
const BANNER_GAP := 24.0  ## between the banner and the buttons above it: no accidental taps
const COUNT_TIME := 0.25  ## seconds for the final score to count up
const SPARKS_TIME := 0.7  ## the longest life of NEW RECORD's sparks (Fx.burst): the pop is not over before
const DAILY_DOT := 14  ## the dot on DAILY, in units
const START_LINE_W := 720.0  ## the start screen's record line may be this wide at most
const DAILY_LINE_UP := 86.0  ## the daily game over's line sits this far above MODES/SHARE's bottom
const MIN_TOUCH := 96.0  ## a button's touch area, at least: 48 dp on a 360 dp phone (720 units)

## Game modes, in the order of the picker, with their translation keys. Every
## text on screen is a key of assets/i18n/strings.csv, shown in the device's
## language.
const MODE_NAMES := {
	"zigzag": "MODE_ZIGZAG", "tower": "MODE_TOWER", "runner": "MODE_RUNNER", "intruso": "MODE_INTRUSO"
}
const RULES := {
	"zigzag": ["RULES_ZIGZAG_1", "RULES_ZIGZAG_2", "RULES_ZIGZAG_3"],
	"tower": ["RULES_TOWER_1", "RULES_TOWER_2", "RULES_TOWER_3"],
	"runner": ["RULES_RUNNER_1", "RULES_RUNNER_2", "RULES_RUNNER_3"],
	"intruso": ["RULES_INTRUSO_1", "RULES_INTRUSO_2", "RULES_INTRUSO_3"],
}
const REASONS := {
	"zigzag":
	{
		"early": ["REASON_EARLY", "REASON_ZIGZAG_EARLY"],
		"late": ["REASON_LATE", "REASON_ZIGZAG_LATE"],
	},
	"tower":
	{
		"early": ["REASON_EARLY", "REASON_TOWER_EARLY"],
		"late": ["REASON_LATE", "REASON_TOWER_LATE"],
	},
	"runner":
	{
		"early": ["REASON_EARLY", "REASON_RUNNER_EARLY"],
		"late": ["REASON_LATE", "REASON_RUNNER_LATE"],
		"high": ["REASON_HIGH", "REASON_RUNNER_HIGH"],
	},
	# A test does not end in a fall: its result has a screen of its own.
	"intruso": {"late": ["IQ_TITLE", "IQ_DISCLAIMER"]},
}

var shop_panel: ShopPanel  ## Main listens to it and fills it
var review_panel: ReviewPanel  ## INTRUSO's mistakes, over its result; Main opens and closes it
## Set by Main: today's INTRUSO attempt is used, so the start screen says so.
var daily_streak := 0  ## days in a row of dailies, shown with DAILY on from 2
var daily_used := false
var lobby_panel: LobbyPanel  ## HockeyGame listens to it and fills it

var _display: Font
var _body: Font
var _body_bold: Font
var _neon := Color.from_hsv(188.0 / 360.0, 0.78, 1.0)
var _last_hue := -1000.0
var _neon_labels: Array[Label] = []  ## labels whose colour follows the theme
var _pop_tween: Tween  ## NEW RECORD's pop, held through its sparks (see settled)
var _notice_on := false  ## the start screen shows a notice (in the theme colour), not the rules
var _daily_highlight := false  ## the daily line shows a milestone, in the theme colour
var _stale := {}  ## panel -> true: the theme colour moved while it was hidden (see _recolour)
var _mode := "zigzag"
var _digits := 0  ## scores are padded with zeros to this many digits
var _banner_h := 0.0  ## height of the ad banner along the bottom edge, 0 if none
var _new_record := false  ## the game over panel on screen shows a new record
var _record_plain := ""  ## the record line without the next goal: the share card prints it
var _unlocked_goal := false  ## the NEW STYLE row shows a look still to earn, in grey

var _root: Control
var _top: VBoxContainer
var _score: Label
var _best: Label
var _combo: Label
var _mute: PadButton
var _start: Control
var _start_box: VBoxContainer
var _start_best: Label
var _start_rules: Label
var _prompt: Label
var _modes: HBoxContainer
var _mode_buttons := {}  ## mode -> Button
var _daily := 0  ## number of the daily challenge being played, 0 for random tracks
var _lives_views: Array[LivesView] = []  ## start, game over and no lives panels
var _styles_row: HBoxContainer
var _styles: Button
var _daily_button: Button
var _daily_dot: Panel  ## on DAILY while today's challenge has not been played
var _daily_dot_style: StyleBoxFlat
var _hockey: Button
var _notice_tween: Tween
var _over: Control
var _over_box: VBoxContainer
var _reason: Label
var _reason_sub: Label
var _final: Label
var _record: Label
var _stats: Label
var _unlocked: Label
var _iq_bar: IqBar  ## INTRUSO's result only
var _disclaimer: Label  ## INTRUSO's result only: a game estimate, not a clinical test
var _note: Label  ## INTRUSO in the daily challenge: the attempt that counts, or practice
var _result_mode := false  ## the panel shows an INTRUSO result, not a game over
var _continue: Button
var _mistakes: Button  ## INTRUSO's result: where CONTINUE is on the other game overs
var _continue_hint: Label
var _retry: Button
var _tap_hint: Label
var _menu_row: HBoxContainer
var _daily_line: Label  ## the daily game over: when the next challenge comes, the days in a row
var _menu: Button
var _share: Button
var _pause: Control
var _pause_box: VBoxContainer
var _pause_button: PadButton  ## top left, in a run only
var _resume_button: PadButton
var _end_button: PadButton
var _end_until := 0  ## msec: END was pressed once, a second press before this ends the run
var _count: Control  ## the 3-2-1 over the frozen run
var _count_label: Label
var _count_tween: Tween
var _revive: Control
var _revive_box: VBoxContainer
var _no_lives: Control
var _no_lives_box: VBoxContainer
var _refill: Button
var _refill_hint: Label
var _no_lives_menu_row: HBoxContainer
var _no_lives_menu: PadButton
var _mute_margins := Vector4.ZERO  ## SOUND's extra touch area, on the menus only
var _vibrate_button: PadButton  ## under SOUND, on the menus only
var _on_menu := false  ## a menu is up (start, game over, pause, no lives), not the game
var _privacy: Button
var _consent: Button
var _consent_available := false
var _app: Button
var _card: ShareCard
var _combo_tween: Tween
var _final_tween: Tween
var _score_tween: Tween


func _ready() -> void:
	_display = UiKit.load_font(UiKit.DISPLAY_FONT)
	_body = UiKit.load_font(UiKit.BODY_FONT)
	_body_bold = UiKit.load_font(UiKit.BODY_BOLD_FONT)

	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_top()
	_build_start()
	_build_over()
	_build_pause()
	_build_revive()
	_build_no_lives()
	shop_panel = ShopPanel.new()
	_root.add_child(shop_panel)
	review_panel = ReviewPanel.new()
	_root.add_child(review_panel)
	lobby_panel = LobbyPanel.new()
	_root.add_child(lobby_panel)
	_build_mute()
	_build_privacy()
	_build_pause_button()
	_build_count()
	_card = ShareCard.new(_display, _body, _body_bold)
	add_child(_card)
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)


# --- public API ------------------------------------------------------------


## notice: a short message shown for a few seconds in place of the rules.
func show_start(best: int, notice := "") -> void:
	var first := tr("DAILY_FIRST") if _daily > 0 else tr("FIRST_RECORD")
	_start_best.text = "%s  %d" % [tr(_best_key()), best] if best > 0 else first
	var counted := _daily > 0 and daily_streak >= 2
	if _mode == "intruso":
		if _daily > 0 and daily_used:
			# With the count, "other tries don't count" would not fit the
			# screen: it stays in the DAILY notice and on the result.
			var done := tr("DAILY_IQ_TODAY") if counted else tr("DAILY_DONE_IQ")
			_start_best.text = done % best if best > 0 else tr("DAILY_USED")
		else:
			_start_best.text = tr("BEST_IQ") % best if best > 0 else tr("FIRST_IQ")
	if counted:
		_start_best.text = with_count(_start_best.text, daily_streak)
	_set_panel(_start)
	_top.visible = false
	if not notice.is_empty():
		_show_notice(notice)


func show_playing() -> void:
	_set_panel(null)
	_top.visible = true
	_pause_button.visible = true


func show_pause() -> void:
	_set_panel(_pause)
	_end_until = 0
	_end_button.text = tr("END_TEST") if _mode == "intruso" else tr("END_RUN")


## The 3-2-1 before a paused run goes on: the run frozen behind, the number big.
func show_countdown(n: int) -> void:
	_set_panel(_count)
	_top.visible = true
	_count_label.text = str(n)
	_count_label.pivot_offset = _count_label.size * 0.5
	if _count_tween:
		_count_tween.kill()
	_count_tween = create_tween()
	var pt := _count_tween.tween_property(_count_label, "scale", Vector2.ONE, 0.25)
	pt.from(Vector2(1.4, 1.4)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## After a rewarded video: the ball is back, waiting for a tap.
func show_revive() -> void:
	_set_panel(_revive)
	_top.visible = false
	_pause_button.visible = true


## Out of lives: watch a video, wait, or go back to the menu.
func show_no_lives(video_ready: bool) -> void:
	_set_refill_available(video_ready)
	_set_panel(_no_lives)
	_top.visible = false


func _set_refill_available(available: bool) -> void:
	_refill.visible = available
	_refill_hint.text = tr("REFILL_HINT") if available else tr("NO_VIDEO")


## Hearts on the menus. total = 0 hides them (no ads, no lives: unlimited play).
func set_lives(left: int, total: int, wait_seconds: int) -> void:
	for v in _lives_views:
		v.visible = total > 0
		v.set_lives(left, total, wait_seconds)


## The start screen's banner sits along the bottom: lift the mode picker above it.
func set_banner_height(height: float) -> void:
	if absf(height - _banner_h) < 0.5:
		return
	_banner_h = height
	_apply_safe_area()


## A screen of its own on top of the game: the shop or the AIR HOCKEY
## lobbies. null: a full-screen ad is on top, nothing of ours should show or
## take taps.
func show_overlay(panel: Control) -> void:
	_set_panel(panel)
	_top.visible = false


## INTRUSO's mistakes over its result (see ReviewPanel): trains, the test's 24
## judged trains; picks, the wrong ones in test order.
func show_review(trains: Array, picks: PackedInt32Array) -> void:
	review_panel.open(trains, picks)
	show_overlay(review_panel)


## Back from the review: the result as it was left, nothing drawn again.
func close_review() -> void:
	_set_panel(_over)
	_top.visible = false


## stats: one line about the run, already worded for the mode. unlocked: names
## of the looks this record unlocked. offer: what CONTINUE does (see
## set_continue_offer). can_share: the device can share a picture (see Social).
func show_over(
	score: int,
	best: int,
	new_record: bool,
	reason: String,
	stats: String,
	unlocked: PackedStringArray,
	offer: String,
	tokens: int,
	can_share: bool,
	animate := true
) -> void:
	var reasons: Dictionary = REASONS[_mode]
	var r: Array = reasons.get(reason, reasons["late"])
	_set_result_mode(false)
	hide_daily_line()  # the game shows it again for a daily run
	_reason.text = tr(r[0])
	_reason_sub.text = tr(r[1])
	_final.text = _format(score)
	if animate:
		_count_up(score)
	var new_key := "DAILY_NEW_RECORD" if _daily > 0 else "NEW_RECORD"
	_record.text = tr(new_key) if new_record else "%s  %d" % [tr(_best_key()), best]
	_record_plain = _record.text
	_record.label_settings.font_color = _neon if new_record else MUTED
	# A new record waits for the count and its pop (record_pop): see-through,
	# so its row keeps its place and nothing below it moves.
	_record.modulate.a = 0.0 if animate and new_record else 1.0
	_new_record = new_record
	_stats.text = stats
	_unlocked.text = tr("NEW_STYLE") % ", ".join(unlocked)
	_unlocked.visible = not unlocked.is_empty()
	_unlocked_colour(false)
	_share.visible = can_share
	_mistakes.visible = false
	set_continue_offer(offer, tokens)
	_set_panel(_over)
	_top.visible = false
	_over_box.modulate.a = 0.0
	create_tween().tween_property(_over_box, "modulate:a", 1.0, 0.18)


## The score counts up from 0: quick (COUNT_TIME), so a fast retry is never
## held up. A tap after the lock restarts as before, mid-count or not.
func _count_up(score: int) -> void:
	if _final_tween:
		_final_tween.kill()
	_final.text = _format(0)
	_final_tween = create_tween()
	var show := func(v: float) -> void: _final.text = _format(roundi(v))
	_final_tween.tween_method(show, 0.0, float(score), COUNT_TIME).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


## The count is over: the score is on screen.
func count_done() -> bool:
	return _final_tween == null or not _final_tween.is_running()


## Calls `then` once the score has counted up (at once if it has).
func after_count(then: Callable) -> void:
	if count_done():
		then.call()
	else:
		_final_tween.finished.connect(then, CONNECT_ONE_SHOT)


## NEW RECORD pops: big when it beat an earlier best, smaller for a first score.
func record_pop(big: bool) -> void:
	_record.modulate.a = 1.0
	_record.pivot_offset = _record.size * 0.5
	var t := create_tween()
	if big:
		t.tween_property(_record, "scale", Vector2(1.2, 1.2), 0.15).from(Vector2.ZERO).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(_record, "scale", Vector2.ONE, 0.1)
	else:
		t.tween_property(_record, "scale", Vector2.ONE, 0.2).from(Vector2(0.6, 0.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(SPARKS_TIME)  # the sparks behind it fly a moment longer
	_pop_tween = t


## The game over is still: the score has counted up and NEW RECORD, if any,
## has popped (the game draws it at the display's rate until then).
func settled() -> bool:
	return count_done() and (_pop_tween == null or not _pop_tween.is_running())


## Calls `then` once NEW RECORD has popped (at once if it is not popping).
func after_pop(then: Callable) -> void:
	if _pop_tween == null or not _pop_tween.is_running():
		then.call()
	else:
		_pop_tween.finished.connect(then, CONNECT_ONE_SHOT)


## The centre of the record line on screen (the game bursts sparks behind it).
func record_center() -> Vector2:
	return _record.get_global_rect().get_center()


## The next goal on a game over that is no record (see Goal), after show_over,
## which clears it: gap > 0 adds the points still missing to the best line
## ("BEST  30 · 5 TO GO"); look, already worded, takes the NEW STYLE row in grey.
func show_goal(gap: int, look: String) -> void:
	_record.text = _record_plain + " · " + tr("TO_GO") % gap if gap > 0 else _record_plain
	if not look.is_empty():
		_unlocked.text = look
		_unlocked.visible = true
		_unlocked_colour(true)


## The NEW STYLE row in the theme colour with its glow (a look just unlocked),
## or in grey without it (the next look to earn).
func _unlocked_colour(goal: bool) -> void:
	_unlocked_goal = goal
	var c := MUTED if goal else _neon
	_unlocked.label_settings.font_color = c
	_unlocked.label_settings.shadow_color = Color(c, 0.0 if goal else 0.32)


## INTRUSO's result, on the game over panel: the IQ, its band, the scale with
## the record before (best_before), the right answers out of 24 and the
## disclaimer. note: "" a test, "daily" the daily attempt that counts,
## "practice" a daily retry, which counts for nothing. No continue, and no
## "tap anywhere": only RETRY starts another test.
func show_result(
	iq: int,
	best_before: int,
	new_record: bool,
	correct: int,
	note: String,
	can_share: bool,
	mistakes := 0
) -> void:
	_set_result_mode(true)
	hide_daily_line()  # the game shows it again for a daily run
	_reason.text = tr("IQ_TITLE")
	_reason_sub.text = tr("BAND_" + Intruso.band_for(iq).to_upper())
	_final.text = str(iq)
	_iq_bar.color = _neon
	_iq_bar.set_iq(iq, best_before)
	if new_record:
		_record.text = tr("NEW_RECORD")
	else:
		_record.text = tr("BEST_IQ") % best_before if best_before > 0 else ""
	_record_plain = _record.text
	_record.label_settings.font_color = _neon if new_record else MUTED
	_record.modulate.a = 1.0
	_new_record = new_record
	_stats.text = tr("STATS_INTRUSO") % [correct, Intruso.TRAINS]
	var notes := {"daily": "DAILY_COUNTED", "practice": "DAILY_PRACTICE"}
	_note.text = tr(notes[note]) if notes.has(note) else ""
	_note.visible = notes.has(note)
	_unlocked.visible = false
	_unlocked_colour(false)
	_share.visible = can_share
	_mistakes.text = tr("MISTAKES_N") % mistakes
	_mistakes.visible = mistakes > 0
	set_continue_offer("", 0)
	_tap_hint.visible = false
	_set_panel(_over)
	_top.visible = false
	_over_box.modulate.a = 0.0
	create_tween().tween_property(_over_box, "modulate:a", 1.0, 0.18)


## The game over panel serves both: a fall (red reason) or an INTRUSO result.
func _set_result_mode(on: bool) -> void:
	_result_mode = on
	var c := _neon if on else HOT
	_reason.label_settings.font_color = c
	_reason.label_settings.shadow_color = Color(c, 0.3)
	_iq_bar.visible = on
	_disclaimer.visible = on
	_tap_hint.visible = true
	if not on:
		_note.visible = false


## Rules on the start screen, reasons on the game over panel, score digits and
## the highlighted button of the picker all follow the mode.
## daily: the number of today's challenge when it is on (the records shown are
## today's), 0 for random tracks.
func set_mode(mode: String, daily := 0) -> void:
	_mode = mode
	_daily = daily
	_style_daily()
	if _notice_tween:
		_notice_tween.kill()  # the rules come back at once
	_start_rules.text = _rules_text()
	_start_rules.label_settings.font_color = MUTED
	_notice_on = false
	_start_rules.modulate.a = 1.0
	# A shorter notice in its place must not move the screen.
	_start_rules.custom_minimum_size.y = 0.0
	_start_rules.custom_minimum_size.y = _start_rules.get_minimum_size().y
	_digits = 5 if mode == "runner" else 0  # like the offline game's counter
	_score.label_settings.font_size = 84 if _digits > 0 else 120
	_final.label_settings.font_size = 128 if _digits > 0 else 168
	_style_mode_buttons()


func set_score(score: int, pop := false) -> void:
	_score.text = _format(score)
	if pop:
		_score.pivot_offset = _score.size * 0.5
		if _score_tween:
			_score_tween.kill()
		_score.scale = Vector2(1.16, 1.16)
		_score_tween = create_tween()
		# Explicit start value: the VBox resets child scale when it re-sorts
		# (the label width changes with the digits), which would flatten the pop.
		var pt := _score_tween.tween_property(_score, "scale", Vector2.ONE, 0.14)
		pt.from(Vector2(1.16, 1.16)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## INTRUSO: the train coming, "7/24", in place of the score.
func set_progress(done: int, total: int) -> void:
	_score.text = "%d/%d" % [mini(done + 1, total), total]


func set_best(best: int) -> void:
	_best.text = "%s %d" % [tr(_best_key()), best] if best > 0 else ""


func show_combo(combo: int) -> void:
	_combo.text = "%s  ×%d" % [tr("PERFECT"), combo] if combo >= 2 else tr("PERFECT")
	if _combo_tween:
		_combo_tween.kill()
	_combo.modulate.a = 1.0
	_combo.pivot_offset = _combo.size * 0.5
	_combo_tween = create_tween()
	# A pop with a small overshoot, then the fade.
	var pt := _combo_tween.tween_property(_combo, "scale", Vector2.ONE, 0.18)
	pt.from(Vector2(1.3, 1.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_combo_tween.tween_interval(0.27)
	_combo_tween.tween_property(_combo, "modulate:a", 0.0, 0.5)


## A streak of five or more broke: the label dims, then goes.
func break_combo() -> void:
	if _combo_tween:
		_combo_tween.kill()
	_combo.scale = Vector2.ONE
	_combo.modulate.a = 0.35
	_combo_tween = create_tween()
	_combo_tween.tween_property(_combo, "modulate:a", 0.0, 0.3)


func hide_combo() -> void:
	if _combo_tween:
		_combo_tween.kill()
	_combo.modulate.a = 0.0
	_combo.scale = Vector2.ONE


## offer: "video" (a rewarded video is ready), "token" (spends one of
## `tokens`), "shop" (no tokens left and no ads: buy more), "" (no continue).
func set_continue_offer(offer: String, tokens: int) -> void:
	var available := offer != ""
	match offer:
		"token":
			_continue_hint.text = tr("CONTINUE_TOKEN") % tokens
		"shop":
			_continue_hint.text = tr("CONTINUE_SHOP")
		_:
			_continue_hint.text = tr("CONTINUE_HINT")
	_continue.visible = available
	_continue_hint.visible = available
	# MISTAKES takes CONTINUE's place on INTRUSO's result: RETRY keeps half the row.
	_retry.custom_minimum_size.x = BUTTON_PAIR_W if available or _mistakes.visible else BUTTON_W
	_tap_hint.text = tr("TAP_TO_RETRY") if available else tr("OR_TAP")


## A short message on the start screen, in place of the rules for a few
## seconds: the screen has no room to spare above the buttons.
func _show_notice(text: String) -> void:
	if _notice_tween:
		_notice_tween.kill()
	_start_rules.text = text
	_start_rules.label_settings.font_color = _neon
	_notice_on = true
	_start_rules.modulate.a = 1.0
	_notice_tween = create_tween()
	_notice_tween.tween_interval(3.5)
	_notice_tween.tween_property(_start_rules, "modulate:a", 0.0, 0.4)
	_notice_tween.tween_callback(
		func() -> void:
			_start_rules.text = _rules_text()
			_start_rules.label_settings.font_color = MUTED
			_notice_on = false
	)
	_notice_tween.tween_property(_start_rules, "modulate:a", 1.0, 0.4)


func set_consent_available(available: bool) -> void:
	_consent_available = available
	_consent.visible = available and _privacy.visible


## A picture of the run on the game over panel: the world around `center`
## with the mode, the score and the record on top (see ShareCard). riddle:
## INTRUSO's card train. counted: false for a daily retry, which is shared as
## a plain test.
func share_image(
	world: World2D, center: Vector2, riddle: IntrusoGrammar.Train = null, counted := true
) -> Image:
	var view := get_viewport().get_visible_rect().size
	var mode_name := tr(MODE_NAMES[_mode])
	if _daily > 0 and counted:
		mode_name = tr("DAILY_CARD") % [_daily, mode_name]
	elif riddle != null:
		mode_name = tr("CARD_IQ") % mode_name
	return await _card.render(
		world, center, view, _neon, mode_name, _final.text, _record_plain, _new_record, riddle
	)


## state: Game.Sound (ON, EFFECTS, OFF). The label names the state.
func set_sound(state: int) -> void:
	_mute.text = [tr("SOUND_ON"), tr("EFFECTS_ONLY"), tr("SOUND_OFF")][state]


func set_vibrate(on: bool) -> void:
	_vibrate_button.text = tr("VIBRATION_ON") if on else tr("VIBRATION_OFF")


## Theme colour follows the track (it shifts every few points).
func set_hue(hue: float) -> void:
	if absf(hue - _last_hue) < 1.0:
		return
	_last_hue = hue
	_neon = Color.from_hsv(hue / 360.0, 0.78, 1.0)
	for l in _neon_labels:
		if l == _unlocked and _unlocked_goal:
			continue  # a look still to earn stays grey
		l.label_settings.font_color = _neon
		l.label_settings.shadow_color = Color(_neon, 0.32)
	_score.label_settings.shadow_color = Color(_neon, 0.4)
	# In the theme colour only in some states: NEW RECORD, the start screen's
	# notice, a milestone on the daily line. Grey otherwise, and left grey.
	if _new_record:
		_record.label_settings.font_color = _neon
	if _notice_on:
		_start_rules.label_settings.font_color = _neon
	if _daily_highlight:
		_daily_line.label_settings.font_color = _neon
	if _result_mode:
		_reason.label_settings.font_color = _neon
		_reason.label_settings.shadow_color = Color(_neon, 0.3)
		_iq_bar.color = _neon
		_iq_bar.queue_redraw()
	for v in _lives_views:
		v.color = _neon
		v.queue_redraw()
	# Buttons only on the screen in view: the others take the colour when
	# they open (_set_panel). In a run no screen is in view.
	for p in _hue_panels():
		_stale[p] = true
		if p.visible:
			_recolour(p)


## The screens with buttons in the theme colour.
func _hue_panels() -> Array[Control]:
	return [_start, _over, _pause, _no_lives, shop_panel, review_panel, lobby_panel]


## The theme-coloured buttons of `panel` take the current colour.
func _recolour(panel: Control) -> void:
	_stale.erase(panel)
	if panel == _start:
		UiKit.style_button(_styles, _display, 28, _neon)
		UiKit.style_button(_hockey, _display, 28, _neon)
		_style_daily()
		_style_mode_buttons()
	elif panel == _over:
		for b in [_retry, _continue, _mistakes]:
			UiKit.style_button(b, _display, 40, _neon)
	elif panel == _pause:
		UiKit.style_button(_resume_button, _display, 40, _neon)
	elif panel == _no_lives:
		UiKit.style_button(_refill, _display, 40, _neon)
	elif panel == shop_panel:
		shop_panel.set_neon(_neon)
	elif panel == review_panel:
		review_panel.set_neon(_neon)
	elif panel == lobby_panel:
		lobby_panel.set_neon(_neon)


# --- building --------------------------------------------------------------


func _build_top() -> void:
	_top = UiKit.vbox(0)
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_root.add_child(_top)
	_score = UiKit.label("0", _display, 120, INK, true)
	_best = UiKit.label("", _body, 26, MUTED)
	_combo = UiKit.label("", _display, 30, _neon, true)
	_combo.modulate.a = 0.0
	_neon_labels.append(_combo)
	_top.add_child(_score)
	_top.add_child(_best)
	_top.add_child(_combo)


func _build_start() -> void:
	_start = UiKit.panel(_root)
	_start_box = UiKit.vbox(4)
	_start.add_child(_start_box)
	_start_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)

	_start_box.add_child(UiKit.label("ONE", _display, 104, INK))
	_start_box.add_child(UiKit.label("MORE", _display, 104, INK))
	var tap := UiKit.label("TAP", _display, 104, _neon, true)
	_neon_labels.append(tap)
	_start_box.add_child(tap)
	_start_box.add_child(UiKit.spacer(28))

	_start_rules = UiKit.label("", _body, 30, MUTED)
	_start_box.add_child(_start_rules)
	_start_box.add_child(UiKit.spacer(36))

	_prompt = UiKit.label(tr("TAP_TO_START"), _display, 38, _neon, true)
	_neon_labels.append(_prompt)
	_start_box.add_child(_prompt)
	var blink := create_tween().set_loops()
	blink.tween_property(_prompt, "modulate:a", 0.35, 0.7).set_trans(Tween.TRANS_SINE)
	blink.tween_property(_prompt, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)

	_start_box.add_child(UiKit.spacer(16))
	_start_best = UiKit.label("", _body_bold, 28, INK)
	# On 16:9 screens the ball waits right behind this line: a dark outline
	# keeps the white letters readable over the white ball.
	_start_best.label_settings.outline_size = 10
	_start_best.label_settings.outline_color = SHADE
	_start_box.add_child(_start_best)
	_start_box.add_child(UiKit.spacer(10))
	_start_box.add_child(_lives_view())

	# The shop, the daily challenge and AIR HOCKEY, just above the mode picker
	# and as wide as its buttons. The shop and AIR HOCKEY hide the start screen,
	# so they act on release (same reason as RIPROVA); the daily challenge only
	# changes the track behind, like the picker, so it acts on press.
	_styles_row = UiKit.bottom_row(_start)
	_styles = UiKit.pad_button(tr("STYLES"), Vector2(MODE_BUTTON_W, 72))
	_styles.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	_styles.pressed.connect(func() -> void: shop_pressed.emit())
	UiKit.style_button(_styles, _display, 28, _neon)
	_styles_row.add_child(_styles)
	_daily_button = UiKit.pad_button("", Vector2(MODE_BUTTON_W, 72))
	UiKit.on_press(_daily_button, func() -> void: daily_pressed.emit())
	_build_daily_dot()
	_style_daily()
	_styles_row.add_child(_daily_button)
	_hockey = UiKit.pad_button(tr("MODE_HOCKEY"), Vector2(MODE_BUTTON_W, 72))
	_hockey.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	_hockey.pressed.connect(func() -> void: hockey_pressed.emit())
	UiKit.style_button(_hockey, _display, 28, _neon)
	_styles_row.add_child(_hockey)

	# Mode picker, low on the screen where the thumb is. Switching does not
	# hide anything, so it can act on press.
	_modes = UiKit.bottom_row(_start)
	for mode in MODE_NAMES:
		var b := UiKit.pad_button(tr(MODE_NAMES[mode]), Vector2(PICKER_BUTTON_W, 84))
		UiKit.on_press(b, func() -> void: mode_pressed.emit(mode))
		_modes.add_child(b)
		_mode_buttons[mode] = b
	_style_mode_buttons()


func _build_over() -> void:
	_over = UiKit.panel(_root)
	_over_box = UiKit.vbox(6)
	_over.add_child(_over_box)
	_over_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)

	_reason = UiKit.label("", _display, 44, HOT, true)
	_reason.label_settings.shadow_color = Color(HOT, 0.3)
	_reason_sub = UiKit.label("", _body, 30, INK)
	_final = UiKit.label("0", _display, 168, INK, true)
	_record = UiKit.label("", _body_bold, 30, MUTED)
	_stats = UiKit.label("", _body, 24, MUTED)
	_over_box.add_child(_reason)
	_over_box.add_child(_reason_sub)
	_over_box.add_child(UiKit.spacer(12))
	_over_box.add_child(_final)
	_iq_bar = IqBar.new()
	_iq_bar.font = _body_bold
	_iq_bar.muted = MUTED
	_iq_bar.visible = false
	_over_box.add_child(_iq_bar)
	_over_box.add_child(_record)
	_over_box.add_child(_stats)
	_note = UiKit.label("", _body_bold, 26, _neon)
	_note.visible = false
	_neon_labels.append(_note)
	_over_box.add_child(_note)
	_disclaimer = UiKit.label(tr("IQ_DISCLAIMER"), _body, 24, MUTED)
	_disclaimer.visible = false
	_over_box.add_child(_disclaimer)
	_unlocked = UiKit.label("", _body_bold, 26, _neon, true)
	_unlocked.visible = false
	_neon_labels.append(_unlocked)
	_over_box.add_child(_unlocked)
	_over_box.add_child(UiKit.spacer(10))
	_over_box.add_child(_lives_view())
	_over_box.add_child(UiKit.spacer(30))

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	_over_box.add_child(row)

	_continue = Button.new()
	_continue.text = tr("CONTINUE")
	_continue.custom_minimum_size = Vector2(BUTTON_PAIR_W, 104)
	_continue.focus_mode = Control.FOCUS_NONE
	_continue.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE  # same reason as RETRY
	_continue.pressed.connect(func() -> void: continue_pressed.emit())
	UiKit.style_button(_continue, _display, 40, _neon)
	row.add_child(_continue)

	_mistakes = Button.new()
	_mistakes.custom_minimum_size = Vector2(BUTTON_PAIR_W, 104)
	_mistakes.focus_mode = Control.FOCUS_NONE
	_mistakes.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE  # it opens a page on top
	_mistakes.pressed.connect(func() -> void: mistakes_pressed.emit())
	_mistakes.visible = false
	UiKit.style_button(_mistakes, _display, 40, _neon)
	row.add_child(_mistakes)

	_retry = Button.new()
	_retry.text = tr("RETRY")
	_retry.custom_minimum_size = Vector2(BUTTON_W, 104)
	_retry.focus_mode = Control.FOCUS_NONE
	# Fires on release on purpose: on press it would hide itself before the
	# matching touch event arrives, and that touch would turn the new ball.
	_retry.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	_retry.pressed.connect(func() -> void: retry_pressed.emit())
	UiKit.style_button(_retry, _display, 40, _neon)
	row.add_child(_retry)
	_over_box.add_child(UiKit.spacer(6))
	_continue_hint = UiKit.label(tr("CONTINUE_HINT"), _body, 24, INK)
	_over_box.add_child(_continue_hint)
	_tap_hint = UiKit.label(tr("OR_TAP"), _body, 24, MUTED)
	_over_box.add_child(_tap_hint)

	_menu_row = UiKit.bottom_row(_over)
	_menu = UiKit.pad_button(tr("MODES"), Vector2(MODE_BUTTON_W * 1.3, 72))
	_menu.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE  # same reason as RETRY
	_menu.pressed.connect(func() -> void: menu_pressed.emit())
	UiKit.style_button(_menu, _display, 26, MUTED)
	_menu_row.add_child(_menu)

	_share = UiKit.pad_button(tr("SHARE"), Vector2(MODE_BUTTON_W * 1.3, 72))
	_share.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE  # the share sheet goes on top
	_share.pressed.connect(func() -> void: share_pressed.emit())
	UiKit.style_button(_share, _display, 26, MUTED)
	_menu_row.add_child(_share)

	# Above MODES/SHARE, outside the results: clear of where the run was lost.
	_daily_line = UiKit.label("", _body, 24, MUTED)
	_over.add_child(_daily_line)
	_daily_line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_daily_line.visible = false


func _build_pause() -> void:
	_pause = UiKit.panel(_root)
	_pause_box = UiKit.vbox(10)
	_pause.add_child(_pause_box)
	_pause_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_pause_box.add_child(UiKit.label(tr("PAUSED"), _display, 88, INK, true))
	_pause_box.add_child(UiKit.label(tr("TAP_TO_RESUME"), _body, 30, MUTED))
	_pause_box.add_child(UiKit.spacer(40))
	# Both act on release, as RETRY: on press the panel would go before the
	# touch that pressed them is over, and the touch could reach the run.
	_resume_button = UiKit.pad_button(tr("RESUME"), Vector2(BUTTON_W, 104))
	_resume_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_resume_button.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	_resume_button.pressed.connect(func() -> void: resume_pressed.emit())
	UiKit.style_button(_resume_button, _display, 40, _neon)
	_pause_box.add_child(_resume_button)
	_pause_box.add_child(UiKit.spacer(30))
	_end_button = UiKit.pad_button(tr("END_RUN"), Vector2(MODE_BUTTON_W * 1.3, 72))
	_end_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_end_button.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	_end_button.margins = Vector4(0.0, 12.0, 0.0, 12.0)  # 72 tall: 96 to the touch
	_end_button.pressed.connect(_on_end)
	UiKit.style_button(_end_button, _display, 26, MUTED)
	_pause_box.add_child(_end_button)


## END asks once more, like LEAVE in an AIR HOCKEY match: a stray tap must not
## throw the run away.
func _on_end() -> void:
	var now := Time.get_ticks_msec()
	if now < _end_until:
		_end_until = 0
		end_pressed.emit()
		return
	_end_until = now + int(LobbyPanel.CONFIRM_TIME * 1000.0)
	_end_button.text = tr("LEAVE_SURE")
	get_tree().create_timer(LobbyPanel.CONFIRM_TIME).timeout.connect(
		func() -> void:
			if _end_until != 0 and Time.get_ticks_msec() >= _end_until:
				_end_button.text = tr("END_TEST") if _mode == "intruso" else tr("END_RUN")
	)


## Two bars in the top left corner, in a run only: the one way to pause on
## purpose on an iPhone, which has no Back.
func _build_pause_button() -> void:
	_pause_button = UiKit.pad_button("II", Vector2.ZERO)
	_pause_button.visible = false
	UiKit.on_press(_pause_button, func() -> void: pause_pressed.emit())
	UiKit.style_button(_pause_button, _display, 24, MUTED)
	_root.add_child(_pause_button)


func _build_count() -> void:
	_count = UiKit.panel(_root)
	_count_label = UiKit.label("", _display, 200, _neon, true)
	_neon_labels.append(_count_label)
	_count.add_child(_count_label)
	_count_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_count_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_count_label.grow_vertical = Control.GROW_DIRECTION_BOTH


func _build_revive() -> void:
	_revive = UiKit.panel(_root)
	_revive_box = UiKit.vbox(10)
	_revive.add_child(_revive_box)
	_revive_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var title := UiKit.label(tr("ONE_MORE"), _display, 72, _neon, true)
	_neon_labels.append(title)
	_revive_box.add_child(title)
	_revive_box.add_child(UiKit.label(tr("TAP_WHEN_READY"), _body, 30, INK))
	_revive_box.add_child(UiKit.label(tr("STARTS_SLOW"), _body, 26, MUTED))


func _build_no_lives() -> void:
	_no_lives = UiKit.panel(_root)
	_no_lives_box = UiKit.vbox(10)
	_no_lives.add_child(_no_lives_box)
	_no_lives_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var title := UiKit.label(tr("NO_LIVES"), _display, 72, HOT, true)
	title.label_settings.shadow_color = Color(HOT, 0.3)
	_no_lives_box.add_child(title)
	_no_lives_box.add_child(UiKit.spacer(8))
	_no_lives_box.add_child(_lives_view())
	_no_lives_box.add_child(UiKit.spacer(36))
	_refill = Button.new()
	_refill.text = tr("REFILL")
	_refill.custom_minimum_size = Vector2(BUTTON_W, 104)
	_refill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_refill.focus_mode = Control.FOCUS_NONE
	_refill.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE  # a video goes on top
	_refill.pressed.connect(func() -> void: refill_pressed.emit())
	UiKit.style_button(_refill, _display, 40, _neon)
	_no_lives_box.add_child(_refill)
	_no_lives_box.add_child(UiKit.spacer(6))
	_refill_hint = UiKit.label("", _body, 26, INK)
	_no_lives_box.add_child(_refill_hint)
	_no_lives_box.add_child(UiKit.label(tr("WAIT_FOR_LIVES"), _body, 24, MUTED))
	_no_lives_menu_row = UiKit.bottom_row(_no_lives)
	_no_lives_menu = UiKit.pad_button(tr("MODES"), Vector2(MODE_BUTTON_W * 1.3, 72))
	_no_lives_menu.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	_no_lives_menu.pressed.connect(func() -> void: menu_pressed.emit())
	UiKit.style_button(_no_lives_menu, _display, 26, MUTED)
	_no_lives_menu_row.add_child(_no_lives_menu)


func _build_mute() -> void:
	_mute = UiKit.pad_button(tr("SOUND_ON"), Vector2.ZERO)
	UiKit.on_press(_mute, func() -> void: mute_pressed.emit())
	UiKit.style_button(_mute, _display, 20, MUTED)
	_root.add_child(_mute)
	_mute.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_vibrate_button = UiKit.pad_button(tr("VIBRATION_ON"), Vector2.ZERO)
	UiKit.on_press(_vibrate_button, func() -> void: vibrate_pressed.emit())
	UiKit.style_button(_vibrate_button, _display, 20, MUTED)
	_root.add_child(_vibrate_button)
	_vibrate_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_vibrate_button.visible = false


## Privacy policy link (required by both stores), for players in the EEA/UK the
## ad consent form and, on the web version, the way to the app. Shown on the
## menus only, never during a run.
func _build_privacy() -> void:
	_privacy = _small_button(tr("PRIVACY"), func() -> void: privacy_pressed.emit())
	_consent = _small_button(tr("CONSENT"), func() -> void: consent_pressed.emit())
	_consent.visible = false
	_app = _small_button(tr("GET_APP"), func() -> void: app_pressed.emit())
	_app.visible = false


func _apply_safe_area() -> void:
	_layout(_safe_insets())


## The layout for these safe-area insets (x = right, y = top, z = left, w =
## bottom), in viewport units.
func _layout(inset: Vector4) -> void:
	# Boxes are anchored to the top edge; they grow downward to fit their content.
	_place_top(_top, 36.0 + inset.y)
	_place_top(_start_box, 110.0 + inset.y)
	_place_top(_over_box, 120.0 + inset.y)
	_place_top(_pause_box, 320.0 + inset.y)
	_place_top(_revive_box, 320.0 + inset.y)
	_place_top(_no_lives_box, 220.0 + inset.y)
	_place_top(shop_panel.box, 96.0 + inset.y)
	_place_top(review_panel.box, 96.0 + inset.y)
	_place_top(lobby_panel.box, 96.0 + inset.y)
	var banner := _banner_h + BANNER_GAP if _banner_h > 0.0 else 0.0
	_place_bottom(_modes, 44.0 + inset.w + banner)
	_place_bottom(_styles_row, 44.0 + 84.0 + 22.0 + inset.w + banner)
	_place_bottom(_menu_row, 44.0 + inset.w)
	_place_bottom(_daily_line, 44.0 + inset.w + DAILY_LINE_UP)
	_place_bottom(_no_lives_menu_row, 44.0 + inset.w)
	_place_bottom(shop_panel.bottom, 44.0 + inset.w)
	_place_bottom(review_panel.bottom, 44.0 + inset.w)
	_place_bottom(lobby_panel.bottom, 44.0 + inset.w)
	var w := 190.0
	var h := 60.0
	_mute.offset_right = -20.0 - inset.x
	_mute.offset_left = _mute.offset_right - w
	_mute.offset_top = 20.0 + inset.y
	_mute.offset_bottom = _mute.offset_top + h
	# VIBRATION under SOUND, 32 apart: each takes 16 of the gap to the touch.
	_vibrate_button.offset_right = _mute.offset_right
	_vibrate_button.offset_left = _mute.offset_left
	_vibrate_button.offset_top = _mute.offset_bottom + 32.0
	_vibrate_button.offset_bottom = _vibrate_button.offset_top + h
	_vibrate_button.margins = Vector4(6.0, 16.0, 20.0 + inset.x, MIN_TOUCH - h - 16.0)
	_pad_buttons(inset, h)
	# The pause button sits where PRIVACY does on the menus (hidden in a run).
	var p := h
	_pause_button.offset_left = 20.0 + inset.z
	_pause_button.offset_right = _pause_button.offset_left + p
	_pause_button.offset_top = 20.0 + inset.y
	_pause_button.offset_bottom = _pause_button.offset_top + p
	_pause_button.margins = Vector4(20.0 + inset.z, 20.0 + inset.y, 16.0, 16.0)  # 96 to the touch
	# The consent form (ads) and the app link (web version) never show together;
	# the way out of a hockey match shows alone.
	for slot in [[_privacy, 0], [_consent, 1], [_app, 1], [lobby_panel.exit, 0]]:
		var b: Button = slot[0]
		b.offset_left = 20.0 + inset.z + slot[1] * (w + 12.0)
		b.offset_right = b.offset_left + w
		b.offset_top = 20.0 + inset.y
		b.offset_bottom = b.offset_top + h


## Touch areas a little beyond the buttons (PadButton): at least 48 dp tall,
## half of each gap to each side, never into a neighbour. The rows' gaps are
## fixed by the layout above: 14 between buttons in a row (UiKit.bottom_row),
## 22 between the styles row and the mode picker, 12 between corner buttons.
func _pad_buttons(inset: Vector4, corner_h: float) -> void:
	var row := 7.0  # half of a row's 14
	var rows := 11.0  # half of the 22 between the two start rows
	for b in _mode_buttons.values():
		(b as PadButton).margins = Vector4(row, rows, row, 12.0)  # 84 tall: 107 to the touch
	for b in [_styles, _daily_button, _hockey]:
		(b as PadButton).margins = Vector4(row, 13.0, row, rows)  # 72 tall: 96
	for b in [_menu, _share, _no_lives_menu]:
		(b as PadButton).margins = Vector4(row, 12.0, row, 12.0)
	# Corner buttons: up to the screen's edge, and a little below.
	var top := 20.0 + inset.y
	var below := MIN_TOUCH - corner_h - top
	_mute_margins = Vector4(6.0, top, 20.0 + inset.x, maxf(16.0, below))
	_mute.margins = _mute_margins if _on_menu else Vector4.ZERO
	for b in [_privacy, _consent, _app]:
		(b as PadButton).margins = Vector4(6.0, top, 6.0, maxf(16.0, below))
	(_privacy as PadButton).margins.x = 20.0 + inset.z


func _place_top(box: Control, y: float) -> void:
	box.grow_vertical = Control.GROW_DIRECTION_END
	box.offset_top = y
	box.offset_bottom = y


## Rows anchored to the bottom edge grow upward to fit their content.
func _place_bottom(box: Control, y: float) -> void:
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_top = -y
	box.offset_bottom = -y


## Safe-area insets (notch, rounded corners, home bar) in viewport units:
## x = right, y = top, z = left, w = bottom.
func _safe_insets() -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var win := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if win.y <= 0.0 or safe.size.y <= 0.0:
		return Vector4.ZERO
	var k := get_viewport().get_visible_rect().size.y / win.y
	return Vector4(
		maxf(0.0, win.x - safe.end.x) * k,
		maxf(0.0, safe.position.y) * k,
		maxf(0.0, safe.position.x) * k,
		maxf(0.0, win.y - safe.end.y) * k
	)


func _set_panel(panel: Control) -> void:
	for p in [_start, _over, _pause, _revive, _no_lives, _count, shop_panel, review_panel, lobby_panel]:
		p.visible = p == panel
	if panel != null and _stale.has(panel):
		_recolour(panel)  # the theme colour moved while it was hidden
	_pause_button.visible = false  # show_playing and show_revive show it
	# Not on the pause screen: PRIVACY's corner is where the pause button was,
	# and a second tap there, to resume, would open the privacy page.
	_privacy.visible = panel == _start or panel == _over
	# SOUND shows in a run too, over the game: there it takes no extra touches.
	_on_menu = panel in [_start, _over, _pause, _no_lives]
	_mute.margins = _mute_margins if _on_menu else Vector4.ZERO
	# Not on the game over: its title, centred under it, can be as wide as the
	# screen in some languages ("DEMASIADO PRONTO").
	_vibrate_button.visible = panel in [_start, _pause, _no_lives]
	_consent.visible = _consent_available and _privacy.visible
	_app.visible = OS.has_feature("web") and _privacy.visible  # the web version leads to the app


# --- helpers ---------------------------------------------------------------


## Small corner button, styled like the sound toggle.
func _small_button(text: String, on_press: Callable) -> Button:
	var b := UiKit.pad_button(text, Vector2.ZERO)
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE  # it opens a page on top
	b.pressed.connect(on_press)
	UiKit.style_button(b, _display, 20, MUTED)
	_root.add_child(b)
	b.set_anchors_preset(Control.PRESET_TOP_LEFT)
	return b


## The chosen mode is a filled button, the others are outlined.
func _style_mode_buttons() -> void:
	for mode in _mode_buttons:
		var b: Button = _mode_buttons[mode]
		b.text = tr(MODE_NAMES[mode])
	UiKit.style_picker(_mode_buttons, _mode, _display, PICKER_FONT, _neon)


## DAILY is outlined; while it is on it is filled and shows today's number.
func _style_daily() -> void:
	_daily_button.text = tr("DAILY_NUMBER") % _daily if _daily > 0 else tr("DAILY")
	if _daily > 0:
		UiKit.style_picker({"daily": _daily_button}, "daily", _display, 28, _neon)
	else:
		UiKit.style_button(_daily_button, _display, 28, _neon)
	# The theme colour on the outlined button, dark on the filled one.
	_daily_dot_style.bg_color = UiKit.SHADE if _daily > 0 else _neon


## A dot drawn at DAILY's top right (the fonts have no ●): it takes no touch
## and does not change the button's size.
func _build_daily_dot() -> void:
	_daily_dot = Panel.new()
	_daily_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_dot_style = StyleBoxFlat.new()
	_daily_dot_style.set_corner_radius_all(DAILY_DOT / 2)
	_daily_dot.add_theme_stylebox_override("panel", _daily_dot_style)
	_daily_dot.anchor_left = 1.0
	_daily_dot.anchor_right = 1.0
	_daily_dot.offset_left = -DAILY_DOT - 10.0
	_daily_dot.offset_right = -10.0
	_daily_dot.offset_top = 10.0
	_daily_dot.offset_bottom = 10.0 + DAILY_DOT
	_daily_button.add_child(_daily_dot)


## A start line with the days in a row after it: "· 4 DAYS IN A ROW", or the
## short "· 4 DAYS" where the whole line would not fit the screen (the label
## does not wrap).
func with_count(line: String, days: int) -> String:
	var full := line + " · " + tr("STREAK_DAYS") % days
	var ls := _start_best.label_settings
	var width := ls.font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size).x
	if width + ls.outline_size <= START_LINE_W:
		return full
	return line + " · " + tr("STREAK_DAYS_SHORT") % days


## The daily game over's line: when the next challenge comes (or that it has
## come, once the day moved on), then the days in a row from 2.
func next_challenge_text(seconds_left: int, streak: int, ready: bool) -> String:
	var text: String
	if ready:
		text = tr("NEXT_CHALLENGE_READY")
	elif seconds_left >= 3600:
		@warning_ignore("integer_division")
		text = tr("NEXT_CHALLENGE_H") % (seconds_left / 3600)
	else:
		text = tr("NEXT_CHALLENGE_MIN") % maxi(1, ceili(seconds_left / 60.0))
	if streak >= 2:
		text += " · " + tr("STREAK_DAYS_LINE") % streak
	return text


## The line on the daily game over (and INTRUSO's daily result); in the theme
## colour for a milestone.
func show_daily_line(text: String, highlight := false) -> void:
	_daily_line.text = text
	_daily_line.label_settings.font_color = _neon if highlight else MUTED
	_daily_highlight = highlight
	_daily_line.visible = true


func hide_daily_line() -> void:
	_daily_line.visible = false


## Shows the dot while today's challenge waits to be played.
func set_daily_dot(on: bool) -> void:
	_daily_dot.visible = on


func _lives_view() -> LivesView:
	var v := LivesView.new()
	v.font = _body_bold
	v.color = _neon
	v.text_color = MUTED
	v.visible = false
	_lives_views.append(v)
	return v


func _rules_text() -> String:
	var rules := PackedStringArray()
	for key in RULES[_mode]:
		rules.append(tr(key))
	return "\n".join(rules)


## The record shown with the score: today's in the daily challenge.
func _best_key() -> String:
	return "DAILY_BEST" if _daily > 0 else "BEST"


func _format(score: int) -> String:
	return str(score).pad_zeros(_digits)
