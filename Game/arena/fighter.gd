extends RefCounted
enum { LIGHT, MEDIUM, HEAVY, SCOUT, TWIN, IRON, HUNTER, KNIGHT, HEALER }
const NAMES := ["", "", "", "Shadow Scout", "Twin Blade", "Iron Guard", "Hunter", "Fallen Knight", "Healer"]
# One point of the original combat tables in the 200-power scale.
const UNIT := 200. / 160.
const HEALTH := [24, 48, 96, 36, 72, 140, 85, 200, 55]
const RANK := [0, 1, 2, 0, 1, 2, 1, 2, 0]
const PACE := [2.72, 2.42, 1.98, 6.25, 3.3, 1.95, 5.95, 2.7, 2.9]
const COST := [1, 2, 4, 2, 3, 5, 4, 7, 3]
const DAMAGE := [9, 16, 26, 12, 11, 23, 17, 28, 8]
const TINT := ["bc6959", "cf8557", "dfb174", "7764ab", "bb495e", "68869d", "d48b42", "813d47", "54b59b"]
var kind := LIGHT
const EXTRA_HP := [5,6,7,5,6,7,6,7,5]
const EXTRA_DAMAGE := [2,2,3,2,2,3,3,3,2]
var corrupted := false
var emerging := 0.
const Climb = preload("res://arena/emergence_pose.gd")
var climb: Climb
var fissure: MultiMeshInstance3D
var eyes: Node3D
var targeting_lini := false
var redirect := 0.

func attack_damage() -> float:
	return DAMAGE[kind] * UNIT + (EXTRA_DAMAGE[kind] if corrupted else 0.)

func corrupt(street):
	corrupted = true
	maximum += EXTRA_HP[kind]
	power = maximum
	emerging = Climb.DURATION
	var torso := body.get_node("Body")
	for part in torso.find_children("*","MeshInstance3D",true,false):
		var mat := part.material_override as StandardMaterial3D
		mat.albedo_color = mat.albedo_color.darkened(.36)
		if kind == SCOUT: cloaked_materials[mat] = mat.albedo_color
	eyes = Node3D.new()
	torso.add_child(eyes)
	var visor := kind == KNIGHT or kind == SCOUT
	var depth := .322 if kind == KNIGHT else (.307 if kind == SCOUT else .202)
	for side in [-1.,1.]:
		var eye = street.part(eyes,"box",Vector3(side*.099,2.027,-depth),
			Vector3(.136,.055,.028),Color("#ff1029"),Vector3(0,0. if visor else side*.42,side*.19))
		eye.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eyes.hide()
	climb = Climb.new(body,street)
	# Anchor the warning to the feet, independent of the rising torso.
	fissure = MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = QuadMesh.new()
	batch.instance_count = 81
	for i in batch.instance_count:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
	fissure.multimesh = batch
	fissure.custom_aabb = AABB(Vector3(-1.5,-.1,-1.5),Vector3(3.,1.7,3.))
	fissure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://arena/emergence.gdshader")
	fissure.material_override = ink
	body.add_child(fissure)
	body.reset_physics_interpolation()

func rise(dt: float):
	emerging = maxf(0.,emerging - dt)
	if emerging < 1e-8: emerging = 0.
	if fissure:
		if emerging == 0.:
			fissure.queue_free()
			fissure = null
		else:
			fissure.material_override.set_shader_parameter("rise",1. - emerging/Climb.DURATION)
	if climb:
		if emerging > 0.: climb.pose(Climb.DURATION-emerging)
		else:
			climb.finish()
			climb = null
			gait_phase = 0.
	eyes.visible = emerging < .18
var first_strike := true
var auto_guard_attempt := false
var follow_up := false
var special_wait := 0.
var dash_left := 0.
var dash_prep := 0.
var healing := 0.
var chilled := 0.
var cloak := 0.
var flank_left := 0.
var cloaked_materials: Dictionary = {}
var body: Node3D
var maximum: float
var power: float
var delay:= 0.0
var windup:= false
var cut_time:=0.
var impact_pause := 0.0
var windup_step := 0.0
var windup_side := 0.0
var landed:=false
var recoil:=Vector3.ZERO
var hurt:= 0.0
var quiet:= 0.0
var step:= 0.0
var velocity := Vector3.ZERO
var gait_phase := 0.0
var gait_vector := Vector2.ZERO
var lean := 0.0
var bank := 0.0
var tier:= 0
var role := ""
var aim := Vector3.FORWARD

func fast() -> bool:
	return kind == SCOUT or kind == HUNTER

func weapon() -> Node3D:
	return body.get_node("Body/OffArm/Sword" if follow_up else "Body/SwordArm/Sword")

func set_cloak(value: float):
	if is_equal_approx(value, cloak): return
	cloak = value
	for mat in cloaked_materials:
		mat.albedo_color = cloaked_materials[mat].lerp(Color("#101625"), cloak * .93)

func blocks(direction: Vector3) -> bool:
	return kind == IRON and not windup and cut_time <= 0. and hurt <= 0. and body.basis.z.normalized().dot(direction.normalized()) > .5

func recover(dt: float, rate_multiplier := 1.0):
	var recovery_time := maxf(0., dt - quiet)
	quiet = maxf(0., quiet - dt)
	power = minf(maximum, power + maximum * .055 * rate_multiplier * recovery_time)

func push(impulse: Vector3):
	# The impulse is remaining displacement. Heavy fighters give less ground.
	recoil += impulse.slide(Vector3.UP) / (body.scale.x * body.scale.x)
	velocity *= .25

func turn_toward(direction: Vector3, dt: float):
	if direction.is_zero_approx(): return
	var rate: float = 3.6 if role == "king" else [8.5, 7., 5.6][tier]
	if fast(): rate = 10.5
	elif kind == IRON: rate = 2.1
	var yaw := atan2(-direction.x, -direction.z)
	body.rotation.y = rotate_toward(body.rotation.y, yaw, rate * dt)

func windup_duration() -> float:
	if fast(): return .4
	if follow_up: return .23
	if kind == TWIN: return .52
	return 1.08 if role == "king" else .50 + .12 * tier

func cut_duration() -> float:
	if kind == TWIN: return .34
	if fast(): return .36
	return .78 if role == "king" else [.36,.44,.54][tier]

func cut_phase() -> float:
	return 1.0 - cut_time / cut_duration()

func _init(actor: Node3D, archetype: int):
	body = actor
	kind = archetype
	tier = RANK[kind]
	maximum = HEALTH[kind] * UNIT
	power = maximum
	if kind == SCOUT:
		flank_left = 3.5
		for mesh in actor.find_children("*", "MeshInstance3D", true, false):
			var mat: StandardMaterial3D = mesh.material_override
			cloaked_materials[mat] = mat.albedo_color
