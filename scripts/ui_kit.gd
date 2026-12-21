class_name UiKit
extends RefCounted
## Building blocks of the UI, shared by Hud and ShopPanel: colours, fonts,
## labels, buttons, boxes and the shaded full-screen panel, all built in code.

const INK := Color("eef2ff")
const MUTED := Color("8a90b8")
const HOT := Color("ff4d6d")
const SHADE := Color("06060c")
const DISPLAY_FONT := "res://assets/fonts/Bungee-Regular.ttf"
const BODY_FONT := "res://assets/fonts/ChakraPetch-Medium.ttf"
const BODY_BOLD_FONT := "res://assets/fonts/ChakraPetch-Bold.ttf"


static func load_font(path: String) -> Font:
	var f: Font = load(path)
	return f if f else ThemeDB.fallback_font


static func label(text: String, font: Font, size: int, color: Color, glow := false) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ls := LabelSettings.new()
	ls.font = font
	ls.font_size = size
	ls.font_color = color
	ls.line_spacing = 2.0
	if glow:
		ls.shadow_size = 18
		ls.shadow_color = Color(color, 0.32)
		ls.shadow_offset = Vector2.ZERO
	l.label_settings = ls
	return l


static func vbox(separation: int) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_constant_override("separation", separation)
	return b


static func spacer(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## A centred row, to be placed in a box.
static func center_row(separation: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", separation)
	return row


## A centred row of buttons along the bottom of a panel.
static func bottom_row(panel: Control) -> HBoxContainer:
	var row := center_row(14)
	panel.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	return row


## Full-screen panel, hidden, added to `parent`. See shade().
static func panel(parent: Control) -> Control:
	var p := Control.new()
	parent.add_child(p)
	shade(p)
	return p


## Makes `p` a full-screen panel with a shade that is dark at the top and clear
## at the bottom, so the ball and the miss marker stay visible under the text.
## Panels never block taps; only their buttons do.
static func shade(p: Control) -> void:
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 0.66])
	g.colors = PackedColorArray([Color(SHADE, 0.94), Color(SHADE, 0.8), Color(SHADE, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 256
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Makes `b` act on press (pickers and toggles: nothing goes on top of them)
## and call `action` once per tap. On a phone Godot hands a touch to a button
## twice: as the touch and as the left click it emulates from it (which also
## marks the button hovered). Each one presses a button that acts on press,
## so a toggle like SOUND switched on and straight back off. The emulated
## click is dropped before the button sees it (gui_input comes first): the
## touch presses it, a real mouse click still does, and two quick taps that
## arrive in the same frame stay two.
static func on_press(b: BaseButton, action: Callable) -> void:
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	b.gui_input.connect(
		func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
				b.accept_event()
	)
	b.pressed.connect(action)


## A button that takes touches a little beyond what it draws (see PadButton).
static func pad_button(text: String, min_size: Vector2) -> PadButton:
	var b := PadButton.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	return b


## An outlined button in `accent`. A button keeps the boxes it was first
## styled with: a new colour only edits them, in one theme notification, and
## the same style again does nothing (the theme colour moves often: see
## Hud.set_hue).
static func style_button(b: Button, font: Font, font_size: int, accent: Color) -> void:
	_style(b, font, font_size, accent, false)


## The chosen button of a picker (modes, shop tabs) is filled with `accent`,
## the others are outlined in grey.
static func style_picker(
	buttons: Dictionary, chosen: String, font: Font, font_size: int, accent: Color
) -> void:
	for key in buttons:
		var b: Button = buttons[key]
		if key == chosen:
			_style(b, font, font_size, accent, true)
		else:
			_style(b, font, font_size, MUTED, false)


const _BOXES := "omt_boxes"  ## [outline, pressed, filled]: the boxes a button keeps
const _STYLE := "omt_style"  ## [filled, accent, font, font_size] the button is drawn in


static func _style(b: Button, font: Font, font_size: int, accent: Color, filled: bool) -> void:
	var style := [filled, accent, font, font_size]
	var old: Array = b.get_meta(_STYLE, [])
	if old == style:
		return
	var boxes := _boxes(b)
	var outline: StyleBoxFlat = boxes[0]
	var pressed: StyleBoxFlat = boxes[1]
	var full: StyleBoxFlat = boxes[2]
	b.begin_bulk_theme_override()
	outline.border_color = accent
	pressed.border_color = accent
	pressed.bg_color = Color(accent, 0.28)
	full.border_color = accent
	full.bg_color = accent
	if old.is_empty() or old[0] != filled:
		for state in ["normal", "hover", "focus", "disabled"]:
			b.add_theme_stylebox_override(state, full if filled else outline)
		b.add_theme_stylebox_override("pressed", full if filled else pressed)
	if old.is_empty() or old[2] != font:
		b.add_theme_font_override("font", font)
	if old.is_empty() or old[3] != font_size:
		b.add_theme_font_size_override("font_size", font_size)
	for state in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(state, SHADE if filled else accent)
	b.add_theme_color_override("font_pressed_color", SHADE if filled else INK)
	b.end_bulk_theme_override()
	b.set_meta(_STYLE, style)


static func _boxes(b: Button) -> Array:
	if b.has_meta(_BOXES):
		return b.get_meta(_BOXES)
	var outline := StyleBoxFlat.new()
	outline.bg_color = Color(SHADE, 0.7)
	outline.set_border_width_all(3)
	outline.set_corner_radius_all(8)
	outline.set_content_margin_all(14)
	var boxes := [outline, outline.duplicate(), outline.duplicate()]
	b.set_meta(_BOXES, boxes)
	return boxes
