class_name UiKit
extends RefCounted
## Small helpers so every screen gets the same big, rounded, friendly look.

const INK := Color("#1e293b")
const GOLD := Color("#fbbf24")


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 24
	var normal := box(Color.WHITE, 18)
	normal.shadow_color = Color(0, 0, 0, 0.18)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 3)
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", box(Color("#f1f5f9"), 18))
	t.set_stylebox("pressed", "Button", box(Color("#e2e8f0"), 18))
	t.set_stylebox("disabled", "Button", box(Color(1, 1, 1, 0.45), 18))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(k, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.4))
	t.set_stylebox("panel", "PanelContainer", box(Color(1, 1, 1, 0.88), 22, 12))
	t.set_color("font_color", "Label", INK)
	return t


static func box(c: Color, radius := 18, margin := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	s.anti_aliasing = true
	return s


static func label(text: String, font_size := 24, color := INK, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", INK)
	return l


static func button(text: String, min_size := Vector2(0, 64), font_size := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): Sfx.play("click"))
	return b


## A button filled with a bright color and white outlined text.
static func color_button(text: String, c: Color, min_size := Vector2(0, 64), font_size := 26) -> Button:
	var b := button(text, min_size, font_size)
	paint(b, c)
	return b


static func paint(b: Button, c: Color, border := Color.TRANSPARENT) -> void:
	var n := box(c, 20)
	n.shadow_color = Color(0, 0, 0, 0.22)
	n.shadow_size = 5
	n.shadow_offset = Vector2(0, 4)
	if border.a > 0:
		n.set_border_width_all(5)
		n.border_color = border
	b.add_theme_stylebox_override("normal", n)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = c.lightened(0.12)
	b.add_theme_stylebox_override("hover", h)
	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = c.darkened(0.12)
	b.add_theme_stylebox_override("pressed", p)
	var d := n.duplicate() as StyleBoxFlat
	d.bg_color = Color(0.75, 0.78, 0.82)
	b.add_theme_stylebox_override("disabled", d)
	var text_col := INK if c.get_luminance() > 0.72 else Color.WHITE
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, text_col)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.8))
	if text_col == Color.WHITE:
		b.add_theme_constant_override("outline_size", 6)
		b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))


static func panel(margin := 12, bg := Color(1, 1, 1, 0.88)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, 22, margin))
	return p


## Full-screen title bar used by the menu-type screens: [Back] Title ........ [stars]
static func header(title: String, on_back: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	var back := color_button("Back", Color("#64748b"), Vector2(130, 64))
	back.pressed.connect(on_back)
	h.add_child(back)
	var t := label(title, 44, Color.WHITE, 10)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var stars := StarRow.new(1, 34.0, 1)
	h.add_child(stars)
	var count := label(str(Game.total_stars()), 36, Color.WHITE, 8)
	h.add_child(count)
	return h


static func world_color(name: String) -> Color:
	return Parts.color(name)
