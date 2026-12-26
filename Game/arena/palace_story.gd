extends Node3D

const GATE := Vector2(0, 14)
const TRAVEL_SECONDS := 10.0 * 60.0
const JOURNEY_KM := 1000.0
const APPROACH_DISTANCE := 19.0
# Ten minutes of forward movement at 4.8 m/s, plus 86 full dashes at 19 m/s for .21 s.
const ROUTE_DISTANCE := TRAVEL_SECONDS * 4.8 + 86.0 * (19.0 - 4.8) * .21
const DOOR := Vector2(0, ROUTE_DISTANCE + APPROACH_DISTANCE)
const MANSION := DOOR + Vector2(0, 4.9)
const Palace = preload("res://arena/mansion.gd")
const Lini = preload("res://arena/lini.gd")
const KNIFE_STALL_ROUTE := Vector2(-1.0, 300.0)
const GATE_HALF := 3.5
const OPEN_ANGLE := 1.49
const LEAF_DEPTH := .32
const POST_X := 3.85
const POST_SIZE := Vector2(1.25,1.7)
const WALL_PADDING := .44
const WALL_STEP := 4.0
const BOSS_RANGE := 4.1
const AURA_RANGE := 3.6
const AURA_RATE := .16
const KING_PURSUIT_LIMIT := 40.0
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
var waterfront := Node3D.new()
var sea := ShaderMaterial.new()
var doors: Array[Node3D] = []
var mansion_walls: Array[Rect2] = []
var wall_sections: Array[Node3D] = []
var wall_band := -2147483647
var guards_left := 2
var guards_awake := false
var gate_push := 0.0
const PUSH_SECONDS := .75
var inside := false
var king_released := false
var king
var draining := false
var aura := ShaderMaterial.new()
var fire := preload("res://arena/king_fire.gd").new()
var king_stride_distance := 0.0
var quake_strength := 0.0
var quake_elapsed := 0.0
var quake_duration := 0.0
var lini: Lini
var danger: MeshInstance3D
var caption := ""
var caption_left := 0.0
var lines: Array[String] = []
const ENDING_DURATION := 21.0
var ending_time := 0.0
var reunion: Vector3
var hero_shadow := MeshInstance3D.new()

func setup(host):
	game = host
	forward = -Vector3(game.CAMERA_OFFSET.x, 0, game.CAMERA_OFFSET.z).normalized()
	right = Vector3(-forward.z, 0, forward.x)
	for building in [gate, mansion]:
		building.basis = Basis(right, Vector3.UP, -forward)
		add_child(building)
	build_gate()
	build_mansion()
	build_shadow()
	for index in 17:
		var section := Node3D.new()
		section.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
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
	add_child(fire)
	fire.setup(game)
	hide()

func box(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color, rotation := Vector3.ZERO):
	return game.street.part(parent, "box", at, dimensions, color, rotation)

func build_gate():
	for side in [-1, 1]:
		box(gate, Vector3(side * POST_X, 3.4, 0), Vector3(POST_SIZE.x, 6.8, POST_SIZE.y), STONE)
		box(gate, Vector3(side * POST_X, 6.9, 0), Vector3(1.57, .32, 1.95), EDGE)
		box(gate, Vector3(side * 3.3, 2.7, .94), Vector3(.24, .58, .25), GOLD)
		var door := Node3D.new()
		gate.add_child(door)
		doors.append(door)
		box(door, Vector3(-side * GATE_HALF*.5, 2.18, 0), Vector3(GATE_HALF, 4.36, LEAF_DEPTH), Color("#42332f"))
		for i in 6:
			box(door, Vector3(-side * (.2 + i * .59), 2.18, .19), Vector3(.1, 4.36, .06), EDGE)
		for y in [.7, 3.6]:
			box(door, Vector3(-side * 1.75, y, .2), Vector3(3.47, .13, .1), GOLD)
	box(gate, Vector3(0, 5.45, 0), Vector3(7.2, 1.13, 1.45), STONE)
	box(gate, Vector3(0, 6.1, 0), Vector3(7.4, .2, 1.65), EDGE)

func build_mansion():
	var palace := Palace.new()
	palace.build(game.street, mansion)
	mansion.add_child(waterfront)
	waterfront.hide()
	palace.build_waterfront(game.street, waterfront, game.slate, sea)
	# The opening is a real passage. Only the two wings and rear hall block motion.
	for x in [-Palace.HALF, Palace.ENTRY]:
		mansion_walls.append(Rect2(x, MANSION.y - Palace.FRONT, Palace.HALF - Palace.ENTRY, Palace.FRONT + Palace.REAR))
	mansion_walls.append(Rect2(-Palace.ENTRY, MANSION.y + Palace.HALL, Palace.ENTRY * 2, Palace.REAR - Palace.HALL))

