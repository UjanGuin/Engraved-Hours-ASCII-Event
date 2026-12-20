extends RefCounted

const NAMES := ["Recovery","Strength","Speed","Time's Grace"]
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
var stalled := 0.
var catching_up := false
var path: Array[Vector3] = []
var reaching := false
var arm_pose := Quaternion.IDENTITY

func setup(game, _level):
	g = game
	actor = game.story.lini

func down() -> bool:
	return hp <= 0.

func shift(offset: Vector3):
	for step in steps: step.at -= offset
	for i in path.size(): path[i] -= offset

func damage(amount: float, source: Vector3):
	var h = g.home
	if down() or protection > 0. or h.intangible(): return
	if h.ward_hits > 0:
		h.ward_hits -= 1
		g.shield_fx.impact(g,source,h.ward_hits == 0,true)
		g.audio.play("parry")
		return
	if g.shield_covers(source,true):
		g.absorb_hit(source)
		return
	hp = maxf(1. if h.tutorial() else 0., hp - amount)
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
		fallen = 10.
		rescue = 0.
		channeling = false
		for f in g.foes:
			if f.targeting_lini: h.redirect(f)

func help(dt: float, holding: bool):
	fallen -= dt
	var near: bool = actor.position.distance_to(g.hero.position) <= 1.5
	rescue = rescue + dt if near and holding else 0.
	if rescue >= 2. - .00001:
		rescues += 1
		hp = 40.
		protection = 2.
		quiet = 6.
		rescue = 0.
		actor.body.position.y = 0.
		actor.body.rotation.x = 0.
		actor.body.scale.y = 1.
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
		actor.body.position.y = move_toward(actor.body.position.y,-.24,dt)
		actor.body.scale.y = move_toward(actor.body.scale.y,.79,dt)
		actor.body.rotation.x = move_toward(actor.body.rotation.x,-.36,dt)
		for leg in actor.legs: leg.rotation.x = move_toward(leg.rotation.x,-1.3,dt*4.)
		help(dt,Input.is_physical_key_pressed(KEY_E))
		return
	if quiet <= 0.: hp = minf(100.,hp + dt*2.)
	if recovery > 0.:
		g.power = minf(g.maximum,g.power + g.maximum*.1*minf(dt,recovery))
		recovery = maxf(0.,recovery-dt)
	var nearby := 0
	var threat := Vector3.ZERO
	var avoid := Vector3.ZERO
	for f in g.foes:
		var delta: Vector3 = f.body.position - g.hero.position
		if delta.length() < 5.:
			nearby += 1
			threat += delta.normalized() * (5. - delta.length())
		var away: Vector3 = actor.position - f.body.position
		if away.length() < 2.5: avoid += away.normalized() * (2.5-away.length())
		if f.targeting_lini and f.windup: danger = 1.2
	combat = combat + dt if nearby > 0 else 0.
	visibility = move_toward(visibility,1. if nearby > 0 else 0.,dt*2.)
	var h = g.home
	var defending: bool = h.stage == "defend"
	if not defending and touch <= 0.: pending = choose(nearby)
	var hero: Vector3 = g.hero.position
	var gap: float = actor.position.distance_to(hero)
	var facing: Vector3 = g.facing
	var destination: Vector3 = hero - facing*1.65
	if path.is_empty() or path.back().distance_to(hero) > .24: path.append(hero)
	while path.size() > 1 and (path[0].distance_to(actor.position) < .45 or path.size() > 60): path.pop_front()
	if defending:
		pending = -1
		destination = g.story.local(h.exit_at + Vector2(0,.76))
	elif pending >= 0 or touch > 0.:
		destination = hero - g.hero.basis.x.normalized()*.92
	elif g.shield > 0:
		destination = hero - facing*1.22
	elif nearby > 0:
		if threat.length() > .2: destination = hero - threat.normalized()*1.72
		destination += avoid.limit_length(1.1)
	elif gap > 1.6 and path.size() > 1:
		destination = path[0]
	elif gap >= 1.45: destination = actor.position
	if gap > 5. or (g.dash_left > 0. and gap > 2.): catching_up = true
	elif gap <= 1.85: catching_up = false
	var pace := 6. if catching_up or pending >= 0 or defending else 4.56
	if gap > 2. and nearby == 0: pace = maxf(pace,4.96)
	if gap > 5. and not defending:
		destination = hero if path.size() < 2 else path[0]
	var before: Vector3 = actor.position
	var next: Vector3 = before.move_toward(destination,dt*pace)
	actor.position = g.story.limit_motion(before,next,.48)
	var moved: float = actor.position.distance_to(before)
	if moved < dt*.3 and destination.distance_to(before) > 1. and gap > 4.:
		stalled += dt
		if stalled > .85 and path.size() > 2:
			actor.position = path[maxi(0,path.size()-7)]
			actor.reset_physics_interpolation()
			stalled = 0.
	else: stalled = 0.
	if moved > 0.0001: g.face(actor,actor.position-before,dt)
	actor.animate_walk(moved,g.timer,dt)
	actor.body.rotation.x = -.21 * sin(hurt*PI/.4) - .14 * minf(exhausted,1.)
	walked += moved
	if walked > .55:
		walked = 0.
		side *= -1.
		steps.append({"at":actor.position + actor.basis.x*.135*side,"life":1.55,"side":side})
	channeling = defending and actor.position.distance_to(destination) < .14
	if channeling:
		g.face(actor,-g.story.forward,dt)
		for arm in actor.arms: arm.rotation.x = 1.43 if h.interrupt <= 0. else .42
	elif pending >= 0 or touch > 0.:
		g.face(actor,hero-actor.position,dt)
		var hand: Vector3 = g.hero.get_node("Body/OffArm").to_global(Vector3(0,-.5,0))
		reach(hand,dt)
		if pending >= 0 and actor.position.distance_to(destination) < .32: cast(pending)
	else: relax(dt)

func reach(at: Vector3, dt: float):
	var arm: Node3D = actor.arms[1]
	var delta: Vector3 = actor.body.to_local(at) - arm.position
	var aim := Quaternion(Vector3.DOWN,delta.normalized())
	if not reaching: arm_pose = arm.quaternion
	reaching = true
	arm_pose = arm_pose.slerp(aim,1.-exp(-15.*dt))
	arm.quaternion = arm_pose
	arm.scale.y = lerpf(arm.scale.y,clampf(delta.length()/.81,.82,1.2),1.-exp(-10.*dt))

func relax(dt: float):
	reaching = false
	var arm: Node3D = actor.arms[1]
	arm.scale.y = move_toward(arm.scale.y,1.,dt*3.)
	arm.rotation.y = move_toward(arm.rotation.y,0.,dt*6.)
	arm.rotation.z = move_toward(arm.rotation.z,.095,dt*6.)
