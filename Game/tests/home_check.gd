extends RefCounted

const F = preload("res://arena/fighter.gd")
const Home = preload("res://arena/return_journey.gd")
var g
var runner
var h:
	get: return g.home
var ally:
	get: return g.home.ally

func check(ok: bool, label: String):
	runner.expect(ok,"Level II / " + label)

func scene(seconds: float):
	for i in ceili(seconds * 30.):
		if g.mode != "home_scene": return
		h.scene_tick(1./30.)

func travel(difficulty := 0):
	g.begin_home(true,difficulty > 0,difficulty == 2)
	h.scenes.stop_music()
	h.enchanted = true
	h.set_stage("travel")
	g.spawn_in = 9999.
	h.snapshot()

func run(t, game):
	g = game
	runner = t
	g.title_screen()
	g.wins = 0
	g.home_wins = 0
	g.begin_home(true,false)
	check(g.mode == "title","locked before a Level I victory")
	g.wins = 1
	g.armoury.levels.fill(2)
	for sword in 6:
		g.title_screen()
		g.armoury.equipped = sword
		g.begin_home(true,false)
		check(h.remaining() == 900 and g.foes.is_empty(),"starts at 900 with no door guards")
		if sword == 0:
			scene(3.4)
			var drop: Label3D = h.scenes.drop
			var at := drop.position
			var ground := at.slide(Vector3.UP)
			check(not drop.no_depth_test and is_equal_approx(ground.distance_to(g.hero.position),4.),"depth-tested glyph falls four metres ahead")
			var side: Vector3 = g.camera.global_basis.x
			check((ground-g.hero.position).dot(side) > 2. and (ground-g.story.lini.position).dot(side) > 2.,"drop clears both silhouettes")
			scene(.28)
			check(drop.position.y < at.y and drop.position.slide(Vector3.UP).is_equal_approx(ground),"vertical drop")
			scene(.5)
			check(h.scenes.drop == null and h.first.body.position.is_equal_approx(ground) and h.first.fissure.get_parent() == h.first.body,"crack and soldier use the impact point")
		scene(8.4)
		var first = h.first
		check(h.stage == "first" and first.eyes.visible and first.emerging == 0. and first.fissure == null,"red eyes and no lingering fissure before control")
		runner.advance(1.7)
		if sword == 0:
			runner.advance(2.)
			check(g.power < g.maximum and h.stage == "first","idle player takes real opening damage")
		var original: float = first.power
		var prior_drops: int = g.effects.drops.size()
		g.strike()
		runner.advance(.8)
		check(h.stage == "counter" and first.power == original and first.recoil == Vector3.ZERO and g.effects.drops.size() <= prior_drops,"intangible first contact with sword %d" % sword)
		check(g.swing > 0. and g.cut_landed and g.hit_pause == 0.,"hollow contact keeps the sword moving")
		var swing_left: float = g.swing
		h.scene_tick(.025)
		check(g.swing < swing_left and g.swing > 0.,"follow through plays during counter")
		if sword == 1:
			scene(3.1)
			runner.click(MOUSE_BUTTON_RIGHT)
			check(h.stage == "counter" and h.shield_queued,"early shield click waits for the counter")
			scene(.4)
		else:
			scene(3.6)
			check(h.stage == "lesson" and g.stored_shields == 1,"free tutorial shield")
			if sword == 2:
				runner.press_key(KEY_ENTER)
			elif sword == 3:
				var before: Vector3 = g.hero.position
				runner.advance(1.,-g.story.forward)
				check(g.hero.position.distance_to(before) > .1 and h.stage == "lesson","movement during the shield lesson")
				runner.press_key(KEY_ESCAPE)
				runner.advance(3.)
				check(g.mode == "pause" and g.shield == 0,"pause stops the countdown")
				runner.press_key(KEY_ESCAPE)
				runner.advance(3.)
				check(ally.hp < 80. and h.stage == "lesson" and g.shield == 0,"unprotected Lini takes repeated hits without automatic activation")
				runner.click(MOUSE_BUTTON_RIGHT)
			else:
				runner.click(MOUSE_BUTTON_RIGHT)
		check(h.stage == "barrier" and g.stored_shields == 0 and g.shield == 4,"shield activates once for sword %d" % sword)
		var planted: Vector3 = h.scenes.guard_target()
		var protected_hp: float = ally.hp
		var panel = g.frost_shield
		check(panel.visible and not g.guard_ring.visible and panel.scale.x > 1. and panel.scale.y == 1.,"wide rectangular barrier")
		var edge: float = panel.PANEL_WIDTH * panel.scale.x * .5
		check(is_zero_approx(panel.surface_depth(0.)) and panel.surface_depth(edge) < 0. and is_equal_approx(panel.surface_depth(-edge),panel.uprights[0].position.z),"curved glass meets both rails")
		for i in 4:
			for frame in 260:
				if h.scenes.hit > i: break
				h.scene_tick(1./120.)
			check(h.scenes.hit == i+1 and g.shield == 3-i and h.stage == "awaken","casting block %d" % i)
			check(first.body.position.is_equal_approx(planted),"soldier planted throughout barrier")
			if i < 3:
				var tip: Vector3 = g.sword_tip(first.weapon())
				var local: Vector3 = panel.to_local(tip)
				check(absf(local.z-panel.surface_depth(local.x*panel.scale.x)) < .01 and absf(local.x) < panel.PANEL_WIDTH*.5 and absf(local.y) < panel.PANEL_HEIGHT*.5,"sword meets the panel at hit %d" % i)
				check(g.shield_fx.impacts.is_empty(),"no ripple on an absorbed strike")
			if i == 2:
				check(h.scenes.sparks.get_parent() == g.pistol.sword,"enchantment attached to sword")
				var contact: Vector3 = h.scenes.contact.lerp(h.scenes.tip,.15)
				check(g.story.lini.hands[1].global_position.distance_to(contact) < .08,"palm meets sword without stretching")
		check(not panel.visible and h.scenes.sparks == null and not g.shield_fx.impacts.is_empty(),"fourth blow shatters glass at the end of the spell")
		check(ally.hp == protected_hp and g.power > 0.,"all four strikes blocked")
		scene(2.)
		check(h.scenes.sparks == null,"casting particles clear after enchantment")
		check(h.stage == "duel" and h.enchanted and g.shield == 0 and g.armoury.equipped == sword,"enchanted sword %d" % sword)
		check(g.story.lini.position.distance_to(g.hero.position) > 1.,"clear space for the duel")
		g.hit_foe(first,15.,Vector3.ZERO)
		check(h.total_damage == 15.,"divine strike")
		g.hit_foe(first,100.,Vector3.ZERO)
		scene(5.)
		check(h.stage == "travel" and h.total_damage == original and g.kills == 1 and not g.checkpoint.intro,"duel leads to travel")
	for ranged in ["Pistol","Knife"]:
		g.begin_home(true,false)
		g.pistol.owned = true
		g.pistol.ammo = 2
		g.knives.owned = true
		g.knives.count = 2
		scene(8.4)
		if ranged == "Pistol": g.pistol.fire()
		else: g.knives.throw_knife()
		runner.advance(.4)
		check(h.stage == "counter" and h.weapon == ranged,"first hit by " + ranged)
		scene(3.6)
		g.activate_shield()
		scene(12.)
		check(h.enchanted and h.stage == "duel","awaken " + ranged)
	for difficulty in 3:
		var label := str(difficulty)
		travel(difficulty)
		check(h.hold_time == [40.,50.,51.][difficulty],"defence duration " + label)
		g.show_map()
		check((g.mode == "map") == (difficulty != 2),"map policy " + label)
		if g.mode == "map": g.resume_run()
		for kind in 9:
			var f = g.add_foe(kind,g.hero.position)
			var expected: float = F.HEALTH[kind]*F.UNIT + [5,6,7,5,6,7,6,7,5][kind]
			var damage: float = F.DAMAGE[kind]*F.UNIT + [2,2,3,2,2,3,3,3,2][kind]
			check(f.maximum == expected and f.power == expected and f.attack_damage() == damage,"exact soldier stats %d/%d" % [difficulty,kind])
			g.enemy_turn(f,1.49)
			check(f.emerging > 0. and not f.windup and not g.hit_foe(f,40.,Vector3.ZERO) and f.body.position.distance_to(g.story.lini.position)>1.2,"protected emergence")
			g.clean_foes()
		verify_ally()
		verify_gate()
		verify_spacing(difficulty)
	verify_blessings()
	verify_kneeling()
	verify_route()
	verify_saves()
	check(not g.play_counter.attempted,"test transitions have no network activity")
	g.title_screen()
	check(not h.active and g.story.lini == null and not g.story.visible,"clean title after escape")
	g.begin(false,true)
	g.resume_run()
	g.stored_shields = 1
	g.activate_shield()
	check(g.frost_shield.visible and g.frost_shield.scale.is_equal_approx(Vector3.ONE) and g.frost_shield.arc_depth == 0.,"original flat panel after returning to practice")
	g.title_screen()