func build_shadow():
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.48, 1.05)
	var fade := GradientTexture2D.new()
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(.5, .5)
	fade.fill_to = Vector2(1., .5)
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color(0,0,0,.88), Color(0,0,0,0)])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = fade
	hero_shadow.mesh = plane
	hero_shadow.material_override = mat
	hero_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero_shadow.position.y = .011
	game.hero.add_child(hero_shadow)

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
	return gate_at().y - .10 * spread - 5.0 * (sqrt(1.0 + pow(spread / 45.0, 2)) - 1.0)

func gate_at() -> Vector2:
	return game.home.exit_at if game.home.active else GATE

func reset(active: bool):
	game.engraving.set_shader_parameter("reunion", false)
	waterfront.hide()
	game.floor_mesh.show()
	hero_shadow.hide()
	fire.stop()
	visible = active
	guards_left = 2
	guards_awake = false
	gate_push = 0.0
	inside = false
	king_released = false
	king = null
	draining = false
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
	var entrance := gate_at()
	gate.position = local(entrance)
	mansion.position = local(MANSION)
	gate.visible = at.distance_squared_to(entrance) < 95.0 * 95.0
	mansion.visible = at.distance_squared_to(MANSION) < 160.0 * 160.0 and at.y < MANSION.y + Palace.REAR
	hero_shadow.visible = mansion.visible
	for index in 2:
		var side := -1 if index == 0 else 1
		doors[index].position.x = side * GATE_HALF
		doors[index].rotation.y = -side * gate_angle()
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
		# Let the camera cull distant sections. The player can walk back to
		# this wall without changing the horizontal band.
		section.show()

func gate_angle() -> float:
	return OPEN_ANGLE * smoothstep(0.0, 1.0, gate_push)

# Supporting planes of nearby masonry, in the same local world as the
# fighters. Use the rendered sections so curved seams and hinges agree
# with the camera even after the world origin moves.
func blade_planes(actor: Node3D) -> Array[Plane]:
	var result: Array[Plane] = []
	var at := actor.position
	var reach := 3.35 * actor.scale.x
	var point := route(at + origin())
	if absf(point.y - wall_depth(point.x)) < reach + GATE_HALF + 1.:
		for section in wall_sections:
			if section.visible and at.distance_squared_to(section.position.slide(Vector3.UP)) < (reach + 2.3) ** 2:
				blade_box(result, at, reach, section.transform, Vector2(2.16, .5))
		if absf(point.x) < POST_X + reach + 1.:
			for i in 2:
				var side := -1. if i == 0 else 1.
				blade_box(result, at, reach, gate.transform.translated_local(Vector3.RIGHT * side * POST_X), POST_SIZE * .5)
				var panel := gate.transform * doors[i].transform
				# Include the raised braces on the courtyard face.
				panel = panel.translated_local(Vector3(-side * GATE_HALF * .5, 0., .045))
				blade_box(result, at, reach, panel, Vector2(GATE_HALF * .5, LEAF_DEPTH * .5 + .045))
	if point.y >= MANSION.y - Palace.FRONT - reach:
		for wall in mansion_walls:
			blade_box(result, at, reach, Transform3D(mansion.basis, local(wall.get_center())), wall.size * .5)
	if game.home.active:
		for tower in game.home.towers:
			if not tower.visible: continue
			var offset: Vector3 = (at - tower.position).slide(Vector3.UP)
			if offset.length() > reach + tower.RADIUS or offset.is_zero_approx(): continue
			var outward := offset.normalized()
			result.append(Plane(outward, tower.position + outward * tower.RADIUS))
	return result

static func blade_box(planes: Array[Plane], at: Vector3, reach: float, box_frame: Transform3D, half_size: Vector2):
	var p := at * box_frame
	var closest := Vector2(p.x, p.z).clamp(-half_size, half_size)
	var surface := box_frame * Vector3(closest.x, p.y, closest.y)
	var delta := at - surface
	if delta.length_squared() <= reach * reach and not delta.is_zero_approx():
		planes.append(Plane(delta.normalized(), surface))

