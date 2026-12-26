extends RefCounted

const F = preload("res://arena/fighter.gd")
const Story = preload("res://arena/palace_story.gd")
const Outfits = preload("res://arena/outfits.gd")
const Companion = preload("res://arena/companion.gd")
const Scenes = preload("res://arena/home_scenes.gd")
const MAX_RETURNS := preload("res://arena/perfect_run.gd").MAX_RETURNS
const DISTANCE := Story.ROUTE_DISTANCE * .9
const COUNTER_END := 3.45
const START := Story.DOOR - Vector2(0., 26.)
const GATE := START - Vector2(0., DISTANCE + 4.)
const WAVE := [F.IRON, F.IRON, F.HEALER, F.IRON, F.IRON, F.IRON]
const GATE_ANGLES := [-.98,.94,0.,-.51,.52,.16]
const REINFORCEMENT_DELAY := 1.8
const CHECKPOINTS := [675,450,225]
const SAVE_VERSION := 2
const LEGACY_FLAGS := 5
const TOWERS := [854,802,752, 686,633,580, 531,479,427, 349,297,246, 158,104,51]
const TOWER_VISIBILITY := 70.
const TOWER_LEAD := 26.
const GATE_TOWER_DEPTH := 17.5
const GATE_TOWER_SPREAD := 4.2
const Tower = preload("res://arena/watchtower.gd")
var towers: Array[Tower] = []
var road_sites := {}
var fixed_sites := {}
var warned_about_tower := false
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
var ambush_sent := false
var iron_guards_sent := 0
var next_defender := 0.
var shield_queued := false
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
	if typeof(data) != TYPE_DICTIONARY or data.get("version") not in [1,SAVE_VERSION]: return false
	var flag_limit := LEGACY_FLAGS if data.version == 1 else CHECKPOINTS.size()
	var remaining_returns = data.get("returns_left",MAX_RETURNS)
	if typeof(remaining_returns) != TYPE_INT or remaining_returns < 0 or remaining_returns > MAX_RETURNS: return false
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
	return not data.intro and data.step > 0 and data.step <= flag_limit and data.sword < 6 and data.outfit < Outfits.NAMES.size() and data.power >= 100. and data.power <= 200. and data.position.length() < 1000000.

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
	for i in 2:
		var tower := Tower.new()
		story.add_child(tower)
		tower.build(story)
		towers.append(tower)
	story.inside = true
	story.guards_left = 0
	story.gate_push = 0.
	g.perfect.show()
	g.perfect.returns_left = save.get("returns_left",MAX_RETURNS)
	has_checkpoint = not save.is_empty() and not save.get("intro",true) and g.perfect.returns_left > 0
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
	var outfit: int = data.get("outfit",saved_outfit)
	g.apply_costume(outfit if g.armoury.outfit_levels[outfit] > 0 else saved_outfit)
	g.skin.apply(g.armoury)
	# Only the uninterrupted journey from the palace grants full power.
	# Checkpoints store the maximum earned when the flag was purchased.
	var veil_rank: int = g.armoury.outfit_levels[Outfits.VEIL]
	if not save.is_empty():
		g.maximum = save.power
	elif not carry.is_empty():
		g.maximum = g.MAX_POWER
	elif g.costume_index == Outfits.VEIL and veil_rank > 0:
		g.maximum = Outfits.VEIL_START_HP[veil_rank - 1]
	else:
		g.maximum = g.START_POWER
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
	# Keep the original saved position, including legacy flags four and five.
	checkpoint_index = mini(save.get("step",0),CHECKPOINTS.size())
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
		g.message("Checkpoint restored  ·  %d revivals left" % g.perfect.returns_left,2.)

func cleanup():
	g.update_veil(0.)
	for tower in towers: tower.queue_free()
	towers.clear()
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
	if g.perfect.returns_left <= 0: return
	has_checkpoint = true
	var data := gear()
	data.merge({"version":SAVE_VERSION,"hard":g.hard_mode,"perfect":g.perfect_mode,"position":here(),
		"step":checkpoint_index,"returns_left":g.perfect.returns_left,"elapsed":g.timer,"kills":g.kills,"coins":g.coins,"score":g.score,
		"wave":g.wave,"damage":total_damage,"prayer":ally.prayer,"cooldowns":ally.cooldowns.duplicate(),
		"rescues":ally.rescues,"blessings":ally.blessings,"dash":g.dash_cooldown,"hide":g.cooldown_left,
		"looks":g.map_looks,"intro":false,"cast_delay":ally.cast_delay,"exhaustion":ally.exhausted})
	if g.perfect_mode:
		if g.perfect.pistol_route.is_finite(): data.gun_at = g.perfect.pistol_route
		if g.perfect.knife_route.is_finite(): data.knife_at = g.perfect.knife_route
	g.checkpoint = data
	saving_failed = not g.save_stats()
	if saving_failed: g.message("Checkpoint in memory only. Save failed.",4.)
	else: g.message("Checkpoint saved  ·  %d revivals left" % g.perfect.returns_left,2.)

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
		f.emerging = F.Climb.DURATION
		f.rise(0.)
		f.body.reset_physics_interpolation()
		break

