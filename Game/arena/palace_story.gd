extends Node3D

const GATE := Vector2(0, 14)
const TRAVEL_SECONDS := 10.0 * 60.0
const JOURNEY_KM := 1000.0
const APPROACH_DISTANCE := 19.0
# Ten minutes of forward movement at 4.8 m/s, plus 86 full dashes at 19 m/s for .21 s.
const ROUTE_DISTANCE := TRAVEL_SECONDS * 4.8 + 86.0 * (19.0 - 4.8) * .21
const DOOR := Vector2(0, ROUTE_DISTANCE + APPROACH_DISTANCE)
const MANSION := DOOR + Vector2(0, 4.9)
const FOYER_HALF := 2.6
const KNIFE_STALL_ROUTE := Vector2(-1.0, 300.0)
const GATE_HALF := 3.5
const WALL_STEP := 4.0
const BOSS_RANGE := 4.1
const BOSS_ARC := 1.9
const KING_STRIDE := 1.3
const SHAKE_DISTANCE := 19.0
const STONE := Color("#3c454e")
const EDGE := Color("#6b6d69")
const GOLD := Color("#bea16e")

var game
var forward: Vector3
var right: Vector3
var gate := Node3D.new()
var mansion := Node3D.new()
var doors: Array[Node3D] = []
var foyer_roof: Array[Node3D] = []
var mansion_walls: Array[Rect2] = []
var wall_sections: Array[Node3D] = []
var wall_band := -2147483647
var guards_left := 2
var guards_awake := false
var inside := false
var king_released := false
var king
var king_stride_distance := 0.0
var quake_strength := 0.0
var quake_elapsed := 0.0
var quake_duration := 0.0
var lini: Node3D
var danger: MeshInstance3D
var caption := ""
var caption_left := 0.0
var lines: Array[String] = []
var ending_time := 0.0
var reunion: Vector3

func setup(host):
	game = host
	forward = -Vector3(game.CAMERA_OFFSET.x, 0, game.CAMERA_OFFSET.z).normalized()
	right = Vector3(-forward.z, 0, forward.x)
	for building in [gate, mansion]:
		building.basis = Basis(right, Vector3.UP, -forward)
		add_child(building)
	build_gate()
	build_mansion()
	for index in 17:
		var section := Node3D.new()
		add_child(section)
		wall_sections.append(section)
		box(section, Vector3(0, 2.7, 0), Vector3(4.3, 5.4, .95), STONE)
		for y in [1.25, 2.65, 4.05, 5.15]:
			box(section, Vector3(0, y, 0), Vector3(4.32, .08, 1), EDGE)
		box(section, Vector3(0, 5.45, 0), Vector3(4.37, .25, 1.22), EDGE)
		for x in [-1.35, 0, 1.35]:
			box(section, Vector3(x, 5.85, 0), Vector3(.58, .65, 1.05), STONE)
	danger = game.ring_mesh(.85, BOSS_RANGE, BOSS_ARC, Color("#8f3936"))
	add_child(danger)
	hide()

func box(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color, rotation := Vector3.ZERO):
	return game.street.part(parent, "box", at, dimensions, color, rotation)

func build_gate():
	for side in [-1, 1]:
		box(gate, Vector3(side * 3.85, 3.4, 0), Vector3(1.25, 6.8, 1.7), STONE)
		box(gate, Vector3(side * 3.85, 6.9, 0), Vector3(1.57, .32, 1.95), EDGE)
		box(gate, Vector3(side * 3.3, 2.7, .94), Vector3(.24, .58, .25), GOLD)
		var door := Node3D.new()
		gate.add_child(door)
		doors.append(door)
		box(door, Vector3(-side * 1.75, 2.18, 0), Vector3(3.5, 4.36, .32), Color("#42332f"))
		for i in 6:
			box(door, Vector3(-side * (.2 + i * .59), 2.18, .19), Vector3(.1, 4.36, .06), EDGE)
		for y in [.7, 3.6]:
			box(door, Vector3(-side * 1.75, y, .2), Vector3(3.47, .13, .1), GOLD)
	box(gate, Vector3(0, 5.45, 0), Vector3(7.2, 1.13, 1.45), STONE)
	box(gate, Vector3(0, 6.1, 0), Vector3(7.4, .2, 1.65), EDGE)

