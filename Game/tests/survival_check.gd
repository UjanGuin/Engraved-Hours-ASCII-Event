extends Node
const F = preload("res://arena/fighter.gd")
var g
var failures: Array = []
var count:= 0
func expect(ok: bool, label: String):
	count += 1
	if not ok: failures.append(label)

func click(button: MouseButton):
	var event:= InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	g._input(event)

func press_key(key: Key):
	var event:= InputEventKey.new()
	event.keycode = key
	event.pressed = true
	g._input(event)

func camo_key(down: bool):
	var event:= InputEventKey.new()
	event.keycode = KEY_G
	event.pressed = down
	g._input(event)

func advance(seconds: float, dir:= Vector3.ZERO):
	for i in ceili(seconds * 120):
		if g.mode == "run": g.tick_run(dir, 1.0 / 120.0)

func practice():
	g.begin()
	if g.mode == "map": g.resume_run()

func verify():
	practice()
	g.stored_shields = 1
	var event := InputEventMouseButton.new()
	event.pressed = true
	event.position = g.sound_button.get_global_rect().get_center()
	for button in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		event.button_index = button
		g._input(event)
	expect(g.swing == 0. and g.shield == 0,"Sound control does not attack or shield")
	g.sound_button.pressed.emit()
	expect(AudioServer.is_bus_mute(0),"Sound button mutes game audio")
	g.sound_button.pressed.emit()
	expect(not AudioServer.is_bus_mute(0),"Sound button restores game audio")
	g.title_screen()
	verify_play_counts()
	verify_outfit_perks()
	verify_title_angles()
	verify_armoury()
	verify_shield_shop()
	verify_frame_pacing()
	verify_footwork()
	verify_specialists()
	verify_reinforcements()
	verify_pursuits()
	verify_recovery_and_pursuit()
	verify_king_aura()
	verify_power_and_coins()
	verify_fragments()
	verify_win_counter()
	verify_enemy_swings()
	verify_sword_styles()
	verify_aimed_damage()
	verify_wall_clearance()
	verify_story()
	verify_fire_and_cloth()
	expect(not g.play_counter.attempted, "Test runs do not send play counts")
	practice()
	g.spawn_in=500.
	g.dash(Vector3.RIGHT)
	g.tick_run(Vector3.ZERO,.10)
	var moved:float=g.hero.position.x
	expect(moved>1.7 and g.dash_cooldown>6.8,"Space dash makes a short burst")
	g.dash(Vector3.LEFT)
	expect(g.dash_direction==Vector3.RIGHT,"Dash locked for seven seconds")
	advance(7.)
	g.dash(Vector3.LEFT)
	expect(g.dash_direction==Vector3.LEFT,"Dash recharges")
	practice()
	g.spawn_in=500.
	var escaped=g.add_foe(0,Vector3.RIGHT*1.4)
	click(MOUSE_BUTTON_LEFT)
	escaped.body.position.z=6.
	advance(.52)
	expect(escaped.power==30 and g.effects.drops.is_empty(),"An enemy leaving the blade path avoids the hit")
	verify_equipment()
	practice()
	g.spawn_in = 500.0
	var f = g.add_foe(0, Vector3(1.4, 0, 0))
	click(MOUSE_BUTTON_LEFT)
	expect(f.power==30 and g.effects.drops.is_empty(),"Windup does not cause damage or a contact mark")
	advance(.28)
	expect(f.power == 7.5 and not g.effects.drops.is_empty(), "Blade contact deals damage and marks the impact")
	click(MOUSE_BUTTON_LEFT)
	expect(f.power == 7.5, "Swing cooldown")
	advance(0.4)
	click(MOUSE_BUTTON_LEFT)
	advance(.30)
	expect(g.kills == 1 and g.score == 24 and g.coins == 2, "Light soldier rewards stay consistent")
	for rank_id in [1, 2]:
		var other = g.add_foe(rank_id, Vector3(0.8, 0, 0))
		for attempt in 10:
			if other not in g.foes: break
			g.swing = 0
			click(MOUSE_BUTTON_LEFT)
			if other in g.foes: other.body.position = Vector3(1.15, 0, 0)
			advance(.30)
	expect(g.score == 168 and g.coins == 15, "Stronger attackers grant more score and coins")
	var shop: Vector3 = g.shops[4].position
	g.hero.position = shop
	g.check_shields()
	expect(g.stored_shields == 1 and g.shield == 0 and g.coins == 9, "Walking onto a shield buys it")
	g.check_shields()
	expect(g.coins == 9, "One charge per purchase")
	g.hero.position.x += g.GRID
	g.tick_run(Vector3.ZERO, 0.01)
	expect(g.stored_shields == 1 and not g.shops[4].visible, "Intervening cell has no shield")
	g.hero.position.x += g.GRID
	g.tick_run(Vector3.ZERO, 0.01)
	expect(g.stored_shields == 2 and g.coins == 3, "Two purchases stack before activation")
	g.receive_damage(9)
	expect(g.power == 91 and g.stored_shields == 2, "Stored shields give no protection")
	click(MOUSE_BUTTON_RIGHT)
	expect(g.shield == 3 and g.stored_shields == 1 and g.guard_ring.visible, "Right click activates one of two shields")
	g.coins += 3
	g.hero.position.z -= 2 * g.GRID
	g.tick_run(Vector3.ZERO, 0.01)
	expect(g.stored_shields == 2 and g.shield == 3 and g.coins == 0, "Can buy another while a shield is active")
	for index in 3:
		for left in [2, 1, 0]:
			click(MOUSE_BUTTON_RIGHT)
			g.receive_damage(9)
			expect(g.shield == left and g.stored_shields == 2 - index and g.power == 91, "Each activation blocks three hits and preserves spares")
		if index < 2: click(MOUSE_BUTTON_RIGHT)
	g.receive_damage(26)
	expect(g.power == 65 and not g.guard_ring.visible, "Damage resumes after all shields expire")
	var heavy = g.add_foe(2, g.hero.position + Vector3.RIGHT)
	heavy.power = 50
	heavy.delay = 10.0
	heavy.quiet = 0.8
	advance(2)
	expect(g.hero.visible and not g.hidden_now, "Standing still alone cannot hide")
	camo_key(true)
	advance(0.4)
	camo_key(false)
	expect(g.cooldown_left == 0 and g.hero.visible, "Aborted fade costs no charge")
	g.receive_damage(5.)
	var wounded: float = g.power
	camo_key(true)
	advance(.5)
	expect(g.hidden_now and not g.hero.visible, "Stationary hold activates camouflage")
	expect(g.power > wounded, "Camouflage begins recovery immediately after taking damage")
	expect( not heavy.windup, "Attackers lose a hidden target")
	var before: float = g.power
	advance(1.0)
	expect(g.power > before and heavy.power > 50, "All fighters regain power")
	var hidden_power: float = g.power
	g.receive_damage(26)
	expect(g.power == hidden_power, "Hidden player cannot be hit")
	camo_key(false)
	expect(g.hero.visible and not g.hidden_now and g.cooldown_left > 28.0, "Releasing G reveals and retains cooldown")
	g.stealth(Vector3.ZERO, g.cooldown_left - 0.1)
	camo_key(true)
	g.stealth(Vector3.ZERO, 2.0)
	expect(g.hero.visible and not g.holding_camo, "Press during cooldown is rejected")
	camo_key(false)
	camo_key(true)
	g.stealth(Vector3.ZERO, 1.4)
	expect(g.hidden_now and g.cooldown_left == 30.0, "Fresh stationary hold after 30 seconds works")
	g.stealth(Vector3.ZERO, 2.98)
	expect(g.hidden_now, "Hidden for the full three seconds")
	g.stealth(Vector3.ZERO, 0.03)
	expect(g.hero.visible and not g.holding_camo, "Three second expiry requires a fresh hold")
	g.stealth(Vector3.ZERO, 30.0)
	expect( not g.hidden_now, "Holding continuously cannot chain camouflage")
	camo_key(false)
	camo_key(true)
	g.stealth(Vector3.BACK, 0.02)
	g.stealth(Vector3.ZERO, 2.0)
	expect( not g.hidden_now and g.cooldown_left == 0, "Movement cancels charging")
	camo_key(false)
	camo_key(true)
	g.stealth(Vector3.ZERO, 1.4)
	click(MOUSE_BUTTON_LEFT)
	expect(g.hero.visible and not g.hidden_now and g.cooldown_left > 29.0, "Attack breaks camouflage")
	g.clean_foes()
	g.kills = 12
	g.power = g.maximum
	g.wave = 0
	g.spawn_in = 0.
	g.encounters.tick(g, 1.)
	expect(g.foes.size() == 1 and g.foes[0].kind == F.LIGHT, "Weak attackers arrive one at a time")
	g.encounters.tick(g, 2.5)
	expect(g.foes.size() == 2, "Staggered attackers can form a group")
	g.clean_foes()
	g.wave = 1
	g.timer = 0.0
	g.encounters.wave(g)
	expect(g.foes.size() == 1 and g.foes[0].tier == 2, "Equivalent threat can spawn as one heavy attacker")
	g.receive_damage(1000)
	expect(g.mode == "over", "Death ends the run")
	practice()
	expect(g.score == 0 and g.coins == 0 and g.power == 100 and not g.hidden_now, "Restart clears run state")
	preload("res://tests/home_check.gd").new().run(self,g)

