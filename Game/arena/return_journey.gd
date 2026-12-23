extends RefCounted

const F = preload("res://arena/fighter.gd")
const Story = preload("res://arena/palace_story.gd")
const Companion = preload("res://arena/companion.gd")
const Scenes = preload("res://arena/home_scenes.gd")
const DISTANCE := Story.ROUTE_DISTANCE * .9
const COUNTER_END := 3.45
const START := Story.DOOR - Vector2(0., 26.)
const GATE := START - Vector2(0., DISTANCE + 4.)
const WAVE := [F.IRON, F.IRON, F.HEALER, F.IRON, F.IRON, F.IRON]
const CHECKPOINTS := [730,555,375,190,4]
var exit_at := GATE
var active := false
var stage := ""
var g
var story
var ally := Companion.new()
var scenes := Scenes.new()
var elapsed := 0.
var enchanted := false
var total_damage := 0.
var checkpoint_index := 0
var has_checkpoint := false
var defence := 0.
var interrupt := 0.
var defenders := 0
var shield_queued := false
var barrier_offset := Vector3.ZERO
var pending_click := 0.
var click_at := Vector2.ZERO
var wards := 2
var ward_hits := 0
var hold_time := 40.
var first
var hint_flash := 0.
var original_weapon := -1
var start_weapon := 0
var weapon := "Sword"
var gate_glow: MeshInstance3D
var seal: MeshInstance3D
var saved_outfit := -1
var saving_failed := false

