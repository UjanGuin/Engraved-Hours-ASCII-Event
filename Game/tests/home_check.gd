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

func run(t, game):
	g = game
	runner = t
	g.title_screen()
	g.wins = 0
	g.home_wins = 0
	g.begin_home(true,false)
	check(g.mode == "title","locked before a Level I victory")
	g.wins = 1
	verify_starting_power()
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
		for frame in 96:
			if h.stage == "counter": break
			runner.advance(1./120.)
		check(h.stage == "counter" and first.power == original and first.recoil == Vector3.ZERO and g.effects.drops.size() <= prior_drops,"intangible first contact with sword %d" % sword)
		check(g.swing > 0. and g.cut_landed and g.hit_pause == 0.,"hollow contact keeps the sword moving")
		var swing_left: float = g.swing
		runner.advance(.025)
		check(g.swing < swing_left and g.swing > 0.,"follow through plays during counter")
		if sword == 0:
			var initial: Vector3 = g.hero.position
			runner.advance(.52,g.story.right)
			runner.click(MOUSE_BUTTON_LEFT)
			check(g.swing > 0. and initial.distance_to(g.hero.position) > .25,"move and attack again during counter")
			runner.advance(2.,g.story.right)
			check(initial.distance_to(g.hero.position) > 5. and g.effects.tracks.is_empty(),"keep moving as soldier changes position without a spiral")
			check(first.power == original and h.stage == "counter","repeat hit cannot harm the soldier")
		if sword == 1:
			runner.advance(3.1-h.elapsed)
			runner.click(MOUSE_BUTTON_RIGHT)
			check(h.stage == "counter" and h.shield_queued,"early shield click waits for the counter")
			runner.advance(.4)
		else:
			runner.advance(3.6)
			check(h.stage == "lesson" and g.stored_shields == 1,"free tutorial shield")
			if sword == 2:
				var guard_at: Vector3 = first.body.position
				check((guard_at-g.story.lini.position).dot(g.story.right) > 1.05,"soldier is visible beside Lini")
				var drift := 0.
				for frame in 576:
					runner.advance(1./120.)
					drift = maxf(drift,first.body.position.distance_to(guard_at))
				check(drift < .06 and ally.hp < 80.,"guard holds ground over repeated attacks")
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
		var planted: Vector3 = first.body.position
		var protected_hp: float = ally.hp
		var panel = g.frost_shield
		check(panel.visible and not g.guard_ring.visible and panel.scale.x > 1. and panel.scale.y == 1.,"wide rectangular barrier")
		var edge: float = panel.PANEL_WIDTH * panel.scale.x * .5
		check(is_zero_approx(panel.surface_depth(0.)) and panel.surface_depth(edge) < 0. and is_equal_approx(panel.surface_depth(-edge),panel.uprights[0].position.z),"curved glass meets both rails")
		for i in 4:
			var protected_walk := true
			for frame in 260:
				if h.scenes.hit > i: break
				for actor: Node3D in [g.hero,g.story.lini]:
					var local: Vector3 = panel.to_local(actor.position)
					var x: float = local.x*panel.scale.x
					if absf(x)+.42 > edge or local.z+.42 > panel.surface_depth(x): protected_walk = false
				if panel.overlaps_body(first.body.position,.4): protected_walk = false
				h.scene_tick(1./120.)
				if i == 0 and frame == 35: check(first.body.position.is_equal_approx(planted),"no glide as the first shield rises")
			check(protected_walk,"pair stays behind the curved glass throughout block %d, sword %d" % [i,sword])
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
		check(h.stage == "travel" and h.total_damage == original and g.kills == 1 and g.checkpoint.is_empty(),"duel leads to travel")
	for ranged in ["Pistol","Knife"]:
		g.begin_home(true,false)
		g.pistol.owned = true
		g.pistol.ammo = 2
		g.knives.owned = true
		g.knives.count = 2
		scene(8.4)
		if ranged == "Pistol":
			g.pistol.fire()
			var round_view: Node3D = g.pistol.rounds[0].view
			check(round_view.scale.is_equal_approx(Vector3(.028,.028,.105)),"aim preserves the small round")
			var muzzle := round_view.position
			g.pistol.tick(.01)
			check(is_equal_approx(muzzle.distance_to(round_view.position),.27),"bullet speed after aiming")
		else: g.knives.throw_knife()
		runner.advance(.4)
		check(h.stage == "counter" and h.weapon == ranged,"first hit by " + ranged)
		runner.advance(3.6)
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
	verify_walk_heading()
	verify_emergence()
	verify_towers()
	verify_tower_pass()
	verify_light_pairs()
	verify_friendly_fire()
	verify_panes()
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