func verify_spacing(difficulty: int):
	travel(difficulty)
	var lini: Node3D = g.story.lini
	var enemy = g.add_foe(F.LIGHT,g.hero.position-g.story.forward*1.45)
	enemy.rise(2.)
	var longest := 0.
	var left_steps := false
	for frame in 300:
		var before := lini.position
		ally.tick(1./120.)
		longest = maxf(longest,before.distance_to(lini.position))
		left_steps = left_steps or not ally.steps.is_empty()
	check(lini.position.distance_to(g.hero.position) > 3. and lini.position.distance_to(enemy.body.position) > 4.,"Lini steps out of sword range")
	check(longest < .03 and left_steps,"walks to cover without snapping")
	g.stored_shields = 1
	g.activate_shield()
	for frame in 260: ally.tick(1./120.)
	check(lini.position.distance_to(g.hero.position) < 2.6,"stays near a shared shield")
	var ray: Vector3 = g.hero.position.direction_to(lini.position)
	g.move_fighter(g.hero,ray*4.)
	check((lini.position-g.hero.position).dot(ray) > .89,"cannot dash through Lini")
	var toward := lini.position.direction_to(enemy.body.position)
	g.move_fighter(lini,toward*8.)
	check((enemy.body.position-lini.position).dot(toward) > .7,"Lini cannot walk through soldiers")

