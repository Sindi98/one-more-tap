extends Node
## Stands in for admob_backend.gd in headless tests: Ads calls it the same way.
## `video` says whether a rewarded video is loaded; `earn` whether the player
## watches it to the end. No interstitial, no banner.

var video := false
var earn := true
var shown := 0  ## rewarded videos played


func rewarded_ready() -> bool:
	return video


func interstitial_ready() -> bool:
	return false


func show_rewarded(done: Callable) -> void:
	shown += 1
	video = false  # used: the next one has to load
	done.call(earn)


func show_interstitial(done: Callable) -> void:
	done.call()


func set_banner_visible(_on: bool) -> void:
	pass


func banner_height_px() -> int:
	return 0


func privacy_options_required() -> bool:
	return false


func show_privacy_options() -> void:
	pass
