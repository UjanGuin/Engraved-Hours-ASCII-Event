extends Node3D

const PRICE:= 25
const SPEED:= 15.0
const RANGE:= 9.0
const INTERVAL:= 0.52
const PRACTICE_STALL := Vector2(38.0, 0.0)
const PALACE_STALL_ROUTE := Vector2(11.0, 1260.0)
const AMMO_PRICE:= 6
const REFILL:= 10
const AMMO_OFFSET:= Vector3(4.6, 0, 3.4)
var game
var owned:= false
var equipped:= false
var ammo:= 0
var at_ammo:= false
var cooldown:= 0.0
var at_stall:= false
var stall:= Node3D.new()
var ammo_crate:= Node3D.new()
var held: Node3D
var sword: Node3D
var arm: Node3D
var rounds: Array[Dictionary] = []

func setup(host):
	game = host
	ammo_crate.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(stall)
	var display: Node3D = game.street.pistol_model(stall)
	display.position.y = 0.68
	display.rotation.y = 1.85
	display.scale = Vector3.ONE * 1.8
	stall.hide()
	add_child(ammo_crate)
	game.street.part(ammo_crate, "box", Vector3(0, 0.22, 0), Vector3(0.61, 0.4, 0.37), Color("#75613d"))
	game.street.part(ammo_crate, "box", Vector3(0, 0.44, 0), Vector3(0.68, 0.08, 0.41), Color("#d4b575"))
	for x in [ - 0.18, 0.0, 0.18]:
		game.street.part(ammo_crate, "box", Vector3(x, 0.24, 0.195), Vector3(0.052, 0.21, 0.022), Color("#f1d7a3"))
	ammo_crate.hide()
	arm = game.hero.get_node("Body/SwordArm")
	sword = arm.get_node("Sword")
	held = game.street.pistol_model(arm)
	held.position = Vector3(0, - 0.5, - 0.03)
	held.hide()

func reset():
	show()
	owned = false
	ammo = 0
	at_ammo = false
	ammo_crate.hide()
	at_stall = false
	cooldown = 0.0
	stall.hide()
	equip(false)
	clear_flights()

func clear_flights():
	for round_data in rounds: round_data.view.queue_free()
	rounds.clear()

func place_stall():
	var spacing: float = 2.0 * game.GRID
	var origin: Vector3 = Vector3(game.map_origin.x, 0, game.map_origin.y) * game.GRID
	var route: Vector2 = PALACE_STALL_ROUTE if game.story_run else PRACTICE_STALL
	if game.perfect_mode: route = game.perfect.pistol_route
	stall.visible = not owned and route.is_finite()
	if stall.visible: stall.position = game.story.local(route)
	var relative: Vector3 = game.hero.position + origin - AMMO_OFFSET
	ammo_crate.position = Vector3(roundf(relative.x / spacing) * spacing, 0, roundf(relative.z / (spacing * 1.5)) * spacing * 1.5) + AMMO_OFFSET - origin
	ammo_crate.visible = owned and ammo == 0

func check_purchase():
	if owned:
		var on_ammo: bool = game.hero.position.distance_squared_to(ammo_crate.position) < 0.76
		if ammo == 0 and on_ammo and not at_ammo:
			if game.coins >= AMMO_PRICE:
				game.coins -= AMMO_PRICE
				ammo = REFILL
				ammo_crate.hide()
				game.audio.play("found")
				game.message("Ammo collected   •   10 rounds")
			else: game.message("10 rounds cost 6 coins")
		at_ammo = on_ammo and ammo == 0
		return
	if not stall.visible: return
	var near: bool = game.hero.position.distance_squared_to(stall.position) < 0.76
	if near and game.coins >= PRICE:
		game.coins -= PRICE
		owned = true
		equip(true)
		ammo = 20
		stall.hide()
		game.audio.play("found")
		game.message("Pistol equipped   •   Click to fire, P for sword", 2.5)
	elif near and not at_stall:
		game.message("Pistol costs 25 coins")
	at_stall = near

func equip(use_pistol: bool):
	equipped = owned and use_pistol
	held.visible = equipped
	sword.visible = not equipped

func fire(cursor := Vector2.INF):
	if game.mode != "run" or not owned or cooldown > 0.0 or game.swing > 0.0: return
	equip(true)
	if ammo <= 0:
		game.message("Find ammo   •   10 rounds for 6 coins")
		return
	ammo -= 1
	if ammo == 0: ammo_crate.show()
	game.reveal()
	game.last_seen = game.hero.position
	var direction: Vector3 = game.attack_direction(INF, cursor)
	game.facing = direction
	game.face(game.hero, direction, 1.0)
	cooldown = INTERVAL
	var view: MeshInstance3D = game.street.part(self, "box", game.hero.position + Vector3.UP * (1.31 + game.LEG_EXTENSION), Vector3(0.069, 0.069, 0.42), Color("#ffe6a2"))
	view.rotation.y = atan2( - direction.x, - direction.z)
	rounds.append({"view": view, "direction": direction, "remaining": RANGE})

func rebase(offset: Vector3):
	for round_data in rounds: round_data.view.position -= offset

func tick(dt: float):
	cooldown = maxf(0.0, cooldown - dt)
	if equipped:
		arm.rotation = Vector3(1.18, 0, 0)
		held.rotation.x = -1.18
	for i in range(rounds.size() - 1, -1, -1):
		var shot:= rounds[i]
		var position_on_floor: Vector3 = shot.view.position
		position_on_floor.y = 0.0
		var distance:= minf(SPEED * dt, shot.remaining)
		var first:= INF
		var target = null
		for f in game.foes:
			var offset: Vector3 = f.body.position - position_on_floor
			var along: float = offset.dot(shot.direction)
			var radius: float = game.BODY_RADIUS * f.body.scale.x + 0.035
			var chord_sq:= radius * radius - (offset.length_squared() - along * along)
			if chord_sq < 0.0: continue
			var half_chord:= sqrt(chord_sq)
			if along + half_chord < 0.0: continue
			var entry:= maxf(0.0, along - half_chord)
			if entry <= distance and entry < first:
				first = entry
				target = f
		if target != null:
			game.hit_foe(target, game.sword_damage() + 4.0, shot.direction * 0.1)
		else:
			shot.view.position += shot.direction * distance
			shot.remaining -= distance
			if shot.remaining > 1e-05: continue
		shot.view.queue_free()
		rounds.remove_at(i)
