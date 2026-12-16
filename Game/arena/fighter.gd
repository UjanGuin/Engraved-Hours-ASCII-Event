extends RefCounted
var body: Node3D
var maximum: int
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
	var yaw := atan2(-direction.x, -direction.z)
	body.rotation.y = rotate_toward(body.rotation.y, yaw, rate * dt)

func windup_duration() -> float:
	return 1.08 if role == "king" else .50 + .12 * tier

func cut_duration() -> float:
	return .78 if role == "king" else [.36,.44,.54][tier]

func cut_phase() -> float:
	return 1.0 - cut_time / cut_duration()

func _init(actor: Node3D, rank_id: int, strength: int):
	body = actor
	tier = rank_id
	maximum = strength
	power = strength