func choose_target(f):
	if g.lini_hidden():
		f.targeting_lini = false
		return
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
	for tower in towers:
		if tower.visible: tower.position -= offset
	ally.shift(offset)

func tower_in_view(site: Vector2) -> bool:
	var base: Vector3 = story.local(site)
	for height in [0., 2., 4., 6., 7.8]:
		if g.camera.is_position_in_frustum(base+Vector3.UP*height): return true
	return false

func tower_site(index: int, at: Vector2) -> Vector2:
	if fixed_sites.has(index): return road_sites[index]
	# Use the same radial progress as the exit counter. Project the runner's
	# heading onto this milestone, then anchor the base beside the projected path.
	var radius: float = TOWERS[index]*DISTANCE/900.
	var offset := at-GATE
	var inward := -offset.normalized()
	var heading: Vector2 = story.route(g.encounters.movement).normalized()
	var ahead := -offset.dot(heading)
	var chord_sq := radius*radius - pow(offset.cross(heading),2)
	if heading.dot(inward) < .35 or chord_sq < 0.:
		heading = inward
		ahead = offset.length()
		chord_sq = radius*radius
	var crossing := at + heading*(ahead-sqrt(chord_sq))
	var site := crossing + heading.orthogonal()*(2.45 if index%2 else -2.45)
	# A turn during the approach can invalidate the first prediction. Correct
	# only unseen sites. Once revealed, even backtracking cannot move them.
	if road_sites.has(index):
		var previous: Vector2 = road_sites[index]
		if at.distance_to(previous) <= 9. or tower_in_view(previous):
			fixed_sites[index] = true
			return previous
		if tower_in_view(site) or at.distance_to(site) < 7.:
			fixed_sites[index] = true
			return previous
	if at.distance_to(site) <= 9. or tower_in_view(site): fixed_sites[index] = true
	road_sites[index] = site
	return site

func place_tower(tower: Tower, site: Vector2):
	var point: Vector3 = story.local(site)
	if not tower.visible or not tower.position.is_equal_approx(point):
		tower.position = point
		tower.show()
		tower.reset_physics_interpolation()
	tower.animate(g.timer)

func tick_towers(dt: float):
	var at := here()
	var entrance := GATE + Vector2(0.,GATE_TOWER_DEPTH)
	# The last single tower leaves view before the gate pair enters it.
	if at.distance_squared_to(entrance) <= TOWER_VISIBILITY*TOWER_VISIBILITY:
		place_tower(towers[0], entrance - Vector2.RIGHT*GATE_TOWER_SPREAD)
		place_tower(towers[1], entrance + Vector2.RIGHT*GATE_TOWER_SPREAD)
	else:
		towers[1].hide()
		var found := false
		var remaining_distance := at.distance_to(GATE)
		for i in TOWERS.size():
			if absf(remaining_distance-TOWERS[i]*DISTANCE/900.) > (TOWER_VISIBILITY if fixed_sites.has(i) else TOWER_LEAD): continue
			var site := tower_site(i,at)
			if at.distance_squared_to(site) > TOWER_VISIBILITY*TOWER_VISIBILITY: continue
			place_tower(towers[0],site)
			found = true
			break
		if not found: towers[0].hide()
	story.draining = false
	for tower in towers:
		if not tower.visible: continue
		var distance: float = g.hero.position.distance_to(tower.position)
		if not warned_about_tower and distance < Tower.DRAIN_RANGE + 8.:
			warned_about_tower = true
			g.message("Stay clear of towers. Shields cannot stop their drain.",3.)
		if distance > Tower.DRAIN_RANGE: continue
		story.expose_player(tower.position,dt,false,Tower.DRAIN_RANGE)
		if g.mode != "run": return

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

