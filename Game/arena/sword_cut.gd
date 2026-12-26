extends RefCounted

const DURATION:=.46
const CUT_START:=.24
const CUT_END:=.69
const REST_BLADE:=Vector3(.69,.58,-.54)
const ENEMY_START := .08
const ENEMY_END := .64

# Local poses in the attacker's frame. The arm leads the blade and the
# shoulder carries the hand along an arc of fixed radius.
static func enemy_pose(f, phase: float):
	var body: Node3D = f.body.get_node("Body")
	var arm: Node3D = body.get_node("OffArm" if f.follow_up else "SwordArm")
	var sword: Node3D = arm.get_node("Sword")
	var king: bool = f.role == "king"
	var load := smoothstep(-1.,-.14,phase)
	var weight := load * (1. - smoothstep(.64,1.,phase))
	var hips := smoothstep(-.06,.49,phase)
	var shoulder := smoothstep(.015,.55,phase)
	var wrist := smoothstep(.065,.61,phase)
	var side := -1. if f.tier == 1 else 1.
	if f.follow_up: side = -side
	var step: float = f.windup_step * (1.-load)
	var strafe: float = f.windup_side * (1.-load)
	var dip := sin(PI * shoulder) * weight
	var hand_angle: float
	var lift: float
	var azimuth: float
	var elevation: float
	if king:
		# A high guard drops into a wide low sweep at the player's height.
		hand_angle = lerpf(.98,-.98,shoulder)
		lift = lerpf(.62,-.83,smoothstep(.0,.36,phase))
		azimuth = lerpf(1.54,-1.46,wrist)
		elevation = lerpf(.82,-.56,smoothstep(.015,.34,phase))
	elif f.tier == 2:
		# The large soldier commits his shoulder to a steep diagonal.
		hand_angle = lerpf(.58,-.84,shoulder)
		lift = lerpf(.93,-.78,shoulder)
		azimuth = lerpf(1.13,-1.05,wrist)
		elevation = lerpf(1.23,-.68,wrist)
	elif f.tier == 1:
		# A backhand rises from the opposite hip.
		hand_angle = lerpf(-1.14,1.0,shoulder)
		lift = lerpf(-.75,.32,shoulder)
		azimuth = lerpf(-1.58,1.20,wrist)
		elevation = lerpf(-.42,.66,wrist)
	else:
		# Light soldiers make a short, nearly level cut.
		hand_angle = lerpf(1.08,-.81,shoulder)
		lift = lerpf(-.07,-.42,shoulder)
		azimuth = lerpf(1.33,-1.17,wrist)
		elevation = lerpf(.26,-.16,wrist)
	body.rotation = Vector3(-dip*.11,side*lerpf(-.38,.56,hips)*weight,-side*dip*.055)
	body.rotation += Vector3(f.lean, 0., f.bank) * (1. - load)
	body.position = Vector3(0,-.045*step*step-.02*strafe*strafe-dip*(.24 if king else .075),-dip*.15)
	body.get_node("LegL").rotation = Vector3(step*.52 + side*weight*.23, 0., minf(strafe*.32, .07))
	body.get_node("LegR").rotation = Vector3(-step*.52 - side*weight*.19, 0., maxf(-strafe*.32, -.07))
	if f.follow_up:
		hand_angle = -hand_angle
		azimuth = -azimuth
		body.get_node("SwordArm").rotation.x = -step*.18
	else:
		body.get_node("OffArm").rotation.x = step*.28 + side*lerpf(-.36,.42,shoulder)*weight
	var reach := Vector3(sin(hand_angle)*cos(lift),sin(lift),-cos(hand_angle)*cos(lift))
	var rest := Quaternion.from_euler(Vector3(step*.28,0,0) if f.follow_up else Vector3(-step*.18,0,-.13))
	arm.quaternion = rest.slerp(Quaternion(Vector3.DOWN,reach),weight)
	# Interpolate the blade in body space, independent of the wrist's changing basis.
	var joint := body.quaternion * arm.quaternion
	var edge := Vector3(sin(azimuth)*cos(elevation),sin(elevation),-cos(azimuth)*cos(elevation))
	var rest_blade := REST_BLADE
	if f.follow_up: rest_blade.x *= -1.
	var guard := (rest * rest_blade.normalized()).normalized()
	var blade_weight := load * (1. - smoothstep(.57,1.,phase))
	var direction := guard.slerp(edge,blade_weight)
	var hand := body.transform * (arm.transform * sword.position)
	var floor_limit := (.06 - hand.y) / 1.83
	if direction.y < floor_limit:
		var flat := Vector3(direction.x,0,direction.z).normalized()
		direction = flat * sqrt(maxf(0.,1.-floor_limit*floor_limit)) + Vector3.UP*floor_limit
	sword.quaternion = Quaternion(Vector3.UP, joint.inverse() * direction.normalized())