func verify_emergence():
	travel(1)
	for kind in 9:
		var f = g.add_foe(kind,g.hero.position+g.story.right*4.)
		var torso: Node3D = f.body.get_node("Body")
		f.rise(.64)
		var planted := true
		var hands := []
		for limb in f.climb.limbs:
			var grip: Vector3 = torso.transform*(limb.arm.transform*f.Climb.GRIP)
			hands.append(grip)
			if absf(grip.y-.108) > .001: planted = false
		var height: float = (torso.transform*f.Climb.SHOULDER).y
		for frame in 30:
			f.rise(1./120.)
			for i in 2:
				var arm: Node3D = f.climb.limbs[i].arm
				var grip: Vector3 = torso.transform*(arm.transform*f.Climb.GRIP)
				if grip.distance_to(hands[i]) > .002: planted = false
		check(planted and (torso.transform*f.Climb.SHOULDER).y > height+.2,"soldier %d pushes up with planted hands" % kind)
		f.rise(.61)
		check(f.climb == null and torso.transform.is_equal_approx(Transform3D.IDENTITY) and torso.get_node("LegL").visible and f.weapon().is_visible_in_tree(),"soldier %d restores combat pose after 1.5s" % kind)
		g.clean_foes()

func verify_towers():
	travel(1)
	g.story.lini.position = g.hero.position
	var foe = g.add_foe(F.LIGHT,g.hero.position+g.story.right*5.)
	foe.rise(2.)
	var full: float = g.maximum
	check(Home.TOWERS.size() == 15,"fifteen single towers on the road")
	g.encounters.movement = -g.story.forward*4.8
	for i in Home.TOWERS.size():
		var radius: float = Home.TOWERS[i]*Home.DISTANCE/900.
		var approach := Home.GATE + Vector2(0.,radius+25.)
		g.hero.position = g.story.local(approach)
		h.tick_towers(0.)
		var centre: Vector3 = h.towers[0].position
		check(h.towers[0].visible and absf(centre.distance_to(g.story.local(approach-Vector2(0.,25.)))-2.45)<.01,"tower appears beside straight path")
		if i > 0:
			check(h.road_sites[i].distance_to(h.road_sites[i-1]) > 2.*Home.TOWER_VISIBILITY,"tower visibility does not overlap")
		g.hero.position = centre+g.story.forward*6.1
		g.power = full
		h.tick_towers(1.)
		check(h.towers[0].visible and h.towers[0].position.is_equal_approx(centre) and not h.towers[1].visible and g.power == full and not g.story.draining,"tower %d safe outside range" % i)
		g.hero.position = centre+g.story.forward*5.9
		h.tick_towers(1.)
		check(g.story.draining and absf(g.power-full*(1.-.16/5.9)) < .01,"tower %d drains at the new outer edge" % i)
		g.power = full
		g.hero.position = centre+g.story.forward*3.2
		g.story.lini.position = centre+g.story.right*2.
		foe.body.position = centre-g.story.right*2.
		h.tick_towers(1.)
		check(absf(g.power-full*.95) < .01 and ally.hp == 100. and foe.power == foe.maximum,"tower %d drains only the player" % i)
		g.hero.position = centre+g.story.forward*2.
		g.facing = -g.story.forward
		g.shield = 4
		g.update_shield_view()
		for frame in 120: h.tick_towers(1./120.)
		check(absf(g.power-full*.87) < .02 and g.shield == 4 and g.story.draining,"tower %d bypasses a facing shield continuously" % i)
		g.clear_shield()
		g.move_fighter(g.hero,-g.story.forward*5.)
		check((g.hero.position-centre).dot(g.story.forward) > Home.Tower.RADIUS,"solid tower base")
		g.hidden_now = true
		var hp: float = g.power
		h.tick_towers(1.)
		check(not g.story.draining and g.power == hp,"camouflage stops tower exposure")
		g.hidden_now = false
	var entrance: Vector3 = g.story.local(Home.GATE + Vector2(0.,Home.GATE_TOWER_DEPTH))
	var clearance: float = entrance.distance_to(g.story.local(h.road_sites[Home.TOWERS.size()-1]))
	check(clearance > 2.*Home.TOWER_VISIBILITY,"last road tower clears before gate pair by %.2f" % clearance)
	g.hero.position = entrance
	g.power = full
	h.tick_towers(1.)
	check(h.towers[0].visible and h.towers[1].visible and g.story.draining,"both gate towers visible and active")
	check(absf(g.power-full*(1.-.32/Home.GATE_TOWER_SPREAD)) < .02,"both gate towers drain on centre line")
	for i in 2:
		var tower: Node3D = h.towers[i]
		var side: Vector3 = g.story.right * (-1. if i == 0 else 1.)
		check(tower.position.is_equal_approx(entrance+side*Home.GATE_TOWER_SPREAD),"gate towers flank the road")
		g.hero.position = tower.position + g.story.forward*2.
		g.power = full
		h.tick_towers(1.)
		check(g.story.draining and absf(g.power-full*.92) < .02,"each gate tower drains independently")
		g.move_fighter(g.hero,-g.story.forward*5.)
		check(g.hero.position.distance_to(tower.position) > Home.Tower.RADIUS,"both gate bases solid")
	g.hero.position = g.story.local(Home.GATE+Vector2(0.,4.))
	h.tick_towers(.1)
	check(h.towers[0].visible and h.towers[1].visible and not g.story.draining,"gate defence starts beyond tower reach")
	travel(2)
	var turn := Home.GATE + Vector2(0.,Home.TOWERS[0]*Home.DISTANCE/900.+24.)
	g.hero.position = g.story.local(turn)
	g.story.lini.position = g.hero.position + g.story.forward*2.
	g.camera_view(1.,true)
	g.encounters.movement = g.story.world(Vector2(.64,-.77))*4.8
	h.tick_towers(.01)
	check(absf(h.road_sites[0].x)>12.,"first prediction follows the diagonal")
	g.encounters.movement = -g.story.forward*4.8
	for frame in 160:
		g.tick_run(-g.story.forward,1./30.)
		g.camera_view(1./30.)
	check(g.story.draining and h.fixed_sites.has(0) and absf(h.road_sites[0].x)<4.,"turn before visibility still encounters tower")
	travel(2)
	for i in Home.TOWERS.size():
		var radius: float = Home.TOWERS[i]*Home.DISTANCE/900.
		var side := 1. if i%2 else -1.
		var crossing := Home.GATE + Vector2(side*.6,.8)*radius
		var heading := Vector2(-side*.28,-.96)
		g.encounters.movement = g.story.world(heading)*4.8
		g.hero.position = g.story.local(crossing-heading*25.)
		h.tick_towers(0.)
		var anchor: Vector3 = h.towers[0].position
		check(h.towers[0].visible and absf(anchor.distance_to(g.story.local(crossing))-2.45)<.01,"tower intercepts diagonal detour %d" % i)
		g.encounters.movement = Vector3.ZERO
		g.hero.position = g.story.local(crossing)
		h.tick_towers(.01)
		check(g.story.draining and h.towers[0].position.is_equal_approx(anchor),"tower stays planted on approach %d" % i)

