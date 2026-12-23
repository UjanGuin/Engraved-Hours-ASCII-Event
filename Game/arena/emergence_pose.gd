extends RefCounted

# Temporary elbow and knee joints for the climb. All targets are in the
# soldier's own frame, so feet and hands scale with the fighter and stay
# planted when the world origin moves.
const GRIP := Vector3(0,-.5,-.03)
const SHOULDER := Vector3(0,1.69,-.015)
const HIP := Vector3(0,.83,0)
const PALM_AT := .56
const PRESS_END := .98
const DURATION := 1.5
var torso: Node3D
var rig := Node3D.new()
var limbs: Array[Dictionary] = []

func _init(actor: Node3D, street):
	torso = actor.get_node("Body")
	actor.add_child(rig)
	for side in [-1.,1.]:
		var arm: Node3D = torso.get_node("OffArm" if side < 0 else "SwordArm")
		var leg: Node3D = torso.get_node("LegL" if side < 0 else "LegR")
		var sleeve: MeshInstance3D = arm.get_child(0)
		var cloth: Color = sleeve.material_override.albedo_color
		var blade := arm.get_node_or_null("Sword") as Node3D
		sleeve.hide()
		leg.hide()
		limbs.append({
			"side":side,"arm":arm,"rest":arm.transform,"sleeve":sleeve,
			"blade":blade,"guard":blade.basis if blade else Basis.IDENTITY,
			"upper":street.part(rig,"cylinder",Vector3.ZERO,Vector3.ONE,cloth),
			"lower":street.part(rig,"cylinder",Vector3.ZERO,Vector3.ONE,cloth.lightened(.1)),
			"leg":leg,
			"thigh":street.part(rig,"cylinder",Vector3.ZERO,Vector3.ONE,street.DARK),
			"shin":street.part(rig,"cylinder",Vector3.ZERO,Vector3.ONE,street.DARK),
			"boot":street.part(rig,"box",Vector3.ZERO,Vector3(.25,.23,.42),street.INK)
		})
	pose(0.)

func link(mesh: Node3D, start: Vector3, end: Vector3, width: float):
	var axis := end-start
	var orient := Basis(Quaternion(Vector3.UP,axis.normalized()))
	mesh.transform = Transform3D(orient.scaled_local(Vector3(width,axis.length()+.052,width)),(start+end)*.5)

func bend(root: Vector3, tip: Vector3, pole: Vector3, segment: float) -> Vector3:
	var axis := tip-root
	var height := sqrt(maxf(0.,segment*segment-axis.length_squared()*.25))
	return (root+tip)*.5 + pole.slide(axis.normalized()).normalized()*height

func pose(t: float):
	var reach := smoothstep(.14,.43,t)
	var pull := smoothstep(.43,.82,t)
	var press := smoothstep(.76,PRESS_END,t)
	var stand := smoothstep(PRESS_END,DURATION,t)
	var pitch := -.98-.17*press+.1*pull
	var tilt := Basis(Vector3.RIGHT,pitch*(1.-stand))
	var shoulder := Vector3(.042*sin(pull*PI),-1.27+.99*reach+.57*pull+.23*press,-.22-.22*pull)
	var hip := shoulder-tilt*(SHOULDER-HIP)
	if t >= PRESS_END:
		# Transfer the load from the palms to the leading boot, then straighten.
		var crouch := shoulder-Basis(Vector3.RIGHT,pitch)*(SHOULDER-HIP)
		hip = crouch.lerp(HIP,stand)
	torso.transform = Transform3D(tilt,hip-tilt*HIP)
	for limb in limbs:
		brace(limb,t,stand)
		step_up(limb,t,stand)

func brace(limb: Dictionary, t: float, stand: float):
	var side: float = limb.side
	var arm: Node3D = limb.arm
	var rest: Transform3D = limb.rest
	var shoulder := torso.transform * rest.origin
	var lead := 0. if side < 0. else .065
	var plant := smoothstep(.32+lead,PALM_AT+lead,t)
	var release := smoothstep(.91+lead,1.26+lead,t)
	var reach := Vector3(.12*side,.46,-.13)
	var palm := Vector3(.55*side,.108,-.52+lead)
	var grip := (shoulder+reach).lerp(palm,plant)
	grip = grip.lerp(torso.transform*(rest*GRIP),release)
	grip = shoulder+(grip-shoulder).limit_length(.503)
	var elbow := bend(shoulder,grip,Vector3(side,.08,.74),.252)
	link(limb.upper,shoulder,elbow,.255)
	link(limb.lower,elbow,grip,.215)
	# Keep the actual hand, weapon and any carried shield attached to the wrist.
	var wrist := Basis.IDENTITY.slerp(torso.basis*rest.basis,release)
	arm.transform = torso.transform.affine_inverse()*Transform3D(wrist,grip-wrist*GRIP)
	if limb.blade:
		var low := Basis(Quaternion(Vector3.UP,Vector3(side,-.045,.24).normalized()))
		var guard: Basis = limb.guard
		limb.blade.basis = wrist.inverse()*low.slerp(wrist*guard,stand)

func step_up(limb: Dictionary, t: float, stand: float):
	var side: float = limb.side
	var hip: Vector3 = torso.transform * limb.leg.position
	var plant := smoothstep(.74,1.04,t) if side < 0. else smoothstep(1.02,1.39,t)
	var boot := Vector3(.17*side,.15,(-.12 if side < 0. else .31)*(1.-stand))
	boot = hip + Vector3(0,-.64,.2).lerp(boot-hip,plant).limit_length(.68)
	var knee := bend(hip,boot,Vector3(.38*side,0,-1.),.34)
	link(limb.thigh,hip,knee,.24)
	link(limb.shin,knee,boot,.23)
	limb.boot.position = boot + Vector3(0,0,-.06)

func finish():
	torso.transform = Transform3D.IDENTITY
	for limb in limbs:
		limb.arm.transform = limb.rest
		limb.sleeve.show()
		limb.leg.show()
		if limb.blade: limb.blade.basis = limb.guard
	rig.hide()
	rig.queue_free()