func verify_ally():
	var emerging = g.add_foe(F.LIGHT,g.hero.position+g.story.right*2.)
	emerging.rise(.7)
	emerging.body.position = g.hero.position
	g.enemy_turn(emerging,.01)
	check(emerging.emerging == 1.5 and emerging.body.position.distance_to(g.hero.position) > 1.5,"reposition occupied ground before emergence")
	g.clean_foes()
	g.dash(-g.story.forward)
	runner.advance(3.,-g.story.forward)
	var gap: float = g.hero.position.distance_to(g.story.lini.position)
	check(gap >= 1.25 and gap <= 2.4 and not ally.steps.is_empty(),"catch up after dash with footprints")
	check(is_equal_approx(h.limit_step(g.hero.position+Vector3.RIGHT*20.).distance_to(g.story.lini.position),12.),"separation limit")
	g.facing = -g.story.forward
	g.story.lini.position = g.hero.position - g.facing*1.3
	g.stored_shields = 1
	g.activate_shield(g.screen_pos(g.hero.position+g.facing*3.+Vector3.UP*g.PLAYER_CENTER))
	check(g.shield == 4 and g.shield_left == 8.,"shared shield")
	check(g.frost_shield.visible and not g.guard_ring.visible and g.frost_shield.scale.x > 1.,"rectangular shared shield during travel")
	var front: Vector3 = g.hero.position + g.facing*2.
	check(g.shield_covers(front,true) and g.shield_covers(g.hero.position-g.facing*2.,true) != g.hard_mode,"companion coverage")
	ally.damage(10.,front)
	for i in 3: g.receive_damage(10.,false,front)
	check(g.shield == 0 and ally.hp == 100. and g.power == g.maximum,"one pool of four hits")
	ally.damage(10.,front)
	runner.advance(5.9)
	check(ally.hp == 90.,"companion recovery delay")
	runner.advance(1.1)
	check(absf(ally.hp-92.) < .04,"two hp per second")
	ally.damage(150.,front)
	g.hero.position = g.story.lini.position + g.story.right
	ally.help(1.4,true)
	g.receive_damage(2.)
	check(ally.down() and ally.rescue == 0. and not ally.last_prayer(),"unshielded damage interrupts rescue")
	ally.help(2.,true)
	var hp: float = g.power
	ally.damage(100.,front)
	g.receive_damage(100.)
	check(ally.hp == 40. and ally.rescues == 1 and ally.protection == 2. and hp == g.power,"rescue protects both")
	ally.protection = 0.
	ally.damage(150.,front)
	ally.help(10.01,false)
	check(h.stage == "failed","ten second rescue window")
	h.scene_tick(2.3)
	check(h.stage == "travel" and ally.hp == 100. and g.power == g.maximum,"restore after failed rescue")
	for i in 4:
		var f = g.add_foe(0,g.story.lini.position+g.story.forward*(i+2.))
		f.rise(2.)
		h.choose_target(f)
	var attackers: Array = g.foes.filter(func(f): return f.targeting_lini)
	check(attackers.size() == 2,"only two pursue Lini")
	if attackers.size() == 2:
		attackers[0].windup = true
		check(not g.encounters.available_attack(g,attackers[1]),"one active swing")
		g.hit_foe(attackers[0],2.,Vector3.ZERO)
		check(not attackers[0].targeting_lini and not attackers[0].windup and attackers[0].redirect == 4.,"redirect for four seconds")
	g.clean_foes()