func verify_tower_pass():
	travel(1)
	var size := Vector2(g.surface.size)
	var frame := Rect2(Vector2.ZERO,size)
	for gate in [false,true]:
		var centre := Home.GATE + Vector2(0.,Home.GATE_TOWER_DEPTH if gate else Home.DISTANCE*Home.TOWERS[0]/900.)
		var world: Vector3 = g.story.local(centre)
		for zoom in [2.85,8.6,9.]:
			g.zoom = zoom
			var clipped := false
			var visible_after_pass := false
			for step in range(-12,145):
				g.hero.position = world - g.story.forward*step*.25
				g.story.lini.position = g.hero.position + g.story.forward*1.5
				h.tick_towers(0.)
				g.camera_view(1.,true)
				for tower in h.towers:
					if not tower.visible: continue
					for height in [1.,3.,5.,6.5,7.8]:
						var point: Vector3 = tower.position + Vector3.UP*height
						if not frame.has_point(g.camera.unproject_position(point)): continue
						if step > 40: visible_after_pass = true
						if g.camera.is_position_behind(point): clipped = true
			check(not clipped,"tower clears camera plane at zoom %.2f (gate %s)" % [zoom,gate])
			if zoom > 8.: check(visible_after_pass,"tower crown stays on screen after passing")

func verify_friendly_fire():
	travel()
	var front: Vector3 = g.facing
	var origin: Vector3 = g.hero.position
	g.story.lini.position = origin + front*1.6
	var coins: int = g.coins
	g.strike()
	for frame in 90: g.advance_cut(1./120.)
	check(is_equal_approx(ally.hp,100.-g.sword_damage()*.5),"a sword swing hurts Lini once")
	var hp: float = ally.hp
	g.story.lini.position = origin + front*3.
	g.knives.count = 2
	g.knives.throw_knife()
	g.knives.tick(.5)
	check(ally.hp < hp and g.knives.airborne.is_empty(),"knife stops on Lini")
	hp = ally.hp
	g.pistol.owned = true
	g.pistol.ammo = 2
	g.pistol.fire()
	g.pistol.tick(.5)
	check(ally.hp < hp and g.pistol.rounds.is_empty(),"bullet stops on Lini")
	hp = ally.hp
	g.story.lini.position += g.story.right*2.
	g.pistol.tick(1.)
	g.pistol.fire()
	g.pistol.tick(.5)
	check(ally.hp == hp and g.coins == coins and g.kills == 0,"misses spare Lini and friendly hits give no rewards")
	g.story.lini.position = origin + front*3.
	var guard = g.add_foe(F.HEAVY,origin + front*1.65)
	guard.rise(2.)
	g.pistol.tick(1.)
	g.pistol.ammo = 1
	g.pistol.fire()
	g.pistol.tick(.5)
	check(guard.power < guard.maximum and ally.hp == hp,"a soldier stops a bullet before it reaches Lini")
	g.clean_foes()
	ally.hp = 1.
	g.knives.tick(1.)
	g.knives.throw_knife()
	g.knives.tick(.5)
	check(ally.down() and ally.fallen == 10.,"friendly hit opens normal rescue window")

