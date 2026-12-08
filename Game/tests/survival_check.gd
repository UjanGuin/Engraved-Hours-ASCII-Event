extends Node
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

func verify():
	g.begin()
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
	g.begin()
	g.spawn_in=500.
	var escaped=g.add_foe(0,Vector3.RIGHT*1.4)
	click(MOUSE_BUTTON_LEFT)
	escaped.body.position.z=6.
	advance(.52)
	expect(escaped.power==24 and g.effects.drops.is_empty(),"An enemy leaving the blade path avoids the hit")
	verify_equipment()
	g.begin()
	g.spawn_in = 500.0
	var f = g.add_foe(0, Vector3(1.4, 0, 0))
	click(MOUSE_BUTTON_LEFT)
	expect(f.power==24 and g.effects.drops.is_empty(),"Windup does not cause damage or a contact mark")
	advance(.28)
	expect(f.power == 6 and not g.effects.drops.is_empty(), "Blade contact deals damage and marks the impact")
	click(MOUSE_BUTTON_LEFT)
	expect(f.power == 6, "Swing cooldown")
	advance(0.4)
	click(MOUSE_BUTTON_LEFT)
	advance(.30)
	expect(g.kills == 1 and g.score == 24 and g.coins == 2, "Kill rewards match enemy power")
	for rank_id in [1, 2]:
		var other = g.add_foe(rank_id, Vector3(0.8, 0, 0))
		for attempt in 10:
			if other not in g.foes: break
			g.swing = 0
			click(MOUSE_BUTTON_LEFT)
			if other in g.foes: other.body.position = Vector3(1.15, 0, 0)
			advance(.30)
	expect(g.score == 168 and g.coins == 14, "Stronger attackers grant more score and coins")
	var shop: Vector3 = g.shops[4].position
	g.hero.position = shop
	g.check_shields()
	expect(g.stored_shields == 1 and g.shield == 0 and g.coins == 8, "Walking onto a shield buys it")
	g.check_shields()
	expect(g.coins == 8, "One charge per purchase")
	g.hero.position.x += g.GRID
	g.tick_run(Vector3.ZERO, 0.01)
	expect(g.stored_shields == 1 and not g.shops[4].visible, "Intervening cell has no shield")
	g.hero.position.x += g.GRID
	g.tick_run(Vector3.ZERO, 0.01)
	expect(g.stored_shields == 2 and g.coins == 2, "Two purchases stack before activation")
	g.receive_damage(9)
	expect(g.power == 91 and g.stored_shields == 2, "Stored shields give no protection")
	click(MOUSE_BUTTON_RIGHT)
	expect(g.shield == 3 and g.stored_shields == 1 and g.guard_ring.visible, "Right click activates one of two shields")
	g.coins += 4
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
	camo_key(true)
	advance(1.4)
	expect(g.hidden_now and not g.hero.visible, "Stationary hold activates camouflage")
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
	g.spawn_wave()
	expect(g.foes.size() > 1, "Weak attackers arrive as a group")
	g.clean_foes()
	g.wave = 1
	g.timer = 0.0
	g.spawn_wave()
	expect(g.foes.size() == 1 and g.foes[0].tier == 2, "Equivalent threat can spawn as one heavy attacker")
	g.receive_damage(1000)
	expect(g.mode == "over", "Death ends the run")
	g.begin()
	expect(g.score == 0 and g.coins == 0 and g.power == 100 and not g.hidden_now, "Restart clears run state")

func verify_equipment():
	g.begin()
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
	expect( not g.pistol.equipped and g.pistol.sword.visible and g.swing == 0 and nearby.power == 24 and g.pistol.ammo == 20, "P equips the sword without attacking")
	click(MOUSE_BUTTON_LEFT)
	advance(.29)
	expect(nearby.power == 6 and g.pistol.ammo == 20, "Click uses the selected sword")
	g.clean_foes()
	g.swing = 0.0
	press_key(KEY_P)
	expect(g.pistol.equipped and g.pistol.ammo == 20, "P re-equips the pistol without firing")
	front = g.add_foe(0, Vector3.RIGHT * 4.0)
	back = g.add_foe(1, Vector3.RIGHT * 6.0)
	click(MOUSE_BUTTON_LEFT)
	press_key(KEY_F)
	g.pistol.tick(0.1)
	expect(front.power == 24 and g.pistol.ammo == 19 and g.pistol.rounds.size() == 1, "Click launches one travelling round and enforces cooldown")
	g.pistol.tick(0.4)
	expect(front.power == 2 and back.power == 48 and g.pistol.rounds.is_empty(), "Shot hits the first enemy at range for 22 damage")
	g.pistol.tick(0.1)
	press_key(KEY_F)
	front.body.position.z = 2.0
	g.pistol.tick(0.52)
	expect(front.power == 2 and back.power == 26, "Target can dodge and the round continues straight")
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

func bench() -> Dictionary:
	g.begin()
	g.spawn_in = 999.0
	for i in 8: g.add_foe(i % 3, Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0)) * 3.5)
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
	if args.has("--benchmark"): result = await bench()
	elif args.has("--arena-preview"):
		g.set_physics_process(false)
		await capture(path + "-title.png")
		g.begin()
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