func tick(dt: float):
	elapsed += dt
	story.advance_caption(dt)
	hint_flash = maxf(0.,hint_flash-dt)
	if stage == "counter": return
	if stage == "first":
		var cover: Vector3 = g.hero.position + story.forward*1.28 + story.right*1.13
		story.walk_to(story.lini,cover,dt,-story.forward)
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
		if g.perfect.returns_left > 0 and checkpoint_index < CHECKPOINTS.size() and distance <= CHECKPOINTS[checkpoint_index]:
			var side := 1. if checkpoint_index % 2 == 0 else -1.
			var flag := here() + Vector2(side*1.28,-1.65)
			for shop in g.shops:
				if shop.visible and shop.position.distance_squared_to(story.local(flag)) < 2.25:
					flag.x -= side*2.56
					break
			g.perfect.add_marker(flag)
			checkpoint_index += 1
		if g.perfect.returns_left > 0 and g.perfect.purchase_marker(here()): snapshot()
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
	set_stage("defend")
	story.lines.clear()
	story.caption_left = 0.
	if not g.foes.is_empty(): story.start_lines(["Lini: Finish the soldiers behind us!"])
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

func send_ambush():
	# Only this first group can exceed the usual reinforcement limit.
	defenders = 0
	iron_guards_sent = 0
	var count := 7 if g.hard_mode else 6
	var gate: Vector3 = story.local(GATE)
	for i in count:
		var angle := lerpf(-1.17,1.17,float(i)/(count-1))
		var ray: Vector3 = story.forward.rotated(Vector3.UP,angle)
		var point := gate + ray*(9. if i%2 else 10.)
		if point.distance_to(g.hero.position) < 2.: point += ray*3.
		g.add_foe(F.HUNTER if i%2 else F.SCOUT,point)
	ambush_sent = true
	next_defender = elapsed + REINFORCEMENT_DELAY
	story.caption_left = 0.
	story.start_lines(["Lini: I can open it. Protect me."])

func reinforce_gate():
	# Four Iron Guards arrive first. Replace fallen guards one at a time
	# until seven have entered the final gate fight.
	const FINAL_LIMIT := 4
	const IRON_GUARD_TOTAL := 7
	if iron_guards_sent < IRON_GUARD_TOTAL:
		if elapsed < next_defender: return
		if iron_guards_sent == 0 and g.foes.size() > 0: return
		var active_iron: int = g.foes.filter(func(f): return f.kind == F.IRON).size()
		if iron_guards_sent > 0 and active_iron >= FINAL_LIMIT: return
		var count := mini(FINAL_LIMIT if iron_guards_sent == 0 else 1,IRON_GUARD_TOTAL-iron_guards_sent)
		var gate: Vector3 = story.local(GATE)
		for i in count:
			var index := iron_guards_sent + i
			var angle := lerpf(-1.17,1.17,float(index)/(IRON_GUARD_TOTAL-1))
			var ray: Vector3 = story.forward.rotated(Vector3.UP,angle)
			var point: Vector3 = gate + ray*(9. if index%2 else 10.)
			if point.distance_to(g.hero.position) < 2.: point += ray*3.
			g.add_foe(F.IRON,point)
		iron_guards_sent += count
		defenders += count
		next_defender = elapsed + REINFORCEMENT_DELAY
		return
	# Emerging soldiers already occupy a slot. Never queue a backlog while full.
	var limit := 4
	if g.foes.size() >= limit or elapsed < next_defender: return
	var kind: int = WAVE[defenders % WAVE.size()]
	if kind == F.HEALER and g.foes.any(func(f): return f.kind == F.HEALER):
		kind = F.IRON
	var angle: float = GATE_ANGLES[defenders % GATE_ANGLES.size()]
	var ray: Vector3 = story.forward.rotated(Vector3.UP,angle)
	var point: Vector3 = story.local(GATE) + ray * (9. + defenders % 2)
	if point.distance_to(g.hero.position) < 2.: point += ray * 3.
	g.add_foe(kind,point)
	defenders += 1
	next_defender = elapsed + REINFORCEMENT_DELAY

func tick_defence(dt: float):
	seal.material_override.set_shader_parameter("clock",elapsed)
	var available := maxf(0.,dt-interrupt)
	interrupt = maxf(0.,interrupt-dt)
	if not ambush_sent:
		if not g.foes.is_empty() or elapsed < .8: return
		send_ambush()
	if not ally.down() and ally.channeling:
		defence = minf(hold_time,defence+available)
	gate_glow.scale = Vector3.ONE * (.5 + 3.*defence/hold_time)
	seal.material_override.set_shader_parameter("progress",defence/hold_time)
	if defence < hold_time:
		reinforce_gate()
	elif g.foes.is_empty() and not ally.down():
		if g.hero.position.distance_to(story.lini.position) > 2.5: return
		g.clear_shield()
		g.effects.clear()
		ally.channeling = false
		set_stage("escape",true)
		scenes.music()

func fail():
	if stage == "failed": return
	set_stage("failed",true)
	g.audio.play("hurt")
	if has_checkpoint and g.perfect.returns_left > 0 and not g.checkpoint.is_empty():
		g.perfect.start_revival()
		g.checkpoint.returns_left = g.perfect.returns_left
		saving_failed = not g.save_stats()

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