func verify_light_pairs():
	for difficulty in 3:
		travel(difficulty)
		g.kills = 24
		g.encounters.movement = -g.story.forward*4.8
		g.encounters.wave(g)
		check(g.foes.size() == 2 and g.wave == 1,"a pair shares one travel wave")
		for f in g.foes:
			check(f.kind == F.LIGHT and f.corrupted and g.outside_arena_view(f.body.position),"light soldiers emerge offscreen")
		g.clean_foes()
		g.wave = 0
		g.power = g.maximum*.3
		g.encounters.wave(g)
		check(g.foes.size() == 1,"no paired ambush at low power")
		g.power = g.maximum
		g.wave = 0
		for i in 3: g.add_foe(F.LIGHT,g.hero.position+g.story.right*(3.+i*2.))
		g.encounters.wave(g)
		check(g.foes.size() == g.encounters.LIMIT,"single remaining travel slot is respected")
		g.clean_foes()
		g.encounters.movement = Vector3.ZERO

func verify_walk_heading():
	for rate in [30,60,120,240]:
		travel(1)
		var lini: Node3D = g.story.lini
		var toward: Vector3 = g.story.right
		lini.position = g.hero.position-toward*5.
		g.face(lini,-toward,1.)
		var dt: float = 1./rate
		var aligned := true
		var steady_steps := 0
		for i in rate:
			var before := lini.position
			ally.tick(dt)
			var step := lini.position-before
			if step.length() < 2.5*dt: continue
			steady_steps += 1
			if -lini.basis.z.normalized().dot(step.normalized()) < .75: aligned = false
		check(aligned and steady_steps > rate/5.,"Lini turns into a run at %d Hz" % rate)
		var mark: Vector3 = lini.position+g.story.forward*2.
		for i in ceili(rate*.35):
			g.story.walk_to(lini,mark,dt,-g.story.forward)
		check(-lini.basis.z.normalized().dot(g.story.forward) > .98,"scripted steps face travel before idle at %d Hz" % rate)

func verify_panes():
	travel(1)
	var saved: int = g.armoury.shield_equipped
	g.armoury.shield_equipped = -1
	var front: Vector3 = -g.story.forward
	var side := Vector3.UP.cross(front)
	var origin: Vector3 = g.hero.position
	var lini: Node3D = g.story.lini
	lini.position = origin+side*1.6+front*.55
	g.facing = front
	g.shield = 4
	g.update_shield_view()
	var pane = g.frost_shield
	check(not pane.overlaps_body(lini.position,.42),"shared glass leaves room for Lini's shoulders")
	var foe = g.add_foe(F.LIGHT,origin+front*4.+side*.8)
	foe.rise(2.)
	g.move_fighter(foe.body,-front*8.)
	check((foe.body.position-pane.position).dot(front) > .4,"a fast soldier cannot cross the curved panel")
	check(not g.body_fits(foe.body,pane.position.slide(Vector3.UP)),"no emergence in the glass")
	foe.body.position = origin+front*4.+side*3.
	g.move_fighter(foe.body,-front*8.)
	check((foe.body.position-origin).dot(front) < -2.,"a soldier can go around the end")
	lini.position = origin+side*.8-front*1.5
	g.move_fighter(lini,front*6.)
	check((lini.position-pane.position).dot(front) < -.4,"Lini cannot walk out through the shared shield")
	lini.position = origin-front*2.
	foe.body.position = origin+front*3.
	g.update_shield_view()
	g.move_fighter(g.hero,front*4.)
	g.update_shield_view()
	check((foe.body.position-g.hero.position).dot(front) > 1.25,"a carried shield stops before sweeping through a soldier")
	g.hero.position = origin
	lini.position = origin-side*2.
	g.armoury.shield_equipped = 4
	foe.targeting_lini = true
	foe.body.position = lini.position+front*3.
	g.update_shield_view()
	g.move_fighter(foe.body,-front*6.)
	check((foe.body.position-g.split_shield.position).dot(front) > .4,"Splitglass protects Lini's side")
	g.clear_shield()
	g.move_fighter(foe.body,-front*6.)
	check(foe.body.position.distance_to(lini.position) < 1.1,"broken panes leave no collision behind")
	foe.body.position = origin+front*1.06
	var planted: Vector3 = foe.body.position
	g.shield = 4
	g.update_shield_view()
	check(foe.body.position == planted and not pane.overlaps_body(planted,g.BODY_RADIUS*foe.body.scale.x),"raising a pane in close quarters leaves the soldier planted")
	foe.body.position = origin+front*3.+side*.53
	g.update_shield_view()
	g.move_fighter(foe.body,-front*6.)
	check((foe.body.position-pane.position).dot(front) > .4,"a fast strike cannot cross the outer rail")
	g.clear_shield()
	g.armoury.shield_equipped = saved
	g.clean_foes()

