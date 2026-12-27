extends Control

var game
var field := LineEdit.new()
var status: Label
var start := Vector2.ZERO
var dragging := false
var touch := -1
var opening: Tween

func setup(host, heading: Label):
	game = host
	name = "Redeem"
	hide()
	custom_minimum_size = Vector2(480, 106)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	heading.mouse_filter = Control.MOUSE_FILTER_STOP
	heading.gui_input.connect(gesture)
	var ui = game.ui
	var panel := Panel.new()
	ui.anchored(panel,self,0,0,1,0,0,0,0,68)
	var glass: StyleBoxFlat = ui.slab(Color("#22323bd9"), Color("#aec7ce6b"), 1)
	glass.set_corner_radius_all(19)
	glass.shadow_color = Color("#0000006b")
	glass.shadow_size = 10
	glass.shadow_offset = Vector2(0,5)
	panel.add_theme_stylebox_override("panel",glass)
	var shine := ColorRect.new()
	shine.color = Color("#e9fafb52")
	ui.anchored(shine,panel,0,0,1,0,22,1,-22,2)

	ui.anchored(field,panel,0,0,1,1,10,10,-155,-10)
	field.placeholder_text = "Enter a code"
	field.add_theme_font_override("font",ui.mono)
	field.add_theme_font_size_override("font_size",19)
	field.add_theme_color_override("font_color",ui.PALE)
	field.add_theme_color_override("font_placeholder_color",Color("#a8b9c1"))
	field.add_theme_color_override("caret_color",ui.GOLD)
	for state in ["normal","focus"]:
		var frame: StyleBoxFlat = ui.slab(Color("#081218bb"),Color("#d8b7799c") if state == "focus" else Color("#97b7c234"),1,10)
		frame.set_corner_radius_all(11)
		field.add_theme_stylebox_override(state,frame)
	field.text_changed.connect(edited)
	field.text_submitted.connect(submit)
	var apply: Button = ui.button(panel,"Redeem",func(): submit(field.text),true)
	game.shape_mode_button(apply,12,12)
	apply.alignment = HORIZONTAL_ALIGNMENT_CENTER
	apply.position = Vector2(335,10)
	apply.size = Vector2(94,48)
	var close: Button = ui.button(panel,"×",dismiss)
	close.tooltip_text = "Close  (Esc)"
	close.alignment = HORIZONTAL_ALIGNMENT_CENTER
	close.add_theme_font_size_override("font_size",24)
	for state in ["normal","hover","pressed","focus"]:
		var frame: StyleBoxFlat = ui.slab(Color.TRANSPARENT if state == "normal" else Color("#ffffff18"))
		frame.set_corner_radius_all(14)
		close.add_theme_stylebox_override(state,frame)
	close.size = Vector2(36,38)
	close.position = Vector2(435,15)
	status = ui.text("",17,ui.PALE,ui.normal)
	ui.anchored(status,self,0,0,1,1,9,76,0,0)

func gesture(event: InputEvent):
	var pressed: bool
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if touch != -1: return
		pressed = event.pressed
	elif event is InputEventScreenTouch:
		if touch != -1 and touch != event.index: return
		pressed = event.pressed
		touch = event.index if pressed else -1
	else: return
	if pressed:
		start = event.position
		dragging = true
	elif dragging:
		dragging = false
		var travel: Vector2 = event.position - start
		if travel.x >= 110. and absf(travel.y) < 80. and not event.canceled:
			reveal()

func reveal():
	if not visible:
		show()
		modulate.a = 0.
		if opening: opening.kill()
		opening = create_tween()
		opening.tween_property(self,"modulate:a",1.,.18)
	field.grab_focus()
	field.select_all()

func dismiss():
	field.clear()
	status.text = ""
	hide()

func edited(value: String):
	status.text = ""
	if game.armoury.clean_code(value).length() == 12: submit(value)

func submit(value: String):
	if value.strip_edges().is_empty(): return
	var result: Dictionary = game.armoury.redeem(value,game.save_stats)
	if result.ok:
		field.clear()
		var wallet: Button = game.ui.layer.get_node("Wallet")
		wallet.text = str(game.armoury.balance)
		wallet.size.x = wallet.get_combined_minimum_size().x
		wallet.position.x = game.size.x - wallet.size.x - 38.
		var unlocked: bool = game.armoury.outfit_levels.count(0) < game.COSTUME_NAMES.size()-1
		game.outfit_next.visible = unlocked
		game.outfit_prev.visible = unlocked
	field.grab_focus()
	if not result.ok: field.select_all()
	status.add_theme_color_override("font_color",Color("#92e4c6") if result.ok else Color("#ffb49e"))
	status.text = result.message
