extends RefCounted

const NAMES := ["Recovery","Strength","Speed","Time's Grace"]
const RESCUE_COST := 5.
const DELAYS := [30.,25.,28.,40.]
var g
var actor
var hp := 100.
var quiet := 0.
var hurt := 0.
var fallen := 0.
var rescue := 0.
var rescues := 0
var blessings := 0
var protection := 0.
var invulnerable := 0.
var prayer := true
var exhausted := 0.
var cooldowns := [0.,0.,0.,0.]
var cast_delay := 0.
var recovery := 0.
var strength := 0.
var speed := 0.
var grace := 0.
var combat := 0.
var visibility := 0.
var pending := -1
var touch := 0.
var danger := 0.
var channeling := false
var steps: Array[Dictionary] = []
var walked := 0.
var side := 1.
var catching_up := false
var flank := 1.
var velocity := Vector3.ZERO
var refuge := Vector3.ZERO
var reconsider := 0.
var safe_delay := 0.
var detail := preload("res://arena/companion_detail.gd").new()
var reaching := false
var arm_pose := Quaternion.IDENTITY
var elbow_pose := Quaternion.IDENTITY

func setup(game, _level):
	g = game
	actor = game.story.lini
	detail.setup(actor)

func down() -> bool:
	return hp <= 0.

func shift(offset: Vector3):
	for step in steps: step.at -= offset

# Distance to first contact with Lini's upright body, clipped to this weapon
# segment. She never becomes an aim-assist target or a source of kill rewards.
func friendly_contact(start: Vector3, end: Vector3) -> float:
	if g == null or g.lini_hidden() or g.home.tutorial() or down() or protection > 0.: return INF
	var offset: Vector3 = start - actor.position
	var length := start.distance_to(end)
	if length < .000001: return INF
	var ray := (end-start)/length
	var entry := 0.
	var exit_at := length
	if absf(ray.y) < .00001:
		if offset.y < .08 or offset.y > 2.78: return INF
	else:
		var a := (.08-offset.y)/ray.y
		var b := (2.78-offset.y)/ray.y
		entry = maxf(entry,minf(a,b))
		exit_at = minf(exit_at,maxf(a,b))
	var flat := ray.slide(Vector3.UP)
	var side := offset.slide(Vector3.UP)
	var speed_sq := flat.length_squared()
	var gap := side.length_squared() - .32*.32
	if speed_sq < .000001:
		if gap > 0.: return INF
	else:
		var dot := side.dot(flat)
		var discriminant := dot*dot-speed_sq*gap
		if discriminant < 0.: return INF
		var root := sqrt(discriminant)
		entry = maxf(entry,(-dot-root)/speed_sq)
		exit_at = minf(exit_at,(-dot+root)/speed_sq)
	return entry if entry <= exit_at else INF

func friendly_hit(amount: float):
	damage(amount*.5,g.hero.position)

func damage(amount: float, source: Vector3, attacker = null):
	if g.lini_hidden(): return
	var h = g.home
	if protection > 0. or (h.intangible() and h.stage != "lesson"): return
	if down(): return
	if g.shield_covers(source,true):
		g.absorb_hit(source,false,attacker,amount)
		return
	hp = maxf(1. if h.stage == "duel" else 0., hp - amount)
	quiet = 6.
	hurt = .4
	danger = 2.
	pending = -1
	touch = 0.
	if channeling: h.interrupt = 2.
	if recovery > 0.: recovery = 0.
	g.effects.mark(actor.position + Vector3.UP * 1.48,source.direction_to(actor.position))
	g.audio.play("hurt",1.25)
	if down():
		if h.stage == "lesson":
			h.fail()
			return
		velocity = Vector3.ZERO
		fallen = 10.
		rescue = 0.
		channeling = false
		for f in g.foes:
			if f.targeting_lini: h.redirect(f)

func rescue_cost() -> float:
	return minf(RESCUE_COST,maxf(0.,g.power-1.))

func help(dt: float, holding: bool):
	if not down(): return
	fallen -= dt
	var near: bool = actor.position.distance_to(g.hero.position) <= 1.5
	rescue = rescue + dt if near and holding else 0.
	if rescue >= 2. - .00001:
		rescues += 1
		# Transfer health only on completion. This is not a combat hit.
		g.power -= rescue_cost()
		g.rest = maxf(g.rest,3.)
		hp = 40.
		protection = 2.
		quiet = 6.
		rescue = 0.
		reaching = false
		g.audio.play("revival",1.3)
	elif fallen <= 0.: g.home.fail()

