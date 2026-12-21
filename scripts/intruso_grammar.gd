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
## sees above one entering the ring; `ahead_max`: above one leaving it (-1: the
## same). Every view in between must be fair, from the first moment a wagon
## can be tapped to the last.
static func is_fair(train: Train, ahead: int, ahead_max := -1) -> bool:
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
	# intruder and at nothing else. The same views come up for several wagons:
	# each is read once (see _exceptions), on the wagons packed into ints.
	var codes := _codes(train.wagons)
	var seen_upto := {}  ## upto -> the exception of each reading of wagons[0..upto]
	var last := mini(n - 1, k + 1) if k >= 0 else n - 1
	for j in last + 1:
		for a in range(ahead, maxi(ahead, ahead_max) + 1):
			var upto := mini(n - 1, j + a)
			if not seen_upto.has(upto):
				seen_upto[upto] = _exceptions(codes, upto)
			var found: PackedInt32Array = seen_upto[upto]
			if j == k:
				if found.is_empty():
					return false
				for x in found:
					if x != k:
						return false
			elif j in found:
				return false
	return true


## Each wagon as one int, so comparing two is one comparison.
static func _codes(wagons: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(wagons.size())
	for i in wagons.size():
		var w: Wagon = wagons[i]
		out[i] = w.shape | (w.dir << 3) | (w.dots << 5) | ((1 if w.filled else 0) << 8)
	return out


## readings(), on packed wagons and keeping only each reading's exception
## (-1: none): the same readings, in the same order.
static func _exceptions(codes: PackedInt32Array, upto: int) -> PackedInt32Array:
	var n := mini(upto + 1, codes.size())
	var out := PackedInt32Array()
	for p in range(1, MAX_PERIOD + 1):
		var odd := -1
		var ok := true
		for r in p:
			var o := _odd_code(codes, r, p, n)
			if o == -2 or (o >= 0 and odd >= 0):
				ok = false
				break
			if o >= 0:
				odd = o
		if ok:
			out.append(odd)
	return out


## _odd_one() on the wagons r, r + p, r + 2p ... below n: -1 if all are the
## same (at least two), the index of the only different one (with at least two
## others the same), or -2.
static func _odd_code(codes: PackedInt32Array, r: int, p: int, n: int) -> int:
	var size := 0
	var a := 0  ## the first value, how many times, where
	var count_a := 0
	var b := 0  ## the other value, how many times, where (first seen)
	var count_b := 0
	var at_b := -1
	var i := r
	while i < n:
		var c := codes[i]
		if size == 0:
			a = c
			count_a = 1
		elif c == a:
			count_a += 1
		elif count_b == 0:
			b = c
			count_b = 1
			at_b = i
		elif c == b:
			count_b += 1
		else:
			return -2  # a third value
		size += 1
		i += p
	if size < 2:
		return -2
	if count_b == 0:
		return -1
	if size < 3:
		return -2
	if count_b == 1:
		return at_b
	if count_a == 1:
		return r
	return -2


# --- the generator -----------------------------------------------------------

const SHAPES := [Shape.CIRCLE, Shape.SQUARE, Shape.TRIANGLE, Shape.DIAMOND, Shape.HEXAGON]
const MAX_TRIES := 500


## A pattern: a base wagon and, for each attribute it drives, the values along
## one period.
class Pattern:
	var base: Wagon
	var period := 1
	var driven := {}  ## attribute -> Array of values, one per position of the period

	func at(i: int) -> Wagon:
		var w := base
		for a in driven:
			w = w.with_attr(a, driven[a][i % period])
		return w


## A fair train of `family` for `block`, `length` wagons long, with or without
## an intruder. Every random choice comes from `rng`, in a fixed order, so a
## seed always gives the same train; an unfair draw is thrown away and drawn
## again from the same rng.
static func make_train(
	rng: RandomNumberGenerator,
	family: int,
	block: int,
	length: int,
	has_intruder: bool,
	ahead: int,
	ahead_max := -1
) -> Train:
	var t := Train.new()
	for attempt in MAX_TRIES:
		var pattern := _pattern(rng, family, block)
		t = Train.new()
		t.family = family
		t.block = block
		t.period = pattern.period
		for i in length:
			t.wagons.append(pattern.at(i))
		if has_intruder:
			var spots := _spots(length, pattern.period)
			if spots.is_empty():
				continue
			var k: int = spots[rng.randi_range(0, spots.size() - 1)]
			var attr := _intruder_attr(rng, family, block, pattern)
			var expected: Wagon = t.wagons[k]
			var values := _wrong_values(t.wagons, k, attr, block, ahead)
			if values.is_empty():
				continue
			t.wagons[k] = expected.with_attr(attr, values[rng.randi_range(0, values.size() - 1)])
			t.intruder = k
			t.expected = expected
			t.attr = attr
		if is_fair(t, ahead, ahead_max):
			return t
	push_error("IntrusoGrammar: no fair train of family %d in %d tries" % [family, MAX_TRIES])
	return t


## The riddle of the share card: 9 wagons at most, a short pattern, the rules
## of the second block, fair as a whole (whoever gets the card sees it all).
static func make_card(card_seed: int) -> Train:
	var rng := RandomNumberGenerator.new()
	rng.seed = card_seed
	var t := Train.new()
	for attempt in MAX_TRIES:
		var family: int = [Family.ALTERNATE, Family.CYCLE3, Family.COUNT][rng.randi_range(0, 2)]
		t = make_train(rng, family, 1, 9, true, 9)
		if t.period <= 3:
			return t
	return t


static func _pattern(rng: RandomNumberGenerator, family: int, block: int) -> Pattern:
	var p := Pattern.new()
	p.base = Wagon.new(_pick(rng, SHAPES), 0, rng.randi_range(0, 2), rng.randi() % 2 == 0)
	match family:
		Family.CONSTANT:
			p.period = 1
		Family.ALTERNATE:
			p.period = 2
			p.driven[Attr.SHAPE] = _distinct(rng, SHAPES, 2)
		Family.CYCLE3, Family.CYCLE4:
			p.period = 3 if family == Family.CYCLE3 else 4
			if block >= 1 and rng.randi() % 2 == 0:
				p.driven[Attr.FILL] = _fill_cycle(rng, p.period)
			else:
				p.driven[Attr.SHAPE] = _distinct(rng, SHAPES, p.period)
		Family.COUNT:
			p.period = 3 + rng.randi() % 2
			var start := rng.randi_range(0, MAX_DOTS - p.period + 1)
			p.driven[Attr.DOTS] = range(start, start + p.period)
		Family.ROTATE, Family.ROTATE_DUAL:
			p.base.shape = Shape.ARROW
			p.base.dots = 0
			p.period = 4
			var d := rng.randi() % 4
			var step := 1 if rng.randi() % 2 == 0 else 3
			p.driven[Attr.DIR] = [d, (d + step) % 4, (d + 2 * step) % 4, (d + 3 * step) % 4]
			if family == Family.ROTATE_DUAL:
				var x := rng.randi() % 2
				p.driven[Attr.FILL] = [x, 1 - x, x, 1 - x]
		Family.DOUBLE_UP, Family.MIRROR:
			p.period = 6
			var on := Attr.SHAPE if block < 3 else Attr.DOTS
			var pool: Array = SHAPES if on == Attr.SHAPE else range(MAX_DOTS + 1)
			var v := _distinct(rng, pool, 3)
			if family == Family.DOUBLE_UP:
				p.driven[on] = [v[0], v[0], v[1], v[1], v[2], v[2]]
			else:
				p.driven[on] = [v[0], v[1], v[2], v[2], v[1], v[0]]
		Family.DUAL:
			p.period = 6
			var s := _distinct(rng, SHAPES, 3)
			p.driven[Attr.SHAPE] = [s[0], s[1], s[2], s[0], s[1], s[2]]
			if rng.randi() % 2 == 0:
				var dots := _distinct(rng, range(MAX_DOTS + 1), 2)
				p.driven[Attr.DOTS] = [dots[0], dots[1], dots[0], dots[1], dots[0], dots[1]]
			else:
				var x := rng.randi() % 2
				p.driven[Attr.FILL] = [x, 1 - x, x, 1 - x, x, 1 - x]
	return p


## Where an intruder may go: never in the first 3 wagons nor in the first
## period, and only where its position of the period has two other wagons.
static func _spots(n: int, period: int) -> Array:
	var out := []
	for i in range(maxi(3, period), n):
		var count := 0
		for j in range(i % period, n, period):
			count += 1
		if count >= 3:
			out.append(i)
	return out


## The attribute the intruder gets wrong. In the last block it is the less
## obvious one: not the shape when the pattern drives something else too.
static func _intruder_attr(rng: RandomNumberGenerator, family: int, block: int, p: Pattern) -> int:
	match family:
		Family.CONSTANT:
			return Attr.SHAPE
		Family.DUAL:
			for a in p.driven:
				if a != Attr.SHAPE:
					return a
		Family.ROTATE_DUAL:
			if block >= 3:
				return Attr.FILL
			return Attr.DIR if rng.randi() % 2 == 0 else Attr.FILL
	return p.driven.keys()[0]


## The values the intruder may take for `attr`: any other one in the first
## block; from the second, only one the player has already seen elsewhere.
static func _wrong_values(wagons: Array, k: int, attr: int, block: int, ahead: int) -> Array:
	var expected := (wagons[k] as Wagon).get_attr(attr)
	var domain: Array
	match attr:
		Attr.SHAPE:
			domain = SHAPES
		Attr.DIR:
			domain = range(4)
		Attr.DOTS:
			domain = range(MAX_DOTS + 1)
		_:
			domain = [0, 1]
	var out := []
	for v in domain:
		if v == expected:
			continue
		if block >= 1:
			var seen := false
			for i in mini(wagons.size() - 1, k + ahead) + 1:
				if i != k and (wagons[i] as Wagon).get_attr(attr) == v:
					seen = true
					break
			if not seen:
				continue
		out.append(v)
	return out


## Pieno and vuoto along a period of `n`, not all the same and not repeating
## sooner (vuoto pieno vuoto pieno would be a period of 2).
static func _fill_cycle(rng: RandomNumberGenerator, n: int) -> Array:
	while true:
		var v := []
		for i in n:
			v.append(rng.randi() % 2)
		if v.count(0) == 0 or v.count(1) == 0:
			continue
		if n == 4 and v[0] == v[2] and v[1] == v[3]:
			continue
		return v
	return []


## `count` different values from `pool`, in a random order drawn from rng
## (Array.shuffle would use the global generator and break the seed).
static func _distinct(rng: RandomNumberGenerator, pool: Array, count: int) -> Array:
	var bag := pool.duplicate()
	for i in range(bag.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = bag[i]
		bag[i] = bag[j]
		bag[j] = tmp
	return bag.slice(0, count)


static func _pick(rng: RandomNumberGenerator, pool: Array):
	return pool[rng.randi_range(0, pool.size() - 1)]
