extends RefCounted

const MINT := Color("96f1cf")
const WHITE := Color("f2f7f4")
const SUB := Color("bed1d4")
const GOLD := Color("ffd28e")
const INK := Color("091923")
var theme := Theme.new()

func box(color: Color, edge := Color.TRANSPARENT, radius := 8) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.border_color = edge
	b.set_border_width_all(1)
	b.set_corner_radius_all(radius)
	b.content_margin_left = 16
	b.content_margin_right = 16
	b.content_margin_top = 7
	b.content_margin_bottom = 7
	return b

func configure(percent: int) -> void:
	theme.default_font_size = roundi(17.0 * percent/100)
	theme.set_color("font_color","Label",WHITE)
	theme.set_color("font_color","Button",WHITE)
	theme.set_color("font_disabled_color","Button",Color("b0bfc3"))
	theme.set_color("font_color","LineEdit",WHITE)
	for type in ["Button","LineEdit"]:
		theme.set_stylebox("normal",type,box(Color("122c37f5"),Color("41616b")))
		theme.set_stylebox("hover",type,box(Color("24515a"),MINT))
		theme.set_stylebox("pressed",type,box(Color("32645f"),MINT))
		theme.set_stylebox("disabled",type,box(Color("0c202bc7"),Color("304750")))
		var focus := box(Color.TRANSPARENT,GOLD)
		focus.set_border_width_all(3)
		theme.set_stylebox("focus",type,focus)

func row(parent: Node, gap := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation",gap)
	parent.add_child(h)
	return h

func column(parent: Node, gap := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",gap)
	parent.add_child(v)
	return v

func label(parent: Node, text: String, color := WHITE, pixels := 0, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color",color)
	if pixels:
		l.add_theme_font_size_override("font_size",pixels)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l

func button(parent: Node, text: String, action: Callable, primary := false) -> Button:
	var b := make_button(parent,text,primary)
	b.disabled = not action.is_valid()
	if not b.disabled:
		b.pressed.connect(action)
	else:
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	return b

func make_button(parent: Node, text: String, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 44
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if primary:
		for state in ["normal","hover","pressed"]:
			b.add_theme_stylebox_override(state, box(MINT if state == "normal" else Color("c0ffe8")))
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
			b.add_theme_color_override(state,INK)
	parent.add_child(b)
	return b

func field(parent: Node, value: String, changed: Callable) -> LineEdit:
	var edit := LineEdit.new()
	edit.text = value
	edit.custom_minimum_size = Vector2(108,44)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text_changed.connect(changed)
	parent.add_child(edit)
	return edit

func pair(parent: Node, title: String) -> HBoxContainer:
	var h := row(parent)
	label(h,title,SUB)
	return h

func cycle(parent: Node, title: String, items: Array, index: int, change: Callable) -> Button:
	var h := pair(parent,title)
	var b := make_button(h,items[index] + "   ›")
	b.set_meta("index",index)
	b.custom_minimum_size.x = 260
	b.pressed.connect(func():
		var n := (int(b.get_meta("index"))+1)%items.size()
		b.set_meta("index",n)
		b.text = items[n] + "   ›"
		change.call(n))
	return b

func panel(parent: Node, width: int, height: int) -> VBoxContainer:
	var panel_box := PanelContainer.new()
	panel_box.custom_minimum_size = Vector2(width,height)
	panel_box.add_theme_stylebox_override("panel",box(Color("081923fa"),Color("35525b"),16))
	parent.add_child(panel_box)
	var padding := MarginContainer.new()
	for side in ["top","bottom","left","right"]:
		padding.add_theme_constant_override("margin_"+side,12)
	panel_box.add_child(padding)
	return column(padding,12)

func scroll(parent: Node) -> VBoxContainer:
	var view := ScrollContainer.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	view.follow_focus = true
	parent.add_child(view)
	var v := column(view)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v