# Sweep against the entry faces of a box in its own axes. Retain the
# tangential part of a step so walking along the wood never pins the player.
static func slide_box(a: Vector2, b: Vector2, half_size: Vector2) -> Vector2:
	for axis in 2:
		var side := signf(a[axis])
		var face := half_size[axis] * side
		if absf(a[axis]) < half_size[axis]-.0001: continue
		if (b[axis]-face)*side >= 0. or (b[axis]-a[axis])*side >= 0.: continue
		var other := 1-axis
		var t := clampf((face-a[axis])/(b[axis]-a[axis]),0.,1.)
		if absf(lerpf(a[other],b[other],t)) <= half_size[other]:
			b[axis] = face + side*.0001
	return b

func gate_motion(a: Vector2, b: Vector2, radius: float) -> Vector2:
	# Posts and doors have their own thickness, so only add body clearance.
	var padding := Vector2.ONE * radius
	var angle := gate_angle()
	for side in [-1.,1.]:
		var post := Vector2(side * POST_X,0.)
		b = post + slide_box(a-post,b-post,POST_SIZE*.5+padding)
		var along := Vector2(-side*cos(angle),sin(angle))
		var centre := Vector2(side*GATE_HALF,0.) + along*GATE_HALF*.5
		var frame := Transform2D(along,along.orthogonal(),centre)
		var bounds := Vector2(GATE_HALF,LEAF_DEPTH)*.5+padding
		b = frame * slide_box(a*frame,b*frame,bounds)
	return b

func limit_motion(from: Vector3, to: Vector3, body_radius: float, wall_padding := 0.) -> Vector3:
	var radius := body_radius + wall_padding
	var b := route(to + origin())
	# Preserve local movement precision throughout the long open stretch.
	var entrance := gate_at()
	var clear_of_gate := entrance.y + GATE_HALF + radius
	if b.y > clear_of_gate and b.y < DOOR.y - 3.0 and (from + origin()).dot(forward) > clear_of_gate: return to
	var a := route(from + origin())
	if not game.home.active and minf(a.y,b.y) <= clear_of_gate and maxf(a.y,b.y) >= entrance.y-POST_SIZE.y-radius:
		var reach := POST_X + POST_SIZE.x*.5 + body_radius
		if minf(a.x,b.x) <= reach and maxf(a.x,b.x) >= -reach:
			b = entrance + gate_motion(a-entrance,b-entrance,body_radius)
	if gate_push < 1.0 or absf(b.x) >= GATE_HALF - radius:
		var old_side := a.y - wall_depth(a.x)
		var new_wall := wall_depth(b.x)
		if old_side <= 0 and b.y > new_wall - radius:
			b.y = minf(b.y, new_wall - radius + maxf(0, old_side + radius))
		elif old_side > 0 and b.y < new_wall + radius:
			b.y = maxf(b.y, new_wall + radius - maxf(0, radius - old_side))
	if b.y > DOOR.y - 3.0 and mansion_blocked(b, radius):
		b = Vector2(b.x, a.y) if not mansion_blocked(Vector2(b.x, a.y), radius) else Vector2(a.x, b.y)
		if mansion_blocked(b, radius): b = a
	return local(b)

func mansion_blocked(at: Vector2, radius: float) -> bool:
	for wall in mansion_walls:
		if wall.grow(radius).has_point(at): return true
	return false

func king_waypoint(from: Vector3, target: Vector3, radius: float) -> Vector3:
	var front := MANSION.y - Palace.FRONT
	var a := route(from + origin())
	var b := route(target + origin())
	var inside_foyer := a.y > front - radius
	var target_in_foyer := b.y > front - radius
	if inside_foyer == target_in_foyer: return target
	# Approach the foyer through the opening so the king clears its jambs.
	var entrance_depth := front - radius - .45
	if not inside_foyer and absf(a.x) < Palace.ENTRY - radius - .2: return target
	if inside_foyer and absf(b.x) < Palace.ENTRY - radius - .2: return target
	return local(Vector2(0., entrance_depth))

func attach_aura():
	add_aura(king.body,aura)

func add_aura(parent: Node3D, ink: ShaderMaterial):
	# Stagger short ribbons so the stream is continuous and has no hard edge.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 120:
		for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			mesh.set_uv(corner)
			mesh.add_vertex(Vector3(i, 0., 0.))
	var trails := MeshInstance3D.new()
	trails.mesh = mesh.commit()
	trails.custom_aabb = AABB(Vector3(-2., 0., -2.), Vector3(4., 3., 4.))
	trails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.shader = preload("res://arena/king_aura.gdshader")
	ink.set_shader_parameter("clock", game.timer)
	trails.material_override = ink
	parent.add_child(trails)

