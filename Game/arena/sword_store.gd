extends Control

const A = preload("res://arena/armoury.gd")
const Art = preload("res://arena/sword_art.gd")
const GOLD := Color("#ebc27c")
const PAPER := Color("#f1ebdc")
const MUTED := Color("#a1b0b2")
const INK := Color("#101619")
const LINE := Color("#384043")
const CONTENT := Vector2(1260,764)
var game
var inventory: A
var selected := 0
const O = preload("res://arena/outfits.gd")
const VIEWS = preload("res://arena/outfit_views.png")
enum { SWORDS, SHIELDS, OUTFITS }
var tab := SWORDS
var shields: bool:
	get: return tab == SHIELDS
var sheet: Control
var cards: Array[Button] = []
var buy: Button
var equip: Button
var warning: Label

static func add_wallet(host):
	var value := str(host.armoury.balance)
	var wallet: Button = host.ui.button(host.ui.layer,value,host.open_store)
	wallet.name = "Wallet"
	wallet.tooltip_text = "Armoury"
	wallet.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wallet.add_theme_font_size_override("font_size",18)
	wallet.add_theme_color_override("font_color",GOLD)
	host.shape_mode_button(wallet,20,20)
	for state in ["normal","hover","pressed"]:
		var style := wallet.get_theme_stylebox(state)
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		style.content_margin_left = 39
	wallet.size = Vector2(wallet.get_combined_minimum_size().x,40.)
	wallet.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	wallet.position = Vector2(host.size.x-wallet.size.x-38.,29.)
	wallet.draw.connect(Art.coin.bind(wallet,Vector2(20.,wallet.size.y*.5),10.))

func _ready():
	inventory = game.armoury
	selected = inventory.equipped
	resized.connect(layout)
	render()

func layout():
	if sheet:
		var scale_factor := minf(1.,minf(size.x/(CONTENT.x+40.),size.y/(CONTENT.y+40.)))
		sheet.scale = Vector2.ONE*scale_factor
		sheet.position = ((size-CONTENT*scale_factor)*.5).round()

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("#070b10f4"))

func box(color: Color, edge: Color, radius: int, width := 1) -> StyleBoxFlat:
	var style: StyleBoxFlat = game.ui.slab(color,edge,width)
	style.set_corner_radius_all(radius)
	return style

func label(parent: Control, text: String, rect: Rect2, px: int, color: Color, font: Font, alignment := HORIZONTAL_ALIGNMENT_LEFT, wrap := false) -> Label:
	var item: Label = game.ui.text(text,px,color,font,wrap)
	item.position = rect.position
	item.size = rect.size
	item.horizontal_alignment = alignment
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(item)
	return item

func button(parent: Control, rect: Rect2, text: String, action: Callable, primary := false) -> Button:
	var b: Button = game.ui.button(parent,text,action,primary)
	b.position = rect.position
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("font_size",19)
	b.add_theme_stylebox_override("normal",box(GOLD if primary else Color("#1d272a"),GOLD if primary else LINE,14))
	b.add_theme_stylebox_override("hover",box(Color("#ffda98") if primary else Color("#303c40"),GOLD,14))
	b.add_theme_stylebox_override("pressed",box(Color("#c59454"),GOLD,14))
	b.add_theme_stylebox_override("disabled",box(Color("#1b2326"),LINE,14))
	b.add_theme_color_override("font_disabled_color",MUTED)
	b.add_theme_stylebox_override("focus",box(Color.TRANSPARENT,PAPER,14,2))
	b.size = rect.size
	return b

func art(parent: Control, index: int, rect: Rect2, large := false):
	if tab == OUTFITS:
		var portrait := Control.new()
		portrait.position = rect.position
		portrait.size = rect.size
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(portrait)
		portrait.draw.connect(draw_outfit.bind(portrait,index,large))
		return
	if shields:
		var emblem := Control.new()
		emblem.position = rect.position
		emblem.size = rect.size
		emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(emblem)
		emblem.draw.connect(draw_shield.bind(emblem,index))
		return
	var icon := Art.new()
	icon.index = index
	icon.large = large
	icon.position = rect.position
	icon.size = rect.size
	parent.add_child(icon)