func verify_armoury():
	var path := "user://armoury-test-%d.cfg" % OS.get_process_id()
	var inventory = g.armoury
	g.load_stats(path)
	expect(inventory.balance == 50 and inventory.price(1) == 1000, "Welcome credit and first unlock")
	for prices in inventory.PRICES:
		expect(prices[1] == 300 and prices[2] == 380, "Every sword upgrades for 300 and 380 coins")
	g.ui.layer.get_node("Wallet").pressed.emit()
	var store = g.ui.layer
	store.cards[1].pressed.emit()
	expect(g.mode == "store" and store.buy.disabled, "Wallet opens the store and disables unaffordable items")
	store.switch_tab(store.OUTFITS)
	store.cards[3].pressed.emit()
	expect(store.cards.size() == g.Outfits.NAMES.size() and store.buy.disabled and not inventory.outfit_transact(3,false,g.save_stats),"Locked outfits require payment")
	inventory.balance = 25500
	expect(not inventory.outfit_transact(3,true,func(): return false) and inventory.balance == 25500 and inventory.outfit_levels[3] == 0,"Outfit save rollback")
	store.render()
	store.buy.pressed.emit()
	store.equip.pressed.emit()
	for rank in 3:
		if rank: store.buy.pressed.emit()
		expect(is_equal_approx(g.run_speed(),4.8*(1.+.15*(rank+1))),"Ranger speed by rank")
	expect(store.buy == null and inventory.balance == 0,"Ranger price and cap")
	var saved := ConfigFile.new()
	inventory.write_config(saved)
	var copy = inventory.get_script().new()
	copy.read_config(saved)
	expect(copy.outfit_levels[3] == 3 and copy.outfit_equipped == 3,"Outfit save round trip")
	inventory.read_config(ConfigFile.new())
	g.apply_costume(0)
	expect(not inventory.transact(1,false,g.save_stats), "Unowned swords cannot be equipped")
	press_key(KEY_ESCAPE)
	expect(g.mode == "title", "Escape closes the armoury")
	practice()
	g.coins = 956
	g.hero.position = g.shops[4].position
	g.check_shields()
	g.finish_run()
	g.finish_run()
	expect(inventory.balance == 1000, "Only leftover coins transfer and each run transfers once")
	g.title_screen()
	g.ui.layer.get_node("Wallet").pressed.emit()
	store = g.ui.layer
	store.cards[1].pressed.emit()
	expect(not inventory.transact(1,true,func(): return false) and inventory.balance == 1000 and inventory.levels[1] == 0, "A failed save cancels the purchase")
	store.buy.pressed.emit()
	store.equip.pressed.emit()
	expect(inventory.balance == 0 and inventory.equipped == 1 and g.skin.wisps.visible, "Buy and equip Frostveil from its card")
	g.save_stats(path)
	inventory.balance = 54
	inventory.equipped = 0
	g.load_stats(path)
	expect(inventory.balance == 0 and inventory.equipped == 1 and inventory.levels[1] == 1, "A zero wallet stays empty and the equipped sword persists")
	inventory.balance = 680
	store.render()
	store.buy.pressed.emit()
	store.buy.pressed.emit()
	expect(inventory.balance == 0 and inventory.levels[1] == 3 and store.buy == null, "Both upgrades deduct their listed cost and cap at level three")
	g.save_stats(path)
	inventory.levels[1] = 1
	g.load_stats(path)
	expect(inventory.levels[1] == 3 and inventory.power_value() == 40., "Upgraded powers persist")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	practice()
	var foe = g.add_foe(F.MEDIUM,Vector3.FORWARD*2.)
	inventory.strike(g,foe,2.,Vector3.ZERO)
	expect(foe.chilled == 2., "Frostveil chills the target")
	g.enemy_turn(foe,2.)
	expect(foe.chilled == 0., "Frostveil wears off")
	inventory.balance = 10000
	for i in range(2,6):
		inventory.transact(i,true,g.save_stats)
		inventory.transact(i,false,g.save_stats)
		practice()
		match i:
			2:
				g.dash(Vector3.RIGHT)
				expect(g.dash_cooldown == 6., "Duskwing reduces dash cooldown")
			3:
				g.power = 80.
				inventory.strike(g,g.add_foe(F.LIGHT,Vector3.RIGHT*2.),30.,Vector3.ZERO)
				expect(g.power == 86.25, "Jade Oath restores power on a sword kill")
			4:
				foe = g.add_foe(F.MEDIUM,Vector3.RIGHT*2.)
				for j in 3: inventory.strike(g,foe,5.,Vector3.ZERO)
				expect(foe.power == 35., "Emberfall adds damage every third hit")
			5:
				var center := Vector3.RIGHT * 2.
				var nearby = g.add_foe(F.HEAVY,center + Vector3.FORWARD * 2.)
				var far = g.add_foe(F.LIGHT,center + Vector3.BACK * 4.)
				var weak = g.add_foe(F.LIGHT,center + Vector3.BACK * 2.)
				weak.power = 4.
				foe = g.add_foe(F.MEDIUM,center)
				inventory.strike(g,foe,60.,Vector3.RIGHT)
				expect(nearby.power == 108.75 and far.power == 30. and g.kills == 2 and g.effects.rays.size() == 2, "Sunward spreads capped damage on a lethal strike and awards nearby kills")
				foe = g.add_foe(F.MEDIUM,center)
				for level in [2,3]:
					inventory.levels[i] = level
					inventory.strike(g,foe,12.5,Vector3.RIGHT)
				expect(nearby.power == 88.75 and foe.power == 35., "Sunward upgrades spread 70 and 90 percent without double hitting the main target")
				g.effects.tick(.21)
				expect(g.effects.rays.is_empty(), "Sunward trails expire")
	g.knives.owned = true
	g.knives.count = 0
	g.notice = ""
	g.knives.throw_knife()
	expect(g.notice == "", "No empty knife message")
	g.armoury = g.Armoury.new()
	g.title_screen()

func verify_sword_styles():
	practice()
	var blade: Node3D = g.pistol.sword
	var seen := {}
	for index in 8:
		g.clean_foes()
		g.hero.rotation.y = 0.
		var dir := Vector3.FORWARD.rotated(Vector3.UP,-index*PI/4.)
		var f = g.add_foe(F.MEDIUM,dir*1.55)
		var where: Vector3 = f.body.get_node("Body").to_global(Vector3.UP*1.49)
		g.strike(g.screen_pos(where))
		seen[g.cut.style] = true
		expect(g.hero.basis.z.is_equal_approx(Vector3.BACK) and f.power == 60., "Style %d loads without snapping or damage" % index)
		var tip: Vector3 = g.sword_tip(blade)
		var rotation := blade.global_basis.get_rotation_quaternion()
		var continuous := true
		for frame in 180:
			g.advance_cut(1./240.)
			var next: Vector3 = g.sword_tip(blade)
			var q := blade.global_basis.get_rotation_quaternion()
			if next.distance_to(tip) > .43 or q.angle_to(rotation) > .28 or next.y < .06: continuous = false
			if absf(next.distance_to(blade.global_position)-1.83) > .001: continuous = false
			tip = next
			rotation = q
		expect(continuous and g.swing == 0. and (-g.hero.basis.z).dot(dir) > .999, "Style %d follows a continuous rigid arc and recovers on target" % index)
		expect(f.power == 41.25 and g.effects.drops.back().node.position.distance_to(where) < .07, "Style %d cuts once at the clicked height" % index)
	expect(seen.size() == 8, "Eight approach directions select eight cuts")
	practice()
	g.hero.rotation.y = 0.
	var front = g.add_foe(F.LIGHT,Vector3.FORWARD*1.2)
	var rear = g.add_foe(F.MEDIUM,Vector3.BACK*1.65)
	g.strike(g.screen_pos(rear.body.position+Vector3.UP*1.43))
	expect(g.sword_aim.target == rear and g.cut.style == g.Cut.PIVOT, "A rear click takes priority over Simple's nearer front target")
	for i in 90: g.advance_cut(1./120.)
	expect(front.power == 30. and rear.power == 41.25, "The pivot hits behind without striking the front soldier")

func verify_aimed_damage():
	for gun in [false,true]:
		g.begin(false,true)
		g.resume_run()
		g.pistol.owned = gun
		g.pistol.ammo = 20
		g.pistol.equip(gun)
		for scenario in 10:
			g.clean_foes()
			g.effects.clear()
			g.hero.rotation.y = 0.
			var kind := F.KNIGHT if scenario == 7 else F.MEDIUM
			var f = g.add_foe(kind,Vector3.FORWARD*(3.8 if gun else 1.6))
			if scenario == 8: f.role = "king"
			var h: float = [2.06,1.5,.95,.42,1.46,1.835,1.835,1.835,1.835,1.835][scenario]
			var offset := .415 if scenario == 4 else (.04 if scenario == 5 else 0.)
			var point: Vector3 = f.body.get_node("Body").to_global(Vector3.UP*h) + g.camera.global_basis.x*offset*f.body.scale.x
			var cursor: Vector2 = g.screen_pos(point)
			if gun: g.pistol.fire(cursor)
			else: g.strike(cursor)
			if scenario == 9: f.body.position.x += 5.
			for frame in 95:
				if gun: g.pistol.tick(1./120.)
				else: g.advance_cut(1./120.)
			var factor: float = [1.,.85,.70,.50,.60,1.,1.,1.,1.,0.][scenario]
			var damage := roundf((22. if gun else 18.)*factor) * 1.25
			if scenario == 6: damage = f.maximum
			expect(f.power == f.maximum-damage, "%s zone %d expected %d damage, got %d" % ["Pistol" if gun else "Sword",scenario,damage,f.maximum-f.power])
			if scenario < 7:
				expect(not g.effects.drops.is_empty() and g.effects.drops.back().node.position.distance_to(point) < .08, "Contact mark matches the clicked point %d" % scenario)