func last_prayer() -> bool:
	if not prayer or down() or g.home.stage == "defend": return false
	prayer = false
	pending = -1
	exhausted = 5.
	cast_delay = 5.
	recovery = 0.
	strength = 0.
	speed = 0.
	grace = 0.
	blessings += 1
	g.power = g.maximum*.25
	g.rest = 3.
	invulnerable = 2.
	detail.begin()
	for f in g.foes:
		if f.body.position.distance_to(g.hero.position) < 5.:
			f.push(g.hero.position.direction_to(f.body.position)*2.7)
	g.message("Last Prayer",2.)
	g.audio.play("revival")
	return true

func choose(nearby: int) -> int:
	if cast_delay > 0. or exhausted > 0. or hurt > 0.: return -1
	if cooldowns[0] <= 0. and g.power < g.maximum*.4: return 0
	if nearby >= 3 and cooldowns[1] <= 0. and speed <= 0.: return 1
	if combat >= 12. and cooldowns[2] <= 0. and strength <= 0.: return 2
	if nearby > 0 and cooldowns[3] <= 0. and g.cooldown_left > 0. and g.dash_cooldown > 0.: return 3
	return -1

func cast(index: int):
	pending = -1
	touch = .56
	detail.begin()
	cooldowns[index] = DELAYS[index]
	cast_delay = 4.
	blessings += 1
	g.message("Divine " + NAMES[index] if index < 2 else NAMES[index] + " activated",2.)
	g.audio.play("found",1.28)
	match index:
		0: recovery = 3.
		1: strength = 8.
		2: speed = 7.
		3:
			grace = 2.
			g.cooldown_left *= .5
			g.dash_cooldown *= .5

# Pick a clear sector around the player. Prefer staying on the same side
# when two positions offer similar cover, even if the player spins around.
func cover_offset(hero: Vector3, shielded: bool) -> Vector3:
	var radius := 2.25 if shielded else 3.35
	var best := -INF
	var result := Vector3.ZERO
	for i in 16:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/16.)
		if shielded and g.hard_mode and ray.dot(g.facing) > -.35: continue
		var point := hero + ray*radius
		if g.story.limit_motion(hero,point,.48).distance_to(point) > .1: continue
		var score: float = ray.dot(refuge.normalized())*.72 - actor.position.distance_to(point)*.24
		for f in g.foes:
			var enemy: Vector3 = f.body.position
			var close := maxf(0.,5.-point.distance_to(enemy))
			var path_gap := Geometry3D.get_closest_point_to_segment(enemy,actor.position,point).distance_to(enemy)
			score -= close*close + maxf(0.,1.8-path_gap)*2.
		if score > best:
			best = score
			result = ray*radius
	return result if best > -INF else -g.facing*radius

