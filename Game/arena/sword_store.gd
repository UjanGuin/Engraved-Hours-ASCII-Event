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
var sheet: Control
var cards: Array[Button] = []
var buy: Button
var equip: Button
var warning: Label

static func add_wallet(host):
	var value := str(host.armoury.balance)
	var wallet: Button = host.ui.button(host.ui.layer,value,host.open_store)
	wallet.name = "Wallet"
	wallet.tooltip_text = "Sword shop"
	wallet.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wallet.add_theme_font_size_override("font_size",24)
	wallet.add_theme_color_override("font_color",GOLD)
	wallet.size = Vector2(75.+value.length()*14.,54.)
	wallet.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	wallet.position = Vector2(host.size.x-wallet.size.x-38.,29.)
	host.shape_mode_button(wallet,27,27)
	wallet.draw.connect(Art.coin.bind(wallet,Vector2(27.,27.),14.))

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

func label(parent: Control, text: String, rect: Rect2, px: int, color: Color, font: Font, alignment := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var item: Label = game.ui.text(text,px,color,font)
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
	button(sheet,Rect2(0,0,116,44),"‹ Back",game.title_screen)
	sheet.draw.connect(Art.coin.bind(sheet,Vector2(1230.-str(inventory.balance).length()*15.,22.),14.))
	label(sheet,str(inventory.balance),Rect2(1000,0,260,44),24,GOLD,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	label(sheet,"Armoury",Rect2(0,61,700,72),56,PAPER,ui.serif)
	label(sheet,"Unspent coins from each run are saved here.",Rect2(2,136,745,34),20,MUTED,ui.normal)
	for i in A.NAMES.size(): make_card(i)
	details()

func make_card(i: int):
	var lvl: int = inventory.levels[i]
	var tint: Color = A.COLORS[i]
	var rect := Rect2((i%3)*256,198+floori(i/3.)*284,238,264)
	var card := button(sheet,rect,"",select_sword.bind(i))
	cards.append(card)
	card.tooltip_text = A.NAMES[i]
	var active := i == selected
	var bg := INK.lerp(tint,.09 if active else .027)
	card.add_theme_stylebox_override("normal",box(bg,GOLD if active else LINE,22,2 if active else 1))
	card.add_theme_stylebox_override("hover",box(bg.lightened(.05),GOLD if active else tint,22,2))
	card.add_theme_stylebox_override("focus",box(Color.TRANSPARENT,PAPER,22,1))
	card.add_theme_stylebox_override("pressed",box(bg.lightened(.10),PAPER,22,2))
	art(card,i,Rect2(11,12,216,158))
	label(card,A.NAMES[i],Rect2(0,167,238,36),25,PAPER,game.ui.serif,HORIZONTAL_ALIGNMENT_CENTER)
	if lvl == 0:
		var cost := str(inventory.price(i))
		var coin_x: float = 110.-game.ui.mono.get_string_size(cost,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x*.5
		card.draw.connect(Art.coin.bind(card,Vector2(coin_x,229),10.))
		label(card,cost,Rect2(coin_x+18.,211,100,36),19,GOLD,game.ui.mono)
	else:
		var status := "Equipped" if inventory.equipped == i else "Owned"
		label(card,"%s · Lv %d" % [status,lvl],Rect2(0,211,238,36),17,GOLD if inventory.equipped == i else MUTED,game.ui.mono,HORIZONTAL_ALIGNMENT_CENTER)

func details():
	var ui = game.ui
	var panel := Panel.new()
	panel.position = Vector2(794,80)
	panel.size = Vector2(466,666)
	panel.add_theme_stylebox_override("panel",box(Color("#10171d"),LINE,26))
	sheet.add_child(panel)
	var lvl: int = inventory.levels[selected]
	var tint: Color = A.COLORS[selected]
	art(panel,selected,Rect2(20,8,426,300),true)
	label(panel,A.NAMES[selected],Rect2(32,312,402,55),40,PAPER,ui.serif)
	var current := maxi(1,lvl)
	var level_text := "Level %d / 3" % current if lvl else "Level 1 preview"
	label(panel,level_text,Rect2(34,370,396,28),17,tint,ui.mono)
	var desc := label(panel,inventory.description(selected,current),Rect2(34,404,395,65),21,PAPER,ui.normal)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size = Vector2(395,65)
	var next := "Fully upgraded"
	if lvl < A.MAX_LEVEL:
		var values: Array = A.POWERS[selected]
		var units := ["s","%","s"," HP"," damage"," kills"]
		next = "Lv %d  %s%s   →   Lv %d  %s%s" % [current,values[current-1],units[selected],current+1,values[current],units[selected]]
	label(panel,next,Rect2(34,480,398,36),18,MUTED,ui.mono)
	var cost := inventory.price(selected)
	warning = label(panel,"",Rect2(34,530,396,38),17,MUTED,ui.normal)
	if cost > inventory.balance: warning.text = "Earn %d more coins" % (cost-inventory.balance)
	if lvl > 0:
		var active := inventory.equipped == selected
		equip = button(panel,Rect2(32,578,402 if cost==0 else 148,56),"Equipped" if active else "Equip",purchase.bind(false),not active)
		equip.disabled = active
	if cost > 0:
		var rect := Rect2(194,578,240,56) if lvl else Rect2(32,578,402,56)
		var action := "Upgrade" if lvl else "Buy"
		var text := action + "    " + str(cost)
		buy = button(panel,rect,text,purchase.bind(true),lvl==0 or inventory.equipped==selected)
		buy.disabled = inventory.balance < cost
		var action_width: float = ui.mono.get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
		var amount_width: float = ui.mono.get_string_size(str(cost),HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
		var at := rect.size*.5 + Vector2((action_width-amount_width)*.5,0)
		buy.draw.connect(Art.coin.bind(buy,at,10.))

func select_sword(i: int):
	if selected == i: return
	selected = i
	game.audio.play("paper")
	render()
	cards[i].grab_focus()

func purchase(upgrade: bool):
	if not inventory.transact(selected,upgrade,game.save_stats):
		warning.text = "Could not save. Your coins are safe."
		return
	game.skin.apply(inventory)
	game.audio.play("found" if upgrade else "bell")
	render()
	cards[selected].grab_focus()
