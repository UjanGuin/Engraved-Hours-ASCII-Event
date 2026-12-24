extends RefCounted

const F = preload("res://arena/fighter.gd")
const LIMIT := 5
const MAX_COST := 10
const ROTATION := [F.TWIN, F.HEALER, F.IRON, F.KNIGHT]

var pursuer: F
var cleared := {}
var movement := Vector3.ZERO
var next_pursuit := 2
var next_kind := F.SCOUT
var specialist := 0

func reset():
	cleared.clear()
	movement = Vector3.ZERO
	next_pursuit = 2
	next_kind = F.SCOUT
	specialist = 0

func release(f: F):
	if f == pursuer: pursuer = null

func defeated(f: F):
	if f.fast(): cleared[f.kind] = true

func available_attack(game, f: F) -> bool:
	var busy := 0
	for other in game.foes:
		if other == f: continue
		if f.targeting_lini and other.targeting_lini and (other.windup or other.cut_time > 0.): return false
		if other.windup or other.cut_time > 0. or other.dash_prep > 0. or other.dash_left > 0.:
			busy += 1
	return busy < (1 if game.power < game.maximum * .36 else 2)

func send_pursuer(game, kind: int):
	var heading: Vector3 = movement.normalized() if movement.length() > 1. else game.facing
	var ray := -heading if kind == F.SCOUT else heading.rotated(Vector3.UP, .48)
	var point: Vector3 = game.offscreen_enemy_spawn(ray)
	game.add_foe(kind, point)
	next_kind = F.HUNTER if kind == F.SCOUT else F.SCOUT
	next_pursuit = game.wave + 6

func palace_open(game) -> bool:
	# A dash across the boss trigger must never dismiss an unfinished pursuit.
	if pursuer != null: return false
	for kind in [F.SCOUT, F.HUNTER]:
		if not cleared.has(kind):
			if game.foes.size() <= 2: send_pursuer(game, kind)
			return false
	return true

func tick(game, dt: float):
	game.spawn_in -= dt
	if game.spawn_in > 0.: return
	# Free slots only after a trailing soldier is completely out of sight.
	for i in range(game.foes.size() - 1, -1, -1):
		var f: F = game.foes[i]
		if f.fast() or not f.role.is_empty(): continue
		var offset: Vector3 = f.body.position - game.hero.position
		if offset.length_squared() < 100.: continue
		if offset.length_squared() < 484. and offset.dot(movement) >= 0.: continue
		if not game.outside_arena_view(f.body.position): continue
		game.retire_foe(f)
		game.foes.remove_at(i)
	if not wave(game):
		game.spawn_in = .25
		return
	var interval := lerpf(2.1, 1.4, clampf(movement.length() / 4.8, 0., 1.))
	if game.power < game.maximum * .36: interval += .65
	game.spawn_in = interval * game.run_rng.randf_range(.9, 1.1)

