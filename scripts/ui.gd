class_name UI
## Small helpers that give every menu the same chunky toy look.

const INK := Color("21143d")
const YELLOW := Color("ffd21f")
const PINK := Color("ff4f7d")
const CREAM := Color("fff6e0")


static func size(n: int) -> int:
	return int(n * Save.settings.text)


static func box(color: Color, radius := 22, border := 5, pad := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = INK
	s.set_content_margin_all(pad)
	s.shadow_color = Color(.13, .08, .24, .35)
	s.shadow_size = 1
	s.shadow_offset = Vector2(0, 6)
	return s


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = size(26)
	for type in ["Button", "OptionButton", "CheckButton"]:
		t.set_stylebox("normal", type, box(CREAM, 18, 4, 12))
		t.set_stylebox("hover", type, box(YELLOW, 18, 4, 12))
		t.set_stylebox("pressed", type, box(YELLOW.darkened(.15), 18, 4, 12))
		t.set_stylebox("disabled", type, box(Color("b8b0c8"), 18, 4, 12))
		var f := box(Color(0, 0, 0, 0), 20, 6, 12)
		f.border_color = PINK
		f.shadow_size = 0
		t.set_stylebox("focus", type, f)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(c, type, INK)
		t.set_color("font_disabled_color", type, Color("6a6080"))
	t.set_stylebox("panel", "PanelContainer", box(Color("6a4fd0"), 28, 6, 24))
	t.set_stylebox("panel", "PopupMenu", box(CREAM, 12, 4, 10))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", PINK)
	t.set_font_size("font_size", "PopupMenu", size(24))
	t.set_stylebox("normal", "LineEdit", box(Color.WHITE, 14, 4, 12))
	t.set_stylebox("focus", "LineEdit", box(Color("fff3b0"), 14, 4, 12))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color("9a90b0"))
	t.set_color("caret_color", "LineEdit", INK)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", 8)
	t.set_constant("separation", "VBoxContainer", 12)
	t.set_constant("separation", "HBoxContainer", 12)
	return t


static func label(text: String, px := 26, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size(px))
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", maxi(6, px / 4))
	return l


static func button(text: String, press: Callable, color := CREAM, px := 26) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size(px))
	if color != CREAM: b.add_theme_stylebox_override("normal", box(color, 18, 4, 12))
	b.pressed.connect(func() -> void:
		Fx.play("pop")
		press.call())
	b.mouse_entered.connect(func() -> void: Fx.play("tick", Vector3.INF, 1.0, -12.0))
	return b


static func options(items: Array, current: int, pick: Callable) -> OptionButton:
	var o := OptionButton.new()
	for i: String in items: o.add_item(i)
	o.selected = current
	o.item_selected.connect(func(i: int) -> void:
		Fx.play("tick")
		pick.call(i))
	return o


static func toggle(text: String, on: bool, set_: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = on
	c.toggled.connect(func(v: bool) -> void:
		Fx.play("tick")
		set_.call(v))
	return c


static func slider(text: String, value: float, lo: float, hi: float, set_: Callable, step := 0.0) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := label(text, 22)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n := label("", 22, YELLOW)
	n.custom_minimum_size.x = 80
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var s := HSlider.new()
	s.custom_minimum_size = Vector2(300, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.min_value = lo
	s.max_value = hi
	s.step = step if step > 0.0 else (hi - lo) / 100.0
	s.value = value
	n.text = String.num(s.value, 2)
	s.value_changed.connect(func(v: float) -> void:
		n.text = String.num(v, 2)
		set_.call(v))
	h.add_child(l)
	h.add_child(s)
	h.add_child(n)
	return h


static func row(items: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	for i: Control in items: h.add_child(i)
	return h
