extends Node3D

const SKIN := Color("#ffceb4")
const CREAM := Color("#fff2df")
const IVORY := Color("#fff5ff")
const PLUM := Color("#995f81")
const NAVY := Color("#404563")
const LASH := Color("#311d31")
const GOLD := Color("#f4bd71")

var street: Node3D
var blossom: bool
var hair: Color
var highlight: Color
var body := Node3D.new()
var head := Node3D.new()
var locks := Node3D.new()
var skirt := Node3D.new()
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var phase := 0.
var motion := 0.

func _init(scene: Node3D, with_butterfly: bool):
	street = scene
	blossom = with_butterfly
	hair = Color("#b07b9d") if blossom else Color("#50394b")
	highlight = Color("#de9fbe") if blossom else Color("#92687c")
	name = "Lini"
	add_child(body)
	body.add_child(skirt)
	skirt.position.y = 1.57
	body.add_child(head)
	head.position = Vector3(0, 2.48, -.025)
	# Tip the face up toward the elevated reunion camera.
	head.rotation.x = .29
	body.add_child(locks)
	locks.position = Vector3(0, 2.54, .095)
	build_outfit()
	build_face()
	build_hair()

# Join elliptical cross sections from bottom to top. Each row gives height,
# half-width, half-depth, and optional depth and lateral offsets.
func shape(parent: Node3D, color: Color, rows: Array, pleats := 0):
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 24 if pleats == 0 else pleats * 4
	for row in rows:
		var center_z: float = row[3] if row.size() > 3 else 0.
		var center_x: float = row[4] if row.size() > 4 else 0.
		for i in count:
			var angle := TAU * i / count
			var fold := 1. if pleats == 0 else 1. + .054 * cos(angle * pleats)
			surface.add_vertex(Vector3(center_x + sin(angle)*row[1]*fold, row[0], center_z - cos(angle)*row[2]*fold))
	for ring in rows.size() - 1:
		var start := ring * count
		for i in count:
			var a := start + i
			var b := start + (i + 1) % count
			for index in [a, b, b + count, a, b + count, a + count]:
				surface.add_index(index)
	var top := (rows.size() - 1) * count
	for i in range(1, count - 1):
		for index in [0, i, i + 1, top, top + i + 1, top + i]:
			surface.add_index(index)
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = .92
	mesh.material_override = material
	parent.add_child(mesh)

func oval(parent: Node3D, color: Color, at: Vector3, size: Vector3, angle := 0.) -> Node3D:
	return street.part(parent, "ball", at, size, color, Vector3(0, 0, angle))

func stroke(parent: Node3D, color: Color, a: Vector3, b: Vector3, thickness: float):
	var line := oval(parent, color, (a+b)*.5, Vector3(thickness, a.distance_to(b) + thickness, thickness))
	line.quaternion = Quaternion(Vector3.UP, a.direction_to(b))

func build_outfit():
	for s in [-1., 1.]:
		var leg := Node3D.new()
		body.add_child(leg)
		legs.append(leg)
		leg.position = Vector3(s*.122, 1.33, 0)
		# End each stocking just inside its hem, with enough overlap for a full step.
		var stocking := [[-1.22,.064,.068], [-.94,.084,.091,.014]]
		if blossom:
			stocking.append([-.81,.081,.086])
		else:
			stocking.append_array([[-.68,.077,.082,-.012], [-.38,.099,.107], [-.22,.105,.111]])
		shape(leg, Color("#595369"), stocking)
		shape(leg, Color("#302439"), [
			[-1.327,.091,.163,-.048], [-1.25,.093,.167,-.049],
			[-1.18,.078,.097], [-1.025,.081,.082]])
		shape(leg, PLUM if blossom else Color("#79604f"), [[-1.07,.084,.088],[-1.04,.085,.088]])
		var arm := Node3D.new()
		arms.append(arm)
		body.add_child(arm)
		arm.position = Vector3(s*.264, 2.022, 0)
		arm.rotation.z = s*.095
		oval(arm, SKIN, Vector3(0,-.812,-.083), Vector3(.118,.186,.107))
		if blossom:
			oval(arm, SKIN, Vector3(0,-.078,0), Vector3(.173,.3,.187))
			shape(arm, IVORY, [
				[-.82,.125,.18,.025], [-.74,.137,.186,.025], [-.50,.103,.128],
				[-.34,.094,.102], [-.215,.099,.098], [-.16,.091,.098]])
			shape(arm, Color("#c7a3cc"), [[-.784,.134,.19,.025],[-.749,.14,.193,.025]])
		else:
			shape(arm, CREAM, [
				[-.762,.064,.069,-.068], [-.66,.076,.075,-.05], [-.6,.105,.11,-.04],
				[-.42,.087,.09], [-.28,.091,.098], [-.06,.098,.102], [.04,.085,.09], [.077,.03,.048]])
			shape(arm, Color("#e1c9b9"), [[-.76,.067,.072,-.068],[-.66,.08,.081,-.05]])
	shape(body, SKIN, [[1.88,.147,.128], [2.09,.134,.106], [2.14,.082,.085], [2.33,.087,.087]])
	if blossom:
		build_robe()
	else:
		build_vest()