static func valid_save(data) -> bool:
	if typeof(data) != TYPE_DICTIONARY or data.get("version") != 1: return false
	for key in ["hard","perfect","blossom","pistol","equipped","knives","prayer","intro"]:
		if typeof(data.get(key)) != TYPE_BOOL: return false
	for key in ["kills","coins","score","ammo","count","shields","step","sword","outfit","rescues","blessings","wave","progress","looks"]:
		if typeof(data.get(key)) != TYPE_INT or data[key] < 0: return false
	for key in ["elapsed","power","damage","dash","hide","cast_delay","exhaustion"]:
		if typeof(data.get(key)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(data[key]) or data[key] < 0: return false
	for key in ["gun_at","knife_at","position"]:
		if key != "position" and not data.has(key): continue
		if typeof(data.get(key)) != TYPE_VECTOR2 or not data[key].is_finite(): return false
	if typeof(data.get("cooldowns")) != TYPE_ARRAY or data.cooldowns.size() != 4: return false
	for value in data.cooldowns:
		if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(value) or value < 0: return false
	return not data.intro and data.step > 0 and data.step <= CHECKPOINTS.size() and data.sword < 6 and data.outfit < 4 and data.power >= 100. and data.power <= 200. and data.position.length() < 1000000.

func transition(game):
	g = game
	story = g.story
	active = true
	stage = "interlude"
	g.mode = "home_scene"
	scenes.setup(g,self)
	scenes.music()

func start(game, save := {}, carry := {}):
	g = game
	story = g.story
	active = true
	g.banked = true # The return's purse is settled once, with its completion record.
	story.show()
	story.inside = true
	story.guards_left = 0
	story.gate_push = 0.
	g.perfect.show()
	has_checkpoint = not save.is_empty() and not save.get("intro",true)
	g.story_zoom_locked = true
	hold_time = 51. if g.perfect_mode else (50. if g.hard_mode else 40.)
	var data: Dictionary = carry if save.is_empty() else save
	var blossom: bool = data.get("blossom",g.run_rng.randf() < .5)
	story.lini = Story.Lini.new(g.street,blossom)
	g.street.add_child(story.lini)
	story.lini.add_child(story.hero_shadow.duplicate())
	ally.setup(g,self)
	scenes.setup(g,self)
	original_weapon = g.armoury.equipped
	saved_outfit = g.costume_index
	start_weapon = data.get("sword",original_weapon)
	if g.armoury.levels[start_weapon] <= 0: start_weapon = original_weapon
	g.armoury.equipped = start_weapon
	g.armoury.progress = data.get("progress",0)
	g.apply_costume(data.get("outfit",saved_outfit))
	g.skin.apply(g.armoury)
	g.maximum = data.get("power",g.MAX_POWER)
	g.power = g.maximum
	g.pistol.owned = data.get("pistol",false)
	g.pistol.ammo = data.get("ammo",0)
	g.pistol.equip(data.get("equipped",false))
	g.knives.owned = data.get("knives",false)
	g.knives.count = data.get("count",0)
	g.stored_shields = data.get("shields",0)
	g.shield_debt = clampi(int(data.get("shield_debt",0)),0,1)
	g.shield_partial = clampi(int(data.get("shield_partial",0)),0,2)
	g.coins = save.get("coins",0)
	g.kills = save.get("kills",0)
	g.score = save.get("score",0)
	g.wave = save.get("wave",0)
	g.timer = save.get("elapsed",0.)
	g.dash_cooldown = save.get("dash",0.)
	g.cooldown_left = save.get("hide",0.)
	g.map_looks = save.get("looks",0)
	g.encounters.next_pursuit = g.wave + 2
	g.encounters.specialist = g.wave % 4
	total_damage = save.get("damage",0.)
	checkpoint_index = save.get("step",0)
	ally.rescues = save.get("rescues",0)
	ally.blessings = save.get("blessings",0)
	ally.prayer = save.get("prayer",true)
	if save.has("cooldowns"): ally.cooldowns = save.cooldowns.duplicate()
	ally.cast_delay = save.get("cast_delay",0.)
	ally.exhausted = save.get("exhaustion",0.)
	if g.perfect_mode:
		g.perfect.pistol_route = save.get("gun_at",Vector2.INF)
		g.perfect.knife_route = save.get("knife_at",Vector2.INF)
	var at: Vector2 = save.get("position",START)
	var world: Vector3 = story.world(at)
	g.map_origin = Vector2i(roundi(world.x/g.GRID),roundi(world.z/g.GRID))
	g.hero.position = story.local(at)
	g.last_seen = g.hero.position
	g.facing = -story.forward
	g.face(g.hero,g.facing,1.)
	g.pose(g.hero,0.,0.,0.,0.)
	story.lini.position = g.hero.position + story.forward*1.6 + story.right*.64
	g.face(story.lini,g.facing,1.)
	g.zoom = 9.4
	g.camera_at = g.hero.position
	story.refresh_geometry(true)
	g.bushes.populate(g,true)
	g.update_shops()
	g.camera_view(1.,true)
	g.street.reset_physics_interpolation()
	if save.get("intro",true):
		set_stage("encounter",true)
		scenes.music()
	else:
		enchanted = true
		g.skin.bless(1.)
		g.zoom = 8.6
		set_stage("travel")
		g.spawn_in = 2.
		if remaining() == 0: start_defence()
		g.message("Checkpoint restored",2.)

func cleanup():
	g.perfect.hide()
	scenes.stop_music()
	g.engraving.set_shader_parameter("encounter_detail",0.)
	if gate_glow: gate_glow.queue_free()
	if seal: seal.queue_free()
	if original_weapon >= 0:
		g.armoury.equipped = original_weapon
		g.skin.apply(g.armoury)
	if saved_outfit >= 0: g.apply_costume(saved_outfit)

func gear() -> Dictionary:
	return {"pistol":g.pistol.owned,"equipped":g.pistol.equipped,"ammo":g.pistol.ammo,
		"knives":g.knives.owned,"count":g.knives.count,"shields":g.stored_shields,
		"shield_debt":g.shield_debt,"shield_partial":g.shield_partial,
		"sword":g.armoury.equipped,"outfit":g.costume_index,"progress":g.armoury.progress,
		"blossom":story.lini.blossom,"power":g.maximum}

func snapshot():
	has_checkpoint = true
	var data := gear()
	data.merge({"version":1,"hard":g.hard_mode,"perfect":g.perfect_mode,"position":here(),
		"step":checkpoint_index,"elapsed":g.timer,"kills":g.kills,"coins":g.coins,"score":g.score,
		"wave":g.wave,"damage":total_damage,"prayer":ally.prayer,"cooldowns":ally.cooldowns.duplicate(),
		"rescues":ally.rescues,"blessings":ally.blessings,"dash":g.dash_cooldown,"hide":g.cooldown_left,
		"looks":g.map_looks,"intro":false,"cast_delay":ally.cast_delay,"exhaustion":ally.exhausted})
	if g.perfect_mode:
		if g.perfect.pistol_route.is_finite(): data.gun_at = g.perfect.pistol_route
		if g.perfect.knife_route.is_finite(): data.knife_at = g.perfect.knife_route
	g.checkpoint = data
	saving_failed = not g.save_stats()
	if saving_failed: g.message("Checkpoint in memory only. Save failed.",4.)
	else: g.message("Checkpoint saved",1.7)

func here() -> Vector2:
	return story.route(g.hero.position + story.origin())

func arrow() -> String:
	# Local route axes are reversed in the return camera.
	var delta := here() - GATE
	return ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(delta.x,delta.y)/(PI/4.)),8)]

