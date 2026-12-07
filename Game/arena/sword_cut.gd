extends RefCounted

const DURATION:=.46
const CUT_START:=.24
const CUT_END:=.69
const REST_BLADE:=Vector3(.69,.58,-.54)

static func reset(actor:Node3D):
	var body:=actor.get_node("Body") as Node3D
	body.rotation.y=0.
	body.position.z=0.
	body.get_node("SwordArm/Sword").quaternion=Quaternion(Vector3.UP,REST_BLADE.normalized())

static func apply_pose(actor:Node3D,t:float):
	var body:=actor.get_node("Body") as Node3D
	var arm:=body.get_node("SwordArm") as Node3D
	var sword:=arm.get_node("Sword") as Node3D
	var load:=smoothstep(0.,CUT_START,t)
	var drive:=smoothstep(CUT_START,.64,t)
	var wrist:=smoothstep(CUT_START+.05,CUT_END,t)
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
	var azimuth:=lerpf(1.63,-1.30,wrist)
	var elevation:=lerpf(.49,-.28,wrist)
	var edge:=Vector3(sin(azimuth)*cos(elevation),sin(elevation),-cos(azimuth)*cos(elevation))
	var shoulder:=body.quaternion*arm.quaternion
	var rest:=Quaternion(Vector3.UP,REST_BLADE.normalized())
	sword.quaternion=rest.slerp(shoulder.inverse()*Quaternion(Vector3.UP,edge),weight)