func verify_gate():
	g.hero.position = g.story.local(Home.GATE + Vector2(0,3.9))
	g.story.lini.position = g.hero.position+g.story.forward
	h.checkpoint_index = 4
	runner.advance(1.2)
	check(h.stage == "defend" and ally.channeling and g.story.gate_push == 0.,"gate shut, Lini channeling")
	g.coins = 100
	g.stored_shields = 2
	for ward in 2:
		runner.click(MOUSE_BUTTON_RIGHT)
		runner.click(MOUSE_BUTTON_RIGHT)
		check(g.shield == 0 and h.ward_hits == 5 and g.stored_shields == 2 and g.coins == 50-ward*50,"double click buys only companion shield")
		for i in 5: ally.damage(100.,g.hero.position)
		check(h.ward_hits == 0 and ally.hp == 100.,"ward absorbs five attacks")
	runner.click(MOUSE_BUTTON_RIGHT)
	h.tick_defence(.34)
	check(g.shield == 4 and g.stored_shields == 1,"single click personal shield")
	g.clear_shield()
	ally.damage(2.,g.hero.position)
	var before: float = h.defence
	h.tick_defence(1.99)
	check(h.defence == before and h.interrupt > 0. and not ally.last_prayer(),"gate interrupt without progress loss")
	for i in 60:
		h.elapsed += 1.
		h.tick_defence(1.)
	check(g.foes.map(func(f): return f.kind) == Home.WAVE and h.defence == h.hold_time and h.stage == "defend","five iron guards and one healer must be cleared")
	g.clean_foes()
	g.hero.position = g.story.lini.position + g.story.forward * 4.
	h.tick_defence(.01)
	check(h.stage == "defend","no solo escape")
	g.hero.position = g.story.lini.position + g.story.right
	h.tick_defence(.01)
	check(h.stage == "escape","escape together")
	var wins: int = g.home_wins
	var purse: int = g.armoury.balance
	g.coins = 14
	scene(15.)
	h.complete()
	check(g.home_wins == wins+1 and g.wins == 1 and g.checkpoint.is_empty(),"separate victories and no stale save")
	check(g.armoury.balance == purse+14+(500 if wins == 0 else 0),"500 bonus only once")

func verify_kneeling():
	for robe in [true,false]:
		var actor := preload("res://arena/lini.gd").new(g.street,robe)
		g.street.add_child(actor)
		actor.animate_walk(.46,.5,.14)
		var previous := actor.head.global_position
		var jump := 0.
		for frame in 100:
			actor.kneeling_pose(true,frame/120.,1./120.)
			jump = maxf(jump,actor.head.global_position.distance_to(previous))
			previous = actor.head.global_position
		check(jump < .04 and actor.body.scale.is_equal_approx(Vector3.ONE),"fall eases out of walking without flattening the body")
		for knee in actor.knees:
			check(absf(knee.global_position.y-.106) < .002 and knee.to_global(Vector3.DOWN*.58).z > 0.,"grounded knee with foot tucked behind")
		for piece in actor.skirt.get_children():
			check(is_equal_approx(piece.get_blend_shape_value(0),1.),"cloth folded at knees")
		for frame in 75: actor.kneeling_pose(false,frame/120.,1./120.)
		check(actor.body.transform.is_equal_approx(Transform3D.IDENTITY) and actor.knees[0].rotation.is_zero_approx() and actor.skirt.get_child(0).get_blend_shape_value(0) == 0.,"rescue restores the standing model")
		actor.queue_free()