func build_mansion():
	box(mansion, Vector3(0, .015, 0), Vector3(21, .035, 9.5), STONE.darkened(.32))
	box(mansion, Vector3(0, .045, 1.1), Vector3(4.62, .045, 5.4), Color("#463c3c"))
	var wing_width := 9.55 - FOYER_HALF
	mansion_walls.append(Rect2(-9.55, MANSION.y - 3.6, wing_width, 8.2))
	mansion_walls.append(Rect2(FOYER_HALF, MANSION.y - 3.6, wing_width, 8.2))
	mansion_walls.append(Rect2(-FOYER_HALF, MANSION.y + 2.35, FOYER_HALF * 2.0, 2.25))
	box(mansion, Vector3(0, 4.2, -3.48), Vector3(FOYER_HALF * 2.0, 7.4, 2.25), STONE)
	foyer_roof.append(box(mansion, Vector3(0, 5.96, -.6), Vector3(FOYER_HALF * 2.0, 3.88, 8.0), STONE))
	foyer_roof.append(box(mansion, Vector3(0, 8, -.6), Vector3(FOYER_HALF * 2.0, .45, 8.55), EDGE))
	foyer_roof.append(box(mansion, Vector3(0, 9.1, -.6), Vector3(10, 2.15, 6.5), STONE))
	foyer_roof.append(box(mansion, Vector3(0, 10.3, -.6), Vector3(10.55, .3, 7), EDGE))
	for side in [-1, 1]:
		var wing_center: float = side * (FOYER_HALF + wing_width * .5)
		box(mansion, Vector3(wing_center, 4.2, -.6), Vector3(wing_width, 7.4, 8), STONE)
		box(mansion, Vector3(wing_center, 8, -.6), Vector3(wing_width, .45, 8.55), EDGE)
		box(mansion, Vector3(side * FOYER_HALF, 1.95, 3.57), Vector3(.24, 3.9, .31), EDGE)
		box(mansion, Vector3(side * 8.4, 5, 1.1), Vector3(3, 9.6, 4.8), STONE)
		box(mansion, Vector3(side * 8.4, 9.9, 1.1), Vector3(3.5, .35, 5.2), EDGE)
		for x in [2.6, 5.5, 8.4]:
			box(mansion, Vector3(side * x, 3.7, 3.53), Vector3(.26, 6.5, .33), EDGE)
			box(mansion, Vector3(side * x, 5.1, 3.77), Vector3(.46, 1.33, .12), GOLD.darkened(.38))
		# Lighted windows and carved pillars make the entrance read as a palace.
		for x in [5.5, 8.4]:
			var window: MeshInstance3D = box(mansion, Vector3(side * x, 2.95, 3.57), Vector3(.92, 1.56, .08), Color("#754d37"))
			var glass: StandardMaterial3D = window.material_override
			glass.emission_enabled = true
			glass.emission = Color("#c47c42")
			glass.emission_energy_multiplier = .38
			box(mansion, Vector3(side * x, 2.95, 3.64), Vector3(.1, 1.52, .06), GOLD.darkened(.22))
			box(mansion, Vector3(side * x, 2.95, 3.65), Vector3(.88, .1, .06), GOLD.darkened(.22))
		box(mansion, Vector3(side * 2.95, 2.12, 3.51), Vector3(.3, 4.2, .42), STONE.lightened(.1))
		box(mansion, Vector3(side * 2.95, 4.28, 3.53), Vector3(.48, .2, .6), GOLD)
		box(mansion, Vector3(side * 2.95, .2, 3.53), Vector3(.54, .35, .64), EDGE)
		box(mansion, Vector3(side * 4.0, 2.5, 3.75), Vector3(.3, .85, .3), GOLD.darkened(.3))
		var lamp: MeshInstance3D = game.street.part(mansion, "ball", Vector3(side * 4.0, 2.85, 3.75), Vector3(.32, .42, .26), Color("#efb76d"))
		var lamp_mat: StandardMaterial3D = lamp.material_override
		lamp_mat.emission_enabled = true
		lamp_mat.emission = Color("#ef963f")
		lamp_mat.emission_energy_multiplier = 1.1
	box(mansion, Vector3(0, 4.52, 3.5), Vector3(6.05, .28, .48), EDGE)
	box(mansion, Vector3(0, 4.68, 3.53), Vector3(5.72, .1, .43), GOLD.darkened(.18))
	box(mansion, Vector3(0, 5.12, 3.46), Vector3(.77, .77, .2), GOLD, Vector3(0, 0, PI / 4.0))
	box(mansion, Vector3(0, 5.12, 3.59), Vector3(.38, .38, .08), Color("#733a3d"), Vector3(0, 0, PI / 4.0))
	box(mansion, Vector3(-.55, 5.05, 3.48), Vector3(.38, .38, .18), EDGE)
	box(mansion, Vector3(.55, 5.05, 3.48), Vector3(.38, .38, .18), EDGE)
	for side in [-1, 1]:
		box(mansion, Vector3(side * 8.4, 10.55, -.6), Vector3(1.3, .3, 1.4), GOLD.darkened(.24))
		game.street.part(mansion, "cone", Vector3(side * 8.4, 11.35, -.6), Vector3(.68, 1.35, .72), STONE.lightened(.12))
	for i in 3:
		box(mansion, Vector3(0, .09 + i * .088, 5.6 - i * .42), Vector3(4.5, .17 + i * .176, .53), EDGE)

