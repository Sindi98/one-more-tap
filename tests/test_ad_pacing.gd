extends SceneTree
## Headless tests for when full-screen ads may appear, and for the AdMob app
## IDs the builds carry. Run from the project folder:
##   godot --headless --path . --script res://tests/test_ad_pacing.gd
## Exit code 0 = all passed.

const AdPacingScript := preload("res://scripts/ad_pacing.gd")

var _fails := 0


func _init() -> void:
	_test_no_ad_right_after_launch()
	_test_needs_runs_and_time()
	_test_rewarded_resets()
	_test_app_ids()
	_test_video_missing()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


func _test_no_ad_right_after_launch() -> void:
	var p = AdPacingScript.new(100.0)
	for i in 10:
		p.run_finished()
	_check(not p.should_show_interstitial(130.0), "no interstitial in the first seconds")
	_check(
		p.should_show_interstitial(100.0 + AdPacingScript.MIN_SECONDS),
		"interstitial allowed once enough time passed"
	)


func _test_needs_runs_and_time() -> void:
	var p = AdPacingScript.new(0.0)
	var now := 1000.0
	for i in AdPacingScript.RUNS_BETWEEN - 1:
		p.run_finished()
	_check(not p.should_show_interstitial(now), "not before enough runs")
	p.run_finished()
	_check(p.should_show_interstitial(now), "after enough runs and time")
	p.ad_shown(now)
	_check(not p.should_show_interstitial(now), "never twice in a row")
	for i in 20:
		p.run_finished()
	_check(not p.should_show_interstitial(now + 30.0), "not too soon after the last ad")
	_check(p.should_show_interstitial(now + AdPacingScript.MIN_SECONDS), "again later")


func _test_rewarded_resets() -> void:
	var p = AdPacingScript.new(0.0)
	for i in 5:
		p.run_finished()
	p.ad_shown(500.0)  # the player watched a video to continue
	p.run_finished()
	_check(not p.should_show_interstitial(510.0), "no interstitial right after a rewarded ad")


## The AdMob plugin writes these into the Android manifest and the iOS
## Info.plist as they are. Left empty, the Android build starts no ads at all
## (no CONTINUE video, no REFILL) and the iPhone one closes at launch. Until
## the real ones go in, they are Google's test IDs. Not saved at all, the
## plugin uses the test IDs by itself.
func _test_app_ids() -> void:
	for platform in ["android", "ios"]:
		var path := "admob/general/%s/app_id" % platform
		if not ProjectSettings.has_setting(path):
			continue
		var id := str(ProjectSettings.get_setting(path))
		_check(
			id.begins_with("ca-app-pub-") and "~" in id,
			"%s: the AdMob app ID is a real one or Google's test one, not \"%s\"" % [platform, id]
		)


## Lives ask for a video only while one can come: offline, or with no ad to
## show for a while, they stop blocking the game.
func _test_video_missing() -> void:
	var ads := Ads.new()
	ads._ready()
	_check(not ads.video_missing(), "no ads at all (desktop, tests): nothing is missing")
	var fake = preload("res://tests/fake_ads.gd").new()
	ads._backend = fake
	_check(not ads.video_missing(), "just started: the first video may still be loading")
	ads._video_seen -= Ads.NO_VIDEO_GRACE + 1.0
	_check(ads.video_missing(), "no video for a while: missing")
	fake.video = true
	_check(not ads.video_missing(), "a video loaded: not missing")
	fake.video = false
	_check(not ads.video_missing(), "it was there a moment ago: the next one may be loading")
	ads._video_seen -= Ads.NO_VIDEO_GRACE + 1.0
	fake.video = true
	ads.show_rewarded(func(_earned: bool) -> void: pass)
	_check(not ads.video_missing(), "one was just watched: the next one may be loading")
	ads.turn_off()
	ads._video_seen -= Ads.NO_VIDEO_GRACE + 1.0
	_check(not ads.video_missing(), "the ad-free pass: no videos, and none missing")
	fake.free()
	ads.free()