func verify_spacing(difficulty: int):
	travel(difficulty)
	g.story.lini.position = g.hero.position-g.story.forward*4.
	var pursuer = g.add_foe(F.LIGHT,g.story.lini.position-g.story.forward*1.4)
	pursuer.rise(2.)
	g.encounters.movement = g.story.forward*4.8
	ally.velocity = Vector3.ZERO
	var old_position: Vector3 = g.story.lini.position
	ally.tick(1./30.)
	check((g.story.lini.position-old_position).dot(g.hero.position-old_position) > 0.,"Lini follows the player instead of backtracking on an old trail")
	g.clean_foes()
	g.encounters.movement = Vector3.ZERO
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
	check(lini.position.distance_to(g.hero.position) < 2.7,"stays near a shared shield")
	var ray: Vector3 = g.hero.position.direction_to(lini.position)
	g.move_fighter(g.hero,ray*4.)
	check((lini.position-g.hero.position).dot(ray) > .89,"cannot dash through Lini")
	var toward := lini.position.direction_to(enemy.body.position)
	g.move_fighter(lini,toward*8.)
	check((enemy.body.position-lini.position).dot(toward) > .7,"Lini cannot walk through soldiers")

func verify_ally():
	h.checkpoint_index = 1
	h.snapshot()
	var emerging = g.add_foe(F.LIGHT,g.hero.position+g.story.right*2.)
	emerging.rise(.7)
	emerging.body.position = g.hero.position
	g.enemy_turn(emerging,.01)
	check(emerging.emerging == 1.5 and emerging.body.position.distance_to(g.hero.position) > 1.5,"reposition occupied ground before emergence")
	g.clean_foes()
	g.dash(-g.story.forward)
	runner.advance(3.,-g.story.forward)
	var gap: float = g.hero.position.distance_to(g.story.lini.position)
	check(ally.detail.trail.multimesh.visible_instance_count > 0 and not ally.detail.trail.material_override.no_depth_test,"footprints respect scene depth")
	check(gap >= 1.25 and gap <= 2.4 and not ally.steps.is_empty(),"catch up after dash with footprints, gap %.3f" % gap)
	var current_gap: float = g.hero.position.distance_to(g.story.lini.position)
	var next: Vector3 = h.limit_step(g.hero.position+g.story.right*20.)
	check(next.distance_to(g.story.lini.position) > current_gap and next.distance_to(g.story.lini.position) < g.hero.position.distance_to(g.story.lini.position+g.story.right*20.),"soft Lini tether never snaps the player backwards")
	var returning: Vector3 = h.limit_step(g.hero.position.move_toward(g.story.lini.position,1.))
	var hold: Vector3 = g.story.lini.position
	g.story.lini.position = g.hero.position+g.story.forward*13.
	check(h.limit_step(g.hero.position-g.story.forward*.1).is_equal_approx(g.hero.position),"no snap when Lini is already beyond range")
	g.story.lini.position = hold
	check(returning.is_equal_approx(g.hero.position.move_toward(g.story.lini.position,1.)),"inward movement remains free")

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
	var before_rescue: float = g.power
	ally.help(1.4,true)
	check(g.power == before_rescue,"no cost for partial rescue")
	g.receive_damage(2.)
	check(ally.down() and ally.rescue == 0. and not ally.last_prayer(),"unshielded damage interrupts rescue")
	before_rescue = g.power
	ally.help(2.,true)
	ally.help(2.,true)
	check(g.power == before_rescue-5. and g.rest >= 3.,"rescue costs 5 HP exactly once")
	var hp: float = g.power
	ally.damage(100.,front)
	g.receive_damage(100.)
	check(ally.hp == 40. and ally.rescues == 1 and ally.protection == 2. and hp == g.power,"rescue protects both")
	ally.protection = 0.
	ally.damage(150.,front)
	g.power = 3.
	ally.help(2.,true)
	check(g.power == 1. and ally.hp == 40. and h.stage == "travel","a rescue cannot kill the player")
	ally.protection = 0.
	ally.damage(150.,front)
	ally.help(10.01,false)
	check(h.stage == "failed","ten second rescue window")
	verify_revival("Lini has fallen")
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

	g.stored_shields = 1
	g.activate_shield()
	ally.hp = 0.
	g.update_shield_view()
	check(g.frost_shield.visible and g.frost_shield.arc_depth > 0.,"normal panel when Lini is down")
	g.clear_shield()
	ally.hp = 100.
	g.update_shield_view()

