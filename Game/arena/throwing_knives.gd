extends Node3D
const PICKUP_NOTICE := "3 throwing knives collected   •   Q to throw"

const PRICE := 30
const STOCK := 3
const SPEED := 19.0
const RANGE := 10.0
const INTERVAL := 0.32
const HEIGHT := 1.25
const PRACTICE_STALL := Vector2(-12.0, 12.0)

class Flight:
	var view: Node3D
	var direction: Vector3
	var remaining := RANGE
	var spin := 0.0

var game
var stall := Node3D.new()
var count := 0
var owned := false
var at_stall := false
var cooldown := 0.0
var airborne: Array[Flight] = []
var blade_mesh: ArrayMesh
var blade_material := StandardMaterial3D.new()

func setup(host):
	game = host
	add_child(stall)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices := [Vector3(-.08, 0, .09), Vector3(.08, 0, .09), Vector3(.063, 0, -.21), Vector3(0, 0, -.38), Vector3(-.06, 0, -.25)]
	for index in [0, 1, 2, 0, 2, 3, 0, 3, 4]:
		mesh.set_normal(Vector3.UP)
		mesh.add_vertex(vertices[index])
	blade_mesh = mesh.commit()
	blade_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blade_material.albedo_color = Color("#cad5d7")

	game.street.part(stall, "box", Vector3(0, .17, 0), Vector3(1.15, .3, .78), Color("#574a3b"))
	game.street.part(stall, "box", Vector3(0, .34, 0), Vector3(1.23, .09, .86), Color("#997b51"))
	for slot in STOCK:
		var knife := knife_model(stall)
		knife.position = Vector3((slot - 1) * .33, .47, .019)
		knife.rotation.x = -.19
		knife.rotation.y = (slot - 1) * .12
	stall.hide()

func knife_model(parent: Node3D) -> Node3D:
	var model := Node3D.new()
	parent.add_child(model)
	var blade := MeshInstance3D.new()
	blade.mesh = blade_mesh
	blade.material_override = blade_material
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(blade)
	game.street.part(model, "box", Vector3(0, 0, .185), Vector3(.089, .075, .24), Color("#966647"))
	game.street.part(model, "box", Vector3(0, 0, .083), Vector3(.19, .05, .046), Color("#ae966a"))
	return model

func reset():
	show()
	count = 0
	owned = false
	at_stall = false
	cooldown = 0.0
	stall.hide()
	clear_flights()

func clear_flights():
	for shot in airborne: shot.view.queue_free()
	airborne.clear()

func place_stall():
	var at := stall_route()
	stall.visible = not owned and at.is_finite()
	if not stall.visible: return
	stall.position = game.story.local(at)
	stall.rotation.y = atan2(game.story.forward.x, game.story.forward.z)

func stall_route() -> Vector2:
	if game.perfect_mode: return game.perfect.knife_route
	if game.home.active: return game.home.START + Vector2(1.5,-game.home.DISTANCE * .14)
	return game.story.KNIFE_STALL_ROUTE if game.story_run else PRACTICE_STALL

func check_purchase():
	if owned or not stall.visible: return
	var near: bool = game.hero.position.distance_squared_to(stall.position) < 1.0
	if near and game.coins >= PRICE:
		game.coins -= PRICE
		count = STOCK
		owned = true
		stall.hide()
		game.audio.play("found")
		game.message(PICKUP_NOTICE, 2.6)
	elif near and not at_stall:
		game.message("3 throwing knives cost 30 coins")
	at_stall = near

func throw_knife():
	if game.mode != "run" or cooldown > 0.0 or game.swing > 0.0: return
	if count == 0:
		if owned: return
		elif game.perfect_mode: game.message("Knives appear with 831 m left" if not stall.visible else "Walk over the knives with 30 coins")
		else: game.message("Find throwing knives near the start" if game.story_run else "Find throwing knives forward and left of spawn")
		return
	var direction: Vector3 = game.attack_direction(RANGE)
	if direction.is_zero_approx(): return
	game.reveal()
	game.last_seen = game.hero.position
	game.facing = direction
	game.face(game.hero, direction, 1.0)
	count -= 1
	if game.notice == PICKUP_NOTICE: game.notice_time = 0.
	cooldown = INTERVAL
	var shot := Flight.new()
	shot.direction = direction
	shot.view = knife_model(self)
	shot.view.position = game.hero.position + Vector3.UP * HEIGHT
	game.face(shot.view, direction, 1.0)
	airborne.append(shot)

func rebase(offset: Vector3):
	for shot in airborne: shot.view.position -= offset

func tick(dt: float):
	cooldown = maxf(0.0, cooldown - dt)
	for index in range(airborne.size() - 1, -1, -1):
		var shot := airborne[index]
		var start := shot.view.position
		start.y = 0.0
		var distance := minf(SPEED * dt, shot.remaining)
		var first := distance
		var endpoint := start + shot.direction * distance
		if game.story_run:
			var clear_end: Vector3 = game.story.limit_motion(start, endpoint, .05)
			# A long journey repeatedly shifts the local origin. Avoid treating
			# rounding in an unobstructed step as a wall hit.
			if clear_end.distance_squared_to(endpoint) > .000001:
				first = clampf((clear_end - start).dot(shot.direction), 0.0, distance)
		var target = null
		for foe in game.foes:
			if foe.emerging > 0.: continue
			var offset: Vector3 = foe.body.position - start
			var along := offset.dot(shot.direction)
			var radius: float = game.BODY_RADIUS * foe.body.scale.x + .05
			var chord_squared := radius * radius - (offset.length_squared() - along * along)
			if chord_squared < 0.0: continue
			var half := sqrt(chord_squared)
			if along + half < 0.0: continue
			var entry := maxf(0.0, along - half)
			if entry > first: continue
			first = entry
			target = foe
		var damage := maxf(26. * game.UNIT, game.sword_damage() + 5. * game.UNIT)
		if game.home.active and game.home.ally.friendly_contact(shot.view.position,endpoint+Vector3.UP*HEIGHT) <= first:
			game.home.ally.friendly_hit(damage)
		elif target != null:
			if game.home.stage == "first": game.home.weapon = "Knife"
			game.hit_foe(target,damage,shot.direction * .16)
		elif first >= distance:
			shot.remaining -= distance
			shot.view.position = endpoint + Vector3.UP * HEIGHT
			shot.spin += dt * 15.0
			shot.view.rotation.x = shot.spin
			if shot.remaining > .00001: continue
		shot.view.queue_free()
		airborne.remove_at(index)
		if game.mode != "run": return