func wave(game) -> bool:
	if game.foes.size() >= LIMIT: return false
	var budget := clampi(1 + int(game.kills / 4) + int(game.timer / 65.), 1, 9)
	if game.power < game.maximum * .36: budget = maxi(1, budget - 2)
	var active := 0
	for foe in game.foes: active += F.COST[foe.kind]
	# Keep regular waves running, with at most one fast soldier on the field.
	var due: bool = pursuer == null and game.wave >= next_pursuit
	if due and active + F.COST[next_kind] <= MAX_COST:
		send_pursuer(game, next_kind)
		game.wave += 1
		return true
	budget = mini(budget, MAX_COST - active)
	if budget <= 0: return false
	var kind := F.LIGHT
	if not due and game.wave % 2 == 1:
		kind = F.HEAVY if budget >= 4 else (F.MEDIUM if budget >= 2 else F.LIGHT)
		if game.wave >= 3 and game.wave % 6 != 1:
			for offset in ROTATION.size():
				var idx := (specialist + offset) % ROTATION.size()
				var pick: int = ROTATION[idx]
				if F.COST[pick] > budget: continue
				if pick == F.HEALER and game.foes.is_empty(): continue
				if game.foes.any(func(other): return other.kind == pick): continue
				kind = pick
				specialist = (idx + 1) % ROTATION.size()
				break
	elif not due and budget >= 5 and game.wave % 4 == 0:
		kind = F.MEDIUM
	# On the return road, spend a medium soldier's two points on a light pair.
	# Keep alternate medium waves and avoid double spawns at low power.
	var pair: bool = (game.home.active and game.home.stage == "travel" and not due
		and (kind == F.LIGHT or game.wave % 8 == 0)
		and budget >= 2 and game.foes.size() + 2 <= LIMIT and game.power >= game.maximum * .36)
	if pair: kind = F.LIGHT
	var ray := Vector3.FORWARD.rotated(Vector3.UP, game.run_rng.randf() * TAU)
	if movement.length() > 1.:
		var flank := 1. if game.wave % 2 == 0 else -1.
		ray = movement.normalized().rotated(Vector3.UP, flank * game.run_rng.randf_range(.06, .17))
	game.add_foe(kind, game.offscreen_enemy_spawn(ray))
	if pair:
		# Intercept from opposite flanks while moving, or two bearings at rest.
		var other := ray.rotated(Vector3.UP,-.38 if movement.length() > 1. else PI*.65)
		game.add_foe(F.LIGHT, game.offscreen_enemy_spawn(other))
	game.wave += 1
	return true

func heal(game, f: F):
	var patient: F
	var missing := 0.
	for other in game.foes:
		if other == f or other.kind == F.HEALER or not other.role.is_empty(): continue
		if f.body.position.distance_squared_to(other.body.position) > 25.: continue
		if other.maximum - other.power > missing:
			missing = other.maximum - other.power
			patient = other
	if patient == null: return
	patient.power += minf(missing, 12. * F.UNIT)
	patient.healing = .7
	f.healing = .7
	f.special_wait = 4.

func target(game, f: F, dt: float) -> Vector3:
	var hero: Vector3 = game.hero.position
	var delta := hero - f.body.position
	var distance := delta.length()
	if f.kind == F.HUNTER:
		# Lead a moving target. Close in on the real body for sword contact.
		var lead := clampf((distance - 1.65) / F.PACE[F.HUNTER], 0., 1.25)
		return hero + movement * lead
	if f.kind == F.SCOUT and f.flank_left > 0.:
		f.flank_left -= dt
		var front: Vector3 = game.facing
		var alignment := delta.normalized().dot(front)
		if f.hurt > 0. or (distance < 2.35 and alignment > .35):
			f.flank_left = 0.
		elif f.flank_left > 0.:
			f.set_cloak(move_toward(f.cloak, 1., dt * 3.))
			var side := front.cross(Vector3.UP)
			var around := signf(-delta.dot(side))
			if around == 0.: around = 1.
			if alignment < .25:
				return hero + side * around * 2.45 - front * .8
			return hero - front * 1.25
		f.set_cloak(0.)
	return hero

func knight_dash(game, f: F, dt: float) -> bool:
	if f.dash_left > 0.:
		game.move_fighter(f.body, f.aim * minf(dt, f.dash_left) * 13.)
		f.dash_left = maxf(0., f.dash_left - dt)
		game.pose(f.body, .85, 0., -.26, .08)
		return true
	if f.dash_prep > 0.:
		f.dash_prep = maxf(0., f.dash_prep - dt)
		game.pose(f.body, -.6, .25, -.2, 0.)
		if f.dash_prep == 0.:
			f.dash_left = .27
			f.special_wait = 6.
		return true
	var delta: Vector3 = game.hero.position - f.body.position
	if f.special_wait > 0. or delta.length() < 4. or delta.length() > 6.5: return false
	if -f.body.basis.z.normalized().dot(delta.normalized()) < .96 or not available_attack(game, f): return false
	f.aim = delta.normalized()
	f.dash_prep = .38
	f.velocity = Vector3.ZERO
	game.audio.play("ready", .68)
	return true
