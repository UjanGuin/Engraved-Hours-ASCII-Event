extends RefCounted

# Cross-sections run from the hem to the crown. Each row holds height,
# half-width, half-depth and the distance behind the centre line.
static func shape(parent: Node3D, color: Color, rows: Array[Vector4], arc := PI, dip := 0.0) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 20
	for j in rows.size() - 1:
		for i in SIDES:
			for corner: int in [0, 2, 1, 1, 2, 3]:
				var section: int = j + (corner >> 1)
				var row := rows[section]
				var angle := lerpf(-arc, arc, float(i + (corner & 1)) / SIDES)
				var drop := dip * absf(cos(angle)) * (1.0 - float(section) / (rows.size() - 1))
				surface.add_vertex(Vector3(sin(angle)*row.y, row.x-drop, cos(angle)*row.z+row.w))
	surface.generate_normals()
	var item := MeshInstance3D.new()
	item.mesh = surface.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .8
	item.material_override = mat
	parent.add_child(item)
	return item

static func guard(street, root: Node3D):
	const GOLD := Color("#eac17a")
	const STEEL := Color("#56607a")
	const RUBY := Color("#c44846")
	# A swept horsehair crest and a fitted helm with an open eye slit.
	shape(root, STEEL, [Vector4(2.06,.31,.30,0),Vector4(2.26,.285,.27,.01),
		Vector4(2.39,.16,.16,.025),Vector4(2.42,0,0,.03)])
	shape(root, GOLD, [Vector4(2.055,.32,.315,0),Vector4(2.12,.315,.30,0)], PI, .035)
	shape(root, RUBY, [Vector4(2.35,.045,.14,.025),Vector4(2.52,.083,.27,.10),
		Vector4(2.64,.07,.31,.18),Vector4(2.71,.01,.15,.24)])
	shape(root, STEEL, [Vector4(1.85,.30,.29,.05),Vector4(2.1,.304,.30,0)], 2.43)
	street.part(root,"square",Vector3(0,2.14,-.294),Vector3(.14,.16,.065),GOLD,Vector3(0,0,.78))
	# Fitted gorget with a pointed, double-edged breastplate.
	shape(root, STEEL, [Vector4(1.48,.385,.32,0),Vector4(1.68,.46,.335,0),
		Vector4(1.83,.37,.285,0),Vector4(1.9,.23,.21,0)], PI, .14)
	shape(root, GOLD, [Vector4(1.48,.39,.327,0),Vector4(1.54,.414,.343,0)], PI, .14)
	street.part(root,"box",Vector3(0,1.69,-.34),Vector3(.14,.14,.05),GOLD,Vector3(0,0,PI/4))

static func wanderer(street, root: Node3D):
	const LINEN := Color("#e1c38e")
	const SAFFRON := Color("#bd753d")
	const TEAL := Color("#479b9b")
	# Crossed folds wrap around the head. The trailing end hangs behind the shoulder.
	street.part(root,"ball",Vector3(0,2.23,.025),Vector3(.705,.53,.68),LINEN)
	for side in [-1,1]:
		street.part(root,"cylinder",Vector3(0,2.25+side*.045,.02),Vector3(.74,.125,.72),
			SAFFRON if side<0 else LINEN,Vector3(.12,0,side*.26))
	street.part(root,"ball",Vector3(-.12,2.22,-.33),Vector3(.14,.17,.075),TEAL)
	shape(root, LINEN, [Vector4(.87,.085,.046,.48),Vector4(1.5,.14,.065,.34),
		Vector4(1.9,.11,.055,.26),Vector4(2.26,.14,.08,.19)]).position.x = -.19
	shape(root, TEAL, [Vector4(1.62,.47,.36,0),Vector4(1.77,.415,.32,0),
		Vector4(1.88,.285,.30,0),Vector4(1.98,.25,.255,0)], PI, .20)
	shape(root, LINEN, [Vector4(1.625,.477,.368,0),Vector4(1.68,.465,.365,0)], PI, .20)
	street.part(root,"cylinder",Vector3(0,1.82,0),Vector3(.76,.13,.66),TEAL,Vector3(.15,0,-.14))

static func ranger(street, root: Node3D):
	const PINE := Color("#326259")
	const MOSS := Color("#69966b")
	const LEAF := Color("#b6c590")
	# Open hood, swept back to a point. The inner lining frames the face.
	shape(root, PINE, [Vector4(1.76,.39,.36,.025),Vector4(2.08,.33,.355,.025),
		Vector4(2.31,.275,.31,.06),Vector4(2.46,.155,.205,.155),
		Vector4(2.52,0,0,.425)], 2.55)
	shape(root, MOSS, [Vector4(2.12,.325,.405,.015),Vector4(2.33,.28,.338,.05),
		Vector4(2.47,.165,.217,.155),Vector4(2.52,0,0,.425)], PI, .055)
	shape(root, LEAF, [Vector4(2.12,.33,.409,.015),Vector4(2.165,.324,.40,.025)], PI, .055)
	shape(root, PINE, [Vector4(1.52,.56,.39,0),Vector4(1.79,.46,.33,0),
		Vector4(1.93,.295,.25,.03)], PI, .16)
	shape(root, MOSS, [Vector4(1.64,.555,.405,0),Vector4(1.82,.425,.34,0),
		Vector4(1.94,.29,.26,.03)], PI, .12)
	for side in [-1,1]:
		street.part(root,"ball",Vector3(.12*side,1.73,-.361),Vector3(.105,.265,.06),
			LEAF,Vector3(.16,0,side*-.74))

static func sleeve(street, root: Node3D, index: int):
	# These parts follow each arm through the entire attack animation.
	match index:
		1:
			for i in 2:
				var y := -.13 + i*.14
				shape(root, Color("#a73642"), [Vector4(y,.22,.239,0),Vector4(y+.095,.20,.213,0),
					Vector4(y+.19,.09,.10,0),Vector4(y+.21,0,0,0)])
				shape(root, Color("#eac17a"), [Vector4(y,.224,.245,0),Vector4(y+.05,.217,.236,0)])
		2:
			street.part(root,"flare",Vector3(0,-.15,0),Vector3(.365,.39,.355),Color("#e6ca96"))
		3:
			street.part(root,"flare",Vector3(0,-.27,0),Vector3(.30,.29,.295),Color("#965c3b"))
	var cuff: Color = [Color.WHITE,Color("#eac17a"),Color("#55abad"),Color("#c4b583")][index]
	street.part(root,"cylinder",Vector3(0,-.397,0),Vector3(.285,.066,.288),cuff)