func verify_gate():
	g.hero.position = g.story.local(Home.GATE + Vector2(0,3.9))
	g.story.lini.position = g.hero.position+g.story.forward
	var previous = g.add_foe(F.LIGHT,g.hero.position+g.story.forward*8.)
	previous.rise(2.)
	previous.power = 13.
	previous.quiet = 2.
	h.checkpoint_index = Home.CHECKPOINTS.size()
	runner.advance(1.2)
	check(h.stage == "defend" and ally.channeling and g.story.gate_push == 0.,"gate shut, Lini channeling")
	check(g.foes == [previous] and previous.power == 13. and not h.ambush_sent and h.defence == 0.,"travel soldier survives at the gate and delays ambush")
	g.hit_foe(previous,100.,Vector3.ZERO)
	h.tick_defence(.01)
	var limit := 4
	var hunters: int = g.foes.filter(func(f): return f.kind == F.HUNTER).size()
	var scouts: int = g.foes.filter(func(f): return f.kind == F.SCOUT).size()
	check(h.ambush_sent and hunters == 3 and scouts == (4 if g.hard_mode else 3) and g.foes.size() == hunters+scouts,"one simultaneous Hunter and Shadow Scout ambush")
	var planted: Vector3 = g.story.lini.position
	for frame in 60: ally.tick(1./120.)
	check(planted.is_equal_approx(g.story.lini.position) and ally.channeling,"Lini stands still while opening the gate")
	g.coins = 100
	g.stored_shields = 2
	runner.click(MOUSE_BUTTON_RIGHT)
	check(g.shield == 4 and g.stored_shields == 1,"instant personal shield at the gate")
	runner.click(MOUSE_BUTTON_RIGHT)
	check(g.stored_shields == 1 and g.coins == 100,"double click never buys an extra shield")
	g.clear_shield()
	ally.damage(2.,g.hero.position)
	var before: float = h.defence
	h.elapsed += 1.99
	h.tick_defence(1.99)
	check(ally.hp == 98. and h.defence == before and h.interrupt > 0. and not ally.last_prayer(),"unshielded damage interrupts opening without progress loss")
	check(g.foes.size() == hunters+scouts and h.defenders == 0,"no reinforcements on top of the ambush")
	g.clean_foes()
	for i in 9:
		h.elapsed += 1.
		h.tick_defence(1.)
	check(g.foes.size() == limit and g.foes.all(func(f): return f.kind == F.IRON),"four Iron Guards start the second wave")
	var bounded := true
	for i in 8:
		var guard = g.foes.front()
		g.retire_foe(guard)
		g.foes.erase(guard)
		h.elapsed += 2.
		h.tick_defence(2.)
		if i < 3:
			check(h.iron_guards_sent == 5+i and g.foes.all(func(f): return f.kind == F.IRON),"one Iron Guard replaces each of the first three losses")
		var healers: int = g.foes.filter(func(f): return f.kind == F.HEALER).size()
		if g.foes.size() != limit or healers > 1: bounded = false
	check(bounded and h.defenders == limit+8,"gate refills past six soldiers without stacking healers")
	h.elapsed += h.hold_time
	h.tick_defence(h.hold_time)
	check(h.defence == h.hold_time and h.stage == "defend" and g.foes.size() == limit,"clear remaining guards after opening finishes")
	g.clean_foes()
	g.hero.position = g.story.lini.position + g.story.forward * 4.
	h.elapsed += 5.
	h.tick_defence(5.)
	check(h.stage == "defend" and g.foes.is_empty(),"no new attackers at 100% and no solo escape")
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