func tick(dt: float):
	for i in range(steps.size()-1,-1,-1):
		steps[i].life -= dt
		if steps[i].life <= 0.: steps.remove_at(i)
	for i in cooldowns.size(): cooldowns[i] = maxf(0.,cooldowns[i]-dt)
	cast_delay = maxf(0.,cast_delay-dt)
	quiet = maxf(0.,quiet-dt)
	hurt = maxf(0.,hurt-dt)
	danger = maxf(0.,danger-dt)
	exhausted = maxf(0.,exhausted-dt)
	invulnerable = maxf(0.,invulnerable-dt)
	protection = maxf(0.,protection-dt)
	strength = maxf(0.,strength-dt)
	speed = maxf(0.,speed-dt)
	grace = maxf(0.,grace-dt)
	touch = maxf(0.,touch-dt)
	if down():
		actor.kneeling_pose(true,g.timer,dt)
		help(dt,Input.is_physical_key_pressed(KEY_E))
		return
	if actor.kneel > 0.:
		actor.kneeling_pose(false,g.timer,dt)
		return
	if quiet <= 0.: hp = minf(100.,hp + dt*2.)
	if recovery > 0.:
		g.power = minf(g.maximum,g.power + g.maximum*.1*minf(dt,recovery))
		recovery = maxf(0.,recovery-dt)
	var nearby := 0
	for f in g.foes:
		if f.body.position.distance_to(g.hero.position) < 5. or f.body.position.distance_to(actor.position) < 3.:
			nearby += 1
		if f.targeting_lini and f.windup: danger = 1.2
	combat = combat + dt if nearby > 0 else 0.
	visibility = move_toward(visibility,1. if nearby > 0 else 0.,dt*2.)
	var h = g.home
	var defending: bool = h.stage == "defend"
	safe_delay = .85 if nearby > 0 else maxf(0.,safe_delay-dt)
	reconsider = maxf(0.,reconsider-dt)
	if not defending and touch <= 0.: pending = choose(nearby)
	var hero: Vector3 = g.hero.position
	var gap: float = actor.position.distance_to(hero)
	var facing: Vector3 = g.facing
	var destination: Vector3 = hero - facing*1.65
	# Use actual travel, independent of aiming. Keep following until the
	# player slows down, even if a soldier is still close behind us.
	var travel: Vector3 = g.encounters.movement
	var away := travel.dot((hero-actor.position).normalized())
	if gap > 4.6 or (g.dash_left > 0. and gap > 2.): catching_up = true
	elif gap <= 1.85: catching_up = false
	var following := not defending and (catching_up or (travel.length() > 1. and away > .2))
	var avoiding := safe_delay > 0. and not defending and not following
	if defending:
		pending = -1
		destination = g.story.local(h.exit_at + Vector2(0,.76))
	elif following:
		refuge = Vector3.ZERO
		reconsider = 0.
		destination = hero.move_toward(actor.position,1.52)
		if away > 1.:
			# Reserve the braking distance needed to match the player's
			# speed at the follow point without stopping and restarting.
			var heading := travel.normalized()
			var lateral: Vector3 = g.story.right.slide(heading)
			var spread: float = (actor.position-hero).dot(lateral)
			if absf(spread) > .54: flank = signf(spread)
			# Stay in a separate screen lane on the long straightaway.
			var behind := lerpf(1.52,1.20,lateral.length_squared())
			destination = hero-heading*(behind-travel.length_squared()/46.) + lateral*flank*1.34
	elif avoiding:
		var shielded: bool = g.shield > 0
		if reconsider <= 0. or shielded != (refuge.length() < 3.):
			refuge = cover_offset(hero,shielded)
			reconsider = .4
		destination = hero + refuge
		if actor.position.distance_to(destination) < .23: destination = actor.position
	elif pending >= 0 or touch > 0.:
		destination = hero - g.hero.basis.x.normalized()*.92
	elif g.shield > 0:
		destination = hero - facing*1.22
	elif gap >= 1.45:
		destination = hero.move_toward(actor.position,1.65) if gap > 2.1 else actor.position
	var pace := 4.78
	if avoiding: pace = 3.25
	elif defending or pending >= 0: pace = 5.6
	if following:
		pace = g.run_speed() + 1.85*smoothstep(1.8,2.95,gap)
	var before: Vector3 = actor.position
	# Walk around bodies instead of snapping to a later point on the trail.
	var delta := destination-before
	var from_hero := before-hero
	# Round the player instead of taking a shortcut through the swing.
	var minimum := 2.55 if avoiding else .9
	if not following and gap < minimum+.65 and delta.length() > .15 and from_hero.dot(delta) < 0.:
		var radial := from_hero.normalized()
		var tangent := radial.cross(Vector3.UP)
		if tangent.dot(delta) < 0.: tangent = -tangent
		if Geometry3D.get_closest_point_to_segment(hero,before,destination).distance_to(hero) < minf(gap,minimum)-.04:
			delta = (tangent+radial*clampf(minimum-gap,-.45,1.)).normalized()*delta.length()
	for tower in h.towers:
		if tower.visible: delta = tower.steer(before,delta,.42)
	var accel := 12. if avoiding else 23.
	if defending and delta.length() < .12:
		velocity = Vector3.ZERO
		delta = Vector3.ZERO
	var desired := delta.normalized()*minf(pace,sqrt(2.*accel*delta.length())) if delta.length() > .025 else Vector3.ZERO
	velocity = velocity.move_toward(desired,accel*dt)
	# Ease into sharp turns before taking a full stride in the new direction.
	var alignment: float = -actor.basis.z.normalized().dot(velocity.normalized())
	var step := velocity*dt*lerpf(.08,1.,smoothstep(.58,.96,alignment))
	g.move_fighter(actor,step)
	if actor.position.distance_to(before) < step.length()*.25 and delta.length() > .3:
		var tangent := velocity.cross(Vector3.UP)
		if tangent.dot(delta) < -.001: tangent = -tangent
		g.move_fighter(actor,tangent.normalized()*step.length())
	var moved: float = actor.position.distance_to(before)
	# Use a heading, not a per-frame offset that vanishes at high frame rates.
	var walking := moved > dt*.01
	if walking: actor.face_step((actor.position-before).normalized(),dt)
	elif avoiding and velocity.is_zero_approx(): g.face(actor,hero-actor.position,dt*.25)
	actor.animate_walk(moved,g.timer,dt)
	actor.body.rotation.x = -.21 * sin(hurt*PI/.4) - .14 * minf(exhausted,1.)
	walked += moved
	if g.lini_hidden(): walked = 0.
	elif walked > .55:
		walked = 0.
		side *= -1.
		steps.append({"at":actor.position + actor.basis.x*.135*side,"life":1.55,"direction":(actor.position-before).normalized()})
	channeling = defending and actor.position.distance_to(destination) < .14
	if channeling:
		if not walking: g.face(actor,-g.story.forward,dt)
		for arm in actor.arms: arm.rotation.x = 1.43 if h.interrupt <= 0. else .42
	elif avoiding or following:
		# Send blessings from cover rather than running into the blades.
		if pending >= 0 and actor.position.distance_to(hero) <= 4.: cast(pending)
		if touch > 0.:
			reach(g.hero.get_node("Body/OffArm").to_global(Vector3(0,-g.arm_length()-.04,-.03)),dt)
		else: relax(dt)
	elif pending >= 0 or touch > 0.:
		if not walking: g.face(actor,hero-actor.position,dt)
		var hand: Vector3 = g.hero.get_node("Body/OffArm").to_global(Vector3(0,-g.arm_length(),0))
		reach(hand,dt)
		if pending >= 0 and actor.position.distance_to(destination) < .32: cast(pending)
	else: relax(dt)

