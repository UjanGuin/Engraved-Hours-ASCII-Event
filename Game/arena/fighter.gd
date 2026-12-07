extends RefCounted
var body: Node3D
var maximum: int
var power: float
var delay:= 0.0
var windup:= false
var cut_time:=0.
var landed:=false
var recoil:=Vector3.ZERO
var hurt:= 0.0
var quiet:= 0.0
var step:= 0.0
var tier:= 0
var role := ""
var aim := Vector3.FORWARD
func _init(actor: Node3D, rank_id: int, strength: int):
	body = actor
	tier = rank_id
	maximum = strength
	power = strength