static func reset(actor:Node3D):
	var body:=actor.get_node("Body") as Node3D
	body.rotation=Vector3.ZERO
	body.position.x=0.
	body.position.z=0.
	body.get_node("SwordArm/Sword").quaternion=Quaternion(Vector3.UP,REST_BLADE.normalized())
	if body.has_node("OffArm/Sword"):
		body.get_node("OffArm/Sword").quaternion = Quaternion(Vector3.UP, Vector3(-REST_BLADE.x,REST_BLADE.y,REST_BLADE.z).normalized())

# Clockwise from forward. Each cut describes its plane at contact (right,
# up), the angular travel on either side of contact, and its weight transfer.
enum { DIAGONAL, DRAW, RISING, LOW_SWEEP, PIVOT, HIGH_SWEEP, CROSS, CLEAVE }
const PLANES := [
	Vector2(-.76,-.65), Vector2(.96,-.28), Vector2(.69,.72), Vector2(.98,.18),
	Vector2(1.,0.), Vector2(-.92,-.39), Vector2(-.86,.51), Vector2(-.38,-.93)
]
const ARCS := [
	Vector2(1.26,1.12), Vector2(.93,1.28), Vector2(.89,1.18), Vector2(1.22,1.43),
	Vector2(1.37,1.52), Vector2(1.27,1.36), Vector2(1.13,1.24), Vector2(1.35,.92)
]
const DROP := [.065,.045,.105,.135,.09,.075,.09,.115]
const BLADE_LENGTH := 1.83

# Project the link onto the horizontal plane from the opposite pole.
# In this frame a straight cut into a wall can slide smoothly up it,
# without flipping sides as the tip crosses the wall normal.
static func deflect(link: Vector3, normal: Vector3, minimum: float, bend: Vector3) -> Vector3:
	var length := link.length()
	if minimum <= -1.25 * length: return link
	var height := link.dot(bend)
	var flat := link.slide(bend) / maxf(.00001, length + height)
	var depth := flat.dot(normal)
	# Ease into the last 5% of reach instead of snapping at full extension.
	var ratio := clampf(minimum / length, -.95, 1.)
	var limit := ratio / (1. + sqrt(maxf(0., 1. - ratio * ratio)))
	# A hand already inside the guard margin must bend back past vertical.
	if ratio > 0.:
		var side_sq := flat.slide(normal).length_squared()
		limit = ratio * (1. + side_sq) / (1. + sqrt(maxf(0., 1. - ratio * ratio * (1. + side_sq))))
	if depth >= limit: return link
	var weight := smoothstep(-1.25, -1., minimum / length)
	flat += normal * ((limit - depth) * weight)
	var squared := flat.length_squared()
	return (2. * flat + (1. - squared) * bend) * (length / (1. + squared))

static func clear_walls(blade: Node3D, actor: Node3D, game):
	if not game.story_run: return
	var planes: Array[Plane] = game.story.blade_planes(actor)
	if planes.is_empty(): return
	var arm: Node3D = blade.get_parent()
	var shoulder := arm.global_position
	var hand := blade.global_position
	var radius := actor.scale.x
	var grip := hand - shoulder
	var edge := blade.global_basis.y * BLADE_LENGTH
	var frame := blade.global_basis.orthonormalized()
	var adjusted := grip
	for wall in planes:
		# Account for the pommel and the full width of the crossguard.
		adjusted = deflect(adjusted, wall.normal, .39 * radius - wall.distance_to(shoulder), Vector3.DOWN)
	if not adjusted.is_equal_approx(grip):
		var local := arm.global_basis.orthonormalized().inverse()
		arm.quaternion *= Quaternion(local * grip.normalized(), local * adjusted.normalized())
		hand = blade.global_position
	var safe := edge
	for wall in planes:
		safe = deflect(safe, wall.normal, .14 * radius - wall.distance_to(hand), Vector3.UP)
	if safe.is_equal_approx(edge) and adjusted.is_equal_approx(grip): return
	var rotation := Quaternion(edge.normalized(), safe.normalized())
	blade.quaternion = arm.global_basis.orthonormalized().get_rotation_quaternion().inverse() * rotation * frame.get_rotation_quaternion()