func origin() -> Vector3:
	return Vector3(game.map_origin.x, 0, game.map_origin.y) * game.GRID

func route(at: Vector3) -> Vector2:
	return Vector2(at.dot(right), at.dot(forward))

func journey_km(at: Vector2) -> int:
	var route_length := DOOR.y - GATE.y
	var travelled := clampf(at.y - GATE.y, 0.0, route_length)
	return ceili(JOURNEY_KM * (route_length - travelled) / route_length)

func world(at: Vector2) -> Vector3:
	return right * at.x + forward * at.y

func local(at: Vector2) -> Vector3:
	return world(at) - origin()

func wall_depth(x: float) -> float:
	var spread := maxf(0, absf(x) - GATE_HALF)
	return GATE.y - .10 * spread - 5.0 * (sqrt(1.0 + pow(spread / 45.0, 2)) - 1.0)

func reset(active: bool):
	visible = active
	guards_left = 2
	guards_awake = false
	inside = false
	king_released = false
	king = null
	king_stride_distance = 0.0
	quake_strength = 0.0
	quake_elapsed = 0.0
	quake_duration = 0.0
	caption = ""
	caption_left = 0.0
	lines.clear()
	danger.hide()
	if is_instance_valid(lini): lini.queue_free()
	lini = null
	if not active: return
	start_lines(["I love Lini.", "The demon king took her to his palace.", "I have to bring her home."])
	for side in [-1, 1]:
		var guard = game.add_foe(0, local(Vector2(side * 2, GATE.y - 2.35)))
		guard.role = "guard"
		guard.delay = .5
		game.face(guard.body, -forward, 1.0)
	refresh_geometry(true)

func start_lines(values: Array):
	for line in values: lines.append(line)
	if caption_left <= 0.0: advance_caption(0.0)

func advance_caption(dt: float):
	caption_left = maxf(0.0, caption_left - dt)
	if caption_left > 0.0: return
	caption = "" if lines.is_empty() else lines.pop_front()
	if not caption.is_empty(): caption_left = 3.4

func refresh_geometry(force := false):
	var at := route(game.hero.position + origin())
	gate.position = local(GATE)
	mansion.position = local(MANSION)
	gate.visible = at.distance_squared_to(GATE) < 95.0 * 95.0
	mansion.visible = at.distance_squared_to(MANSION) < 100.0 * 100.0
	var within_entry := absf(at.x) < FOYER_HALF + 1.0 and at.y >= MANSION.y - 4.2
	for roof_piece in foyer_roof: roof_piece.visible = not within_entry
	for index in 2:
		var side := -1 if index == 0 else 1
		doors[index].position.x = side * GATE_HALF
		doors[index].rotation.y = side * 1.37 if guards_left == 0 else 0.0
	var band := roundi(at.x / WALL_STEP)
	if band == wall_band and not force: return
	wall_band = band
	for index in wall_sections.size():
		var section := wall_sections[index]
		var x := (wall_band + index - 8) * WALL_STEP
		if absf(x) < WALL_STEP:
			section.hide()
			continue
		var middle := signf(x) * (absf(x) + WALL_STEP * .5 - .5)
		section.position = local(Vector2(middle, wall_depth(middle)))
		var slope := (wall_depth(middle + 2) - wall_depth(middle - 2)) * .25
		var along := (right + forward * slope).normalized()
		section.basis = Basis(along, Vector3.UP, along.cross(Vector3.UP))
		section.visible = absf(at.y - wall_depth(middle)) < 65.0

func limit_motion(from: Vector3, to: Vector3, radius: float) -> Vector3:
	var a := route(from + origin())
	var b := route(to + origin())
	if guards_left > 0 or absf(b.x) >= GATE_HALF - radius:
		var old_side := a.y - wall_depth(a.x)
		var new_wall := wall_depth(b.x)
		if old_side <= 0 and b.y > new_wall - radius:
			b.y = minf(b.y, new_wall - radius + maxf(0, old_side + radius))
		elif old_side > 0 and b.y < new_wall + radius:
			b.y = maxf(b.y, new_wall + radius - maxf(0, radius - old_side))
	if absf(b.y - MANSION.y) < 7.0:
		if mansion_blocked(b, radius):
			b = Vector2(b.x, a.y) if not mansion_blocked(Vector2(b.x, a.y), radius) else Vector2(a.x, b.y)
			if mansion_blocked(b, radius): b = a
	return local(b)