func verify_specialists():
	practice()
	var seen := {}
	var density := true
	g.kills = 40
	g.power = 100.
	for i in 40:
		if i % 2 == 1: g.add_foe(F.LIGHT,Vector3.RIGHT * 2.)
		g.encounters.wave(g)
		var cost := 0
		for f in g.foes:
			seen[f.kind] = true
			cost += F.COST[f.kind]
		if cost > g.encounters.MAX_COST or g.foes.size() > 1 + i % 2: density = false
		g.clean_foes()
	expect(density and seen.size() == 9, "All nine soldiers rotate through the same wave budget")
	var weights := [45,90,175,106.25,250,68.75]
	for i in weights.size():
		var f = g.add_foe(i + F.SCOUT, Vector3.FORWARD * 1.35)
		expect(f.maximum == weights[i], "Specialist power matches its type")
		g.clean_foes()
	var twin = g.add_foe(F.TWIN, Vector3.FORWARD * 1.35)
	twin.delay = 0.
	var attacks := 0
	var second_hand := false
	for i in 240:
		var power: float = g.power
		g.enemy_turn(twin, 1./120.)
		if g.power < power:
			attacks += 1
			if twin.follow_up: second_hand = twin.weapon().get_parent().name == "OffArm"
	expect(attacks == 2 and second_hand and g.power == 72.5, "Twin Blade connects once per hand before recovering")
	g.clean_foes()
	var guard = g.add_foe(F.IRON, Vector3.FORWARD * 1.35)
	expect(not g.hit_foe(guard, 20., Vector3.FORWARD) and guard.power == 175., "Iron Guard blocks head-on attacks")
	expect(g.hit_foe(guard, 20., Vector3.RIGHT) and guard.power == 155., "Iron Guard exposes the flank")
	guard.windup = true
	guard.hurt = 0.
	expect(g.hit_foe(guard, 20., Vector3.FORWARD), "Iron Guard opens during the attack")
	var healer = g.add_foe(F.HEALER, Vector3.RIGHT * 2.)
	g.enemy_turn(healer, .01)
	expect(guard.power == 150. and guard.healing > 0., "Healer restores a wounded soldier nearby")
	g.enemy_turn(healer, .01)
	expect(guard.power == 150., "Healing has a cooldown")
	healer.special_wait = 0.
	healer.body.position = Vector3.RIGHT * 9.
	g.enemy_turn(healer,.01)
	expect(guard.power == 150., "Healing cannot reach a distant soldier")
	g.clean_foes()
	var knight = g.add_foe(F.KNIGHT, Vector3.FORWARD * 5.)
	for i in 80: g.enemy_turn(knight, 1./120.)
	expect(knight.special_wait > 0. and knight.body.position.length() < 2. and knight.body.position.z < 0., "Fallen Knight telegraphs and dashes without crossing the player")
	g.face(g.hero,Vector3.FORWARD,1.)
	g.swing = g.Cut.DURATION * .54
	g.cut_landed = false
	knight.cut_time = knight.cut_duration() * .68
	expect(g.try_clash(knight) and knight.landed and g.power == 72.5 and knight.power == 250., "A Fallen Knight's sword can clash after a dash without damage")
	g.swing = 0.
	g.Cut.reset(g.hero)
	g.clean_foes()
	var hunter = g.add_foe(F.HUNTER,Vector3.FORWARD * 6.)
	g.encounters.movement = Vector3.RIGHT * 4.8
	expect(g.encounters.target(g,hunter,.01).x > 2., "Hunter aims ahead of lateral motion")
	g.clean_foes()
	var scout = g.add_foe(F.SCOUT,g.facing * 6.)
	scout.delay = 0.
	var cloaked := false
	for i in 550:
		g.enemy_turn(scout,1./120.)
		if scout.cloak > .8: cloaked = true
		if scout.windup: break
	expect(cloaked and scout.cloak == 0. and scout.windup and scout.body.position.dot(g.facing) < 0., "Shadow Scout circles behind the player and reveals before cutting")

func verify_reinforcements():
	for variant in 4:
		practice()
		g.run_rng.seed = 340 + variant
		g.zoom = [5.75, 8.6, 9., 8.6][variant]
		var run_past := variant == 3
		var dir: Vector3 = g.story.forward if variant != 2 else g.story.forward.rotated(Vector3.UP, PI * .5)
		g.camera_view(1.,true)
		var last := 0.
		var longest := 0.
		var capped := true
		var unseen := true
		for frame in 60 * 60:
			if run_past: g.power = g.maximum
			var before: int = g.wave
			g.tick_run(dir, 1./60.)
			if before != g.wave:
				unseen = unseen and g.outside_arena_view(g.foes.back().body.position)
			g.camera_view(1./60.)
			var cost := 0
			for f in g.foes.duplicate():
				cost += F.COST[f.kind]
				if f.body.position.distance_to(g.hero.position) <= 2.4:
					if not run_past: g.reward(f)
					last = g.timer
			capped = capped and cost <= g.encounters.MAX_COST and g.foes.size() <= g.encounters.LIMIT
			longest = maxf(longest, g.timer - last)
		expect(capped and unseen, "Reinforcements enter from outside the viewport within the threat cap")
		expect(longest < 6., "Running route %d had a %.2fs gap between sword contacts" % [variant,longest])

func verify_pursuits():
	for variant in 5:
		var story_mode := variant >= 2
		g.begin(story_mode, variant == 1 or variant >= 3, variant == 4)
		g.run_rng.seed = 952 + variant
		if g.mode == "map": g.resume_run()
		if story_mode:
			for guard in g.foes.duplicate(): g.reward(guard)
			g.story.gate_push = 1.
			g.story.inside = true
			g.hero.position = g.story.local(g.story.GATE + Vector2(0,5))
		g.camera_view(1.,true)
		var dir: Vector3 = g.story.forward
		for frame in 120 * 30:
			g.tick_run(dir, 1./120.)
			g.camera_view(1./120.)
			if g.encounters.pursuer and g.encounters.pursuer.body.position.distance_to(g.hero.position) <= 3.3: break
		var scout = g.encounters.pursuer
		expect(scout != null and scout.kind == F.SCOUT and scout.body.position.distance_to(g.hero.position) <= 3.3, "Scout catches a runner in mode %d" % variant)
		if scout == null: continue
		# Isolate travel from body collisions with the other waves.
		for other in g.foes.duplicate():
			if other != scout: g.reward(other)
		var start: Vector3 = g.hero.position + g.story.origin()
		var wave_before: int = g.wave
		g.spawn_in = 1.75
		g.dash(dir)
		advance(1.6, dir)
		var distance: float = (g.hero.position + g.story.origin() - start).dot(dir)
		expect(distance > 6., "Unrestricted dash and run in mode %d traveled %.2f" % [variant, distance])
		g.camera_view(1.,true)
		advance(.25, dir)
		expect(g.wave > wave_before and g.foes.size() > 1 and g.encounters.pursuer == scout, "Regular waves arrive during a pursuit")
		g.wave = g.encounters.next_pursuit
		scout.body.position = g.hero.position - dir * 21.
		g.spawn_in = 0.
		advance(.05, dir)
		expect(g.wave > g.encounters.next_pursuit and g.encounters.pursuer == scout and g.foes.size() <= g.encounters.LIMIT, "A long chase keeps the original Scout and allows regular reinforcements within the cap")
		g.hit_foe(g.encounters.pursuer, 125., dir)
		expect(g.encounters.pursuer == null and g.encounters.cleared.has(F.SCOUT), "A Scout defeat ends the pursuit")
		g.clean_foes()
		g.camera_view(1.,true)
		g.encounters.send_pursuer(g, F.HUNTER)
		for frame in 120 * 8:
			g.tick_run(dir, 1./120.)
			if g.encounters.pursuer.body.position.distance_to(g.hero.position) <= 3.3: break
		expect(g.encounters.pursuer.body.position.distance_to(g.hero.position) <= 3.3, "Hunter catches a sprinting player")
		g.hit_foe(g.encounters.pursuer, 125., dir)
		if story_mode:
			g.clean_foes()
			g.timer = g.story.TRAVEL_SECONDS + 1.
			g.encounters.cleared.clear()
			travel(998.,0.)
			expect(g.story.king == null and g.encounters.pursuer.kind == F.SCOUT, "The mansion requires a Scout defeat")
			g.reward(g.encounters.pursuer)
			travel(998.,0.)
			expect(g.story.king == null and g.encounters.pursuer.kind == F.HUNTER, "The mansion requires a Hunter defeat")
			g.reward(g.encounters.pursuer)
			travel(998.,0.)
			expect(g.story.king != null and g.foes.size() == 1, "The King fights alone once both pursuits are cleared")

func verify_footwork():
	for tier in 3:
		practice()
		var f = g.add_foe(tier, Vector3.FORWARD * 6.)
		var dt := 1. / 120.
		f.delay = 0.
		g.enemy_turn(f, dt)
		expect(f.velocity.length() > 0. and f.velocity.length() < .2, "Soldier accelerates from rest")
		for frame in 450:
			g.enemy_turn(f, dt)
			if f.windup: break
		expect(f.windup and f.velocity.is_zero_approx(), "Soldier brakes and plants feet before the cut")
		for frame in 200:
			g.enemy_turn(f, dt)
			if f.landed: break
		expect(f.landed and g.power < 100., "Approaching soldier %d reaches a stationary player" % tier)
		var previous: Vector3 = f.body.position
		g.hit_foe(f, 1., Vector3.FORWARD * .2)
		g.enemy_turn(f, dt)
		expect(f.cut_time > 0. and f.body.position.z < previous.z, "Recoil starts during the cut")
	practice()
	var front = g.add_foe(1, Vector3.FORWARD * 1.35)
	var rear = g.add_foe(1, Vector3.FORWARD * 3.)
	var gap: float = g.BODY_RADIUS * (front.body.scale.x + rear.body.scale.x)
	var separated := true
	for frame in 240:
		g.enemy_turn(rear, 1. / 120.)
		if front.body.position.distance_to(rear.body.position) < gap - .001: separated = false
	expect(separated and absf(rear.body.position.x) > .75, "Soldiers move around each other without crossing bodies")
	g.spawn_in = 500.
	front.delay = 10.
	advance(.6, Vector3.FORWARD)
	expect(g.walk_vector.length() < .01, "A blocked player stops stepping")

