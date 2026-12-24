extends Node3D

const DISTANCE := 1000.0
const PRICE := 25
const MAX_RETURNS := 3
const KNIFE_DISTANCE := 831
const PISTOL_DISTANCE := 500
const CAPTION_FADE := .4
const CAPTION_HOLD := 6.0
const CAPTION_DURATION := CAPTION_HOLD + 2.0 * CAPTION_FADE
const DEATH_AT := .14
const ENCOURAGEMENT_AT := DEATH_AT + CAPTION_DURATION + .14
const ENCOURAGEMENT_DURATION := 3.0
const RESOLVE_AT := ENCOURAGEMENT_AT + ENCOURAGEMENT_DURATION
const LIGHT_AT := RESOLVE_AT + ENCOURAGEMENT_DURATION
const RETURN_AT := LIGHT_AT + 1.15
const RESUME_AT := RETURN_AT + 1.05
var revival_time := 0.0

var game
var knife_route := Vector2.INF
var pistol_route := Vector2.INF
var checkpoint := Vector2.INF
var returns_left := MAX_RETURNS
var next_marker := 170
var gap := 170
var markers: Array[Node3D] = []
var locations: Array[Vector2] = []
var kills_at_return := 0

func setup(host):
	game = host
	hide()

func reset(active: bool):
	revival_time = 0.0
	visible = active
	knife_route = Vector2.INF
	pistol_route = Vector2.INF
	checkpoint = Vector2.INF
	returns_left = MAX_RETURNS
	next_marker = 170
	gap = 170
	kills_at_return = 0
	for marker in markers: marker.queue_free()
	markers.clear()
	locations.clear()

func remaining(at: Vector2) -> int:
	var gate: Vector2 = game.story.GATE
	var end: Vector2 = game.story.DOOR
	return ceili(DISTANCE * clampf((end.y - at.y) / (end.y - gate.y), 0.0, 1.0))

func tick(at: Vector2):
	var left := remaining(at)
	if left <= KNIFE_DISTANCE and not knife_route.is_finite():
		knife_route = placement(at, -1.0)
		game.knives.place_stall()
		game.message("Knives nearby  ·  30 coins")
	if left <= PISTOL_DISTANCE and not pistol_route.is_finite():
		pistol_route = placement(at, 1.0)
		game.pistol.place_stall()
		game.message("Pistol nearby  ·  25 coins")
	if returns_left == 0: return
	if DISTANCE - left >= next_marker:
		add_marker(placement(at, 1.0 if next_marker < 500 else -1.0))
		gap += 5
		next_marker += gap
	if purchase_marker(at):
		game.message("Checkpoint saved  ·  %d revivals left" % returns_left, 2.4)

func purchase_marker(at: Vector2) -> bool:
	for index in markers.size():
		var marker := markers[index]
		if not marker.visible or at.distance_squared_to(locations[index]) > .81: continue
		if game.coins < PRICE:
			game.message("Checkpoint costs 25 coins", .75)
			return false
		game.coins -= PRICE
		checkpoint = locations[index]
		for previous in range(index + 1): markers[previous].hide()
		game.audio.play("found")
		return true
	return false

func placement(at: Vector2, side: float) -> Vector2:
	# Place each stand beside the actual path, including detours and dashes.
	var point := at + Vector2(side * 1.28, 1.65)
	for shop in game.shops:
		if shop.visible and shop.position.distance_squared_to(game.story.local(point)) < 2.25:
			point.x = at.x - side * 1.28
			break
	return point

func add_marker(at: Vector2):
	var marker := Node3D.new()
	add_child(marker)
	marker.basis = Basis(game.story.right, Vector3.UP, -game.story.forward)
	marker.position = game.story.local(at)
	var gold := Color("#efbd68")
	var jade := Color("#45b59a")
	game.street.part(marker, "flare", Vector3(0,.12,0), Vector3(.82,.24,.82), Color("#71634c"))
	game.street.part(marker, "cylinder", Vector3(0,.72,0), Vector3(.065,1.22,.065), gold)
	game.street.part(marker, "ball", Vector3(0,1.36,0), Vector3.ONE*.14, gold)
	game.street.part(marker, "box", Vector3(.31,1.06,0), Vector3(.62,.4,.07), jade)
	game.street.part(marker, "box", Vector3(.3,1.06,.042), Vector3(.18,.18,.04), gold, Vector3(0,0,PI*.25))
	markers.append(marker)
	locations.append(at)

func rebase():
	for i in markers.size():
		markers[i].position = game.story.local(locations[i])

func begin_revival() -> bool:
	if game.mode != "run" or game.story.king_released or returns_left == 0 or not checkpoint.is_finite(): return false
	start_revival()
	return true

func start_revival():
	game.mode = "reviving"
	revival_time = 0.0
	returns_left -= 1

func tick_revival(dt: float):
	var before := revival_time
	revival_time += dt
	if before < LIGHT_AT and revival_time >= LIGHT_AT:
		game.audio.play("revival")
	# Move the player while the light covers the whole screen.
	if before < RETURN_AT and revival_time >= RETURN_AT:
		if game.home.active:
			# Restoring the pair resets this timer. Keep the remaining light fade
			# and hold gameplay until the same resume point as Level I.
			var elapsed := revival_time
			var failed: bool = game.home.saving_failed
			game.continue_home()
			game.home.saving_failed = failed
			revival_time = elapsed
			game.mode = "reviving"
		else:
			return_to_flag()
	if revival_time >= RESUME_AT:
		game.mode = "run"
		if game.home.active and game.home.saving_failed:
			game.message("Revival count could not be saved.",4.)
		else:
			game.message("Back at the checkpoint  ·  %d revivals left" % returns_left, 2.5)

func return_to_flag():
	if returns_left == 0:
		for marker in markers: marker.hide()
	kills_at_return = game.kills
	# Returning to a checkpoint delays the pursuit but cannot clear it.
	if game.encounters.pursuer != null:
		game.encounters.next_kind = game.encounters.pursuer.kind
		game.encounters.next_pursuit = game.wave
	game.encounters.movement = Vector3.ZERO
	game.clean_foes()
	game.coat.reset_motion()
	game.story.lines.clear()
	game.story.caption = ""
	game.story.caption_left = 0.0
	game.effects.clear()
	game.pistol.clear_flights()
	game.knives.clear_flights()
	game.clear_shield()
	game.reveal()
	game.swing = 0.0
	game.hit_pause = 0.0
	game.dash_left = 0.0
	game.rest = 0.0
	game.maximum = game.START_POWER
	game.power = game.maximum
	game.spawn_in = 2.5
	game.hero.position = game.story.local(checkpoint)
	game.last_seen = game.hero.position
	game.facing = game.story.forward
	game.face(game.hero, game.facing, 1.0)
	game.walk_vector = Vector2.ZERO
	game.pose(game.hero, 0., 0., 0., 0.)
	game.Cut.reset(game.hero)
	game.recenter_world()
	game.camera_view(1.0, true)
	game.street.reset_physics_interpolation()