func tick_aura(dt: float):
	aura.set_shader_parameter("clock", game.timer)
	expose_player(king.body.position,dt,true)

func expose_player(source: Vector3, dt: float, from_king: bool, reach := AURA_RANGE):
	var distance: float = source.distance_to(game.hero.position)
	draining = distance <= reach and not game.hidden_now
	if draining and from_king and game.shield_covers(source): draining = false
	if draining:
		# Continuous exposure is not a series of weapon hits or shield charges.
		game.lose_power(game.maximum * AURA_RATE * dt / maxf(1.6, distance),from_king)

func tick(dt: float, movement := Vector3.ZERO):
	advance_caption(dt)
	var at := route(game.hero.position + origin())
	if guards_left == 0 and gate_push < 1.0:
		var touching := absf(at.x) < GATE_HALF - 1.0 and at.y >= GATE.y - 1.05
		if touching and movement.dot(forward) > .3:
			gate_push = minf(1.0, gate_push + dt / PUSH_SECONDS)
			if gate_push >= 1.0:
				game.lock_story_zoom()
				game.audio.play("found")
				caption_left = 0.0
				caption = ""
	refresh_geometry()
	if not guards_awake and at.distance_to(GATE) < 9.0:
		guards_awake = true
		start_lines(["Two guards stand between me and Lini."])
	if not inside and gate_push >= 1.0 and at.y > GATE.y + 2.0:
		inside = true
		start_lines(["Keep going. Lini is somewhere ahead."])
	if king != null:
		tick_aura(dt)
		if game.mode != "run": return
		fire.tick(dt)
		return
	if not inside or king_released: return
	if game.timer >= TRAVEL_SECONDS and at.distance_squared_to(DOOR) <= APPROACH_DISTANCE * APPROACH_DISTANCE:
		if not game.encounters.palace_open(game): return
		king_released = true
		game.perfect.hide()
		game.clean_foes()
		var approach := Vector2(0, 2.3)
		if at.distance_to(DOOR - approach) < 2.0: approach.y += 2.0
		king = game.add_foe(2, local(DOOR - approach), 2.18)
		king.role = "king"
		attach_aura()
		king.body.add_child(hero_shadow.duplicate())
		king.gait_phase = PI * .5
		king.maximum = 620. * game.UNIT
		king.power = king.maximum
		king.delay = .9
		fire.start()
		var body: Node3D = king.body.get_node("Body")
		for x in [-.24, 0., .24]:
			game.street.part(body, "cone", Vector3(x, 2.49, -.05), Vector3(.18, .36, .18), GOLD)
		start_lines(["The demon king has come out of the mansion.", "The closer I get, the faster his aura drains me.", "Two hits from him break a shield."])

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
			lines.clear()
			caption_left = 0.0
			start_lines(["Walk against the gate to push it open."])
	elif role == "king" and game.mode == "run" and game.story_run:
		# The fight is won even if the player closes during the reunion.
		game.wins += 1
		game.bank_run()
		fire.stop()
		king = null
		draining = false
		danger.hide()
		game.clean_foes()
		game.reveal()
		game.clear_shield()
		if not game.effects.clouds.is_empty() and game.effects.clouds.back().king:
			game.mode = "ascension"
			game.Cut.reset(game.hero)
			game.camera.h_offset = 0.
			game.camera.v_offset = 0.
			return
		start_reunion()

func tick_ascension(dt: float):
	game.effects.tick(dt)
	if game.effects.clouds.is_empty():
		start_reunion()
		return
	var cloud = game.effects.clouds.back()
	var target: Vector3 = cloud.origin + Vector3.UP * (2.7 + cloud.age)
	var weight := 1. - exp(-6. * dt)
	game.camera_at = game.camera_at.lerp(target, weight)
	game.camera.position = game.camera_at + game.PITCH * 2.
	game.camera.size = lerpf(game.camera.size, 11., weight)
	game.timer += dt
	game.pose(game.hero, 0., 0., 0., 0.)
	game.coat.update_motion(Vector3.ZERO, game.timer, dt)