func verify_recovery_and_pursuit():
	practice()
	g.spawn_in = 9999.
	g.power = 50.
	advance(1.)
	expect(is_equal_approx(g.power, 57.5), "Standing restores 7.5 power per second")
	g.power = 50.
	advance(1., Vector3.FORWARD)
	expect(is_equal_approx(g.power, 56.), "Running restores power more slowly")
	g.begin(true, true, true)
	g.clean_foes()
	g.story.inside = true
	g.story.guards_left = 0
	g.story.gate_push = 1.
	g.timer = g.story.TRAVEL_SECONDS + 1.
	approach_after_duels()
	var king = g.story.king
	g.hit_foe(king, 200., Vector3.ZERO)
	g.hero.position = g.story.local(g.story.DOOR - Vector2(0., 39.))
	var before: float = king.body.position.distance_to(g.hero.position)
	advance(2.)
	expect(is_equal_approx(king.power, 575.), "King waits three seconds after being hit before healing")
	expect(king.body.position.distance_to(g.hero.position) < before - 2., "King pursues past the former mansion leash")
	advance(2.)
	expect(is_equal_approx(king.power, 575. + 775. * .055), "King recovers the same percentage per second as soldiers")
	g.hero.position = g.story.local(g.story.DOOR - Vector2(0., 44.))
	before = king.body.position.distance_to(g.hero.position)
	advance(2.)
	expect(king.body.position.distance_to(g.hero.position) > before + 1., "King turns back when the player goes beyond 40 meters")
	var health: float = king.power
	for i in 60: g.king_turn(king, 1. / 120.)
	expect(is_equal_approx(king.power, health + king.maximum * .066 * .5), "King heals 20 percent faster on the walk back")
	g.hero.position = g.story.local(g.story.DOOR - Vector2(0., 39.))
	health = king.power
	for i in 60: g.king_turn(king, 1. / 120.)
	expect(is_equal_approx(king.power, health + king.maximum * .055 * .5), "Resuming pursuit ends the healing bonus")
	g.hero.position = g.story.local(g.story.DOOR - Vector2(0., 44.))
	for i in 600: g.king_turn(king, 1. / 120.)
	king.power = 400.
	for i in 120: g.king_turn(king, 1. / 120.)
	expect(is_equal_approx(king.power, 400. + king.maximum * .055), "King heals normally once back at the castle")
	king.body.position = g.story.local(g.story.MANSION + Vector2(6., -5.8))
	g.hero.position = g.story.local(g.story.MANSION + Vector2(0., 1.))
	before = king.body.position.distance_to(g.hero.position)
	for i in 960: g.king_turn(king, 1. / 120.)
	expect(king.body.position.distance_to(g.hero.position) < before * .4, "King enters the foyer through its opening")

func verify_fragments():
	practice()
	for tier in 3:
		g.reward(g.add_foe(tier, g.hero.position + Vector3.RIGHT * 2.))
	var clouds = g.effects.clouds
	expect(clouds.size() == 3 and clouds[0].starts.size() >= 200 and clouds[2].starts.size() > clouds[0].starts.size(), "Simultaneous kills scatter hundreds of glyphs per fighter")
	for pile in clouds:
		expect(pile.debris.get_parent() == g.effects and pile.debris.multimesh.instance_count == pile.starts.size(), "Soldier fragments live in the scene depth buffer")
		var brightest := 0.
		for i in pile.starts.size():
			brightest = maxf(brightest,pile.debris.multimesh.get_instance_color(i).v)
		expect(brightest <= .37, "Even the brightest heap flecks are muted")
	var offset := Vector3(50., 0., 30.)
	var before: Vector3 = clouds[0].origin
	g.effects.shift(offset)
	expect(clouds[0].origin.is_equal_approx(before - offset), "Fragments follow the world origin")
	g.effects.tick(clouds[0].SETTLE + 1.01)
	expect(clouds.size() == 2, "The smallest pile fades first")
	g.effects.tick(.8)
	expect(clouds.is_empty(), "Even the largest soldier pile clears after 1.8 seconds")

func verify_win_counter():
	var initial: int = g.wins
	practice()
	g.score = 96
	g.finish_run()
	g.begin(true, true, true)
	g.receive_damage(1000.)
	expect(g.wins == initial, "Practice records and story defeats do not count as wins")
	for difficulty in 3:
		g.begin(true, difficulty != 0, difficulty == 2)
		if g.mode == "map": g.resume_run()
		expect(g.camera.projection == Camera3D.PROJECTION_ORTHOGONAL and g.pistol.sword.visible, "A fresh run restores the combat view and equipment")
		g.clean_foes()
		g.story.inside = true
		g.story.guards_left = 0
		g.story.gate_push = 1.
		g.timer = g.story.TRAVEL_SECONDS + 1
		approach_after_duels()
		g.reward(g.story.king)
		expect(g.wins == initial + difficulty + 1 and g.mode == "ascension", "King defeat records the win immediately")
		g.story.tick_ascension(1.)
		expect(g.effects.clouds.back().king and g.mode == "ascension", "King fragments rise before the camera cuts")
		g.story.tick_ascension(1.2)
		expect(g.effects.clouds.is_empty() and g.mode == "ending", "King fragments clear before the reunion")
		var rescued = g.story.lini
		var outfit: bool = rescued.blossom
		var start: Vector3 = rescued.position
		expect(g.camera.projection == Camera3D.PROJECTION_PERSPECTIVE and not g.pistol.sword.visible, "Victory cuts to the courtyard camera")
		var framed := true
		var continuous := true
		var last_height: float = g.camera.position.y
		var last_yaw: float = g.camera.rotation.y
		var last_distance: float = g.camera.position.distance_to(g.story.reunion)
		for frame in int((g.story.ENDING_DURATION - .1) * 120):
			g.story.tick_ending(1. / 120.)
			if frame % 12 != 0: continue
			g.camera_view(1. / 120.)
			var height_change: float = g.camera.position.y - last_height
			var yaw_change: float = angle_difference(last_yaw, g.camera.rotation.y)
			var distance: float = g.camera.position.distance_to(g.story.reunion)
			if distance < last_distance - .001 or height_change < -.001 or height_change > 3.5 or yaw_change < -.00001 or yaw_change > .006:
				continuous = false
			last_distance = distance
			last_height = g.camera.position.y
			last_yaw = g.camera.rotation.y
			for actor in [rescued, g.hero]:
				for height in [0., 2.8]:
					var point: Vector3 = actor.position + Vector3.UP * height
					if g.camera.is_position_behind(point) or not Rect2(Vector2.ZERO, g.size).has_point(g.screen_pos(point)):
						framed = false
		expect(framed, "Both characters stay in frame as the camera pulls back")
		expect(continuous and last_height > 110., "The camera steadily orbits and rises to the full palace view")
		expect(g.story.lini == rescued and rescued.blossom == outfit and rescued.position.distance_to(start) > 10., "Lini keeps her chosen look throughout the walk home")
		g.story.tick_ending(.4)
		expect(g.home.stage == "interlude" and g.mode == "home_scene","Completion precedes the return journey")
		g.home.scene_tick(8.5)
		expect(g.power == 200. and g.maximum == 200., "Direct Level II transition starts at full 200 HP")
		g.reward(g.add_foe(F.LIGHT,g.hero.position + g.story.right * 5.))
		expect(g.maximum == 200., "First Level II kill preserves the direct transition bonus")
		expect(g.home.stage == "encounter" and g.story.lini.blossom == outfit and g.perfect_mode == (difficulty == 2),"Return carries rescued companion and difficulty")
		g.finish_run(true)
		expect(g.wins == initial + difficulty + 1 and g.mode == "over", "Ending cannot double-count a victory")
	var path := "user://test-stats-%d.cfg" % OS.get_process_id()
	var old := ConfigFile.new()
	old.set_value("run", "best", 144)
	old.set_value("test", "other", 1)
	old.save(path)
	g.load_stats(path)
	expect(g.best == 144 and g.wins == 0, "Legacy saves retain the Practice best")
	expect(not AudioServer.is_bus_mute(0),"Older profiles start with audio enabled")
	g.set_muted(true)
	g.wins = 3
	g.save_stats(path)
	g.set_muted(false)
	g.wins = 0
	g.best = 0
	g.load_stats(path)
	expect(AudioServer.is_bus_mute(0),"Mute survives profile reload")
	g.set_muted(false)
	old.load(path)
	expect(g.wins == 3 and g.best == 144 and old.get_value("test", "other") == 1, "Win count and best score survive a reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func approach_after_duels():
	g.encounters.cleared = {g.Fighter.SCOUT:true, g.Fighter.HUNTER:true}
	travel(998., 0.)

func travel(metres: float, lateral: float):
	var depth := lerpf(g.story.GATE.y, g.story.DOOR.y, metres / 1000.0)
	g.hero.position = g.story.local(Vector2(lateral, depth))
	g.tick_run(Vector3.ZERO, 1.0 / 120.0)
	g.camera_view(1.0, true)

func verify_outfit_perks():
	expect(not g.outfit_next.visible and not g.outfit_prev.visible,"Starter has no locked preview arrows")
	for rank in range(1,4):
		practice()
		g.armoury.outfit_levels.fill(rank)
		g.apply_costume(g.Outfits.DESERT)
		g.holding_camo = true
		g.stealth(Vector3.ZERO,1.)
		expect(g.hidden_now and g.hidden_left == 5.+rank,"Desert duration at rank %d" % rank)
		g.stealth(Vector3.ZERO,5.+rank)
		expect(not g.hidden_now,"Desert camouflage expires")
		g.apply_costume(g.Outfits.SUIT)
		g.strike()
		var base: float = g.Cut.DURATION + .126*absf(g.cut.turn)/PI
		expect(is_equal_approx(g.swing,base),"Suit keeps base sword speed")
		g.dash(Vector3.RIGHT)
		expect(g.dash_cooldown == 7.-rank,"Suit dash recovery at rank %d" % rank)
		g.dash_left = 0.
		g.dash_cooldown = 0.
		g.armoury.equipped = g.Armoury.DUSK
		g.armoury.levels[g.Armoury.DUSK] = rank
		g.dash(Vector3.RIGHT)
		expect(g.dash_cooldown == 7.-rank-g.armoury.power_value(),"Suit stacks with Duskwing")
		g.armoury.equipped = g.Armoury.STEEL
		g.armoury.levels[g.Armoury.DUSK] = 0
		g.dash_left = 0.
		g.swing = 0.
		g.apply_costume(g.Outfits.GUARD)
		g.strike()
		base = g.Cut.DURATION + .126*absf(g.cut.turn)/PI
		expect(is_equal_approx(g.swing,base/(1.05+.15*rank)),"Guard swing rate at rank %d" % rank)
		g.swing = 0.
		g.pistol.owned = true
		g.pistol.ammo = 2
		g.pistol.fire()
		expect(is_equal_approx(g.pistol.cooldown,g.pistol.INTERVAL*(.95-.15*rank)),"Guard recovery at rank %d" % rank)
		g.apply_costume(0)
		expect(g.outfit_power(0) == 25.*(rank-1) and g.run_speed() == 4.8,"Scout knockback and no stacked speed")
		g.title_screen()
	g.armoury.outfit_levels = [1,0,0,0,0,0]

func verify_title_angles():
	g.armoury.outfit_levels = [1,1,0,0,1,0]
	g.title_screen()
	var center: Vector2 = g.screen_pos(g.hero.position + Vector3.UP * g.PLAYER_CENTER)
	for direction in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		var cursor: Vector2 = center + direction * 110.0
		g.update_outfit_controls(cursor, .1)
		expect(g.outfit_controls.visible and (-g.hero.basis.z).dot(g.aim_direction(cursor)) > .999, "Title hover follows cursor from every side")
	var angle: float = g.hero.rotation.y
	g.update_outfit_controls(g.outfit_next.position + g.outfit_next.size * .5, .1)
	g.outfit_next.pressed.emit()
	expect(g.costume_index == 1 and is_equal_approx(g.hero.rotation.y, angle), "Switching outfits preserves preview angle")
	var palm: MeshInstance3D = g.hero.get_node("Body/OffArm").get_child(1)
	var palm_y := palm.position.y
	g.outfit_prev.pressed.emit()
	g.outfit_prev.pressed.emit()
	expect(g.costume_index == g.Outfits.SUIT and not g.coat.visible,"Midnight Suit replaces the cloak")
	expect(is_equal_approx(palm.position.y, palm_y-g.SUIT_ARM_EXTRA) and is_equal_approx(g.arm_length(), g.ARM_LENGTH+g.SUIT_ARM_EXTRA),"Midnight Suit extends its forearms")
	expect(g.field_gear.all(func(part): return not part.visible),"suit hides boots and face covering")
	g.outfit_next.pressed.emit()
	expect(g.coat.visible and g.field_gear.all(func(part): return part.visible),"returning to scout restores all original gear")
	expect(is_equal_approx(palm.position.y, palm_y),"Switching outfits restores the original hand position")
	g.update_outfit_controls(Vector2.ZERO, .1)
	expect(not g.outfit_controls.visible and g.costume_index == 0, "Leaving the preview restores idle mode")

func verify_frame_pacing():
	expect(g.frame_limit(240,240,true) == 0, "Native refresh uses one frame pacer")
	expect(g.frame_limit(240,120,true) == 120, "Manual lower frame cap is respected")
	expect(g.frame_limit(240,240,false) == 240 and g.frame_limit(-1,60,true) == 60, "Software limit works without display timing")
	practice()
	var first = g.add_foe(1,Vector3.RIGHT*3)
	g.Cut.enemy_pose(first,.52)
	first.power = 1
	g.clean_foes()
	var second = g.add_foe(1,Vector3.LEFT*4)
	expect(second.body == first.body and second.power == 60 and second.body.visible, "Wave reuses the model with fresh combat state")
	expect(second.body.get_node("Body").rotation.is_zero_approx(), "No stale swing on reused model")
	g.clean_foes()
	g.spawn_in = 9999.
	var smooth := true
	var streaming := false
	for i in 6300:
		var previous: Vector3 = g.camera.position + g.story.origin()
		g.tick_run(g.story.forward,1./120.)
		g.camera_view(1./120.)
		if i == 720: streaming = g.active_cell != Vector2i.ZERO and g.map_origin == Vector2i.ZERO
		if i > 150 and (g.camera.position + g.story.origin() - previous).distance_to(g.story.forward * .04) > .0001:
			smooth = false
	expect(streaming, "Nearby scenery streams without resetting the camera")
	expect(smooth and g.map_origin.y <= -16, "Camera keeps a steady speed through multiple world shifts")

func verify_enemy_swings():
	for kind in 4:
		practice()
		var king := kind == 3
		if king:
			g.hero.position = g.story.local(g.story.DOOR - Vector2(0,5))
			g.recenter_world()
		var start: Vector3 = g.hero.position
		var position_before: Vector3 = start + g.story.forward * (2.8 if king else 1.45)
		var f = g.add_foe(mini(kind,2),position_before,2.18 if king else 0.)
		if king: f.role = "king"
		g.face(f.body,-g.story.forward,1.)
		f.delay = 0.
		g.enemy_turn(f,1./120.)
		var blade: Node3D = f.body.get_node("Body/SwordArm/Sword")
		var previous: Vector3 = g.sword_tip(blade)
		var continuous := true
		var clean_contact := false
		for frame in 300:
			g.effects.tick(1./120.)
			var charging: bool = f.windup
			g.enemy_turn(f,1./120.)
			var tip: Vector3 = g.sword_tip(blade)
			var max_step := .16 if charging else .44
			if tip.y < .01 or tip.distance_to(previous) > max_step*f.body.scale.x: continuous = false
			if f.landed and not clean_contact:
				var contact := Geometry3D.get_closest_points_between_segments(
					blade.to_global(Vector3.UP*.20),tip,g.hero.position+Vector3.UP*.50,
					g.hero.position+Vector3.UP*(1.90+g.HEIGHT_GAIN))
				clean_contact = contact[0].distance_to(contact[1]) <= .38 + .075*f.body.scale.x and not g.effects.drops.is_empty()
			previous = tip
			if not f.windup and f.cut_time == 0.: break
		expect(continuous,"Continuous windup, swing and recovery for enemy %d" % kind)
		expect(clean_contact and g.power == [88.75,80,67.5,24][kind], "Only one blade contact damages the player for enemy %d" % kind)
		f.delay = 0.
		g.enemy_turn(f,1./120.)
		g.hero.position = f.body.position + g.story.right*8.
		var hp: float = g.power
		for i in 245:
			g.enemy_turn(f,1./120.)
			if not f.windup and f.cut_time == 0.: break
		expect(g.power == hp and not f.landed, "A dodged swing misses for enemy %d" % kind)
		g.hero.position = start
		f.body.position = position_before
		g.face(f.body,-g.story.forward,1.)
		g.face(g.hero,g.story.forward,1.)
		g.swing = g.Cut.DURATION * .54
		g.cut_landed = false
		f.aim = -g.story.forward
		f.cut_time = f.cut_duration() * .68
		expect(g.try_clash(f) and f.landed and g.cut_landed and f.impact_pause > 0., "Both blades stop on a clash for enemy %d" % kind)

func verify_story():
	for side in [-1,1]:
		expect(g.story.mansion_blocked(g.story.MANSION + Vector2(44*side,22),.5), "Outer mansion towers block movement")
		expect(g.story.mansion_blocked(g.story.MANSION + Vector2(32*side,88),.5), "Rear galleries match the deeper castle")
		expect(not g.story.mansion_blocked(g.story.MANSION + Vector2(51*side,22),.5), "Mansion perimeter is walkable")
	expect(not g.story.mansion_blocked(g.story.MANSION + Vector2(0,.85),.65), "Lini can walk out of the enlarged entrance")
	expect(g.story.mansion_blocked(g.story.MANSION + Vector2(0,10),.5), "Rear hall blocks movement")
	for difficulty in 3:
		g.begin(true, difficulty != 0, difficulty == 2)
		expect(g.foes.size() == 2 and g.story.doors.size() == 2 and not g.story.mansion.visible, "Original starting gate and two guards")
		if difficulty == 2:
			expect(g.mode == "run" and g.hard_mode and g.perfect_mode, "Perfect starts with cursor aim")
			press_key(KEY_M)
			expect(g.mode == "run" and g.map_looks == 0, "Perfect never opens a map")
			expect(not g.knives.stall.visible and not g.pistol.stall.visible, "Perfect hides regular stalls")
		else:
			expect(g.mode == "map", "Other story modes retain their opening map")
			g.resume_run()
		g.hero.position = g.story.local(g.story.GATE - Vector2(0,1))
		advance(.1, g.story.forward)
		expect(g.story.gate_push == 0.0, "Guards lock the door")
		for guard in g.foes.duplicate(): g.reward(guard)
		advance(.8)
		expect(g.story.gate_push == 0.0, "The door waits for a push")
		advance(.4, g.story.forward)
		expect(g.story.gate_push > .3 and not g.story.inside, "Both leaves move under pressure")
		advance(1.2, g.story.forward)
		expect(g.story.inside and g.story.gate_push == 1.0 and g.story_zoom_locked, "Pushing admits the player")
		verify_open_gate()
		g.hero.position = g.story.local(g.story.GATE + Vector2(0.,21.))
		g.zoom = 8.6
		g.camera_view(1.,true)
		var parapet: Vector3 = g.story.gate.position + Vector3.UP * 6.1
		expect(g.camera.is_position_in_frustum(parapet), "Gate parapet stays in frame until it scrolls away")
	g.spawn_in = 9999.0
	g.clean_foes()
	travel(168.9, -120)
	expect(not g.knives.stall.visible, "No early knife spawn")
	travel(169.1, -120)
	expect(g.knives.stall.visible and g.knives.stall.position.distance_to(g.hero.position) < 2.5, "Knives spawn beside a detour at 831 m")
	g.coins = 30
	g.hero.position = g.knives.stall.position
	advance(.02)
	expect(g.knives.count == 3 and g.coins == 0, "Knife stand purchases still work")
	travel(170.1, -120)
	expect(g.perfect.markers.size() == 1, "First flag at 170 m")
	g.hero.position = g.perfect.markers[0].position
	g.coins = 24
	advance(.02)
	expect(not g.perfect.checkpoint.is_finite(), "A checkpoint requires 25 coins")
	g.coins = 50
	advance(.1)
	expect(g.coins == 25 and g.perfect.checkpoint.is_finite(), "Checkpoint charged once")
	travel(344.9, 105)
	expect(g.perfect.markers.size() == 1, "Second interval grows by five")
	travel(345.1, 105)
	g.hero.position = g.perfect.markers[1].position
	advance(.02)
	expect(g.coins == 0 and g.perfect.checkpoint == g.perfect.locations[1], "Latest flag replaces the return point")
	travel(499.9, 220)
	expect(not g.pistol.stall.visible, "No early pistol spawn")
	travel(500.1, 220)
	expect(g.pistol.stall.visible and g.pistol.stall.position.distance_to(g.hero.position) < 2.5, "Pistol appears at 500 m on an off-axis path")
	for distance in [525.1,710.1,900.1]: travel(distance, 0)
	expect(g.perfect.markers.size() == 5, "Five checkpoint milestones")
	var second: float = g.perfect.ENCOURAGEMENT_AT
	for start in [g.perfect.DEATH_AT, second, g.perfect.RESOLVE_AT]:
		var visible_time := 0.0
		var duration: float = g.perfect.CAPTION_DURATION if start == g.perfect.DEATH_AT else g.perfect.ENCOURAGEMENT_DURATION
		for frame in roundi(duration * 120):
			var t: float = start + (frame + .5) / 120.
			if g.hud.revival_alpha(t) >= .99999 and not g.hud.revival_caption(t).is_empty():
				visible_time += 1. / 120.
		expect(is_equal_approx(visible_time, duration - 2. * g.perfect.CAPTION_FADE), "Each revival caption has its own fade and hold")
	expect(g.hud.revival_caption(.9) == "You Died!" and g.hud.revival_caption(second - .07).is_empty(), "The death title clears before the next line")
	expect(g.hud.revival_caption(second + .9) == "I haven't given up yet!" and g.hud.revival_caption(g.perfect.RESOLVE_AT + .9) == "I can do it!", "The encouragement appears in two separate captions")
	expect(g.hud.revival_caption(g.perfect.LIGHT_AT).is_empty() and is_equal_approx(g.perfect.RESOLVE_AT - second, 3.) and is_equal_approx(g.perfect.LIGHT_AT - g.perfect.RESOLVE_AT, 3.), "Both encouragement captions last three seconds and clear for the light")
	g.timer = g.story.TRAVEL_SECONDS + 1
	for i in 3:
		travel(940.0, 0)
		if i == 0: g.encounters.send_pursuer(g, F.HUNTER)
		g.maximum = 150
		var fall: Vector3 = g.hero.position
		var time: float = g.timer
		g.receive_damage(999)
		expect(g.mode == "reviving" and g.power == 0 and g.perfect.returns_left == 2 - i, "Death starts exactly one checkpoint sequence")
		press_key(KEY_ESCAPE)
		press_key(KEY_SPACE)
		click(MOUSE_BUTTON_LEFT)
		g.receive_damage(999)
		g._physics_process(g.perfect.LIGHT_AT - .01)
		expect(g.mode == "reviving" and g.timer == time and g.hero.position == fall and g.perfect.returns_left == 2 - i, "Combat, movement and controls freeze during the message")
		g._physics_process(.02)
		expect(g.audio.sounds.has("revival") and g.power == 0 and g.hero.position == fall, "Revival light starts before returning")
		g._physics_process(g.perfect.RETURN_AT - g.perfect.revival_time + .01)
		expect(g.mode == "reviving" and g.power == 100 and g.hero.position != fall, "Return happens under the light")
		g._physics_process(g.perfect.RESUME_AT - g.perfect.revival_time + .01)
		expect(g.mode == "run" and g.power == 100 and g.maximum == 100, "Revival restores exactly 100/100")
		expect(g.hero.position.distance_to(g.story.local(g.perfect.checkpoint)) < .01, "Return respects world shifts")
		expect(g.foes.is_empty() and not g.story.king_released and g.knives.count == 3, "Return clears the encounter and keeps gear")
		if i == 0:
			g.encounters.wave(g)
			expect(g.foes.size() == 1 and g.foes[0].kind == F.HUNTER, "An undefeated Hunter returns after a checkpoint revival")
			g.reward(g.foes[0])
	g.receive_damage(999)
	expect(g.mode == "over", "Fourth death ends Perfect")
	for lethal_fire in [false, true]:
		g.begin(true, true, true)
		g.clean_foes()
		g.story.inside = true
		g.story.guards_left = 0
		g.story.gate_push = 1.0
		g.timer = g.story.TRAVEL_SECONDS + 1
		g.perfect.checkpoint = Vector2(0, 400)
		approach_after_duels()
		expect(g.story.king_released and g.foes.size() == 1 and not g.perfect.visible, "King closes checkpoint purchases")
		var king_pos: Vector3 = g.story.king.body.position
		for dir in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			g.story.king.body.position = g.hero.position + g.story.world(Vector2(dir.x,-dir.y)) * 60.0
			expect(g.hud.king_direction().dot(dir) > .999, "Compass tracks the offscreen king")
		g.story.king.body.position = king_pos
		g.power = 30
		if lethal_fire:
			g.story.fire.until_burst = .01
			g.story.fire.tick(.02)
		else:
			var king = g.story.king
			king.body.position = g.hero.position + g.story.forward * 2.8
			king.aim = -g.story.forward
			g.face(king.body,king.aim,1.)
			king.delay = 0.
			for tick in 225:
				if g.mode == "run": g.king_turn(king, 1.0/120.0)
		expect(g.mode == "over" and g.power == 0 and g.perfect.returns_left == 3, "Lethal king damage ends Perfect without a revival")
		expect(not g.story.fire.visible and is_inf(g.story.fire.until_burst), "King fire stops on defeat")
	practice()
	expect(not g.perfect_mode and g.perfect.markers.is_empty(), "No checkpoint state leaks into Practice")
	g.strike()
	advance(.21)
	expect(g.effects.tracks.size() == 1, "Swing creates one continuous highlight")
	var samples: Array = g.effects.tracks[g.pistol.sword.get_instance_id()]
	expect(samples.back().at.distance_to(g.sword_tip(g.pistol.sword)) < .001, "Highlight follows the sword tip")
	advance(.4)
	expect(g.effects.tracks.is_empty(), "Glint fades after the cut")

func verify_wall_clearance():
	g.begin(true,true,true)
	g.clean_foes()
	var s = g.story
	var sword: Node3D = g.pistol.sword
	for opening in [0., .5, 1.]:
		s.gate_push = opening
		s.refresh_geometry()
		for side in [-1., 1.]:
			var panel: Node3D = s.doors[0 if side < 0 else 1]
			var outside := panel.global_basis.z
			g.hero.position = panel.to_global(Vector3(-side * 1.75,0.,.92))
			g.face(g.hero,-outside,1.)
			g.pose(g.hero,0.,0.,0.,0.)
			g.Cut.reset(g.hero)
			g.Cut.clear_walls(sword,g.hero,g)
			expect(panel.to_local(g.sword_tip(sword)).z > .25, "Resting sword clears gate at %s" % opening)
			var clear := true
			var largest_step := 0.
			for style in 8:
				g.face(g.hero,(-outside).rotated(Vector3.UP,style*PI/4.),1.)
				g.cut.begin(g.hero,-outside)
				var previous := Vector3.INF
				for frame in 121:
					g.pose_cut(frame/120.)
					var tip: Vector3 = g.sword_tip(sword)
					if previous.is_finite(): largest_step = maxf(largest_step,tip.distance_to(previous))
					previous = tip
					if panel.to_local(tip).z < .25 or absf(tip.distance_to(sword.global_position)-1.83) > .001:
						clear = false
			expect(clear,"All eight cuts keep length and clear the moving door at %s" % opening)
			expect(largest_step < .65,"Blocked cuts slide without flipping at %s" % opening)
	var section: Node3D = s.wall_sections[10]
	for face: float in [-1., 1.]:
		var normal := section.global_basis.z * face
		g.hero.position = section.position.slide(Vector3.UP) + normal * .94
		g.face(g.hero,-normal,1.)
		g.Cut.reset(g.hero)
		g.tick_run(Vector3.ZERO,1./120.)
		expect(section.to_local(g.sword_tip(sword)).z * face > .5, "Guard clears curved wall on both sides")
		var enemy = g.add_foe(F.LIGHT,g.hero.position - normal * 1.88)
		g.face(enemy.body,normal,1.)
		g.cut.begin(g.hero,-normal)
		g.swing = g.cut.duration
		g.advance_cut(g.swing)
		expect(enemy.power == 30,"Stone prevents player damage through wall")
		enemy.cut_time = enemy.cut_duration()
		g.enemy_cut(enemy,enemy.cut_time)
		expect(g.power == 100.,"Stone prevents soldier damage through wall")
		g.clean_foes()

func verify_open_gate():
	var story = g.story
	var centre: Vector3 = story.local(story.GATE)
	for side in [-1.,1.]:
		# Cross each open leaf from the passage and from the courtyard.
		g.hero.position = centre + story.forward*2.4
		g.move_fighter(g.hero,story.right*side*5.)
		var at: Vector2 = story.route(g.hero.position-centre)
		expect(at.x*side > 2.4 and at.x*side < 2.9,"dash stops at the inside face of an open door")
		for tick in 120:
			g.move_fighter(g.hero,story.right*side*.04)
		at = story.route(g.hero.position-centre)
		expect(at.x*side > 2.4 and at.x*side < 2.9,"holding sideways cannot push through the panel")
		var before_slide := at
		g.move_fighter(g.hero,story.forward*.55 + story.right*side*.18)
		at = story.route(g.hero.position-centre)
		expect(at.y-before_slide.y > .51 and at.x*side < before_slide.x*side,"slide along the open door %s -> %s" % [before_slide,at])
		g.hero.position = centre + story.forward*2.4 + story.right*side*5.
		g.move_fighter(g.hero,-story.right*side*5.)
		at = story.route(g.hero.position-centre)
		expect(at.x*side > 3.8 and at.x*side < 4.2,"outer face of the open door is solid")
		g.hero.position = centre
		g.move_fighter(g.hero,story.right*side*4.)
		at = story.route(g.hero.position-centre)
		expect(at.x*side > 2.5 and at.x*side < 2.8,"gatepost stops sideways movement")
		g.hero.position = centre + story.forward*5.
		g.move_fighter(g.hero,story.right*side*5.)
		expect(g.hero.position.distance_to(centre+story.forward*5.+story.right*side*5.) < .001,"free movement past the ends of the doors")
	g.hero.position = centre-story.forward*2.
	g.move_fighter(g.hero,story.forward*7.)
	expect(g.hero.position.distance_to(centre+story.forward*5.) < .001,"open doorway admits forward movement")
	g.move_fighter(g.hero,-story.forward*7.)
	expect(g.hero.position.distance_to(centre-story.forward*2.) < .001,"open doorway admits return movement")

func verify_power_and_coins():
	practice()
	expect(g.maximum == 100. and g.sword_damage() == 22.5, "New power and blade strength start at the same scale")
	for i in 4: g.reward(g.add_foe(F.LIGHT, Vector3.RIGHT * 2.))
	expect(g.score == 96 and g.coins == 8 and g.maximum == 106.25, "Four small kills increase power and preserve fractional score progress")
	g.reward(g.add_foe(F.LIGHT, Vector3.RIGHT * 2.))
	expect(g.score == 120 and g.coins == 11, "Crossing a hundred awards one bonus coin")
	g.reward(g.add_foe(F.KNIGHT, Vector3.RIGHT * 2.))
	expect(g.score == 320 and g.coins == 29, "A single kill can cross two hundreds")
	for i in 58: g.reward(g.add_foe(F.LIGHT, Vector3.RIGHT * 2.))
	expect(g.maximum == 200. and g.sword_damage() == 30., "64 kills reach 200 power with the original maximum sword damage")
	g.reward(g.add_foe(F.LIGHT, Vector3.RIGHT * 2.))
	expect(g.maximum == 200. and g.coins == 64 * 2 + 16 + int(g.score/100), "Score bonus is paid once and the cap holds")

func verify_king_aura():
	g.begin(true,true,true)
	g.clean_foes()
	g.story.inside = true
	g.story.guards_left = 0
	g.story.gate_push = 1.
	g.timer = g.story.TRAVEL_SECONDS + 1.
	approach_after_duels()
	var king = g.story.king
	for hz in [30,120]:
		g.power = 100.
		king.body.position = g.hero.position + g.story.forward * 2.
		var continuous := true
		for frame in hz:
			var before: float = g.power
			g.story.tick_aura(1. / hz)
			continuous = continuous and g.power < before
		expect(continuous and absf(g.power - 92.) < .01, "Aura drains continuously without attacking at %d Hz" % hz)
	king.body.position = g.hero.position + g.story.forward * 3.
	g.story.tick_aura(.75)
	expect(absf(g.power - 88.) < .01, "Aura damage falls with distance")
	king.body.position = g.hero.position + g.story.forward * 3.7
	g.story.tick_aura(1.)
	expect(not g.story.draining and absf(g.power - 88.) < .01, "Leaving aura range stops the drain")
	king.body.position = g.hero.position + g.story.forward * 2.
	g.shield = 3
	g.facing = g.story.forward
	g.story.tick_aura(1.)
	expect(not g.story.draining and g.shield == 3 and absf(g.power - 88.) < .01, "A facing shield blocks continuous exposure without spending hits")
	g.facing = -g.story.forward
	g.power = 1.
	g.story.tick_aura(.2)
	expect(g.mode == "over" and g.perfect.returns_left == 3, "Aura behind a shield can end Perfect without revival")

func verify_fire_and_cloth():
	g.begin(true, true)
	g.resume_run()
	g.clean_foes()
	g.story.inside = true
	g.story.guards_left = 0
	g.story.gate_push = 1.0
	g.timer = g.story.TRAVEL_SECONDS + 1.0
	approach_after_duels()
	var initial_zoom: float = g.zoom
	for i in 24: click(MOUSE_BUTTON_WHEEL_DOWN)
	expect(g.zoom == g.PALACE_PANORAMA and g.story.mansion.visible, "Manual panorama available at the final fight")
	expect(not g.story.waterfront.visible and g.floor_mesh.visible, "The sea is hidden during combat, even at full zoom")
	g.zoom = initial_zoom
	var fire = g.story.fire
	expect(fire.until_burst >= 5.0 and fire.until_burst <= 9.0, "King starts a 5–9 second fire cycle")
	fire.tick(fire.until_burst - .45)
	expect(fire.visible and g.power == 100, "Marked ground gives time to escape")
	var mark: Vector3 = fire.position + g.story.origin()
	g.hero.position += Vector3.RIGHT * 220.0
	g.recenter_world()
	fire.tick(.46)
	expect(g.power == 100 and mark.distance_to(fire.position + g.story.origin()) < .001, "The eruption stays put when dodged across a world shift")
	expect(fire.until_burst >= 4.98 and fire.until_burst <= 9.0, "The next burst is timed from ignition")
	g.hero.position = fire.position
	fire.tick(.01)
	fire.tick(.1)
	expect(g.power == 60, "Walking into fire takes 40 percent once")
	fire.tick(2.0)
	expect(not fire.visible, "Flames expire")
	fire.tick(fire.until_burst - .35)
	fire.tick(.36)
	expect(g.power == 20, "A fresh fire can hit again")
	g.story.defeated("king")
	expect(not fire.visible and is_inf(fire.until_burst), "Victory clears the fire")
	expect(g.story.waterfront.is_visible_in_tree() and not g.floor_mesh.visible, "The ending reveals the sea beyond the walls")
	practice()
	expect(not g.story.waterfront.visible and g.floor_mesh.visible, "Returning to Practice restores the arena floor")
	var grass: Vector3 = g.bushes.clumps[0]
	var contact: Vector3 = g.bushes.brush_at(Vector3(grass.x,0,grass.z), .5)
	expect(contact.y > .5, "A grass clump lifts the hem")
	for i in 45: g.coat.update_motion(Vector3.FORWARD * 4.8, i / 120.0, 1.0 / 120.0, contact)
	expect(g.coat.hem.y > .06 and g.coat.hem.z > .15, "Running through grass draws fabric up and back")
	for i in 120: g.coat.update_motion(Vector3.ZERO, i / 120.0, 1.0 / 120.0)
	expect(absf(g.coat.hem.y) < .005 and g.coat.hem.length() < .2, "Coat settles after leaving the grass")

func verify_equipment():
	practice()
	g.spawn_in = 999.0
	var front = g.add_foe(0, Vector3.RIGHT * 2.0)
	var back = g.add_foe(2, Vector3.RIGHT * 4.0)
	g.move_fighter(g.hero, Vector3.RIGHT * 10.0)
	var stop: float = 2.0 - g.BODY_RADIUS * (1.0 + front.body.scale.x)
	expect(absf(g.hero.position.x - stop) < 0.001, "Solid enemy stops a fast crossing")
	g.move_fighter(g.hero, Vector3(1, 0, 1))
	expect(g.hero.position.z > 0.9 and g.hero.position.distance_to(front.body.position) > 0.85, "Can slide around a fighter")
	g.move_fighter(back.body, Vector3.LEFT * 12.0)
	expect(back.body.position.x > front.body.position.x + 0.9, "Foes cannot pass through one another")
	g.clean_foes()
	g.stored_shields = 2
	g.activate_shield()
	advance(6.95)
	expect(g.shield == 3 and g.guard_ring.visible, "Shield still covers the player just before seven seconds")
	advance(0.05)
	expect(g.shield == 0 and not g.guard_ring.visible and g.stored_shields == 1, "Shield expires at seven seconds with spare intact")
	var pickup: Vector3 = g.pistol.stall.position
	expect(is_equal_approx(pickup.length(), 38.0), "The single Practice pistol is 38 meters from spawn")
	g.hero.position = Vector3(52, 0, 26)
	g.tick_run(Vector3.ZERO, 0.01)
	var map_offset:= Vector3(g.map_origin.x, 0, g.map_origin.y) * float(g.GRID)
	expect(pickup.is_equal_approx(g.pistol.stall.position + map_offset), "Exploring keeps the pistol at its original world position")
	g.hero.position = g.pistol.stall.position
	g.coins = 24
	g.tick_run(Vector3.ZERO, 0.01)
	expect( not g.pistol.owned and g.coins == 24 and not g.pistol.ammo_crate.visible, "Pistol needs 25 coins and ammo starts hidden")
	g.coins = 25
	g.tick_run(Vector3.ZERO, 0.01)
	expect(g.pistol.owned and g.pistol.ammo == 20 and g.coins == 0 and not g.pistol.stall.visible, "Walking over pistol pays once and grants 20 rounds")
	g.hero.position = Vector3.ZERO
	expect(g.pistol.equipped and g.pistol.held.visible, "Buying the pistol equips it")
	var nearby = g.add_foe(0, Vector3.RIGHT * 1.4)
	press_key(KEY_P)
	expect( not g.pistol.equipped and g.pistol.sword.visible and g.swing == 0 and nearby.power == 30 and g.pistol.ammo == 20, "P equips the sword without attacking")
	click(MOUSE_BUTTON_LEFT)
	advance(.29)
	expect(nearby.power == 7.5 and g.pistol.ammo == 20, "Click uses the selected sword")
	g.clean_foes()
	g.swing = 0.0
	press_key(KEY_P)
	expect(g.pistol.equipped and g.pistol.ammo == 20, "P re-equips the pistol without firing")
	front = g.add_foe(0, Vector3.RIGHT * 4.0)
	back = g.add_foe(1, Vector3.RIGHT * 6.0)
	click(MOUSE_BUTTON_LEFT)
	press_key(KEY_F)
	g.pistol.tick(0.1)
	expect(front.power == 30 and g.pistol.ammo == 19 and g.pistol.rounds.size() == 1, "Click launches one travelling round and enforces cooldown")
	g.pistol.tick(0.4)
	expect(front.power == 2.5 and back.power == 60 and g.pistol.rounds.is_empty(), "Shot hits the first enemy at range for 27.5 damage")
	g.pistol.tick(0.1)
	press_key(KEY_F)
	front.body.position.z = 2.0
	g.pistol.tick(0.52)
	expect(front.power == 2.5 and back.power == 32.5, "Target can dodge and the round continues straight")
	g.clean_foes()
	for i in 18:
		press_key(KEY_F)
		g.pistol.tick(0.7)
	press_key(KEY_F)
	expect(g.pistol.ammo == 0 and g.pistol.ammo_crate.visible and g.pistol.rounds.is_empty(), "All 20 rounds spent and missed shots expire")
	g.hero.position = g.pistol.ammo_crate.position
	g.coins = 5
	g.tick_run(Vector3.ZERO, 0.01)
	expect(g.coins == 5 and g.pistol.ammo == 0, "Ammo refill needs six coins")
	g.hero.position.z -= 2.0
	g.tick_run(Vector3.ZERO, 0.01)
	g.coins = 12
	g.hero.position = g.pistol.ammo_crate.position
	g.tick_run(Vector3.ZERO, 0.01)
	g.tick_run(Vector3.ZERO, 0.01)
	expect(g.coins == 6 and g.pistol.ammo == 10 and not g.pistol.ammo_crate.visible, "A single walk-over buys ten rounds exactly once")

func capture(path: String):
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func verify_play_counts():
	var counter = g.play_counter
	var path := "user://test-count-%d" % OS.get_process_id()
	expect(counter.payload(true) == '{"first_play":true}' and counter.payload(false) == '{"first_play":false}', "The report contains one boolean only")
	counter.remember_success(HTTPRequest.RESULT_TIMEOUT, 0, path)
	counter.remember_success(HTTPRequest.RESULT_SUCCESS, 401, path)
	expect(not FileAccess.file_exists(path), "Network and HTTP errors do not claim a first play")
	counter.remember_success(HTTPRequest.RESULT_SUCCESS, 204, path)
	expect(FileAccess.file_exists(path), "A successful report persists the local flag")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func bench(return_trip := false) -> Dictionary:
	var count_foes := 8
	if return_trip:
		g.wins = 1
		g.begin_home(true,false)
		g.home.scenes.stop_music()
		g.home.enchanted = true
		g.home.set_stage("travel")
		count_foes = 5
	else: practice()
	g.spawn_in = 999.0
	for i in count_foes:
		var f = g.add_foe(i % 3, g.hero.position + Vector3(cos(i * TAU / count_foes), 0, sin(i * TAU / count_foes)) * 3.5)
		if return_trip: f.rise(2.)
	Engine.max_fps = 0
	var frames: Array[float] = []
	var start:= Time.get_ticks_usec()
	var prev:= start
	var drawn:= Engine.get_frames_drawn()
	while Time.get_ticks_usec() - start < 9000000:
		await get_tree().process_frame
		if drawn == Engine.get_frames_drawn(): continue
		drawn = Engine.get_frames_drawn()
		var now:= Time.get_ticks_usec()
		if now - start > 1000000: frames.append((now - prev) / 1000.0)
		prev = now
		g.reveal()
		g.power = g.maximum
		if return_trip:
			g.home.ally.hp = 100.
			g.home.ally.recovery = 3.
			g.home.ally.grace = 1.
			g.home.ally.strength = 5.
			if g.shield == 0:
				g.stored_shields = 1
				g.activate_shield()
		g.zoom = 5.75 + sin((now - start) / 1000000.0) * 1.6
	frames.sort()
	return {"gpu": RenderingServer.get_video_adapter_name(), "size": str(g.surface.size), "frames": frames.size(), "p99_ms": frames[int(frames.size() * 0.99)], "worst_ms": frames.back()}

func run(host, args: PackedStringArray):
	g = host
	g.audio.enabled = false
	var path:= ""
	for a in args:
		if a.begins_with("--output="): path = a.trim_prefix("--output=")
	var result: Dictionary
	if args.has("--benchmark"): result = await bench(args.has("--home"))
	elif args.has("--arena-preview"):
		g.set_physics_process(false)
		if args.has("--outfit-store"):
			g.open_store()
			g.ui.layer.switch_tab(2)
			g.ui.layer.select_sword(2)
			await capture(path + "-store.png")
			get_tree().quit()
			return
		if args.has("--outfits"):
			g.set_process(false)
			g.ui.hide()
			g.camera_view(1.,true)
			var sheet := Image.create(300*g.COSTUME_NAMES.size(),1080,false,Image.FORMAT_RGB8)
			for i in g.COSTUME_NAMES.size():
				g.apply_costume(i)
				for side in 2:
					g.hero.rotation.y = 3.42 + side*PI
					g.coat.reset_motion()
					g.coat.update_motion(Vector3.ZERO,0.,.016)
					for wait in 5: await get_tree().process_frame
					await RenderingServer.frame_post_draw
					var shot := get_viewport().get_texture().get_image()
					var centre: Vector2 = g.screen_pos(g.hero.position+Vector3.UP*g.PLAYER_CENTER)/g.size*Vector2(shot.get_size())
					var factor := shot.get_height()/540.
					var rect := Rect2i(Vector2i(centre-Vector2(150.,270.)*factor),Vector2i(300*factor,540*factor))
					var panel := shot.get_region(rect)
					panel.resize(300,540,Image.INTERPOLATE_LANCZOS)
					panel.convert(Image.FORMAT_RGB8)
					sheet.blit_rect(panel,Rect2i(0,0,300,540),Vector2i(i*300,side*540))
			sheet.save_png(path+"-outfits.png")
			get_tree().quit()
			return
		await capture(path + "-title.png")
		practice()
		g.add_foe(1, Vector3(-2.25, 0, -1.75))
		await capture(path + "-arena.png")
		g.zoom = 2.95
		g.camera_view(1.0, true)
		await capture(path + "-close.png")
		g.clean_foes()
		g.notice_time=0.
		g.zoom=3.9
		g.add_foe(1,Vector3(1.55,0,-.78))
		g.strike()
		for i in 65:
			g.tick_run(Vector3.ZERO,1./240.)
			if g.cut_landed: break
		g.effects.tick(.04)
		g.camera_view(1.,true)
		await capture(path+"-contact.png")
		result = {"captured": true}
	else:
		verify()
		result = {"checks": count, "failures": failures}
	print("ENGRAVED HOURS ", JSON.stringify(result))
	get_tree().quit(0 if failures.is_empty() else 1)


func attack_once(foe):
	foe.delay = 0.
	for i in 360:
		g.enemy_turn(foe,1./120.)
		if foe.landed: return

func verify_shield_shop():
	practice()
	var a = g.armoury
	var old: Array = a.shield_levels.duplicate()
	var old_equipped: int = a.shield_equipped
	var old_balance: int = a.balance
	a.balance = 20000
	for i in 6:
		expect(a.shield_transact(i,true,g.save_stats),"Shield unlock %d" % i)
		expect(a.shield_transact(i,false,g.save_stats),"Shield equip %d" % i)
	var previous_targets: Array = a.shield_targets
	a.shield_targets = [F.HUNTER,F.SCOUT]
	g.stored_shields = 0
	for direction in [g.story.right,-g.story.forward,g.story.forward]:
		var kind := F.SCOUT if direction == -g.story.forward else F.HUNTER
		var attacker = g.add_foe(kind,g.hero.position+direction*1.45)
		var before: float = g.power
		attack_once(attacker)
		expect(attacker.landed and g.power == before and g.shield_fx.blocks.size() == 1,"First strike shows a dynamic pane")
		if not g.shield_fx.blocks.is_empty():
			var blade: Node3D = attacker.weapon()
			var closest := Geometry3D.get_closest_point_to_segment(g.shield_fx.blocks[0].at,blade.to_global(Vector3.UP*.20),g.sword_tip(blade))
			expect(closest.distance_to(g.shield_fx.blocks[0].at) < .001,"Dynamic pane anchors to the blade")
		g.shield_fx.tick(.25)
		expect(g.shield_fx.blocks.size() == 1,"Pane stays readable through contact")
		g.shield_fx.tick(.2)
		expect(g.shield_fx.blocks.is_empty(),"Pane fades after impact")
		for frame in 180:
			if attacker.cut_time <= 0.: break
			g.enemy_turn(attacker,1./120.)
		attacker.landed = false
		attack_once(attacker)
		expect(g.power < before and g.shield_fx.blocks.is_empty(),"Repeat strikes bypass automatic protection")
		g.clean_foes()
	expect(g.shield_debt == 1 and g.shield_partial == 0,"Three automatic blocks create one shield debt")
	var foe = g.add_foe(F.SCOUT,Vector3.LEFT*2.)
	foe.auto_guard_attempt = true
	expect(not g.try_auto_guard(foe,g.hero.position),"Debt caps automatic blocks")
	g.coins = 6
	g.hero.position = g.shops[4].position
	g.check_shields()
	expect(g.shield_debt == 0 and g.stored_shields == 0,"Pickup pays shield debt")
	a.shield_equipped = 2
	g.stored_shields = 1
	g.activate_shield()
	var hp: float = foe.power
	g.absorb_hit(foe.body.position,false,foe,20.)
	expect(is_equal_approx(foe.power,hp-5.),"Mirror returns one quarter damage")
	a.shield_levels = old
	a.shield_targets = previous_targets
	a.shield_equipped = old_equipped
	a.balance = old_balance
	practice()
