class_name Sfx
extends Node
## Procedural sound effects, synthesised once at startup: no audio files needed.
## Perfect turns climb a pentatonic scale, so a combo literally sounds better.

const MIX_RATE := 22050
const PENTATONIC := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26, 28]
const C5 := 523.25
const PERFECT_LOW_AMP := 0.34
const PERFECT_HIGH_AMP := 0.24  ## about 3 dB under the first note
const TOP_CYCLE := 5  ## past the top, the scale goes round its top five notes

const BUS := &"SFX"

## Off with SOUND OFF only (not with EFFECTS ONLY): the SFX bus goes quiet.
var muted := false:
	set(value):
		muted = value
		var i := AudioServer.get_bus_index(BUS)
		if i >= 0:
			AudioServer.set_bus_mute(i, value)

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _tick: AudioStreamWAV
var _die: AudioStreamWAV
var _record: AudioStreamWAV
var _jump: AudioStreamWAV
var _milestone: AudioStreamWAV
var _sparkle: AudioStreamWAV
var _buy: AudioStreamWAV
var _hit: AudioStreamWAV
var _goal: AudioStreamWAV
var _wrong: AudioStreamWAV
var _thud: AudioStreamWAV
var _low: AudioStreamWAV
var _rise: AudioStreamWAV
var _perfect: Array[AudioStreamWAV] = []


func _ready() -> void:
	for _i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = BUS
		add_child(p)
		_players.append(p)
	_tick = _make([[330.0, 0.045]], "square", 0.16)
	_die = _make([[220.0, 0.4]], "saw", 0.28, 0.25)
	_record = _make(
		[[C5, 0.08], [C5 * 1.26, 0.08], [C5 * 1.5, 0.08], [C5 * 2.0, 0.22]], "triangle", 0.32
	)
	_jump = _make([[392.0, 0.07]], "square", 0.13, 1.7)
	_milestone = _make([[C5 * 1.5, 0.07], [C5 * 2.0, 0.13]], "square", 0.14)
	_sparkle = _make([[C5 * 4.0, 0.04], [C5 * 3.0, 0.04], [C5 * 4.0, 0.09]], "triangle", 0.16)
	_buy = _make([[C5 * 2.0, 0.06], [C5 * 3.0, 0.16]], "triangle", 0.26)
	_hit = _make([[620.0, 0.03]], "square", 0.15, 0.7)
	_wrong = _make([[C5 * 0.75, 0.07], [C5 * 0.6, 0.13]], "triangle", 0.2)
	_thud = _make([[150.0, 0.04]], "triangle", 0.12, 0.6)
	_low = _make([[C5 * 0.5, 0.25]], "triangle", 0.14, 0.4)
	_rise = _make([[C5, 0.07], [C5 * 1.26, 0.07], [C5 * 1.5, 0.14]], "triangle", 0.2)
	_goal = _make([[C5, 0.07], [C5 * 1.5, 0.07], [C5 * 2.0, 0.2]], "square", 0.18)
	# Quieter as the scale climbs, about 3 dB from bottom to top: higher notes
	# sound louder, so each step stays as loud as the last.
	for i in PENTATONIC.size():
		var amp := lerpf(PERFECT_LOW_AMP, PERFECT_HIGH_AMP, float(i) / (PENTATONIC.size() - 1))
		_perfect.append(_make([[C5 * pow(2.0, PENTATONIC[i] / 12.0), 0.13]], "triangle", amp))


func tick() -> void:
	_play(_tick)


func perfect(combo: int) -> void:
	_play(_perfect[perfect_index(combo)])
	if combo > PENTATONIC.size() and (combo - PENTATONIC.size()) % TOP_CYCLE == 0:
		sparkle()  # each new turn of the top five notes


## The note of a PERFECT at this combo: up the scale, then round its top five,
## so a long streak keeps moving instead of holding the shrillest note.
static func perfect_index(combo: int) -> int:
	var top := PENTATONIC.size() - 1
	if combo - 1 <= top:
		return maxi(0, combo - 1)
	return top - TOP_CYCLE + 1 + (combo - PENTATONIC.size() - 1) % TOP_CYCLE


func jump() -> void:
	_play(_jump)


## INTRUSO's closing sound when no earlier best was beaten: it fits the band
## (Intruso.band_for), so a low IQ never sounds like a triumph.
func result(band: String) -> void:
	match band:
		"below":
			_play(_low)  # soft and warm, not the sound of a mistake
		"average":
			milestone()
		"above":
			_play(_rise)
		_:
			_play(_rise)
			sparkle()


## TORRE and DINO: back down, soft and low.
func thud() -> void:
	_play(_thud)


## Every 100 points in DINO.
func milestone() -> void:
	_play(_milestone)


## On top of a PERFETTO, with a legendary ball.
func sparkle() -> void:
	_play(_sparkle)


## Something new in the shop: bought, put on, unlocked.
func buy() -> void:
	_play(_buy)


## AIR HOCKEY: a mallet strikes the puck.
func hit() -> void:
	_play(_hit)


## AIR HOCKEY: your team scored.
func goal() -> void:
	_play(_goal)


## INTRUSO: a wrong answer. Soft, two notes down: the test goes on.
func wrong() -> void:
	_play(_wrong)


func die() -> void:
	_play(_die)


func record() -> void:
	_play(_record)


func _play(stream: AudioStreamWAV) -> void:
	if muted or stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.play()


## notes: [[frequency, seconds], ...] played back to back.
## slide: pitch multiplier reached at the end of each note (1.0 = flat).
func _make(notes: Array, wave: String, volume: float, slide := 1.0) -> AudioStreamWAV:
	var total := 0
	for note in notes:
		total += int(note[1] * MIX_RATE)
	var data := PackedByteArray()
	data.resize(total * 2)
	var offset := 0
	var attack := 0.004 * MIX_RATE
	for note in notes:
		var freq: float = note[0]
		var n := int(note[1] * MIX_RATE)
		var phase := 0.0
		for i in n:
			var t := float(i) / n
			phase = fmod(phase + freq * pow(slide, t) / MIX_RATE, 1.0)
			var s: float
			match wave:
				"square":
					s = 1.0 if phase < 0.5 else -1.0
				"saw":
					s = phase * 2.0 - 1.0
				_:
					s = 1.0 - 4.0 * absf(phase - 0.5)
			var env := minf(1.0, i / attack) * pow(1.0 - t, 2.0)
			data.encode_s16((offset + i) * 2, int(clampf(s * env * volume, -1.0, 1.0) * 32767.0))
		offset += n
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav
