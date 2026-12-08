extends Control
var game
var mono:= SystemFont.new()
var serif:= SystemFont.new()
const WHITE = Color("#ebe8df")
const MUTED = Color("#9b9d9b")
const GOLD = Color("#ebbc77")
const RED = Color("#e18970")
const MINT = Color("#83d8be")
const BLACK = Color("#06090bea")

func _ready():
	mono.font_names = PackedStringArray(["Consolas", "Courier New"])
	serif.font_names = PackedStringArray(["Georgia", "Times New Roman"])
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func words(where: Vector2, value: String, px: int, color: Color, font: Font = null):
	draw_string(mono if font == null else font, where, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func bar(at: Vector2, width: float, ratio: float, color: Color, height:= 5.0):
	draw_rect(Rect2(at, Vector2(width, height)), Color("#363432"))
	draw_rect(Rect2(at, Vector2(width * clampf(ratio, 0.0, 1.0), height)), color)

func _draw():
	if game == null: return
	if game.mode == "ending":
		story_caption()
		return
	if game.mode != "run": return
	for drop in game.effects.drops:
		var spot:Vector2=game.screen_pos(drop.node.position)
		var r:=maxf(1.5,3.8*float(drop.life)/.43)
		draw_colored_polygon(PackedVector2Array([spot+Vector2(0,-r*1.6),spot+Vector2(r,0),spot+Vector2(0,r),spot+Vector2(-r,0)]),Color("#bf3439"))
	for spark in game.effects.sparks:
		var spot: Vector2 = game.screen_pos(spark.at)
		var fade: float = spark.life / .18
		for i in 8:
			var ray := Vector2.from_angle(i * TAU / 8.0 + .28)
			var reach := 5.0 + (1.0 - fade) * 21.0
			draw_line(spot + ray * reach * .38, spot + ray * reach, Color(1.0, .83, .53, fade), 2.0, true)
	draw_rect(Rect2(24, 24, 270, 93), BLACK)
	words(Vector2(42, 50), "POWER", 15, MUTED)
	words(Vector2(42, 81), "%d / %d" % [ceili(game.power), game.maximum], 26, WHITE)
	bar(Vector2(42, 94), 232, game.power / game.maximum, GOLD)
	var x:= size.x - 255.0
	draw_rect(Rect2(x - 18, 24, 232, 93), BLACK)
	words(Vector2(x, 54), "SCORE", 15, MUTED)
	words(Vector2(x + 87, 56), str(game.score), 26, WHITE)
	words(Vector2(x, 89), "COINS", 15, GOLD)
	words(Vector2(x + 87, 91), str(game.coins), 25, GOLD)
	words(Vector2(x, 143), "%d kills" % game.kills, 16, MUTED)
	if game.shield > 0:
		var name := "FRONT SHIELD" if game.hard_mode else "SHIELD"
		words(Vector2(41, 147), "%s  %ds  ·  %d hits  ·  %d stored" % [name, ceili(game.shield_left), game.shield, game.stored_shields], 18, Color("#a4dcf8") if game.hard_mode else MINT)
	elif game.stored_shields > 0:
		words(Vector2(41, 147), "SHIELDS  %d stored  ·  Right-click" % game.stored_shields, 18, MINT)
	for f in game.foes:
		if f.role == "king" or (f.role == "guard" and not game.story.guards_awake): continue
		var p: Vector2 = game.screen_pos(f.body.position + Vector3.UP * (2.63 * f.body.scale.y))
		if Rect2(40, 130, size.x - 80, size.y - 230).has_point(p):
			words(p + Vector2(-20, -6), str(ceili(f.power)), 15, RED if f.windup else MUTED)
			bar(p + Vector2(-19, 0), 38, f.power / f.maximum, RED if f.windup else Color("#997060"), 3.0)
		else:
			var center:= size * 0.5
			var dir: Vector2 = (p - center).normalized()
			var bounds:= Vector2(size.x * 0.5 - 38, size.y * 0.5 - 145)
			var t:= minf(bounds.x / maxf(absf(dir.x), 0.001), bounds.y / maxf(absf(dir.y), 0.001))
			var tip:= center + dir * t
			var side:= Vector2( - dir.y, dir.x) * 4.0
			draw_colored_polygon(PackedVector2Array([tip, tip - dir * 10.0 + side, tip - dir * 10.0 - side]), RED)
	for pickup in game.shops:
		if not pickup.visible: continue
		var p: Vector2 = game.screen_pos(pickup.position + Vector3.UP * 1.47)
		if Rect2(48, 125, size.x - 96, size.y - 220).has_point(p):
			words(p + Vector2(-51, 0), "SHIELD · 6", 15, MINT)
	if game.pistol.owned:
		var weapon:= "PISTOL  %d rounds" % game.pistol.ammo if game.pistol.equipped else "SWORD"
		words(Vector2(42, 205), weapon + "  ·  P to switch", 17, GOLD)
	elif game.pistol.stall.visible:
		var p: Vector2 = game.screen_pos(game.pistol.stall.position + Vector3.UP * 1.15)
		if Rect2(48, 125, size.x - 96, size.y - 220).has_point(p):
			words(p + Vector2(-52, 0), "PISTOL · 25", 15, GOLD)
	if game.pistol.ammo_crate.visible:
		var p: Vector2 = game.screen_pos(game.pistol.ammo_crate.position + Vector3.UP * 0.85)
		if Rect2(70, 125, size.x - 140, size.y - 220).has_point(p):
			words(p + Vector2(-66, 0), "10 ROUNDS · 6", 15, GOLD)
	if game.knives.owned:
		words(Vector2(42, 260), "KNIVES  %d  ·  Q to throw" % game.knives.count, 17, GOLD)
	elif game.knives.stall.visible:
		var p: Vector2 = game.screen_pos(game.knives.stall.position + Vector3.UP)
		if Rect2(70, 125, size.x - 140, size.y - 220).has_point(p):
			words(p + Vector2(-56, 0), "3 KNIVES · 30", 15, GOLD)
	if game.hidden_now:
		words(Vector2(42, 178), "HIDDEN  ·  %.1f s" % game.hidden_left, 17, MINT)
	elif game.cooldown_left > 0.0:
		words(Vector2(42, 178), "CAMOUFLAGE   %d s" % ceili(game.cooldown_left), 17, MUTED)
	else:
		words(Vector2(42, 178), "CAMOUFLAGE   Hold G", 17, MINT)
	if game.dash_cooldown>0.:
		words(Vector2(42,232),"DASH   %.1fs"%game.dash_cooldown,16,MUTED)
	if game.notice_time > 0.0 and (not game.story_run or game.story.caption.is_empty()):
		var width:= mono.get_string_size(game.notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var p:= Vector2((size.x - width) * 0.5, size.y - 98)
		draw_rect(Rect2(p - Vector2(12, 21), Vector2(width + 24, 34)), BLACK)
		words(p, game.notice, 19, WHITE)
	words(Vector2(36, size.y - 35), "WASD  Move    Click  Attack    P  Switch    Space  Dash    Right click  Shield    Q  Knife    G  Hide    Esc  Pause", 16, MUTED)
	var looks_left: int = maxi(0, 2 - game.map_looks)
	var map_text := "M  Map · %d look left" % looks_left if looks_left > 0 else "MAP USED"
	var map_width := mono.get_string_size(map_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	words(Vector2(size.x - map_width - 36, size.y - 35), map_text, 16, MUTED if looks_left == 0 else GOLD)
	if game.story_run:
		story_caption()
		story_objective()

func story_caption():
	var caption: String = game.story.caption
	if caption.is_empty(): return
	var width := mono.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var at := Vector2((size.x - width) * .5, size.y - 96)
	draw_rect(Rect2(at - Vector2(21, 27), Vector2(width + 42, 43)), BLACK)
	draw_rect(Rect2(at - Vector2(21, 27), Vector2(3, 43)), GOLD)
	words(at, caption, 21, WHITE)

func story_objective():
	var story = game.story
	if story.king != null:
		var left := size.x * .5 - 158
		draw_rect(Rect2(left - 18, 24, 352, 63), BLACK)
		words(Vector2(left, 51), "DEMON KING", 19, RED)
		bar(Vector2(left, 65), 316, story.king.power / story.king.maximum, RED, 6.0)
		return
	var target: Vector2 = story.DOOR if story.inside else story.GATE
	var here: Vector2 = story.route(game.hero.position + story.origin())
	var delta := target - here
	var label := "PALACE" if not story.inside else "MANSION"
	if delta.length() >= 5:
		var arrows := ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]
		label += "  %s" % arrows[posmod(roundi(atan2(delta.x, delta.y) / (PI / 4.0)), 8)]
	var distance_km: int = story.journey_km(here)
	label += "  ·  %s km" % ("1,000" if distance_km >= 1000 else str(distance_km))
	var width := mono.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var at := Vector2((size.x - width) * .5, 52)
	draw_rect(Rect2(at - Vector2(12, 22), Vector2(width + 24, 32)), BLACK)
	words(at, label, 16, GOLD)