func verify_starting_power():
	var veil: int = g.Outfits.VEIL
	var saved_rank: int = g.armoury.outfit_levels[veil]
	var saved_outfit: int = g.costume_index
	g.apply_costume(g.Outfits.SCOUT)
	for difficulty in 3:
		travel(difficulty)
		check(g.maximum == 100. and g.power == 100., "fresh Level II begins at 100 HP")
		for i in 4:
			g.reward(g.add_foe(F.LIGHT,g.hero.position + g.story.right * 4.))
		check(g.maximum == 106.25, "four kills raise maximum HP by 6.25")
		h.checkpoint_index = 1
		h.snapshot()
		g.continue_home()
		check(g.maximum == 106.25 and g.power == 106.25, "continued checkpoint restores earned power")
		for i in 60:
			g.reward(g.add_foe(F.LIGHT,g.hero.position + g.story.right * 4.))
		check(g.maximum == 200., "64 Level II kills reach the cap")
		g.checkpoint = {}
	for rank in range(1,4):
		g.title_screen()
		g.armoury.outfit_levels[veil] = rank
		g.apply_costume(veil)
		travel(rank-1)
		var start := 120. + 10. * rank
		check(g.maximum == start and g.power == start, "Moonveil menu start at rank %d" % rank)
		for i in 4:
			g.reward(g.add_foe(F.LIGHT,g.hero.position + g.story.right * 4.))
		check(g.maximum == start + 6.25, "Moonveil grows from its own starting HP")
		h.checkpoint_index = 1
		h.snapshot()
		g.continue_home()
		check(g.power == start + 6.25, "Moonveil checkpoint keeps earned HP")
		g.checkpoint = {}
	g.title_screen()
	g.armoury.outfit_levels[veil] = saved_rank
	g.apply_costume(saved_outfit)

func verify_blessings():
	travel()
	var blade: Node3D = g.pistol.sword
	var spot: Vector3 = blade.to_global(Vector3.UP*1.28).slide(Vector3.UP)
	var soldier = g.add_foe(F.LIGHT,spot)
	soldier.rise(2.)
	g.Cut.idle_guard(blade,g.hero,g,1./120.)
	check(blade.global_basis.y.normalized().dot(Vector3.UP) > .98,"resting blade lifts clear of the soldier")
	g.clean_foes()
	g.power = g.maximum * .3
	g.rest = 10.
	var lit := false
	var nearest := INF
	for i in 480:
		runner.advance(1./120.)
		if ally.detail.motes.multimesh.visible_instance_count > 0: lit = true
		if ally.touch > 0.:
			var palm: Vector3 = g.story.lini.hands[1].global_position
			nearest = minf(nearest,palm.distance_to(g.hero.get_node("Body/OffArm").to_global(Vector3(0,-g.arm_length()-.04,-.03))))
	check(lit and ally.detail.motes.multimesh.visible_instance_count == 0,"hand particles appear and fade")
	check(nearest < .16,"hand reaches player during blessing, gap %.3f" % nearest)
	check(absf(g.power-g.maximum*.6) < .1 and ally.cast_delay > 0. and ally.cooldowns[0] > 26.,"automatic hand contact and healing")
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
	check(g.power == g.maximum*.25 and ally.exhausted == 5. and not ally.prayer and ally.invulnerable == 2.,"last prayer overrides casts")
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
	var seen := {}
	var exposed := {}
	var elapsed := 0.
	while h.stage == "travel" and elapsed < 550.:
		if g.dash_cooldown <= 0.: g.dash(-g.story.forward)
		g.tick_run(-g.story.forward,1./30.)
		g.camera_view(1./30.)
		if h.towers[0].visible and not h.towers[1].visible:
			var index: int = h.road_sites.size()-1
			if h.tower_in_view(h.road_sites[index]): seen[index] = true
			if g.story.draining: exposed[index] = true
		elapsed += 1./30.
		if h.checkpoint_index > stopped.size(): stopped.append(h.remaining())
	check(h.stage == "defend" and absf(elapsed-540.) < 1.,"nine-minute ideal trip, took %.2fs" % elapsed)
	check(stopped == [675,450,225] and g.perfect.markers.size() == 3,"three evenly spaced checkpoint crossings " + str(stopped))
	check(seen.size() == 15 and exposed.size() == 15,"all 15 towers enter the moving camera and drain on a full sprint")

func has_continue_button() -> bool:
	for button in g.ui.layer.find_children("*","Button",true,false):
		if button.text == "Continue Level II": return true
	return false

func verify_revival(caption: String):
	check(g.mode == "reviving" and g.hud.revival_caption(1.) == caption,"checkpoint first caption")
	g.perfect.tick_revival(g.perfect.LIGHT_AT+.01)
	check(g.mode == "reviving" and h.stage == "failed","hold until light covers the scene")
	g.perfect.tick_revival(g.perfect.RETURN_AT-g.perfect.LIGHT_AT)
	check(g.mode == "reviving" and h.stage == "travel" and g.perfect.revival_time >= g.perfect.RETURN_AT,"restore during light")
	g.perfect.tick_revival(g.perfect.RESUME_AT-g.perfect.RETURN_AT)
	check(g.mode == "run","play resumes after fade")