# Raise the resting blade before it would enter a nearby torso. The
# clearance is measured against the unmodified pose, so the guard cannot
# oscillate between raised and lowered as soon as it clears the soldier.
static func idle_guard(blade: Node3D, owner: Node3D, game, dt: float, left := false):
	var joint: Basis = blade.get_parent().global_basis.orthonormalized()
	var local := REST_BLADE.normalized()
	if left: local.x *= -1.
	var hilt := blade.global_position
	var tip := hilt + joint * local * BLADE_LENGTH * owner.scale.x
	var lift := 0.
	var reach_sq := 12.*owner.scale.x*owner.scale.x
	for index in range(-2 if game.home.active else -1,game.foes.size()):
		if index >= 0 and game.foes[index].emerging > .56: continue
		var other: Node3D = game.story.lini if index == -2 else (game.hero if index == -1 else game.foes[index].body)
		if other == owner or owner.position.distance_squared_to(other.position) > reach_sq: continue
		var spine := other.position + Vector3.UP*.5
		var height: float = 2.34 * other.scale.y
		if other == game.hero: height += game.HEIGHT_GAIN
		elif other == game.story.lini: height = 2.78
		var crown := other.position + Vector3.UP*height
		var pair := Geometry3D.get_closest_points_between_segments(hilt,tip,spine,crown)
		var clearance := pair[0].distance_to(pair[1]) - .42*other.scale.x
		lift = maxf(lift,1.-smoothstep(.15,.56,clearance))
	var raised := joint.inverse()*Vector3.UP
	var target := Quaternion(Vector3.UP,local.slerp(raised,lift).normalized())
	# Fast closing motion takes priority over the slower return to rest.
	var weight := 1.-exp(-dt*12.)
	if lift > 0.: weight = maxf(weight,lift)
	blade.quaternion = blade.quaternion.slerp(target,weight)

var opening_guard := Quaternion.IDENTITY
var style := DIAGONAL
var duration := DURATION
var yaw := NAN
var turn := 0.
var step := Vector2.ZERO
var aim := Vector3.INF
var center := Vector3(-.11,-.245,-1.).normalized()

func begin(actor: Node3D, direction: Vector3, point := Vector3.INF):
	opening_guard = actor.get_node("Body/SwordArm/Sword").quaternion
	yaw = actor.rotation.y
	turn = wrapf(atan2(-direction.x,-direction.z) - yaw, -PI, PI)
	aim = (point-actor.position).rotated(Vector3.UP,-yaw-turn) if point.is_finite() else Vector3.INF
	style = posmod(roundi(-turn / (PI * .25)), 8)
	# A half turn needs more time to plant the foot than a cut in guard.
	duration = DURATION + .126 * absf(turn) / PI
	center = Vector3(-.11,-.245,-1.).normalized()
	if aim.is_finite():
		# Solve once at the strike's midpoint. The blade cannot steer after
		# commitment, even if the enemy moves or the cursor changes.
		var grip := apply_pose(actor,.485,true)
		center = (aim-grip).normalized()
		apply_pose(actor,0.)