func remaining() -> int:
	var distance := maxf(0.,here().distance_to(GATE) - 4.)
	return ceili(distance * 900. / DISTANCE - .0001)

func set_stage(value: String, cinematic := false):
	stage = value
	elapsed = 0.
	g.mode = "home_scene" if cinematic else "run"
	if cinematic:
		ally.detail.hide_traces()
		g.reveal()
		g.dash_left = 0.
		g.swing = 0.
		g.Cut.reset(g.hero)
		g.pose(g.hero,0.,0.,0.,0.)

func intangible() -> bool:
	return stage in ["encounter","first","counter","lesson","barrier","awaken"]

func tutorial() -> bool:
	return intangible() or stage == "duel"

func pass_through():
	hint_flash = .52
	if stage != "first": return
	first.windup = false
	first.cut_time = 0.
	first.impact_pause = 0.
	first.velocity = Vector3.ZERO
	g.Cut.reset(first.body)
	g.notice_time = 0.
	set_stage("counter")

func raise_barrier():
	if stage != "lesson": return
	shield_queued = false
	if g.pistol.equipped: weapon = "Pistol"
	elif weapon != "Knife" or g.swing > 0.: weapon = "Sword"
	barrier_offset = story.lini.position - g.hero.position
	scenes.prepare_block()
	g.stored_shields -= 1
	g.shield = 4
	g.shield_left = 8.
	g.update_shield_view()
	g.audio.play("parry")
	set_stage("barrier",true)

func redirect(f):
	f.redirect = 4.
	if f.targeting_lini:
		f.targeting_lini = false
		f.windup = false
		f.cut_time = 0.
		f.follow_up = false
		f.delay = .28
		g.Cut.reset(f.body)

func impact(damage: float):
	total_damage += damage

func defeated():
	if stage == "duel":
		first = null
		g.notice_time = 0.
		set_stage("title",true)

func move_crack(f):
	var start: Vector3 = f.body.position
	for i in 12:
		var ray: Vector3 = story.forward.rotated(Vector3.UP,i*TAU/12.)
		var point: Vector3 = story.limit_motion(start,start+ray*2.5,1.)
		if point.distance_squared_to(start) < 2. or not g.body_fits(f.body,point): continue
		f.body.position = point
		f.emerging = 1.5
		f.rise(0.)
		f.body.reset_physics_interpolation()
		break

func choose_target(f):
	if f.windup or f.cut_time > 0. or f.dash_left > 0. or f.dash_prep > 0.: return
	var to_lini: float = f.body.position.distance_to(story.lini.position)
	if ally.down() or f.redirect > 0. or stage == "duel":
		f.targeting_lini = false
		return
	var wants: bool = stage == "defend" or ally.recovery > 0. or f.fast() or g.hidden_now or to_lini < f.body.position.distance_to(g.hero.position) + .35
	if g.perfect_mode and to_lini < 5.: wants = true
	if not wants or f.kind == F.HEALER:
		f.targeting_lini = false
		return
	var others := 0
	for other in g.foes:
		if other != f and other.targeting_lini: others += 1
	f.targeting_lini = others < 2
	if f.targeting_lini: f.set_cloak(0.)

