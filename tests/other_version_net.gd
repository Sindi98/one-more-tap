extends "res://scripts/net.gd"
## A phone on another version of the game, for test_net.gd: it speaks a newer
## protocol, and its list of network calls differs (one more call, sorted
## first), as after an update that adds one. A call made by name then reaches
## another method on the other phone, so a version check made inside a call
## would never run.


func _init() -> void:
	set("protocol", Lobby.PROTOCOL + 1)  # set() so this file also loads on a Net without it


@rpc("any_peer", "call_remote", "reliable")
func _rpc_aaa_added_later() -> void:
	pass
