extends Control

const GOLD = Color("#d8b779")
const PALE = Color("#efeadc")
const MUTE = Color("#a6afa9")
const LINE = Color("#48504c")
const PANEL = Color("#141b1df8")
var serif:= SystemFont.new()
var mono:= SystemFont.new()
var normal:= SystemFont.new()
var layer: Control
var hud: Control
var popup: Control
var first_button: Button

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	serif.font_names = PackedStringArray(["Georgia", "Times New Roman"])
	mono.font_names = PackedStringArray(["Consolas", "Courier New"])
	normal.font_names = PackedStringArray(["Segoe UI", "Arial"])
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func slab(bg: Color, border:= Color.TRANSPARENT, edge:= 0, pad:= 0) -> StyleBoxFlat:
	var s:= StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(edge)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: s.set_content_margin(side, pad)
	return s

func stretch(node: Control, parent: Node):
	parent.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func text(value: String, size: int, color: Color, font: Font = null, wrap:= false) -> Label:
	var l:= Label.new()
	l.text = value
	l.add_theme_font_override("font", normal if font == null else font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func vbox(parent: Node, gap: int) -> VBoxContainer:
	var b:= VBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	parent.add_child(b)
	return b

func line(parent: Node):
	var rule:= ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)

func button(parent: Node, title: String, action: Callable, primary:= false) -> Button:
	var b:= Button.new()
	b.text = title
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", mono)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_stylebox_override("normal", slab(GOLD if primary else Color("#20292a"), GOLD if primary else LINE, 1, 13))
	b.add_theme_stylebox_override("hover", slab(Color("#ebce96") if primary else Color("#37413c"), GOLD, 1, 13))
	b.add_theme_stylebox_override("pressed", slab(Color("#bd9c63"), GOLD, 1, 13))
	var focus:= slab(Color.TRANSPARENT, GOLD, 2)
	b.add_theme_stylebox_override("focus", focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, Color("#172021") if primary else PALE)
	parent.add_child(b)
	b.pressed.connect(action)
	return b

func clear_node(node: Node):
	if is_instance_valid(node):
		node.get_parent().remove_child(node)
		node.queue_free()

func clear_screen():
	clear_node(layer)
	clear_node(hud)
	clear_node(popup)
	layer = null
	hud = null
	popup = null
	first_button = null

func anchored(node: Control, parent: Control, ax: float, ay: float, bx: float, by: float, left: float, top: float, right: float, bottom: float):
	parent.add_child(node)
	node.anchor_left = ax
	node.anchor_top = ay
	node.anchor_right = bx
	node.anchor_bottom = by
	node.offset_left = left
	node.offset_top = top
	node.offset_right = right
	node.offset_bottom = bottom

func gradient(parent: Control, from: Color, to: Color, horizontal: bool):
	var rect:= TextureRect.new()
	var grad:= Gradient.new()
	grad.colors = PackedColorArray([from, to])
	var tex:= GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2.ZERO
	tex.fill_to = Vector2.RIGHT if horizontal else Vector2.DOWN
	rect.texture = tex
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch(rect, parent)

func close_popup():
	clear_node(popup)
	popup = null
	first_button = null

func page(kicker: String, title: String, copy: String, actions: Array, closing: Callable = Callable()):
	close_popup()
	popup = ColorRect.new()
	popup.color = Color("#080d11c9")
	stretch(popup, self)
	var panel:= PanelContainer.new()
	panel.add_theme_stylebox_override("panel", slab(PANEL, GOLD, 1, 0))
	anchored(panel, popup, 0.5, 0.5, 0.5, 0.5, -368, -329, 368, 329)
	var margins:= MarginContainer.new()
	for edge in ["margin_left", "margin_right", "margin_top", "margin_bottom"]: margins.add_theme_constant_override(edge, 30)
	panel.add_child(margins)
	var stack:= vbox(margins, 10)
	stack.add_child(text(kicker, 15, GOLD, mono))
	stack.add_child(text(title, 41, PALE, serif, true))
	line(stack)
	var scroll:= ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	var inner:= vbox(scroll, 12)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var body:= text(copy, 21, PALE, normal, true)
	body.add_theme_constant_override("line_spacing", 4)
	inner.add_child(body)
	for item in actions:
		var b:= button(inner, item[0], item[1], item.size() > 2 and item[2])
		if first_button == null: first_button = b
	if closing.is_valid():
		line(stack)
		button(stack, "←  Return", closing)
	scroll.scroll_vertical = 0