func limit_step(next: Vector3) -> Vector3:
	var centre: Vector3 = story.lini.position
	var current: Vector3 = g.hero.position
	var radial: Vector3 = next-centre
	var current_distance: float = current.distance_to(centre)
	var distance: float = radial.length()
	if distance <= current_distance or distance <= .001: return next
	# Ease outward movement as Lini falls behind while keeping each step moving
	# forward. The soft leash never snaps the player back to a fixed radius.
	var far: float = smoothstep(8.,12.,current_distance)
	var allowed: float = current_distance + (distance-current_distance)*(1.-far)
	return centre + radial * minf(1.,minf(allowed,maxf(12.,current_distance))/distance)

func shift(offset: Vector3):
	story.lini.position -= offset
	ally.shift(offset)

func covers(source, companion: bool) -> bool:
	if intangible(): return true
	var target: Vector3 = story.lini.position if companion else g.hero.position
	var offset: Vector3 = target - g.hero.position
	if not g.hard_mode: return offset.length() <= 3.
	if source == null or offset.length() > 3.5: return false
	var normal: Vector3 = g.facing.normalized()
	var side := normal.cross(Vector3.UP)
	var attacker: Vector3 = source - g.hero.position
	return (offset.dot(normal) <= g.FrostShield.FRONT_OFFSET and absf(offset.dot(side)) <= g.FrostShield.PARTNER_REACH
		and attacker.dot(normal) > 0. and absf(attacker.dot(side)) <= g.FrostShield.PARTNER_REACH)

func right_click(cursor: Vector2):
	if pending_click <= 0.:
		pending_click = .32
		click_at = cursor
		return
	pending_click = 0.
	if ward_hits > 0: g.message("Lini's shield is still active")
	elif wards == 0: g.message("Both gate shields used")
	elif g.coins < 50: g.message("Lini's shield costs 50 coins")
	else:
		g.coins -= 50
		wards -= 1
		ward_hits = 5
		g.audio.play("parry")

func tick(dt: float):
	elapsed += dt
	story.advance_caption(dt)
	hint_flash = maxf(0.,hint_flash-dt)
	if stage == "counter": return
	if stage == "first":
		var cover: Vector3 = g.hero.position + story.forward*1.28 + story.right*1.13
		story.walk_to(story.lini,cover,dt)
		g.face(story.lini,-story.forward,dt)
		return
	if stage == "lesson":
		ally.hurt = maxf(0.,ally.hurt-dt)
		return
	var boosted := ally.strength > 0.
	ally.tick(dt)
	if enchanted and boosted != (ally.strength > 0.): g.skin.bless(1.,ally.strength > 0.)
	if g.mode != "run": return
	if stage == "defend":
		tick_defence(dt)
	elif stage == "travel":
		var distance := remaining()
		if checkpoint_index < CHECKPOINTS.size() and distance <= CHECKPOINTS[checkpoint_index]:
			var side := 1. if checkpoint_index % 2 == 0 else -1.
			var flag := here() + Vector2(side*1.28,-1.65)
			for shop in g.shops:
				if shop.visible and shop.position.distance_squared_to(story.local(flag)) < 2.25:
					flag.x -= side*2.56
					break
			g.perfect.add_marker(flag)
			checkpoint_index += 1
		if g.perfect.purchase_marker(here()): snapshot()
		if distance == 0: start_defence()
		if g.perfect_mode:
			if distance <= 831 and not g.knives.owned and not g.perfect.knife_route.is_finite():
				g.perfect.knife_route = here() + Vector2(1.3,-1.65)
				g.knives.place_stall()
				g.message("Knives nearby  ·  30 coins")
			if distance <= 500 and not g.pistol.owned and not g.perfect.pistol_route.is_finite():
				g.perfect.pistol_route = here() + Vector2(-1.3,-1.65)
				g.pistol.place_stall()
				g.message("Pistol nearby  ·  25 coins")