func apply_pose(actor: Node3D, t: float, measure := false) -> Vector3:
	var body: Node3D = actor.get_node("Body")
	var arm: Node3D = body.get_node("SwordArm")
	var sword: Node3D = arm.get_node("Sword")
	var plane: Vector2 = PLANES[style]
	if style == PIVOT and turn > 0.: plane.x = -plane.x
	var side := signf(plane.x)
	var arc: Vector2 = ARCS[style]
	var pivot := smoothstep(0.,.455,t)
	if is_finite(yaw): actor.rotation.y = yaw + turn * pivot
	var load := smoothstep(0.,.235,t)
	var weight := load * (1.-smoothstep(.675,1.,t))
	var hips := smoothstep(.14,.62,t)
	var shoulder := smoothstep(.19,.675,t)
	var wrist := smoothstep(.26,.71,t)
	var drive := sin(PI * hips)
	var low := 1.-smoothstep(.28,1.32,aim.y) if aim.is_finite() else 0.
	var drop: float = (DROP[style] + low*.12) * (.42 + .58 * drive) * weight
	var twist := side * lerpf(.40,-.51,hips) * weight
	# Lean from the pelvis, not from ground level. The root stays on its
	# collision path while the trailing foot steps around the planted foot.
	body.rotation = Vector3(-.105*drive,twist,side*.048*drive)
	var plant := Vector3(side*.17,0.,0.)
	var shift := (plant.rotated(Vector3.UP,-turn*pivot) - plant) * (1.-smoothstep(.38,.84,t))
	var walk_drop := .045*step.y*step.y + .02*step.x*step.x
	var pelvis: Vector3 = Vector3.UP * body.get_node("LegL").position.y
	body.position = pelvis - body.basis * pelvis + shift + Vector3(0.,-drop-walk_drop*(1.-weight),-.095*drive)
	for leg_side: float in [-1.,1.]:
		var leg: Node3D = body.get_node("LegL" if leg_side < 0. else "LegR")
		var spread := -leg_side * side
		var gait := Vector3(-leg_side*step.y*.52,0.,minf(step.x*.32,.07) if leg_side < 0. else maxf(-step.x*.32,-.07))
		var foot := Vector3(leg_side*.17,0.,0.) + shift
		foot.x += leg_side * .095 * weight
		foot.z += spread * .29 * weight
		if leg_side != side: foot.y += .105 * sin(PI*pivot) * absf(turn)/PI
		var hip := body.transform * leg.position
		var down := (foot - hip).normalized()
		# Spread the stance as the hips sink. A fixed-length shin must
		# rotate outwards rather than drive a boot through the ground.
		var vertical := clampf((hip.y-foot.y)/(.795*leg.scale.y),0.,1.)
		if -down.y > vertical:
			down = down.slide(Vector3.UP).normalized()*sqrt(1.-vertical*vertical) + Vector3.DOWN*vertical
		var plant_rotation := body.quaternion.inverse() * Quaternion(Vector3.DOWN,down)
		leg.quaternion = Quaternion.from_euler(gait).slerp(plant_rotation,weight)
	body.get_node("OffArm").rotation.x = lerpf(step.y*.28,side*lerpf(.42,-.56,shoulder),weight)
	# A rigid arm and grip describe a shorter arc than the tip. The wrist
	# accelerates after the shoulder, then carries on through the follow-through.
	var hand_angle := lerpf(-.67,.71,shoulder)
	var draw_back := low * (1.-smoothstep(1.2,2.,-aim.z)) if aim.is_finite() else 0.
	var hand := Vector3(-.31 + plane.x*sin(hand_angle),-.36 - low*.68 + plane.y*sin(hand_angle),-cos(hand_angle)+draw_back*.93).normalized()
	var rest_arm := Quaternion.from_euler(Vector3(-step.y*.18,0.,-.13))
	arm.quaternion = rest_arm.slerp(Quaternion(Vector3.DOWN,hand),weight)
	var grip := body.transform * (arm.transform * sword.position)
	if measure: return grip
	var tangent := Vector3(plane.x,plane.y,0.).slide(center).normalized()
	# At mid-swing the tip passes through the chosen line, even for an
	# asymmetric draw or follow-through. Local X is the cutting edge.
	var angle := (wrist-.5) * lerpf(2.*arc.x,2.*arc.y,wrist)
	var normal := center.cross(tangent).normalized()
	var frame := Quaternion(normal,angle) * Basis(tangent,center,-normal).get_rotation_quaternion()
	var guard := rest_arm * (opening_guard if t < .235 else Quaternion(Vector3.UP,REST_BLADE.normalized()))
	var blade_weight := load * (1.-smoothstep(.71,1.,t))
	var blade := frame
	if blade_weight < 1.:
		# Recover around the front hip. Interpolating the whole blade frame
		# directly can send the tip underfoot or flip its roll by half a turn.
		var source := guard * Vector3.UP
		var dest := frame * Vector3.UP
		var through := Vector3.FORWARD * (2.6 * blade_weight * (1.-blade_weight))
		var toward := (source.lerp(dest,blade_weight) + through).normalized()
		var parallel := Quaternion(source,dest) * guard
		var spin := (parallel*Vector3.RIGHT).signed_angle_to(frame*Vector3.RIGHT,dest)
		blade = Quaternion(source,toward) * guard * Quaternion(Vector3.UP,spin*blade_weight)
	var edge := blade * Vector3.UP
	var floor_limit := (.07 - grip.y) / BLADE_LENGTH
	if edge.y < floor_limit:
		var safe := edge.slide(Vector3.UP).normalized()*sqrt(1.-floor_limit*floor_limit) + Vector3.UP*floor_limit
		blade = Quaternion(edge,safe) * blade
	sword.quaternion = (body.quaternion * arm.quaternion).inverse() * blade
	return grip
