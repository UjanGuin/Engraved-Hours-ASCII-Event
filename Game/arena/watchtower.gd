extends Node3D

const RADIUS := 1.14
const DRAIN_RANGE := 6.0
const STONE := Color("#636175")
const SLATE := Color("#333243")
const TRIM := Color("#987050")
const EMBER := Color("#ff684f")
var aura := ShaderMaterial.new()
var jewel := Node3D.new()
var street

func build(story):
	street = story.game.street
	basis = Basis(story.right,Vector3.UP,-story.forward)
	for tier in 3:
		var size := 2.28-.22*tier
		part("cylinder",Vector3(0,.13+.26*tier,0),Vector3(size,.26,size),STONE if tier%2 == 0 else SLATE)
	part("cylinder",Vector3(0,3.19,0),Vector3(1.64,5.,1.64),SLATE)
	for i in 8:
		var angle := i*PI/4.
		var radial := Vector3.BACK.rotated(Vector3.UP,angle)
		part("box",radial*.83+Vector3.UP*3.13,Vector3(.24,4.94,.25),STONE,angle)
		var slot := radial.rotated(Vector3.UP,PI/8.)*.82
		for y in [1.52,3.14,4.76]:
			part("box",slot+Vector3.UP*y,Vector3(.09,.85,.04),EMBER,angle+PI/8.)
		part("box",radial*1.02+Vector3.UP*5.93,Vector3(.38,.64,.36),STONE,angle)
		part("cone",radial*1.02+Vector3.UP*6.5,Vector3(.44,.58,.44),TRIM)
	for y in [.84,2.32,3.94,5.54]:
		part("cylinder",Vector3.UP*y,Vector3(1.96,.16,1.96),TRIM)
	part("cylinder",Vector3.UP*5.72,Vector3(2.48,.26,2.48),STONE)
	add_child(jewel)
	for side in [-1.,1.]:
		var facet: MeshInstance3D = street.part(jewel,"cone",Vector3.UP*.42*side,Vector3(1.03,.84,1.03),
			EMBER if side > 0. else Color("#911f3e"),Vector3(PI if side < 0. else 0.,0,0))
		facet.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var source := Node3D.new()
	# Match the outer reach of the shared aura shader's fading ribbons.
	var spread := DRAIN_RANGE / 1.87
	source.scale = Vector3(spread,1.35,spread)
	add_child(source)
	story.add_aura(source,aura)
	hide()

func part(shape: String, at: Vector3, size: Vector3, color: Color, yaw := 0.):
	var mesh: MeshInstance3D = street.part(self,shape,at,size,color,Vector3(0,yaw,0))
	if color == EMBER: mesh.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func animate(clock: float):
	jewel.position.y = 6.96+.10*sin(clock*2.4)
	aura.set_shader_parameter("clock",clock)

func steer(from: Vector3, delta: Vector3, radius: float) -> Vector3:
	var offset := position-from
	var heading := delta.normalized()
	var ahead := offset.dot(heading)
	var clearance := RADIUS+radius+.15
	if ahead <= 0. or ahead > minf(delta.length(),clearance+2.): return delta
	var side := heading.cross(Vector3.UP)
	var lateral := offset.dot(side)
	if absf(lateral) >= clearance: return delta
	var away := -1. if lateral > 0. else 1.
	return (heading*maxf(0.,ahead-clearance*.6)+side*away*(clearance-absf(lateral))).normalized()*delta.length()