func reach(at: Vector3, dt: float):
	var arm: Node3D = actor.arms[1]
	var elbow: Node3D = actor.elbows[1]
	var delta: Vector3 = actor.body.to_local(at) - arm.position
	if delta.is_zero_approx(): return
	# Solve two fixed-length links. Keep the elbow below and a little
	# outside the line from shoulder to palm, even at full extension.
	var upper: float = actor.UPPER
	var lower: float = actor.LOWER
	var length := clampf(delta.length(),.17,upper+lower-.034)
	var forward := delta.normalized()
	var pole := Vector3(.36,-1.,.08).slide(forward).normalized()
	if pole.is_zero_approx(): pole = Vector3.FORWARD.slide(forward).normalized()
	var along := (length*length + upper*upper - lower*lower)/(2.*length)
	var bend := forward*along + pole*sqrt(maxf(0.,upper*upper-along*along))
	var shoulder := Quaternion(Vector3.DOWN,bend.normalized())
	var forearm := shoulder.inverse()*Quaternion(Vector3.DOWN,(forward*length-bend).normalized())
	if not reaching:
		arm_pose = arm.quaternion
		elbow_pose = elbow.quaternion
	reaching = true
	var weight := 1.-exp(-11.*dt)
	arm_pose = arm_pose.slerp(shoulder,weight)
	elbow_pose = elbow_pose.slerp(forearm,weight)
	arm.quaternion = arm_pose
	elbow.quaternion = elbow_pose

func relax(dt: float):
	var arm: Node3D = actor.arms[1]
	var elbow: Node3D = actor.elbows[1]
	elbow.quaternion = elbow.quaternion.slerp(Quaternion(Vector3.RIGHT,.18),1.-exp(-10.*dt))
	if not reaching: return
	var rest := Quaternion.from_euler(Vector3(.06,0.,.095))
	arm_pose = arm_pose.slerp(rest,1.-exp(-10.*dt))
	arm.quaternion = arm_pose
	if arm_pose.angle_to(rest) < .03: reaching = false