func build_robe():
	shape(skirt, Color("#d8c3e5"), [
		[-1.21,.384,.374], [-1.12,.369,.352], [-.7,.31,.265], [-.27,.253,.19], [0,.18,.112]], 12)
	shape(skirt, PLUM, [[-1.175,.39,.38],[-1.14,.383,.373]], 12)
	shape(body, IVORY, [
		[1.5,.188,.158], [1.65,.178,.146], [1.9,.242,.182], [2.01,.237,.152], [2.08,.198,.117]])
	for s in [-1.,1.]:
		shape(body, Color("#d4b1d6"), [
			[1.663,.039,.014,-.146,-.112*s], [1.821,.044,.018,-.185,0.],
			[1.967,.042,.021,-.154,.096*s], [2.071,.035,.018,-.09,.151*s],
			[2.123,.026,.015,-.043,.132*s]])
	shape(body, PLUM, [[1.51,.207,.172], [1.588,.198,.166], [1.67,.193,.164]])
	shape(body, GOLD, [[1.57,.205,.171], [1.596,.204,.172]])
	for s in [-1.,1.]:
		oval(body, Color("#e6a3c1"), Vector3(.077*s,1.58,-.186), Vector3(.165,.075,.055), s*.36)
		stroke(body, PLUM, Vector3(0,1.57,-.18), Vector3(.09*s,1.21,-.216), .04)
	oval(body, GOLD, Vector3(0,1.584,-.208), Vector3(.065,.073,.05))

func build_vest():
	shape(skirt, Color("#53516b"), [[-.61,.339,.266],[-.54,.33,.255],[-.23,.256,.188],[0,.198,.143]], 16)
	shape(skirt, NAVY, [[-.611,.343,.269],[-.577,.341,.266]], 16)
	shape(body, NAVY, [
		[1.407,.247,.185], [1.49,.243,.174], [1.61,.195,.151], [1.91,.238,.177],
		[2.037,.264,.142], [2.096,.179,.106], [2.116,.112,.088]])
	shape(body, CREAM, [[1.887,.012,.015,-.175], [1.98,.076,.045,-.138],
		[2.065,.135,.077,-.067],[2.115,.122,.108],[2.19,.108,.103]])
	for s in [-1.,1.]:
		stroke(body, CREAM, Vector3(.168*s,2.1,-.071), Vector3(.114*s,1.977,-.156), .028)
		stroke(body, CREAM, Vector3(.114*s,1.977,-.156), Vector3(.003*s,1.79,-.182), .028)
		stroke(body, CREAM, Vector3(.231*s,2.074,-.057), Vector3(.23*s,1.877,-.064), .022)
	oval(body, GOLD, Vector3(.133,1.852,-.149), Vector3(.063,.079,.029))

func build_face():
	shape(head, SKIN, [
		[-.235,.033,.049,-.111],[-.206,.096,.102,-.085],[-.153,.158,.15,-.052],
		[-.085,.201,.19,-.032],[.005,.217,.202,-.029],[.105,.218,.208,-.017],
		[.187,.192,.182], [.25,.093,.08]])
	for s in [-1.,1.]:
		oval(head, SKIN, Vector3(s*.205,-.056,-.012), Vector3(.073,.114,.061))
		var eye := Node3D.new()
		head.add_child(eye)
		eye.position = Vector3(s*.093, -.018, -.211)
		eye.rotation.y = -s*.38
		stroke(eye, hair.darkened(.4), Vector3(-s*.04,.087,0), Vector3(s*.043,.079,.009), .012)
		oval(eye, Color("#ffb5a1"), Vector3(s*.027,-.066,.004), Vector3(.074,.027,.012))
		if blossom:
			stroke(eye, LASH, Vector3(-s*.056,-.012,-.007), Vector3(-s*.008,.017,-.015), .019)
			stroke(eye, LASH, Vector3(-s*.012,.017,-.015), Vector3(s*.054,-.001,-.008), .024)
		else:
			oval(eye, Color("#fffaf7"), Vector3.ZERO, Vector3(.128,.108,.045))
			oval(eye, LASH, Vector3(0,0,-.02), Vector3(.088,.112,.028))
			oval(eye, Color("#9560dc"), Vector3(0,-.012,-.028), Vector3(.076,.085,.022))
			oval(eye, LASH, Vector3(0,.006,-.036), Vector3(.049,.072,.015))
			oval(eye, Color.WHITE, Vector3(.016,.023,-.046), Vector3(.026,.029,.012))
			stroke(eye, LASH, Vector3(-s*.059,.028,-.009), Vector3(-s*.011,.055,-.021), .016)
			stroke(eye, LASH, Vector3(-s*.014,.055,-.021), Vector3(s*.052,.042,-.015), .021)
			stroke(eye, LASH, Vector3(s*.042,.042,-.016), Vector3(s*.062,.013,-.007), .017)
		var lash_y := .001 if blossom else .036
		stroke(eye, LASH, Vector3(s*.046,lash_y,-.013), Vector3(s*.074,lash_y+.016,-.007), .012)
		stroke(head, Color("#823c50"), Vector3(0,-.155,-.205), Vector3(s*.034,-.151,-.203), .012)
		stroke(head, Color("#823c50"), Vector3(s*.034,-.151,-.203), Vector3(s*.056,-.139,-.198), .011)
	oval(head, Color("#f1b598"), Vector3(0,-.089,-.221), Vector3(.022,.031,.016))