func mansion_blocked(at: Vector2, radius: float) -> bool:
	for wall in mansion_walls:
		if wall.grow(radius).has_point(at): return true
	return false

func tick(dt: float):
	advance_caption(dt)
	var at := route(game.hero.position + origin())
	refresh_geometry()
	if not guards_awake and at.distance_to(GATE) < 9.0:
		guards_awake = true
		start_lines(["Two guards stand between me and Lini."])
	if not inside and guards_left == 0 and at.y > GATE.y + 2.0:
		inside = true
		start_lines(["Keep going. Lini is somewhere ahead."])
	if not inside or king_released: return
	if game.timer >= TRAVEL_SECONDS and at.distance_squared_to(DOOR) <= APPROACH_DISTANCE * APPROACH_DISTANCE:
		king_released = true
		game.clean_foes()
		var approach := Vector2(0, 2.3)
		if at.distance_to(DOOR - approach) < 2.0: approach.y += 2.0
		king = game.add_foe(2, local(DOOR - approach), 2.18)
		king.role = "king"
		king.maximum = 620
		king.power = king.maximum
		king.delay = .9
		var body: Node3D = king.body.get_node("Body")
		for x in [-.24, 0., .24]:
			game.street.part(body, "cone", Vector3(x, 2.49, -.05), Vector3(.18, .36, .18), GOLD)
		start_lines(["The demon king has come out of the mansion.", "His blade can shatter a shield in two hits."])

func king_step(moved_distance: float, player_distance: float):
	king_stride_distance += moved_distance
	if king_stride_distance < KING_STRIDE: return
	king_stride_distance = fmod(king_stride_distance, KING_STRIDE)
	start_quake(.056, .22, player_distance)

func king_attack(player_distance: float):
	start_quake(.12, .32, player_distance)

func start_quake(strength: float, duration: float, player_distance: float):
	var falloff := 1.0 - smoothstep(4.0, SHAKE_DISTANCE, player_distance)
	var next_strength := strength * falloff
	if next_strength <= .001: return
	if quake_elapsed < quake_duration:
		var remaining := 1.0 - quake_elapsed / quake_duration
		if next_strength < quake_strength * remaining * remaining: return
	quake_strength = next_strength
	quake_elapsed = 0.0
	quake_duration = duration

func camera_shake(dt: float) -> Vector2:
	if not visible or quake_elapsed >= quake_duration: return Vector2.ZERO
	quake_elapsed = minf(quake_elapsed + dt, quake_duration)
	var remaining := 1.0 - quake_elapsed / quake_duration
	var amplitude := quake_strength * remaining * remaining
	return Vector2(sin(quake_elapsed * TAU * 15.0) * .55, sin(quake_elapsed * TAU * 18.0)) * amplitude

func defeated(role: String):
	if role == "guard":
		guards_left -= 1
		if guards_left == 0:
			game.lock_story_zoom()
			refresh_geometry(true)
			start_lines(["The gate is open. Go through."])
	elif role == "king":
		king = null
		danger.hide()
		game.clean_foes()
		game.reveal()
		game.clear_shield()
		game.mode = "ending"
		game.pistol.equip(false)
		game.Cut.reset(game.hero)
		ending_time = 0.0
		lines.clear()
		caption_left = 0.0
		start_lines(["The demon king is gone.", "Lini! You're safe.", "Lini: Let's go home."])
		lini = game.street.girl_person(Color("#956b78"))
		lini.position = local(MANSION + Vector2(0, .85))
		reunion = local(DOOR - Vector2(0, 5.0))
		var hero_route := route(game.hero.position + origin())
		if game.hero.position.distance_to(reunion) > 11.0 or hero_route.y > DOOR.y:
			game.hero.position = reunion - forward * 6.8 - right * 1.1
			game.camera_view(1.0, true)

func tick_ending(dt: float):
	ending_time += dt
	advance_caption(dt)
	if ending_time < 5.8:
		walk_to(lini, reunion + right * .8, dt)
		walk_to(game.hero, reunion - right * .8, dt)
	else:
		walk_to(lini, reunion + right * .8 - forward * 9, dt)
		walk_to(game.hero, reunion - right * .8 - forward * 9, dt)
	if ending_time >= 10.5: game.finish_run(true)

func walk_to(actor: Node3D, target: Vector3, dt: float):
	var delta := target - actor.position
	actor.position = actor.position.move_toward(target, dt * 3.5)
	game.face(actor, delta, dt)
	game.pose(actor, sin(ending_time * 9.) * .75 if delta.length_squared() > .02 else 0., 0., 0., 0.)
