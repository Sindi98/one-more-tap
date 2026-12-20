class_name Daily
extends RefCounted
## The daily challenge: one track per mode and per day, the same on every
## phone, and the best score of the day for each mode. No continue in it, so
## the scores compare. Retries are unlimited, except in the FIRST_ONLY modes:
## there only the first attempt of the day counts (INTRUSO shows the right
## answer after each mistake, so a retry would know them). It also counts the
## days in a row with a daily played, in any mode. Pure logic: the caller
## passes the day (see day_number), so it is testable headless.

## The day of challenge #1. Set it to the launch day before publishing, so the
## first challenge players see is #1. 20756 is 2026-10-30.
const FIRST_DAY := 20756
const SEED_MOD := 2147483647  ## seeds stay below this, and above 0

const FIRST_ONLY := ["intruso"]  ## modes where only the first attempt of the day counts
const MILESTONES := [3, 7, 30]  ## days in a row that are celebrated

var day := -1  ## the day the scores below belong to
var best := {}  ## mode -> best score of that day
## FIRST_ONLY mode -> the day of its last attempt. A day, not a flag cleared at
## midnight: moving the date forward and back does not give the attempt back.
var attempt_day := {}
var played_day := -1  ## the last day a daily was played, in any mode
var streak := 0  ## days in a row with a daily played, up to played_day


## Calendar day as a number (days since 1970-01-01), from a date in the
## player's time zone such as Time.get_date_dict_from_system().
static func day_number(date: Dictionary) -> int:
	var midnight := {"year": date["year"], "month": date["month"], "day": date["day"]}
	@warning_ignore("integer_division")
	return int(Time.get_unix_time_from_datetime_dict(midnight)) / 86400


## Seconds left until the next midnight, from a time of day such as
## Time.get_time_dict_from_system(): when the next challenge comes.
static func seconds_to_midnight(time: Dictionary) -> int:
	return 86400 - (int(time["hour"]) * 3600 + int(time["minute"]) * 60 + int(time["second"]))


static func is_milestone(count: int) -> bool:
	return count in MILESTONES


## The challenge's number, shown and shared: #1 on FIRST_DAY.
static func number(p_day: int) -> int:
	return maxi(1, p_day - FIRST_DAY + 1)


## The seed of a mode's track on a day: the same on every phone and never 0,
## which asks the rules for a random track.
static func seed_for(mode: String, p_day: int) -> int:
	var s := posmod(p_day, SEED_MOD)
	for c in mode.to_utf8_buffer():
		s = (s * 31 + c) % SEED_MOD
	return s + 1


## The game was opened on `today`: another day is another challenge, with no
## scores yet. Returns true when the day changed.
func visit(today: int) -> bool:
	if today == day:
		return false
	day = today
	best.clear()
	return true


## A daily run started on `run_day` ended (or INTRUSO's attempt started): that
## day counts as played. Returns true when the days in a row went up. Another
## run the same day, or a day earlier than the last one (the clock went back),
## changes nothing.
func play(run_day: int) -> bool:
	if run_day <= played_day:
		return false
	streak = streak + 1 if run_day == played_day + 1 else 1
	played_day = run_day
	return true


func played_today() -> bool:
	return played_day == day


## The days in a row as they stand today: they can still be kept today if the
## last daily was yesterday; after that, the count is broken.
func streak_now() -> int:
	return streak if played_day >= day - 1 else 0


func best_of(mode: String) -> int:
	return int(best.get(mode, 0))


## A run of `mode`, started on `run_day`, ended with `score`. Returns true when
## it is the best of the day. A run started before midnight counts for nothing.
func record(mode: String, run_day: int, score: int) -> bool:
	if run_day != day or score <= best_of(mode):
		return false
	best[mode] = score
	return true


## A FIRST_ONLY test of `mode` starts on `run_day`: true when it is the first
## attempt of that day, which is now used.
func start_attempt(mode: String, run_day: int) -> bool:
	if run_day != day or int(attempt_day.get(mode, -1)) == run_day:
		return false
	attempt_day[mode] = run_day
	return true


func attempted_today(mode: String) -> bool:
	return int(attempt_day.get(mode, -1)) == day


## The result of the attempt that counts. A later one never replaces it.
func record_first(mode: String, run_day: int, value: int) -> bool:
	if run_day != day or best_of(mode) > 0:
		return false
	best[mode] = value
	return true


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("daily", "day", day)
	for mode in best:
		cfg.set_value("daily", "best_" + mode, best[mode])
	for mode in attempt_day:
		cfg.set_value("daily", "attempt_" + mode, attempt_day[mode])
	cfg.set_value("daily", "played_day", played_day)
	cfg.set_value("daily", "streak", streak)


func load_from(cfg: ConfigFile, modes: Array) -> void:
	day = int(cfg.get_value("daily", "day", -1))
	best.clear()
	for mode in modes:
		var score := maxi(0, int(cfg.get_value("daily", "best_" + str(mode), 0)))
		if score > 0:
			best[mode] = score
	attempt_day.clear()
	for mode in FIRST_ONLY:
		var attempt := int(cfg.get_value("daily", "attempt_" + mode, -1))
		if attempt >= 0:
			attempt_day[mode] = attempt
	if cfg.has_section_key("daily", "played_day"):
		played_day = int(cfg.get_value("daily", "played_day", -1))
		streak = maxi(0, int(cfg.get_value("daily", "streak", 0)))
	elif day >= 0 and (not best.is_empty() or attempted_today("intruso")):
		played_day = day  # a save from before the count: today, at least, was played
		streak = 1
	else:
		played_day = -1
		streak = 0