func verify_saves():
	g.checkpoint = {}
	g.begin_home(true,true)
	h.scenes.stop_music()
	h.set_stage("travel")
	check(not h.has_checkpoint and g.checkpoint.is_empty(),"no free starting checkpoint")
	h.fail()
	scene(2.4)
	check(g.mode == "title" and not has_continue_button(),"no checkpoint ends the run")
	g.begin_home(true,true)
	h.scenes.stop_music()
	h.set_stage("travel")
	g.hero.position = g.story.local(Home.GATE + Vector2(0.,Home.DISTANCE*.75))
	g.story.lini.position = g.hero.position + g.story.right*2.
	h.tick(.01)
	check(g.perfect.markers.size() == 1 and g.checkpoint.is_empty(),"flag is optional")
	g.hero.position = g.story.local(g.perfect.locations[0])
	g.coins = 24
	h.tick(.01)
	check(g.coins == 24 and not h.has_checkpoint,"cannot buy without 25 coins")
	g.coins = 50
	h.tick(.01)
	h.tick(.01)
	check(h.has_checkpoint and g.coins == 25 and g.checkpoint.coins == 25,"pay exactly once")
	h.fail()
	verify_revival("You Died!")
	check(h.stage == "travel" and g.coins == 25 and h.has_checkpoint,"restore paid checkpoint")
	check(g.perfect.returns_left == 2 and g.checkpoint.returns_left == 2,"first failure uses one revival")
	h.snapshot()
	g.continue_home()
	check(g.perfect.returns_left == 2,"another flag and continuing preserve the revival count")
	for remaining in [1,0]:
		h.fail()
		verify_revival("You Died!")
		check(h.stage == "travel" and g.perfect.returns_left == remaining and h.has_checkpoint == (remaining > 0),"revivals remaining %d" % remaining)
	g.hero.position = g.story.local(Home.GATE + Vector2(0.,Home.DISTANCE*.5))
	h.tick(.01)
	check(g.perfect.markers.is_empty(),"no paid flags after the last revival")
	h.fail()
	scene(2.4)
	check(g.mode == "title" and g.checkpoint.is_empty(),"fourth failure ends the run")
	travel(1)
	g.armoury.outfit_levels[g.Outfits.SUIT] = 1
	g.apply_costume(g.Outfits.SUIT)
	g.coins = 81
	g.pistol.owned = true
	g.pistol.ammo = 9
	g.knives.owned = true
	g.knives.count = 2
	g.stored_shields = 3
	ally.prayer = false
	ally.cooldowns[0] = 19.
	h.checkpoint_index = 1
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
	g.title_screen()
	check(has_continue_button(),"unfinished run can be continued after reload")
	g.continue_home()
	check(g.power == g.maximum and ally.hp == 100. and g.foes.is_empty() and h.enchanted and g.hard_mode,"healthy return with no attacks")
	check(g.costume_index == g.Outfits.SUIT and not g.coat.visible,"restore Midnight Suit from checkpoint")
	check(g.coins == 81 and g.pistol.ammo == 9 and g.knives.count == 2 and g.stored_shields == 3,"restore inventory")
	check(not ally.prayer and ally.cooldowns[0] == 19.,"restore blessing cooldowns")
	var invalid: Dictionary = g.checkpoint.duplicate(true)
	invalid.erase("returns_left")
	check(Home.valid_save(invalid),"older checkpoint without a revival count")
	invalid.returns_left = 4
	check(not Home.valid_save(invalid),"reject excessive revivals")
	invalid = g.checkpoint.duplicate(true)
	invalid.cooldowns = [NAN]
	check(not Home.valid_save(invalid) and not Home.valid_save({}),"ignore corrupt records")
	invalid = g.checkpoint.duplicate(true)
	invalid.step = 0
	check(not Home.valid_save(invalid),"ignore legacy automatic opening saves")
	invalid.step = 4
	check(not Home.valid_save(invalid),"new runs cannot buy a fourth checkpoint")
	for step in [4,5]:
		var old: Dictionary = g.checkpoint.duplicate(true)
		old.version = 1
		old.step = step
		old.position = Home.GATE + Vector2(0.,190. if step == 4 else 16.)
		check(Home.valid_save(old),"old late checkpoint still accepted")
		g.checkpoint = old
		g.continue_home()
		h.tick(.01)
		check(h.checkpoint_index == 3 and h.here().distance_to(old.position) < .01 and g.perfect.markers.is_empty(),"legacy location preserved without extra flags")
	runner.press_key(KEY_ESCAPE)
	g.finish_run()
	check(g.mode == "title" and g.checkpoint.is_empty() and not has_continue_button(),"End run retires the bought checkpoint")
	check(g.save_stats(file),"persist ended run")
	g.load_stats(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	g.title_screen()
	check(g.checkpoint.is_empty() and not has_continue_button(),"ended checkpoint stays gone after reload")
