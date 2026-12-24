extends Control
const Fighter = preload("res://arena/fighter.gd")
var game
var home_hud := preload("res://arena/home_hud.gd").new()
var mono:= SystemFont.new()
var serif:= SystemFont.new()
var light := ColorRect.new()
const Revival = preload("res://arena/perfect_run.gd")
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
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.material = ShaderMaterial.new()
	light.material.shader = preload("res://arena/revival.gdshader")
	light.hide()
	add_child(light)
	light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_dt: float):
	light.visible = game != null and game.mode == "reviving" and game.perfect.revival_time >= game.perfect.LIGHT_AT
	if light.visible:
		var run = game.perfect
		var now: float = run.revival_time
		light.material.set_shader_parameter("elapsed", now - run.LIGHT_AT)
		light.material.set_shader_parameter("rise", smoothstep(run.LIGHT_AT, run.RETURN_AT, now))
		light.material.set_shader_parameter("fade", smoothstep(run.RETURN_AT, run.RESUME_AT, now))

func revival_caption(t: float) -> String:
	if t >= Revival.DEATH_AT and t < Revival.DEATH_AT + Revival.CAPTION_DURATION:
		return "Lini has fallen" if game.home.active and game.home.ally.down() else "You Died!"
	if t >= Revival.ENCOURAGEMENT_AT and t < Revival.RESOLVE_AT: return "I haven't given up yet!"
	if t >= Revival.RESOLVE_AT and t < Revival.LIGHT_AT: return "I can do it!"
	return ""

func revival_alpha(t: float) -> float:
	var start := Revival.DEATH_AT
	var duration := Revival.CAPTION_DURATION
	if t >= Revival.ENCOURAGEMENT_AT:
		start = Revival.ENCOURAGEMENT_AT if t < Revival.RESOLVE_AT else Revival.RESOLVE_AT
		duration = Revival.ENCOURAGEMENT_DURATION
	var age := t - start
	return smoothstep(0., Revival.CAPTION_FADE, minf(age, duration - age))

func draw_revival():
	var t: float = game.perfect.revival_time
	if t >= game.perfect.RETURN_AT: return
	var center := size * .5
	var unit := minf(size.x / 1440., size.y / 900.)
	draw_rect(Rect2(Vector2.ZERO, size), Color(.024, .018, .023, .96 * smoothstep(0., .55, t)))
	var opacity := smoothstep(0., Revival.CAPTION_FADE, minf(t - Revival.DEATH_AT, Revival.LIGHT_AT - t))
	var gold := Color(GOLD, opacity * .83)
	# Keep the hourglass in place while the captions fade in turn.
	for i in 64:
		var phase := fposmod(i * .618 + t * (.065 + .017 * (i % 4)), 1.)
		var x := fposmod(i * .4142 + .025 * sin(t + i), 1.)
		var tint := Color(GOLD, opacity * sin(PI * phase) * .48)
		draw_circle(Vector2(x, 1. - phase) * size, unit * (1. + i % 3 * .4), tint, true, -1., true)
	var seal := center + Vector2.DOWN * 83. * unit
	for side in [-1., 1.]:
		var axis: Vector2 = Vector2.RIGHT * side * unit
		draw_line(seal + axis * 26., seal + axis * (26. + opacity * 172.), gold, 1.5 * unit, true)
		var y: Vector2 = Vector2.DOWN * side * 12. * unit
		draw_polyline(PackedVector2Array([seal, seal + y - axis * 9., seal + y + axis * 9., seal]), gold, 2. * unit, true)
	var caption := revival_caption(t)
	if caption.is_empty(): return
	var first := t < Revival.ENCOURAGEMENT_AT
	var alpha := revival_alpha(t)
	var tint := Color(.94, .54, .44, alpha) if first else Color(WHITE, alpha)
	var baseline := center.y + (20. if first else 0.) * unit
	draw_string(serif, Vector2(0., baseline), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, roundi((114. if first else 58.) * unit), tint)

