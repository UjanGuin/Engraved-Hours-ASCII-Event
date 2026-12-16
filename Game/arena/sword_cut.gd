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
	var arm: Node3D = body.get_node("SwordArm")
	var sword: Node3D = arm.get_node("Sword")
	var king: bool = f.role == "king"
	var load := smoothstep(-1.,-.14,phase)
	var weight := load * (1. - smoothstep(.64,1.,phase))
	var hips := smoothstep(-.06,.49,phase)
	var shoulder := smoothstep(.015,.55,phase)
	var wrist := smoothstep(.065,.61,phase)
	var side := -1. if f.tier == 1 else 1.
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
	body.get_node("OffArm").rotation.x = step*.28 + side*lerpf(-.36,.42,shoulder)*weight
	var reach := Vector3(sin(hand_angle)*cos(lift),sin(lift),-cos(hand_angle)*cos(lift))
	var rest := Quaternion.from_euler(Vector3(-step*.18,0,-.13))
	arm.quaternion = rest.slerp(Quaternion(Vector3.DOWN,reach),weight)
	# Interpolate the blade in body space, independent of the wrist's changing basis.
	var joint := body.quaternion * arm.quaternion
	var edge := Vector3(sin(azimuth)*cos(elevation),sin(elevation),-cos(azimuth)*cos(elevation))
	var guard := (rest * REST_BLADE.normalized()).normalized()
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
	body.rotation.y=0.
	body.rotation.x=0.
	body.position.z=0.
	body.get_node("SwordArm/Sword").quaternion=Quaternion(Vector3.UP,REST_BLADE.normalized())

static func apply_pose(actor:Node3D,t:float):
	var body:=actor.get_node("Body") as Node3D
	var arm:=body.get_node("SwordArm") as Node3D
	var sword:=arm.get_node("Sword") as Node3D
	var load:=smoothstep(0.,CUT_START,t)
	var drive:=smoothstep(CUT_START,.64,t)
	var wrist:=smoothstep(CUT_START+.05,CUT_END,t)
	# Let the wrist carry the blade a little beyond the cut before it settles.
	var follow := smoothstep(CUT_END, .77, t) * (1.0 - smoothstep(.77, .94, t))
	var weight:=load*(1.-smoothstep(CUT_END,1.,t))
	# The hips lead the shoulder. The wrist trails it through a descending cut.
	body.rotation.y=lerpf(-.42,.61,drive)*weight
	body.rotation.x=lerpf(-.05,.11,drive)*weight
	body.position.z=-.14*drive*weight
	body.get_node("LegL").rotation.x=.22*weight
	body.get_node("LegR").rotation.x=-.18*weight
	body.get_node("OffArm").rotation.x=-.38*weight
	var hand_angle:=lerpf(1.17,-.88,drive)
	var reach:=Vector3(sin(hand_angle),lerpf(.24,-.48,drive),-cos(hand_angle)).normalized()
	var rest_arm:=Quaternion(Vector3.BACK,-.13)
	arm.quaternion=rest_arm.slerp(Quaternion(Vector3.DOWN,reach),weight)
	var azimuth:=lerpf(1.63,-1.30,wrist) - .09 * follow
	var elevation:=lerpf(.49,-.28,wrist) - .055 * follow
	var edge:=Vector3(sin(azimuth)*cos(elevation),sin(elevation),-cos(azimuth)*cos(elevation))
	var shoulder:=body.quaternion*arm.quaternion
	var rest:=Quaternion(Vector3.UP,REST_BLADE.normalized())
	sword.quaternion=rest.slerp(shoulder.inverse()*Quaternion(Vector3.UP,edge),weight)