func render():
	if sheet: game.ui.clear_node(sheet)
	cards.clear()
	buy = null
	equip = null
	sheet = Control.new()
	sheet.size = CONTENT
	add_child(sheet)
	layout()
	var ui = game.ui
	var back := button(sheet,Rect2(0,5,84,34),"‹ Back",game.title_screen)
	back.add_theme_font_size_override("font_size",16)
	var amount := str(inventory.balance)
	var amount_width: float = ui.mono.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	sheet.draw.connect(Art.coin.bind(sheet,Vector2(CONTENT.x-amount_width-19.,22.),10.))
	label(sheet,amount,Rect2(1000,0,260,44),18,GOLD,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	label(sheet,"Armoury",Rect2(0,61,700,72),56,PAPER,ui.serif)
	button(sheet,Rect2(0,136,145,44),"Swords",switch_tab.bind(SWORDS),tab == SWORDS)
	button(sheet,Rect2(154,136,145,44),"Shields",switch_tab.bind(SHIELDS),shields)
	button(sheet,Rect2(308,136,145,44),"Outfits",switch_tab.bind(OUTFITS),tab == OUTFITS)
	if shields:
		button(sheet,Rect2(462,136,282,44),"Use standard shield",standard_shield).disabled = inventory.shield_equipped == -1
	for i in names().size(): make_card(i)
	details()

func make_card(i: int):
	var lvl: int = levels()[i]
	var tint: Color = colors()[i]
	var rect := Rect2((i%3)*256,198+floori(i/3.)*284,238,264)
	var card := button(sheet,rect,"",select_sword.bind(i))
	cards.append(card)
	card.tooltip_text = names()[i]
	var active := i == selected
	var bg := INK.lerp(tint,.09 if active else .027)
	card.add_theme_stylebox_override("normal",box(bg,GOLD if active else LINE,22,2 if active else 1))
	card.add_theme_stylebox_override("hover",box(bg.lightened(.05),GOLD if active else tint,22,2))
	card.add_theme_stylebox_override("focus",box(Color.TRANSPARENT,PAPER,22,1))
	card.add_theme_stylebox_override("pressed",box(bg.lightened(.10),PAPER,22,2))
	art(card,i,Rect2(11,12,216,158))
	label(card,names()[i],Rect2(0,167,238,36),25,PAPER,game.ui.serif,HORIZONTAL_ALIGNMENT_CENTER)
	if lvl == 0:
		var cost := str(price(i))
		var coin_x: float = 116.-game.ui.mono.get_string_size(cost,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x*.5
		card.draw.connect(Art.coin.bind(card,Vector2(coin_x,229),8.))
		label(card,cost,Rect2(coin_x+14.,211,100,36),16,GOLD,game.ui.mono)
	else:
		var status := "Equipped" if equipped() == i else "Owned"
		label(card,"%s · Lv %d" % [status,lvl],Rect2(0,211,238,36),17,GOLD if equipped() == i else MUTED,game.ui.mono,HORIZONTAL_ALIGNMENT_CENTER)

func details():
	var ui = game.ui
	var panel := Panel.new()
	panel.position = Vector2(794,80)
	panel.size = Vector2(466,666)
	panel.add_theme_stylebox_override("panel",box(Color("#10171d"),LINE,26))
	sheet.add_child(panel)
	var lvl: int = levels()[selected]
	var tint: Color = colors()[selected]
	art(panel,selected,Rect2(20,8,426,300),true)
	label(panel,names()[selected],Rect2(32,312,402,55),40,PAPER,ui.serif)
	var current := maxi(1,lvl)
	var level_text := "Level %d / 3" % current if lvl else "Level 1 preview"
	label(panel,level_text,Rect2(34,370,396,28),17,tint,ui.mono)
	label(panel,description(selected,current),Rect2(34,404,panel.size.x-68,65),19,PAPER,ui.normal,HORIZONTAL_ALIGNMENT_LEFT,true)
	var next := "Fully upgraded"
	if lvl < A.MAX_LEVEL:
		var values: Array = A.SHIELD_POWERS[selected] if shields else A.POWERS[selected]
		var units := ["s","s","%","s","°","s"] if shields else ["s","%","s"," HP"," damage","%"]
		if tab == OUTFITS:
			values = O.POWERS[selected]
			units = ["%","%","s","%","s","s"]
		next = "Lv %d  %s%s   →   Lv %d  %s%s" % [current,values[current-1],units[selected],current+1,values[current],units[selected]]
		if tab == OUTFITS and selected == O.VEIL:
			next = "%ds / %d HP   →   %ds / %d HP" % [values[current-1],O.VEIL_START_HP[current-1],values[current],O.VEIL_START_HP[current]]
	if shields and selected == 5:
		for slot in 2:
			var picker := OptionButton.new()
			picker.position = Vector2(34+slot*202,480)
			picker.size = Vector2(194,36)
			if slot == 1: picker.add_item("None",99)
			var types := ["Light","Medium","Heavy","Shadow Scout","Twin Blade","Iron Guard","Hunter","Fallen Knight","Healer"]
			for kind in types.size(): picker.add_item(types[kind],kind)
			for idx in picker.item_count:
				if picker.get_item_id(idx) == inventory.shield_targets[slot] or (picker.get_item_id(idx)==99 and inventory.shield_targets[slot]==-1): picker.select(idx)
			picker.item_selected.connect(change_target.bind(picker,slot))
			panel.add_child(picker)
	else:
		label(panel,next,Rect2(34,480,398,36),18,MUTED,ui.mono)
	var cost := price(selected)
	warning = label(panel,"",Rect2(34,530,396,38),17,MUTED,ui.normal)
	if cost > inventory.balance: warning.text = "Earn %d more coins" % (cost-inventory.balance)
	if lvl > 0:
		var active := equipped() == selected
		equip = button(panel,Rect2(32,578,402 if cost==0 else 148,56),"Equipped" if active else "Equip",purchase.bind(false),not active)
		equip.disabled = active
	if cost > 0:
		var rect := Rect2(194,578,240,56) if lvl else Rect2(32,578,402,56)
		var action := "Upgrade" if lvl else "Buy"
		var text := action + "    " + str(cost)
		buy = button(panel,rect,text,purchase.bind(true),lvl==0 or equipped()==selected)
		buy.disabled = inventory.balance < cost
		buy.add_theme_font_size_override("font_size",17)
		var action_width: float = ui.mono.get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		var amount_width: float = ui.mono.get_string_size(str(cost),HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		var at := rect.size*.5 + Vector2((action_width-amount_width)*.5,0)
		buy.draw.connect(Art.coin.bind(buy,at,8.))

func select_sword(i: int):
	if selected == i: return
	selected = i
	game.audio.play("paper")
	render()
	cards[i].grab_focus()

func purchase(upgrade: bool):
	var success := false
	match tab:
		OUTFITS: success = inventory.outfit_transact(selected,upgrade,game.save_stats)
		SHIELDS: success = inventory.shield_transact(selected,upgrade,game.save_stats)
		SWORDS: success = inventory.transact(selected,upgrade,game.save_stats)
	if not success:
		warning.text = "Could not save. Your coins are safe."
		return
	if tab == OUTFITS: game.apply_costume(inventory.outfit_equipped)
	else: game.skin.apply(inventory)
	game.audio.play("found" if upgrade else "bell")
	render()
	cards[selected].grab_focus()

func levels() -> Array:
	if tab == OUTFITS: return inventory.outfit_levels
	return inventory.shield_levels if shields else inventory.levels

func names() -> Array:
	if tab == OUTFITS: return O.NAMES
	return A.SHIELD_NAMES if shields else A.NAMES

func colors() -> Array:
	if tab == OUTFITS: return O.COLORS
	return A.SHIELD_COLORS if shields else A.COLORS

func equipped() -> int:
	if tab == OUTFITS: return inventory.outfit_equipped
	return inventory.shield_equipped if shields else inventory.equipped

func price(index: int) -> int:
	if tab == OUTFITS: return inventory.outfit_price(index)
	return inventory.shield_price(index) if shields else inventory.price(index)

func description(index: int, rank: int) -> String:
	if tab == OUTFITS and index == O.VEIL: return O.TEXT[index] % [O.POWERS[index][rank-1],O.VEIL_START_HP[rank-1]]
	if tab == OUTFITS and index == O.SCOUT and rank == 1: return "Standard sword knockback. Upgrade to push enemies farther."
	if tab == OUTFITS: return O.TEXT[index] % O.POWERS[index][rank-1]
	return A.SHIELD_TEXT[index] % str(A.SHIELD_POWERS[index][rank-1]) if shields else inventory.description(index,rank)

func draw_outfit(canvas: Control, index: int, large: bool):
	# A full front and back view in details, a closer portrait on the card.
	var tint := Color(2.1,2.1,2.1)
	if large:
		for side in 2:
			canvas.draw_texture_rect_region(VIEWS,Rect2(33+side*180,1,180,298),Rect2(index*300,side*540,300,497),tint)
	else:
		canvas.draw_texture_rect_region(VIEWS,Rect2(8,0,200,148),Rect2(index*300,12,300,222),tint)

func switch_tab(value: int):
	tab = value
	selected = maxi(0,equipped())
	render()

func standard_shield():
	if inventory.shield_transact(-1,false,game.save_stats): render()

func change_target(idx: int, picker: OptionButton, slot: int):
	var old := inventory.shield_targets.duplicate()
	var kind := picker.get_item_id(idx)
	if kind == 99: kind = -1
	if kind != -1 and kind == old[1-slot]:
		inventory.shield_targets[1-slot] = -1 if slot == 0 else old[1]
	inventory.shield_targets[slot] = kind
	if not game.save_stats(): inventory.shield_targets = old
	render()

func draw_shield(canvas: Control, index: int):
	var c: Color = A.SHIELD_COLORS[index]
	var center := canvas.size * .5
	var r := minf(canvas.size.x,canvas.size.y)*.42
	var outline := PackedVector2Array([Vector2(-.74,-.9),Vector2(.74,-.9),Vector2(.68,.25),Vector2(0,.95),Vector2(-.68,.25),Vector2(-.74,-.9)])
	for i in outline.size(): outline[i] = center + outline[i]*r
	canvas.draw_colored_polygon(outline,c.darkened(.75))
	canvas.draw_polyline(outline,c,2.,true)
	var font: Font = game.ui.mono
	for y in range(-4,5):
		var count := 5 if y < 2 else 5-y
		var glyphs := ["+","x","=","|",":","/"]
		for x in range(-count,count+1):
			var at := center+Vector2(x*r*.12,y*r*.15)
			canvas.draw_string(font,at,glyphs[(absi(x)+absi(y)+index)%6],HORIZONTAL_ALIGNMENT_LEFT,-1,14,c.darkened(.12))
	var marks := ["X","+","<>","O","II","<>"]
	canvas.draw_string(font,center+Vector2(-r*.21,r*.23),marks[index],HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(r*.55),c)