func start_defence():
	g.perfect.hide()
	g.clean_foes()
	set_stage("defend")
	story.lines.clear()
	story.caption_left = 0.
	story.start_lines(["Lini: I can open it. Protect me."])
	gate_glow = g.ring_mesh(.9,1.,TAU,Color("#ffce71"))
	story.gate.add_child(gate_glow)
	gate_glow.position = Vector3(0,.04,-1.)
	seal = MeshInstance3D.new()
	var face := QuadMesh.new()
	face.size = Vector2(6.9,4.36)
	seal.mesh = face
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://arena/gate_seal.gdshader")
	seal.material_override = ink
	seal.position = Vector3(0.,2.18,-.19)
	story.gate.add_child(seal)
	g.zoom = maxf(g.zoom,10.)

func tick_defence(dt: float):
	if pending_click > 0.:
		pending_click = maxf(0.,pending_click-dt)
		if pending_click == 0.: g.activate_shield(click_at)
	var available := maxf(0.,dt-interrupt)
	interrupt = maxf(0.,interrupt-dt)
	if not ally.down() and ally.channeling:
		defence = minf(hold_time,defence+available)
	gate_glow.scale = Vector3.ONE * (.5 + 3.*defence/hold_time)
	seal.material_override.set_shader_parameter("progress",defence/hold_time)
	seal.material_override.set_shader_parameter("clock",elapsed)
	if defenders < WAVE.size() and elapsed >= .8 + defenders * hold_time * .145:
		var angle := [-.98,.94,0.,-.51,.52,.16]
		var ray: Vector3 = story.forward.rotated(Vector3.UP, angle[defenders])
		var point: Vector3 = story.local(GATE) + ray * (9. + defenders % 2)
		if point.distance_to(g.hero.position) < 2.: point += ray * 3.
		g.add_foe(WAVE[defenders],point)
		defenders += 1
	if defence >= hold_time and defenders == WAVE.size() and g.foes.is_empty() and not ally.down():
		if g.hero.position.distance_to(story.lini.position) > 2.5: return
		g.clear_shield()
		g.effects.clear()
		ward_hits = 0
		ally.channeling = false
		set_stage("escape",true)
		scenes.music()

func fail():
	set_stage("failed",true)
	g.audio.play("hurt")

func scene_tick(dt: float):
	elapsed += dt
	g.effects.tick(dt)
	g.shield_fx.tick(dt)
	scenes.tick(dt)

func complete():
	if stage == "complete": return
	stage = "complete"
	g.mode = "over"
	var reward := 500 if g.home_wins == 0 else 0
	var old: Dictionary = g.checkpoint
	g.home_wins += 1
	g.armoury.balance += g.coins + reward
	g.checkpoint = {}
	if not g.save_stats():
		g.home_wins -= 1
		g.armoury.balance -= g.coins + reward
		g.checkpoint = old
		stage = "retry"
		g.ui.page("LEVEL II","Save failed","Your rewards are waiting.",[["Retry save",complete,true]])
		return
	var report := "Enemies defeated    %d\nDamage dealt    %d\nLini's health    %d / 100\nSuccessful rescues    %d\nDivine blessings    %d\nTime    %02d:%02d\nCoins earned    %d" % [g.kills,roundi(total_damage),ceili(ally.hp),ally.rescues,ally.blessings,int(g.timer/60.),int(g.timer)%60,g.coins]
	if reward: report += "\n\nFirst escape  ·  500 coins and a permanent golden trail"
	g.ui.page("LEVEL II COMPLETED","The Long Way Home",report,[["Title screen",g.title_screen,true],["Play again",g.begin_home.bind(true,g.hard_mode,g.perfect_mode)]])
