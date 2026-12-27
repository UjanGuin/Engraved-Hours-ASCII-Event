extends RefCounted

const Outfits = preload("res://arena/outfits.gd")
const UPPER := .355
const LOWER := .345

# The meshes live in shoulder space. The hand remains at its existing grip.
func create(arm: Node3D, cloth: Color, trim: Color, side: float, extra := 0.) -> Node3D:
	var root := Node3D.new()
	arm.add_child(root)
	var lower_length := LOWER + extra
	root.set_meta("lower_length", lower_length)
	var upper := Node3D.new()
	upper.name = "Upper"
	root.add_child(upper)
	var lower := Node3D.new()
	lower.name = "Lower"
	root.add_child(lower)
	Outfits.shape(upper, cloth, [Vector4(-UPPER,.088,.089,0), Vector4(-.21,.105,.105,0),
		Vector4(-.07,.116,.115,0), Vector4(.045,.085,.09,0), Vector4(.074,0,0,0)])
	Outfits.shape(lower, cloth, [Vector4(-lower_length,.067,.067,0), Vector4(-.23,.081,.081,0),
		Vector4(-.09,.091,.093,0), Vector4(.012,.088,.089,0), Vector4(.065,0,0,0)])
	Outfits.shape(lower, trim, [Vector4(-lower_length+.015,.071,.071,0), Vector4(-lower_length+.068,.077,.077,0)])
	pose(root, Vector3(0,-.64,-.03), Vector3(side*.65,-.05,.8))
	return root

func pose(root: Node3D, target: Vector3, pole_hint: Vector3):
	var lower_length: float = root.get_meta("lower_length", LOWER)
	var direction := target.normalized()
	var distance := clampf(target.length(), .05, UPPER + lower_length - .001)
	var pole := pole_hint.slide(direction)
	if pole.length_squared() < .001:
		pole = Vector3.RIGHT.slide(direction)
	if pole.length_squared() < .001:
		pole = Vector3.BACK.slide(direction)
	pole = pole.normalized()
	var along := (distance * distance + UPPER * UPPER - lower_length * lower_length) / (2. * distance)
	var elbow := direction * along + pole * sqrt(maxf(0., UPPER * UPPER - along * along))
	var upper: Node3D = root.get_node("Upper")
	var lower: Node3D = root.get_node("Lower")
	upper.quaternion = Quaternion(Vector3.DOWN, elbow.normalized())
	lower.position = elbow
	lower.quaternion = Quaternion(Vector3.DOWN, (direction * distance - elbow).normalized())
