extends Node3D
const StrikeAim = preload("res://arena/strike_aim.gd")

const PRICE:= 25
const SPEED:= 27.0
const RANGE:= 9.0
const INTERVAL:= 0.52
var shot_interval := INTERVAL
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
var elevation := 0.
var grip_rotation := Quaternion(Vector3.RIGHT,-1.18)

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
	elevation = 0.
	grip_rotation = Quaternion(Vector3.RIGHT,-1.18)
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
	elif game.home.active: route = game.home.START + Vector2(-1.4,-game.home.DISTANCE * .44)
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
	var aim := StrikeAim.new()
	aim.pick(game,cursor,RANGE)
	var heading: Vector3 = aim.direction(game.hero.position) if aim.target else game.attack_direction(INF,cursor)
	game.facing = heading
	game.face(game.hero, heading, 1.0)
	shot_interval = INTERVAL * (1. - game.outfit_power(game.Outfits.GUARD)*.01)
	cooldown = shot_interval
	var pitch_target: Vector3 = aim.point if aim.target else game.hero.position + heading*RANGE + Vector3.UP*1.68
	if game.home.active and not game.hard_mode and not aim.target:
		var nearest = game.nearest_foe()
		if nearest and nearest.body.position.distance_to(game.hero.position) <= RANGE:
			pitch_target = nearest.body.to_global(Vector3.UP*1.85)
	elevation = clampf(arm.global_position.direction_to(pitch_target).y,-.85,.85)
	arm.rotation = Vector3(1.18 + elevation,0.,0.)
	var breech := held.global_position + Vector3.UP*.13
	var direction := breech.direction_to(pitch_target)
	held.global_basis = Basis.looking_at(direction,Vector3.UP)
	grip_rotation = held.quaternion
	var muzzle := breech + direction*.29
	var view: MeshInstance3D = game.street.part(self,"box",muzzle,Vector3(.028,.028,.105),Color("#ffe6a2"))
	view.quaternion = held.global_basis.orthonormalized().get_rotation_quaternion()
	view.reset_physics_interpolation()
	rounds.append({"view":view, "direction":direction, "remaining":RANGE, "aim":aim, "ahead":{}})

func rebase(offset: Vector3):
	for round_data in rounds: round_data.view.position -= offset

func tick(dt: float):
	cooldown = maxf(0.0, cooldown - dt)
	if equipped:
		if cooldown < shot_interval-.14:
			elevation = move_toward(elevation,0.,dt*6.)
			grip_rotation = grip_rotation.slerp(Quaternion(Vector3.RIGHT,-1.18),1.-exp(-24.*dt))
		arm.rotation = Vector3(1.18 + elevation,0.,0.)
		held.quaternion = grip_rotation
	for i in range(rounds.size()-1,-1,-1):
		var shot := rounds[i]
		var start: Vector3 = shot.view.position
		var ray: Vector3 = shot.direction
		var flat := ray.slide(Vector3.UP).normalized()
		var distance := minf(SPEED*dt,shot.remaining)
		var first := INF
		var target = null
		var impact := Vector3.ZERO
		# Sweep each round to the soldier's vertical plane. Test the actual
		# crossing against the moving body, never a stored click position.
		for f in game.foes:
			if f.emerging > 0.: continue
			var body: Node3D = f.body.get_node("Body")
			var plane := body.to_global(shot.aim.local) if f == shot.aim.target else body.global_position
			var along := flat.dot(plane-start)/maxf(.001,ray.dot(flat))
			# The soldier also moves between ticks. Catch a crossing in
			# that interval even if this frame starts past its centre.
			var id: int = f.get_instance_id()
			var crossed: bool = shot.ahead.get(id,false) and along < 0.
			shot.ahead[id] = along > distance
			if crossed: along = 0.
			if along < 0. or along > distance or along >= first: continue
			var hit := start + ray*along
			var local := body.to_local(hit)
			if local.y < 0. or local.y > 2.34: continue
			if local.slide(Vector3.UP).length() > StrikeAim.width(local.y)+.035: continue
			first = along
			target = f
			impact = hit
		if game.home.active and game.home.ally.friendly_contact(start,start+ray*distance) < first:
			game.home.ally.friendly_hit(game.sword_damage()+4.*game.UNIT)
		elif target != null:
			if game.home.stage == "first": game.home.weapon = "Pistol"
			var damage: float = shot.aim.damage(target,impact,game.sword_damage()+4.*game.UNIT,game.maximum)
			if game.hit_foe(target,damage,flat*.1): game.effects.mark(impact,flat)
		else:
			shot.view.position += ray*distance
			shot.remaining -= distance
			if shot.remaining > .00001 and shot.view.position.y > 0.: continue
		shot.view.queue_free()
		rounds.remove_at(i)