func words(where: Vector2, value: String, px: int, color: Color, font: Font = null):
	draw_string(mono if font == null else font, where, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func bar(at: Vector2, width: float, ratio: float, color: Color, height:= 5.0):
	draw_rect(Rect2(at, Vector2(width, height)), Color("#363432"))
	draw_rect(Rect2(at, Vector2(width * clampf(ratio, 0.0, 1.0), height)), color)

func draw_glints():
	# Project the recorded arc after the ASCII pass so a thin highlight survives
	# even when it falls between the samples that form a single character.
	var lag := (1.0 - Engine.get_physics_interpolation_fraction()) / Engine.physics_ticks_per_second
	var camera_offset: Vector3 = game.camera.global_position - game.camera.get_global_transform_interpolated().origin
	for id in game.effects.tracks:
		var blade := instance_from_id(id) as Node3D
		if not is_instance_valid(blade) or not blade.is_visible_in_tree(): continue
		var samples: Array = game.effects.tracks[id]
		var path := PackedVector2Array()
		var colors := PackedColorArray()
		for sample in samples:
			var age: float = sample.age - lag
			if age < 0.0: continue
			var fade := 1.0 - smoothstep(0.0, game.effects.GLINT_LIFETIME, age)
			var strength := smoothstep(3.0, 23.0, sample.speed)
			if game.home.active and blade == game.pistol.sword and near_lini(sample.at + camera_offset):
				path.clear()
				colors.clear()
				continue
			path.append(game.screen_pos(sample.at + camera_offset))
			colors.append(Color(.55, .62, .65, .31 * fade * strength))
		if samples.back().age <= lag + .00001:
			var tip := blade.get_global_transform_interpolated() * (Vector3.UP * 1.83)
			var head: Vector2 = game.screen_pos(tip + camera_offset)
			var shine := smoothstep(3.0, 23.0, samples.back().speed)
			path.append(head)
			colors.append(Color(.68, .74, .76, .42 * shine))
		if path.size() >= 2:
			if blade == game.pistol.sword and (game.home_wins > 0 or game.home.enchanted):
				var broad: bool = game.home.ally.strength > 0.
				draw_polyline(path,Color("#ffd16a70"),5. if broad else 2.,true)
				if game.home.ally.speed > 0.:
					draw_set_transform(Vector2(3,4))
					draw_polyline(path,Color("#ffd16a44"),2.,true)
					draw_set_transform(Vector2.ZERO)
			draw_polyline_colors(path, colors, 1.0, true)

func near_lini(world: Vector3) -> bool:
	var feet: Vector3 = game.story.lini.get_global_transform_interpolated().origin
	var view: Basis = game.camera.global_basis
	var offset := world - feet
	return absf(offset.dot(view.x)) < .52 and offset.dot(view.y) > -.18 and offset.dot(view.y) < 2.88

func _draw():
	if game == null: return
	if game.mode in ["run", "ascension"]:
		for cloud in game.effects.clouds:
			cloud.draw(self, game, mono)
	if game.mode in ["run","home_scene"]:
		game.shield_fx.draw(self,game)
		if game.home.active: home_hud.world(self,game)
	if game.mode == "home_scene":
		home_hud.scene(self,game)
		return
	if game.mode == "reviving":
		draw_revival()
		return
	if game.mode == "ending":
		story_caption()
		return
	if game.mode != "run": return
	if not game.effects.tracks.is_empty(): draw_glints()
	for drop in game.effects.drops:
		var spot:Vector2=game.screen_pos(drop.node.position)
		var r:=maxf(1.5,3.8*float(drop.life)/.43)
		draw_colored_polygon(PackedVector2Array([spot+Vector2(0,-r*1.6),spot+Vector2(r,0),spot+Vector2(0,r),spot+Vector2(-r,0)]),Color("#bf3439"))
	for link in game.effects.rays:
		var fade: float = link.life / .2
		var a: Vector2 = game.screen_pos(link.start)
		var b: Vector2 = game.screen_pos(link.end)
		var tail := b.lerp(a, smoothstep(0., .8, fade))
		draw_line(tail, b, Color(1., .6, .12, .23 * fade), 6., true)
		draw_line(tail, b, Color(1., .88, .55, fade), 1.6, true)
	for spark in game.effects.sparks:
		var spot: Vector2 = game.screen_pos(spark.at)
		var fade: float = spark.life / .18
		for i in 8:
			var ray := Vector2.from_angle(i * TAU / 8.0 + .28)
			var reach := 5.0 + (1.0 - fade) * 21.0
			draw_line(spot + ray * reach * .38, spot + ray * reach, Color(1.0, .83, .53, fade), 2.0, true)
	draw_rect(Rect2(24, 24, 270, 93), BLACK)
	words(Vector2(42, 50), "POWER", 15, MUTED)
	words(Vector2(42, 81), "%d / %d" % [ceili(game.power), ceili(game.maximum)], 26, WHITE)
	bar(Vector2(42, 94), 232, game.power / game.maximum, Color("#ef5266") if game.story.draining else GOLD)
	var x:= size.x - 255.0
	var fighting_king: bool = game.story_run and game.story.king != null
	draw_rect(Rect2(x - 18, 24, 232, 202 if fighting_king else 93), BLACK)
	words(Vector2(x, 54), "SCORE", 15, MUTED)
	words(Vector2(x + 87, 56), str(game.score), 26, WHITE)
	words(Vector2(x, 89), "COINS", 15, GOLD)
	words(Vector2(x + 87, 91), str(game.coins), 25, GOLD)
	words(Vector2(x, 143), "%d kills" % game.kills, 16, MUTED)
	if game.shield > 0:
		var name := "FRONT SHIELD" if game.hard_mode else "SHIELD"
		words(Vector2(41, 147), "%s  %ds  ·  %d hits  ·  %d stored" % [name, ceili(game.shield_left), game.shield, game.stored_shields], 18, Color("#a4dcf8") if game.hard_mode else MINT)
	elif game.shield_debt > 0:
		words(Vector2(41,147),"SHIELD OWED  ·  1",18,RED)
	elif game.armoury.shield_equipped == 5:
		words(Vector2(41,147),"DYNAMIC  %d/3  ·  %d stored" % [game.shield_partial,game.stored_shields],18,Color("#a4dcf8"))
	elif game.stored_shields > 0:
		words(Vector2(41, 147), "SHIELDS  %d stored  ·  Right-click" % game.stored_shields, 18, MINT)
	var plates: Array[Rect2] = [Rect2(18,15,292,435 if game.home.active else 177), Rect2(x - 26,15,270,170)]
	if game.story_run:
		plates.append(Rect2(size.x*.5-190., 20., 380., 60.))
	for f in game.foes:
		if f.role == "king" or (f.role == "guard" and not game.story.guards_awake): continue
		if f.cloak > .6 or f.emerging > 0.: continue
		var p: Vector2 = game.screen_pos(f.body.position + Vector3.UP * (2.63 * f.body.scale.y))
		if Rect2(20, 18, size.x - 40, size.y - 118).has_point(p):
			var danger: bool = f.windup or f.dash_prep > 0.
			var tint := RED if danger else (MINT if f.healing > 0. else (GOLD if f.fast() else MUTED))
			if f.chilled > 0. and not danger: tint = Color("#66d7ff")
			var label := ("+" if f.healing > 0. else "") + str(ceili(f.power))
			if f.kind >= Fighter.SCOUT:
				label = Fighter.NAMES[f.kind] + "  " + label
				if f.dash_prep > 0.: label += " !"
			var width := mono.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var half := maxf(width*.5 + 6., 24.)
			var plate := Rect2(clampf(p.x-half, 4., size.x-half*2.-4.), maxf(p.y-24., 4.), half*2., 30.)
			for attempt in 7:
				var previous := plate.position.y
				for other in plates:
					if plate.intersects(other): plate.position.y = other.end.y + 2.
				if plate.position.y == previous: break
			plates.append(plate)
			var anchor := plate.position + Vector2(half,24.)
			draw_rect(plate,Color("#070a0cb0"))
			words(anchor - Vector2(width*.5, 6), label, 15, tint)
			bar(anchor + Vector2(-19, 0), 38, f.power / f.maximum, tint, 3.0)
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
	if game.knives.count > 0:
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
	if game.notice_time > 0.0 and (not game.story_run or game.story.caption.is_empty()) and not game.home.active:
		var width:= mono.get_string_size(game.notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var p:= Vector2((size.x - width) * 0.5, size.y - 98)
		draw_rect(Rect2(p - Vector2(12, 21), Vector2(width + 24, 34)), BLACK)
		words(p, game.notice, 19, WHITE)
	var knife_hint := "    Q  Knife" if game.knives.count > 0 else ""
	words(Vector2(36, size.y - 35), "WASD  Move    Click  Attack    P  Switch    Space  Dash    Right click  Shield%s    G  Hide    Esc  Pause" % knife_hint, 16, MUTED)
	if game.home.active:
		home_hud.status(self,game)
		return
	if game.perfect_mode:
		var run = game.perfect
		var status := "No checkpoint"
		if game.story.king_released: status = "No revivals"
		elif run.checkpoint.is_finite(): status = "Revivals left  ·  %d" % run.returns_left
		words(Vector2(x, 173), status, 16, RED if game.story.king_released else MINT)
		for marker in run.markers:
			if not marker.is_visible_in_tree(): continue
			var spot: Vector2 = game.screen_pos(marker.position + Vector3.UP * 1.56)
			if Rect2(98, 125, size.x - 196, size.y - 220).has_point(spot):
				words(spot - Vector2(66, 0), "CHECKPOINT · 25", 15, MINT)
	else:
		var looks_left: int = maxi(0, 2 - game.map_looks)
		var map_text := "M  Map · %d look left" % looks_left if looks_left > 0 else "MAP USED"
		var map_width := mono.get_string_size(map_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		words(Vector2(game.sound_button.position.x - map_width - 18, size.y - 35), map_text, 16, MUTED if looks_left == 0 else GOLD)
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

func king_direction() -> Vector2:
	var delta: Vector2 = game.screen_pos(game.story.king.body.position) - game.screen_pos(game.hero.position)
	return Vector2.UP if delta.is_zero_approx() else delta.normalized()

func king_compass():
	var center := Vector2(size.x - 79, 161)
	var tip := king_direction()
	var wing := tip.orthogonal()
	draw_circle(center, 36, BLACK)
	draw_arc(center, 32, 0, TAU, 64, GOLD.darkened(.34), 1.4, true)
	for i in 8:
		var ray := Vector2.UP.rotated(i * PI / 4)
		draw_line(center + ray * (26 if i % 2 == 0 else 29), center + ray * 32, GOLD, 1.4, true)
	var head := center + tip * 24
	var base := center - tip * 6
	draw_colored_polygon(PackedVector2Array([head, base + wing * 11, center - tip * 16]), RED)
	draw_colored_polygon(PackedVector2Array([head, base - wing * 11, center - tip * 16]), GOLD)
	draw_circle(center, 3, BLACK)
	var label := "KING"
	var width := mono.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_rect(Rect2(center + Vector2(-28, 34), Vector2(56, 21)), BLACK)
	words(center + Vector2(-width * .5, 50), label, 16, GOLD)

func story_objective():
	var story = game.story
	if story.king != null:
		king_compass()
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
	if story.guards_left == 0 and story.gate_push < 1.0:
		label = "WALK INTO THE GATE TO PUSH"
		bar(Vector2(size.x * .5 - 129, 66), 258, story.gate_push, GOLD)
	elif game.perfect_mode:
		label += "  ·  %d m" % game.perfect.remaining(here)
	else:
		var distance_km: int = story.journey_km(here)
		label += "  ·  %s km" % ("1,000" if distance_km >= 1000 else str(distance_km))
	var width := mono.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var at := Vector2((size.x - width) * .5, 52)
	draw_rect(Rect2(at - Vector2(12, 22), Vector2(width + 24, 32)), BLACK)
	words(at, label, 16, GOLD)