func build_hair():
	# The crown and swept fringe move with the head. Only the long hair
	# swings from its roots, keeping the facial features clear.
	shape(head, hair, [
		[-.175,.195,.122,.104],[-.04,.254,.184,.077],[.083,.265,.229,.029],
		[.139,.25,.254,.004],[.218,.207,.203],[.277,.133,.134],[.303,.044,.048]])
	shape(locks, hair, [
		[-1.16,.21,.048,.228],[-1.025,.318,.082,.208],[-.72,.3,.119,.149],
		[-.35,.261,.135,.097],[-.12,.25,.155,.046],[.1,.22,.139,.034]], 10)
	for s in [-1.,1.]:
		shape(locks, hair, [
			[-1.12,.012,.012,.183,.324*s],[-.97,.053,.063,.142,.29*s],
			[-.73,.066,.093,.112,.27*s],[-.45,.072,.114,.1,.218*s],
			[-.16,.075,.128,.008,.178*s],[.07,.057,.123,.01,.175*s]])
		# Curve the front strands over the shoulders and taper them to points.
		var length := .62 if blossom else .84
		shape(body, hair, [
			[2.48-length,.004,.006,-.208,.165*s],
			[2.565-length,.022,.023,-.183,.225*s],
			[2.635-length,.037,.038,-.158,.239*s],
			[2.052,.039,.044,-.123,.194*s],
			[2.257,.041,.064,-.099,.215*s],
			[2.484,.046,.089,-.112,.21*s],
			[2.61,.059,.089,-.068,.194*s],[2.69,.043,.066,-.03,.147*s]])
		shape(head, highlight, [
			[-.244,.003,.005,-.162,.216*s],[-.094,.014,.012,-.174,.228*s],
			[.054,.011,.012,-.166,.225*s], [.158,.008,.012,-.153,.199*s]])
	# Vary the lengths and sweep of the fringe to break up the hairline.
	for lock in [[-.205,-.146,.018,.047],[-.117,-.048,.071,.068],[-.037,.017,.045,.051],[.035,.074,.094,.045],[.135,.132,.069,.06],[.202,.166,.005,.045]]:
		var x: float = lock[0]
		var root: float = lock[1]
		var tip: float = lock[2]
		var width: float = lock[3]
		var depth := -.25 + x*x*2.5
		shape(head, hair, [
			[tip,.004,.009,depth,x], [tip+.036,width*.54,.024,depth-.002,lerpf(x,root,.21)],
			[.161,width,.051,depth+.008,lerpf(x,root,.55)], [.214,width*.84,.049,depth+.054,root],
			[.278,.017,.031,-.081,root*.42]])
		oval(head, highlight, Vector3(lerpf(x,root,.6),.185,depth-.021), Vector3(width*.95,.023,.018), x*.95)
	if blossom:
		for s in [-1.,1.]:
			oval(head, Color("#ff82af"), Vector3(-.214+s*.041,.123,-.228), Vector3(.081,.115,.035), -s*.66)
			oval(head, Color("#ffbad4"), Vector3(-.214+s*.031,.064,-.227), Vector3(.064,.067,.036), s*.47)
		oval(head, GOLD, Vector3(-.214,.092,-.248), Vector3(.027,.074,.03))

func animate_walk(distance: float, time: float, dt: float):
	phase += distance * 2.75
	motion = move_toward(motion, minf(1., distance / maxf(.001, dt * 3.5)), dt * 8.)
	var stride := sin(phase) * motion
	body.position.y = -.036 * stride * stride
	body.rotation.y = -.055 * stride
	var leg_angle := (.28 if blossom else .33) * stride
	legs[0].rotation.x = leg_angle
	legs[1].rotation.x = -leg_angle
	arms[0].rotation.x = -.16 * stride + .06
	arms[1].rotation.x = .16 * stride + .06
	# Follow the leading knee and open the folds as her feet separate.
	skirt.rotation.y = -.085 * stride
	skirt.scale.z = 1. + (.34 if blossom else .13) * stride * stride
	locks.rotation.x = -.125 * motion + .02 * sin(time * 2.8)
	locks.rotation.z = .058 * sin(phase - .68) * motion + .036 * sin(time * 2.1)
	head.rotation.z = .034 * sin(time * 2.)
