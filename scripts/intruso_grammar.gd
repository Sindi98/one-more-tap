class_name IntrusoGrammar
extends RefCounted
## The grammar of INTRUSO: what a wagon is, how a train repeats, and whether a
## train is fair to the player. Pure logic: no nodes, no drawing, testable
## headless.
##
## A wagon has four attributes: a shape, a direction (arrows only), 0-4 dots
## and a fill. Never a colour: the theme colour changes during play and with
## the shop's looks, and colour-blind players play like everyone else.
## Every pattern repeats with a period from 1 to 6, so one rule fits them all:
## a "reading" of a train is a period that explains every wagon but at most
## one, with at least two matching wagons in each position of the period. A
## train is fair when, at the moment each wagon is in the ring, what the
## player has seen points at the intruder and at nothing else.

enum Shape { CIRCLE, SQUARE, TRIANGLE, DIAMOND, HEXAGON, ARROW }
enum Attr { SHAPE, DIR, DOTS, FILL }
enum Family { CONSTANT, ALTERNATE, CYCLE3, CYCLE4, COUNT, ROTATE, ROTATE_DUAL, DOUBLE_UP, MIRROR, DUAL }

## Order of difficulty of the families: inside a block they go up.
const LEVEL := {
	Family.CONSTANT: 0,
	Family.ALTERNATE: 1,
	Family.CYCLE3: 2,
	Family.CYCLE4: 3,
	Family.COUNT: 3,
	Family.ROTATE: 4,
	Family.ROTATE_DUAL: 5,
	Family.DOUBLE_UP: 6,
	Family.MIRROR: 7,
	Family.DUAL: 8,
}
const MAX_PERIOD := 6
const MAX_DOTS := 4


class Wagon:
	var shape := 0
	var dir := 0  ## 0 up, then clockwise: only arrows point somewhere
	var dots := 0
	var filled := true

	func _init(p_shape := 0, p_dir := 0, p_dots := 0, p_filled := true) -> void:
		shape = p_shape
		dir = p_dir
		dots = p_dots
		filled = p_filled

	func get_attr(a: int) -> int:
		match a:
			Attr.SHAPE:
				return shape
			Attr.DIR:
				return dir
			Attr.DOTS:
				return dots
		return 1 if filled else 0

	## A copy with one attribute changed.
	func with_attr(a: int, v: int) -> Wagon:
		var w := Wagon.new(shape, dir, dots, filled)
		match a:
			Attr.SHAPE:
				w.shape = v
			Attr.DIR:
				w.dir = v
			Attr.DOTS:
				w.dots = v
			_:
				w.filled = v != 0
		return w

	func equals(o: Wagon) -> bool:
		return shape == o.shape and dir == o.dir and dots == o.dots and filled == o.filled

	## The attributes in which the two wagons differ.
	func diff(o: Wagon) -> Array[int]:
		var out: Array[int] = []
		for a in [Attr.SHAPE, Attr.DIR, Attr.DOTS, Attr.FILL]:
			if get_attr(a) != o.get_attr(a):
				out.append(a)
		return out


class Train:
	var wagons: Array = []  ## of Wagon, the first one arrives first
	var intruder := -1  ## index of the wagon that breaks the pattern, -1: none
	var expected: Wagon = null  ## the wagon the pattern wanted in its place (the ghost)
	var family := 0
	var period := 1
	var attr := -1  ## the attribute the intruder gets wrong
	var block := 0
	var weight := 1
	var speed := 80.0  ## design units per second
	var result := ""  ## how the player answered it, "" while not judged
	var tapped := -1  ## the wagon the player tapped, -1: none


## Every reading of wagons[0..upto]: a period p (1..MAX_PERIOD) and at most one
## wagon out of it (exception, -1: none). In each position of the period the
## other wagons are all the same, and there are at least two of them.
static func readings(wagons: Array, upto: int) -> Array:
	var n := mini(upto + 1, wagons.size())
	var out := []
	for p in range(1, MAX_PERIOD + 1):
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
		if _same(wagons, group, i) and not (wagons[i] as Wagon).equals(wagons[_other(group, i)]):
			return i
	return -2


static func _same(wagons: Array, group: Array, skip: int) -> bool:
	var first: Wagon = null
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
## sees above the ring.
static func is_fair(train: Train, ahead: int) -> bool:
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
		var d := (train.wagons[k] as Wagon).diff(train.expected)
		if d.size() != 1 or d[0] != train.attr:
			return false
		# From block 1 the intruder must not jump out at a glance: its wrong
		# value is one the player has seen elsewhere.
		if train.block >= 1:
			var v := (train.wagons[k] as Wagon).get_attr(train.attr)
			var seen := false
			for i in mini(n - 1, k + ahead) + 1:
				if i != k and (train.wagons[i] as Wagon).get_attr(train.attr) == v:
					seen = true
					break
			if not seen:
				return false
	# What the player has seen while each wagon is in the ring points at the
	# intruder and at nothing else.
	var last := mini(n - 1, k + 1) if k >= 0 else n - 1
	for j in last + 1:
		var found := readings(train.wagons, mini(n - 1, j + ahead))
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
