class_name ReviewPanel
extends Control
## The review of a normal INTRUSO test's mistakes, opened from MISTAKES on its
## result: one wrong answer at a time, its train at rest with the test's marks
## (see ReviewStrip) and the word the test said, ← → to step through them in
## test order, BACK to the result. Never in the daily challenge: its trains are
## the same for everyone all day (Main decides).

signal closed

const ARROW_FONT := 48  ## Bungee's ‹ › are small marks; its arrows read at a glance

var box: VBoxContainer  ## the panel's content, placed by Hud under the safe area
var bottom: HBoxContainer  ## BACK, placed by Hud
var page := 0  ## the mistake on screen, 0 .. picks - 1

var _display := UiKit.load_font(UiKit.DISPLAY_FONT)
var _body_bold := UiKit.load_font(UiKit.BODY_BOLD_FONT)
var _neon := Color.from_hsv(188.0 / 360.0, 0.78, 1.0)
var _trains: Array = []
var _picks := PackedInt32Array()
var _title: Label
var _line: Label
var _strip: ReviewStrip
var _prev: Button
var _page_label: Label
var _next: Button


func _init() -> void:
	UiKit.shade(self)
	box = UiKit.vbox(8)
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)

	_title = UiKit.label(tr("REVIEW_TITLE"), _display, 72, _neon, true)
	box.add_child(_title)
	_line = UiKit.label("", _body_bold, 30, UiKit.INK)
	box.add_child(_line)
	box.add_child(UiKit.spacer(16))
	_strip = ReviewStrip.new()
	box.add_child(_strip)
	box.add_child(UiKit.spacer(16))

	var arrows := UiKit.center_row(24)
	box.add_child(arrows)
	_prev = _arrow("←", -1)
	arrows.add_child(_prev)
	_page_label = UiKit.label("", _body_bold, 30, UiKit.MUTED)
	_page_label.custom_minimum_size.x = 120.0
	arrows.add_child(_page_label)
	_next = _arrow("→", 1)
	arrows.add_child(_next)

	bottom = UiKit.bottom_row(self)
	var back := Button.new()
	back.text = tr("BACK")
	back.custom_minimum_size = Vector2(Hud.MODE_BUTTON_W * 1.3, 72)
	back.focus_mode = Control.FOCUS_NONE
	back.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE  # it leaves the page, like RIPROVA
	back.pressed.connect(func() -> void: closed.emit())
	UiKit.style_button(back, _display, 26, UiKit.MUTED)
	bottom.add_child(back)


## trains: the test's 24 judged trains; picks: the mistakes among them, in
## test order (Intruso.mistakes()). Starts on the first.
func open(trains: Array, picks: PackedInt32Array) -> void:
	_trains = trains
	_picks = picks
	page = 0
	_show()


## ← (-1) or → (+1): the mistake before or after, never past the first or last.
func step(by: int) -> void:
	page = clampi(page + by, 0, maxi(0, _picks.size() - 1))
	_show()


## Android Back or Esc: the same as BACK.
func go_back() -> void:
	closed.emit()


func set_neon(color: Color) -> void:
	_neon = color
	_title.label_settings.font_color = _neon
	_title.label_settings.shadow_color = Color(_neon, 0.32)
	_style_arrow(_prev)
	_style_arrow(_next)
	if visible and not _picks.is_empty():
		_show()


func _show() -> void:
	if _picks.is_empty():
		return
	var i := _picks[page]
	var t: IntrusoGrammar.Train = _trains[i]
	var word: String = Intruso.RESULT_WORDS.get(t.result, "RESULT_WRONG")
	_line.text = tr("REVIEW_TRAIN") % [i + 1, Intruso.TRAINS, tr(word)]
	_strip.set_train(t, _neon)
	_page_label.text = "%d / %d" % [page + 1, _picks.size()]
	_prev.disabled = page == 0
	_next.disabled = page == _picks.size() - 1


func _arrow(text: String, by: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(104, 104)
	b.focus_mode = Control.FOCUS_NONE
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	b.pressed.connect(func() -> void: step(by))
	_style_arrow(b)
	return b


## Outlined like every button; at the first or last mistake its arrow fades.
func _style_arrow(b: Button) -> void:
	UiKit.style_button(b, _display, ARROW_FONT, _neon)
	b.add_theme_color_override("font_disabled_color", Color(_neon, 0.25))
