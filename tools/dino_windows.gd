extends SceneTree
## DINO's take-off windows, from the generator alone (no player). For tuning:
## not part of tools/run_tests.sh.
##   godot --headless --path . --script res://tools/dino_windows.gd -- <seeds>
## Lays out each seed's road (seeds 5000 + i) to 5000 points and prints the
## first obstacle's shape, the first five windows, and per band of score the
## median and smallest window over every obstacle to jump (cacti and low birds;
## high birds are not jumped), then the same over cactus groups alone. A window
## is the seconds in which a take-off clears the obstacle (Runner.window).

const BANDS := [[0, 99], [100, 299], [300, 499], [500, 999], [1000, 1499], [1500, 1999], [2000, 2499], [2500, 2999], [3000, 3999], [4000, 4999]]
const TOP := 5000.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[0]) if args.size() > 0 else 200
	var shapes := {"one large": 0, "two small": 0, "three small": 0, "one small": 0, "other": 0}
	var first5: Array = []
	var bands: Array = []  # every obstacle to jump
	var cacti: Array = []
	for b in BANDS:
		bands.append([])
		cacti.append([])
	for s in seeds:
		var r := Runner.new(720.0, 5000 + s)
		while r._points(r._next_x) < TOP:
			r._add_obstacle()
		for i in r.obstacles.size():
			var o: Runner.Obstacle = r.obstacles[i]
			var w := r.window(o, r.speed_at(o.x))
			if i == 0:
				shapes[_shape(o)] += 1
			if i < 5:
				first5.append(w)
			if o.kind == Runner.Kind.BIRD_HIGH:
				continue
			var pts := r._points(o.x)
			for b in BANDS.size():
				if pts >= BANDS[b][0] and pts < BANDS[b][1] + 1:
					bands[b].append(w)
					if o.kind != Runner.Kind.BIRD_LOW:
						cacti[b].append(w)
	var parts := PackedStringArray()
	for k in shapes:
		if shapes[k] > 0:
			parts.append("%s %.0f%%" % [k, 100.0 * shapes[k] / seeds])
	print("first_shapes ", ", ".join(parts))
	first5.sort()
	var tight := first5.filter(func(w: float) -> bool: return w <= 0.21).size()
	print("first5_median %.3f" % _median(first5))
	print("first5_le_021 %.0f" % (100.0 * tight / first5.size()))
	for pair in [["band", bands], ["cacti", cacti]]:
		for b in BANDS.size():
			var a: Array = pair[1][b]
			if a.is_empty():
				continue
			a.sort()
			print("%s %d-%d median %.3f min %.3f" % [pair[0], BANDS[b][0], BANDS[b][1], _median(a), a[0]])
	quit()


func _shape(o: Runner.Obstacle) -> String:
	if o.kind == Runner.Kind.LARGE and o.count == 1:
		return "one large"
	if o.kind == Runner.Kind.SMALL:
		return ["other", "one small", "two small", "three small"][o.count] if o.count <= 3 else "other"
	return "other"


func _median(a: Array) -> float:
	return a[a.size() / 2]