func start_reunion():
	game.mode = "ending"
	game.floor_mesh.hide()
	waterfront.show()
	sea.set_shader_parameter("clock", 0.)
	game.engraving.set_shader_parameter("reunion", true)
	game.pistol.equip(false)
	game.pistol.sword.hide()
	game.pistol.hide()
	game.knives.hide()
	for shop in game.shops: shop.hide()
	game.Cut.reset(game.hero)
	ending_time = 0.0
	lines.clear()
	caption_left = 0.0
	start_lines(["The demon king is gone.", "Lini! You're safe.", "Lini: Let's go home."])
	lini = Lini.new(game.street, game.run_rng.randf() < .5)
	game.street.add_child(lini)
	lini.add_child(hero_shadow.duplicate())
	lini.position = local(MANSION + Vector2(0, .85))
	game.face(lini, -forward, 1.)
	lini.reset_physics_interpolation()
	reunion = local(DOOR - Vector2(0, 5.0))
	# Cut to the same two marks even if the fight ended far from the door.
	game.hero.position = reunion - forward * 1.8 - right * 1.45
	game.face(game.hero, lini.position - game.hero.position, 1.)
	game.pose(game.hero, 0., 0., 0., 0.)
	game.coat.reset_motion()
	quake_elapsed = quake_duration
	refresh_geometry()
	game.camera_view(1., true)
	game.hero.reset_physics_interpolation()
	game.camera.reset_physics_interpolation()

func frame_reunion(camera: Camera3D):
	# Start clear of the entrance pillars, then arc toward the courtyard corner.
	var meet := smoothstep(.2, 3.9, ending_time)
	var leave := smoothstep(5.45, 9., ending_time)
	var progress := clampf(ending_time / ENDING_DURATION, 0., 1.)
	var orbit := smoothstep(0., 1., progress)
	var angle := deg_to_rad(20. + 19. * orbit)
	var direction := right * sin(angle) - forward * cos(angle)
	var focus := reunion + forward * (3.45 * (1. - meet) - 8.1 * leave) + Vector3.UP * 1.2
	# Interpolate on a log scale so the apparent size changes gradually.
	# Favour the couple early, then let the spires come into the shot.
	var reveal := smoothstep(0., 1., pow(progress, 1.4))
	var distance := 19.5 * pow(352. / 19.5, reveal)
	var pullback := inverse_lerp(19.5, 352., distance)
	focus = focus.lerp(local(MANSION + Vector2(0., 38.)) + Vector3.UP * 12., pullback)
	var aspect: float = game.size.x / maxf(game.size.y, 1.)
	var framing := clampf(lerpf(1.12, 1.5, reveal) / aspect, 1., 1.85)
	if camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	# Fit narrow windows by widening the lens without speeding up the orbit.
	camera.fov = rad_to_deg(2. * atan(tan(deg_to_rad(15.)) * framing))
	camera.near = 1. + 4. * pullback
	camera.far = 920. * framing
	camera.h_offset = 0.
	camera.v_offset = 0.
	camera.position = focus + (direction + Vector3.UP * (.44 + .20 * reveal)) * distance
	camera.look_at(focus, Vector3.UP)

func tick_ending(dt: float):
	ending_time += dt
	sea.set_shader_parameter("clock", ending_time)
	game.timer += dt
	var before: Vector3 = game.hero.position
	advance_caption(dt)
	if ending_time < 5.8:
		walk_to(lini, reunion + right * .8, dt)
		walk_to(game.hero, reunion - right * .8, dt)
		if ending_time > 3.1:
			game.face(lini, -right, dt * .28)
			game.face(game.hero, right, dt * .28)
	else:
		walk_to(lini, reunion + right * .8 - forward * 9, dt)
		walk_to(game.hero, reunion - right * .8 - forward * 9, dt)
	var speed: Vector3 = (game.hero.position - before) / maxf(dt, .00001)
	game.coat.update_motion(speed, game.timer, dt, game.bushes.brush_at(game.hero.position, game.timer))
	if ending_time >= ENDING_DURATION: game.home.transition(game)

func walk_to(actor: Node3D, target: Vector3, dt: float, idle_direction := Vector3.ZERO):
	var delta := target - actor.position
	var before := actor.position
	actor.position = actor.position.move_toward(target, dt * 3.5)
	var clock: float = game.home.elapsed if game.home.active else ending_time
	if actor == lini:
		if before.distance_to(actor.position) > dt*.1:
			lini.face_step(delta.normalized(),dt)
		elif not idle_direction.is_zero_approx():
			game.face(lini,idle_direction,dt)
		lini.animate_walk(before.distance_to(actor.position), clock, dt)
		return
	if not game.home.active: game.face(actor, delta, dt)
	game.pose(actor, sin(clock * 9.) * .75 if delta.length_squared() > .00001 else 0., 0., 0., 0.)
