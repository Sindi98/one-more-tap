extends SceneTree
## Headless tests of Net, two phones in one process: each Net has its own
## multiplayer, as on two phones, and they meet on this computer (ENet on
## 127.0.0.1), and through the relay when it runs (npm start in server/).
## Run from the project folder:
##   godot --headless --path . --script res://tests/test_net.gd
## Exit code 0 = all passed.

const WAIT := 4.0  ## seconds a step may take; the guest gives up on a host after Net.CONNECT_TIMEOUT
const OtherVersion := preload("res://tests/other_version_net.gd")

var _fails := 0


func _initialize() -> void:
	await process_frame
	await _test_same_version_gets_in()
	await _test_another_version_is_told_so()
	await _test_same_version_online()
	await _test_another_version_online()
	await _test_online_host_away_a_moment()
	print("all tests passed" if _fails == 0 else "%d failures" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		print("FAIL ", msg)


## A phone: a Net under its own root, with a multiplayer of its own. Both
## phones' Nets are at the same path under their roots, as on real phones.
func _phone(side: String, script: Script = Net) -> Node:
	var holder := Node.new()
	holder.name = side
	root.add_child(holder)
	set_multiplayer(SceneMultiplayer.new(), holder.get_path())
	var net: Node = script.new()
	net.name = "Net"
	net.player_name = side
	holder.add_child(net)
	return net


func _drop(nets: Array) -> void:
	for net in nets:
		net.leave()
		var holder: Node = net.get_parent()
		set_multiplayer(null, holder.get_path())
		holder.queue_free()
	await process_frame
	await process_frame


func _until(done: Callable) -> bool:
	var t := 0.0
	while not done.call() and t < WAIT:
		await process_frame
		t += 1.0 / 60.0
		await create_timer(1.0 / 60.0).timeout
	return done.call()


func _listen(net: Node) -> Dictionary:
	var heard := {"joined": false, "left": ""}
	net.joined.connect(func() -> void: heard["joined"] = true)
	net.left.connect(func(why: String) -> void: heard["left"] = why)
	return heard


func _test_same_version_gets_in() -> void:
	var host := _phone("Host")
	var guest := _phone("Guest")
	_check(host.host(false), "a lobby on this network")
	var heard := _listen(guest)
	guest.join("127.0.0.1")
	await _until(func() -> bool: return heard["joined"] or heard["left"] != "")
	_check(heard["joined"], "the same version gets in (left: '%s')" % heard["left"])
	_check(host.lobby.players.size() == 2, "the host has two players")
	await _drop([host, guest])


## After an update, friends are often on different versions. The guest must
## hear "another version", not wait and read "can't reach the lobby".
func _test_another_version_is_told_so() -> void:
	var host := _phone("Host")
	var guest := _phone("Guest", OtherVersion)
	_check(host.host(false), "a lobby on this network")
	var heard := _listen(guest)
	guest.join("127.0.0.1")
	await _until(func() -> bool: return heard["joined"] or heard["left"] != "")
	_check(heard["left"] == "version", "another version hears so (left: '%s')" % heard["left"])
	_check(not heard["joined"], "and does not get in")
	_check(host.lobby.players.size() == 1, "the host's lobby has no one new")
	await _drop([host, guest])


## Online, through the relay, if it runs here. Returns the host's code, or ""
## when the relay is not there.
func _online_host(host: Node) -> String:
	var heard := _listen(host)
	host.host(true)
	await _until(func() -> bool: return heard["joined"] or heard["left"] != "")
	if not heard["joined"]:
		_skip_online("no lobby on the relay (left: '%s'; npm start in server/)" % heard["left"])
		return ""
	return host.lobby.code


func _test_same_version_online() -> void:
	var host := _phone("Host")
	var guest := _phone("Guest")
	var code := await _online_host(host)
	if not code.is_empty():
		var heard := _listen(guest)
		guest.join_code(code)
		await _until(func() -> bool: return heard["joined"] or heard["left"] != "")
		if heard["left"] == "busy":
			_skip_online("relay busy with joins from this address, retry in a minute")
		else:
			_check(heard["joined"], "online, the same version gets in (left: '%s')" % heard["left"])
	await _drop([host, guest])


func _test_another_version_online() -> void:
	var host := _phone("Host")
	var guest := _phone("Guest", OtherVersion)
	var code := await _online_host(host)
	if not code.is_empty():
		var heard := _listen(guest)
		guest.join_code(code)
		await _until(func() -> bool: return heard["joined"] or heard["left"] != "")
		if heard["left"] == "busy":
			_skip_online("relay busy with joins from this address, retry in a minute")
		else:
			_check(heard["left"] == "version", "online, another version hears so (left: '%s')" % heard["left"])
	await _drop([host, guest])


## The host taps COPIA and pastes the invite in a chat: its app does not run
## for a few seconds while the friend types the code. The friend must still
## get in once the host is back, not give up and be asked about the Wi-Fi.
func _test_online_host_away_a_moment() -> void:
	var host := _phone("Host")
	var guest := _phone("Guest")
	var code := await _online_host(host)
	if not code.is_empty():
		var heard := _listen(guest)
		var host_api: MultiplayerAPI = host.multiplayer
		var guest_api: MultiplayerAPI = guest.multiplayer
		multiplayer_poll = false  # this test polls each phone itself
		guest.join_code(code)
		var t := 0.0
		while not heard["joined"] and heard["left"] == "" and t < 10.0:
			guest_api.poll()
			if t >= 5.0:
				host_api.poll()  # back from the chat app after 5 s
			await create_timer(1.0 / 60.0).timeout
			t += 1.0 / 60.0
		multiplayer_poll = true
		if heard["left"] == "busy":
			_skip_online("relay busy with joins from this address, retry in a minute")
		else:
			_check(heard["joined"], "online, the guest waits for a host away for 5 s (left: '%s')" % heard["left"])
	await _drop([host, guest])


## Online parts that cannot run here are skipped, and said so. Where they must
## run (OMT_RELAY_REQUIRED=1, as on GitHub, which starts the relay), that is a
## failure: otherwise a relay nobody can use would still pass.
func _skip_online(why: String) -> void:
	if OS.get_environment("OMT_RELAY_REQUIRED") == "1":
		_check(false, "online tests could not run: " + why)
	else:
		print(why + ": online tests skipped")