func verify_blessings():
	travel()
	g.power = 60.
	g.rest = 10.
	runner.advance(4.)
	check(absf(g.power-120.) < .1 and ally.cast_delay > 0. and ally.cooldowns[0] > 26.,"automatic hand contact and healing")
	ally.cast_delay = 0.
	ally.combat = 13.
	check(ally.choose(3) == 1,"strength priority")
	ally.cast(1)
	ally.cast_delay = 0.
	check(ally.strength == 8. and ally.choose(3) == -1,"no simultaneous offensive buffs")
	ally.strength = 0.
	check(ally.choose(1) == 2,"speed after sustained combat")
	ally.cast(2)
	check(ally.speed == 7. and ally.cooldowns[2] == 28.,"speed duration")
	ally.cast_delay = 0.
	g.cooldown_left = 24.
	g.dash_cooldown = 4.
	check(ally.choose(1) == 3,"time's grace trigger")
	ally.cast(3)
	check(g.cooldown_left == 12. and g.dash_cooldown == 2.,"grace halves both timers")
	g.receive_damage(500.)
	check(g.power == 50. and ally.exhausted == 5. and not ally.prayer and ally.invulnerable == 2.,"last prayer overrides casts")
	ally.invulnerable = 0.
	g.receive_damage(500.)
	check(h.stage == "failed","no second prayer")

func verify_route():
	g.title_screen()
	g.armoury.equipped = 0
	travel(2)
	check(is_equal_approx(Home.DISTANCE,g.story.ROUTE_DISTANCE*.9),"real shorter terrain")
	var start: Vector3 = g.hero.position
	var directions := ["↑","↗","→","↘","↓","↙","←","↖"]
	for i in 8:
		var ray := Vector2(sin(i*PI/4.),cos(i*PI/4.))
		g.hero.position = g.story.local(Home.GATE + ray * 100.)
		check(h.arrow() == directions[i],"eight-way return compass %d" % i)
	g.hero.position = start
	var stopped := []
	var elapsed := 0.
	while h.stage == "travel" and elapsed < 550.:
		if g.dash_cooldown <= 0.: g.dash(-g.story.forward)
		g.tick_run(-g.story.forward,1./30.)
		elapsed += 1./30.
		if h.checkpoint_index > stopped.size(): stopped.append(h.remaining())
	check(h.stage == "defend" and absf(elapsed-540.) < 1.,"nine-minute ideal trip, took %.2fs" % elapsed)
	check(stopped == Home.CHECKPOINTS,"all checkpoint crossings " + str(stopped))

func verify_saves():
	travel(1)
	g.coins = 81
	g.pistol.owned = true
	g.pistol.ammo = 9
	g.knives.owned = true
	g.knives.count = 2
	g.stored_shields = 3
	ally.prayer = false
	ally.cooldowns[0] = 19.
	h.snapshot()
	var file := "user://test-home-%d.cfg" % OS.get_process_id()
	check(g.save_stats(file),"write test profile")
	g.title_screen()
	g.wins = 0
	g.checkpoint = {}
	g.load_stats(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	check(Home.valid_save(g.checkpoint) and g.wins == 1,"load persisted checkpoint")
	if g.checkpoint.is_empty(): return
	g.continue_home()
	check(g.power == g.maximum and ally.hp == 100. and g.foes.is_empty() and h.enchanted and g.hard_mode,"healthy return with no attacks")
	check(g.coins == 81 and g.pistol.ammo == 9 and g.knives.count == 2 and g.stored_shields == 3,"restore inventory")
	check(not ally.prayer and ally.cooldowns[0] == 19.,"restore blessing cooldowns")
	var invalid: Dictionary = g.checkpoint.duplicate(true)
	invalid.cooldowns = [NAN]
	check(not Home.valid_save(invalid) and not Home.valid_save({}),"ignore corrupt records")
