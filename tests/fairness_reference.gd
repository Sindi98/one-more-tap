extends RefCounted
## The fairness check of INTRUSO as it was before it was made faster (copied
## verbatim from scripts/intruso_grammar.gd at commit 78c0e43, names pointed
## at the grammar). Tests only: test_intruso_grammar.gd compares the new
## IntrusoGrammar.is_fair and readings against these on random trains.

const G := preload("res://scripts/intruso_grammar.gd")


## Every reading of wagons[0..upto]: a period p (1..G.MAX_PERIOD) and at most one
## wagon out of it (exception, -1: none). In each position of the period the
## other wagons are all the same, and there are at least two of them.
static func readings(wagons: Array, upto: int) -> Array:
	var n := mini(upto + 1, wagons.size())
	var out := []
	for p in range(1, G.MAX_PERIOD + 1):
		var odd := -1
		var ok := true
		for r in p:
			var group := []
			for i in range(r, n, p):
				group.append(i)
			var o := _odd_one(wagons, group)
			if o == -2 or (o >= 0 and odd >= 0):
				ok = false
				break
			if o >= 0:
				odd = o
		if ok:
			out.append({"period": p, "exception": odd})
	return out


## In a group of wagon indices: -1 if all are the same (at least two), the index
## of the only different one (with at least two others the same), or -2.
static func _odd_one(wagons: Array, group: Array) -> int:
	if group.size() < 2:
		return -2
	if _same(wagons, group, -1):
		return -1
	if group.size() < 3:
		return -2
	for i in group:
		if _same(wagons, group, i) and not (wagons[i] as G.Wagon).equals(wagons[_other(group, i)]):
			return i
	return -2


static func _same(wagons: Array, group: Array, skip: int) -> bool:
	var first: G.Wagon = null
	for i in group:
		if i == skip:
			continue
		if first == null:
			first = wagons[i]
		elif not first.equals(wagons[i]):
			return false
	return true


static func _other(group: Array, skip: int) -> int:
	for i in group:
		if i != skip:
			return i
	return -1


## The checks of a fair train (spec 5.5). `ahead`: how many wagons the player
## sees above one entering the ring; `ahead_max`: above one leaving it (-1: the
## same). Every view in between must be fair, from the first moment a wagon
## can be tapped to the last.
static func is_fair(train: G.Train, ahead: int, ahead_max := -1) -> bool:
	var n := train.wagons.size()
	var k := train.intruder
	var p := train.period
	# Two regular wagons in every position of the period: they prove what the
	# intruder's place wanted.
	for r in p:
		var regular := 0
		for i in range(r, n, p):
			if i != k:
				regular += 1
		if regular < 2:
			return false
	if k >= 0:
		if k < 3 or k < p or train.expected == null:
			return false
		var d := (train.wagons[k] as G.Wagon).diff(train.expected)
		if d.size() != 1 or d[0] != train.attr:
			return false
		# From block 1 the intruder must not jump out at a glance: its wrong
		# value is one the player has seen elsewhere.
		if train.block >= 1:
			var v := (train.wagons[k] as G.Wagon).get_attr(train.attr)
			var seen := false
			for i in mini(n - 1, k + ahead) + 1:
				if i != k and (train.wagons[i] as G.Wagon).get_attr(train.attr) == v:
					seen = true
					break
			if not seen:
				return false
	# What the player has seen while each wagon is in the ring points at the
	# intruder and at nothing else.
	var last := mini(n - 1, k + 1) if k >= 0 else n - 1
	for j in last + 1:
		for a in range(ahead, maxi(ahead, ahead_max) + 1):
			var found := readings(train.wagons, mini(n - 1, j + a))
			if j == k:
				if found.is_empty():
					return false
				for x in found:
					if x["exception"] != k:
						return false
			else:
				for x in found:
					if x["exception"] == j:
						return false
	return true
