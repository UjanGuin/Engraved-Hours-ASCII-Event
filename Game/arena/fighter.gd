extends RefCounted
var body: Node3D
var maximum: int
var power: float
var delay:= 0.0
var windup:= false
var cut_time:=0.
var impact_pause := 0.0
var windup_step := 0.0
var landed:=false
var recoil:=Vector3.ZERO
var hurt:= 0.0
var quiet:= 0.0
var step:= 0.0
var tier:= 0
var role := ""
var aim := Vector3.FORWARD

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
