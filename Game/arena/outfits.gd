extends RefCounted

const NAMES := ["Night Scout", "Royal Guard", "Desert Wanderer", "Forest Ranger", "Midnight Suit"]
enum { SCOUT, GUARD, DESERT, RANGER, SUIT }
const COLORS := [Color("#ccd4de"), Color("#ff9289"), Color("#ffcc78"), Color("#7ee5b2"), Color("#afbfff")]
const PRICES := [[0,2500,4500],[7000,4000,6000],[8500,5000,7500],[10500,6500,8500],[5500,3000,5000]]
const POWERS := [[0,25,50],[20,35,50],[6,7,8],[15,30,45],[1,2,3]]
const TEXT := [
	"Sword hits push enemies back %d%% farther.",
	"Sword rate +%d%%. Pistol recovery time drops by the same percentage.",
	"Stand still and hold G to hide for up to %d seconds.",
	"Run %d%% faster in any direction.",
	"Reduce dash cooldown by %d s. Stacks with Duskwing."
]
const WOOL := Color("#2e313d")
const SATIN := Color("#768296")
const TROUSER := Color("#393d48")
const STITCH := Color("#606b7e")
const SHIRT := Color("#f2eee0")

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

static func tunic(street, root: Node3D, index: int):
	var fabric: Color = [Color.WHITE,Color("#462238"),Color("#80472e"),Color("#173435")][index]
	var metal: Color = [Color.WHITE,Color("#dfaf62"),Color("#59aeac"),Color("#d3b076")][index]
	shape(root,fabric,[Vector4(.71,.32,.21,0),Vector4(1.03,.294,.205,0),
		Vector4(1.26,.25,.18,0),Vector4(1.59,.327,.226,0),
		Vector4(1.72,.38,.209,0),Vector4(1.84,.19,.156,0),Vector4(1.9,.13,.12,0)])
	shape(root,Color("#422b29"),[Vector4(1.19,.333,.251,0),Vector4(1.3,.332,.25,0)])
	street.part(root,"box",Vector3(0,1.245,-.252),Vector3(.105,.105,.04),metal,Vector3(0,0,PI/4))

static func guard(street, root: Node3D):
	root.scale = Vector3(.88,1.02,.90)
	const GOLD := Color("#eac17a")
	const STEEL := Color("#56607a")
	const RUBY := Color("#c44846")
	# A swept horsehair crest and a fitted helm with an open eye slit.
	shape(root, STEEL, [Vector4(2.06,.31,.30,0),Vector4(2.26,.285,.27,.01),
		Vector4(2.39,.16,.16,.025),Vector4(2.42,0,0,.03)])
	shape(root, GOLD, [Vector4(2.055,.32,.315,0),Vector4(2.12,.315,.30,0)], PI, .035)
	shape(root, RUBY, [Vector4(2.35,.045,.14,.025),Vector4(2.52,.083,.27,.10),
		Vector4(2.64,.07,.31,.18),Vector4(2.67,.01,.12,.34)])
	shape(root, STEEL, [Vector4(1.85,.30,.29,.05),Vector4(2.1,.304,.30,0)], 2.43)
	street.part(root,"square",Vector3(0,2.14,-.294),Vector3(.14,.16,.065),GOLD,Vector3(0,0,.78))
	# Fitted gorget with a pointed, double-edged breastplate.
	shape(root, STEEL, [Vector4(1.48,.385,.32,0),Vector4(1.68,.412,.335,0),
		Vector4(1.83,.37,.285,0),Vector4(1.9,.23,.21,0)], PI, .14)
	shape(root, GOLD, [Vector4(1.48,.39,.327,0),Vector4(1.54,.395,.343,0)], PI, .14)
	street.part(root,"box",Vector3(0,1.69,-.34),Vector3(.14,.14,.05),GOLD,Vector3(0,0,PI/4))

static func wanderer(street, root: Node3D):
	root.scale = Vector3(.86,1.,.89)
	const LINEN := Color("#e1c38e")
	const SAFFRON := Color("#bd753d")
	const TEAL := Color("#277780")
	# Crossed folds wrap around the head. The trailing end hangs behind the shoulder.
	street.part(root,"ball",Vector3(0,2.23,.025),Vector3(.68,.455,.63),LINEN)
	for side in [-1,1]:
		street.part(root,"cylinder",Vector3(0,2.25+side*.045,.02),Vector3(.703,.096,.664),
			SAFFRON if side<0 else LINEN,Vector3(.12,0,side*.26))
	street.part(root,"ball",Vector3(-.12,2.22,-.33),Vector3(.116,.136,.064),TEAL)
	shape(root, LINEN, [Vector4(.87,.049,.03,.41),Vector4(1.5,.085,.049,.32),
		Vector4(1.9,.087,.046,.26),Vector4(2.26,.09,.063,.19)]).position.x = -.19
	shape(root, TEAL, [Vector4(1.62,.47,.36,0),Vector4(1.77,.415,.32,0),
		Vector4(1.88,.285,.30,0),Vector4(1.98,.25,.255,0)], PI, .20)
	shape(root, LINEN, [Vector4(1.625,.477,.368,0),Vector4(1.68,.4125,.365,0)], PI, .20)
	street.part(root,"cylinder",Vector3(0,1.82,0),Vector3(.76,.13,.66),TEAL,Vector3(.15,0,-.14))

static func ranger(street, root: Node3D):
	root.scale = Vector3(1.,1.1,1.)
	const PINE := Color("#164541")
	const JADE := Color("#338576")
	const BRASS := Color("#d6b67a")
	# Open hood with a narrow brow and a backward-swept crown.
	shape(root,PINE,[Vector4(1.82,.25,.22,.045),Vector4(2.04,.264,.266,.02),
		Vector4(2.22,.253,.268,.025),Vector4(2.38,.14,.16,.09),
		Vector4(2.45,0,0,.20)],2.47)
	shape(root,JADE,[Vector4(2.13,.27,.304,.014),Vector4(2.28,.238,.25,.045),
		Vector4(2.395,.149,.17,.098),Vector4(2.46,0,0,.20)],PI,.088)
	shape(root,BRASS,[Vector4(2.135,.272,.31,.013),Vector4(2.163,.271,.31,.013)],PI,.091)
	# A short neck wrap leaves the shoulders exposed. A narrow baldric
	# crosses the chest and continues over the back of the travelling coat.
	shape(root,PINE,[Vector4(1.67,.353,.246,0),Vector4(1.8,.289,.226,0),
		Vector4(1.91,.217,.233,0)],PI,.145)
	shape(root,JADE,[Vector4(1.78,.306,.249,0),Vector4(1.85,.254,.235,0),
		Vector4(1.93,.224,.23,0)],PI,.105)
	for side in [-1.,1.]:
		street.part(root,"box",Vector3(0,1.51,.242*side),Vector3(.088,.67,.038),
			Color("#82513b"),Vector3(0,0,-.78))
		street.part(root,"square",Vector3(.184,1.702,.258*side),Vector3(.132,.155,.056),
			BRASS,Vector3(0,0,-.65))
		street.part(root,"ball",Vector3(.184,1.702,.284*side),Vector3(.069,.09,.03),JADE)

static func suit(street, root: Node3D):
	# Taper the jacket below the ribs, then open it over the hips.
	shape(root,WOOL,[Vector4(.916,.34,.236,0),Vector4(1.065,.31,.216,0),
		Vector4(1.23,.266,.194,0),Vector4(1.55,.326,.234,0),
		Vector4(1.731,.401,.214,0),Vector4(1.807,.298,.185,0),Vector4(1.85,.149,.153,0)],PI,.046)
	# Satin facing catches the hem, separating the jacket from the trousers.
	shape(root,SATIN,[Vector4(.898,.344,.24,0),Vector4(.94,.34,.238,0)],PI,.034)
	shape(root,SHIRT,[Vector4(1.79,.197,.205,0),Vector4(1.9,.176,.186,0)])
	shape(root,SATIN,[Vector4(1.73,.388,.222,0),Vector4(1.777,.35,.218,0),
		Vector4(1.826,.196,.197,0)],1.57,.105)
	# Broad shirt triangle with notched lapels and a narrow silk tie.
	street.part(root,"cone",Vector3(0,1.574,-.24),Vector3(.409,.483,.104),SHIRT,Vector3(PI,0,0))
	for side in [-1.,1.]:
		street.part(root,"box",Vector3(side*.132,1.543,-.251),Vector3(.088,.553,.043),SATIN,Vector3(.05,0,-side*.45))
		street.part(root,"box",Vector3(side*.217,1.736,-.218),Vector3(.134,.112,.043),SATIN,Vector3(0,0,side*.58))
		street.part(root,"box",Vector3(side*.092,1.765,-.286),Vector3(.098,.134,.03),SHIRT,Vector3(0,0,-side*.55))
		street.part(root,"box",Vector3(side*.181,1.082,-.182),Vector3(.161,.039,.043),SATIN,Vector3(0,-side*.44,side*.11))
		shape(root,Color("#576176"),[Vector4(.93,.016,.019,.209),Vector4(1.21,.012,.015,.172),
			Vector4(1.55,.016,.018,.209),Vector4(1.71,.022,.02,.207)]).position.x = side*.122
	street.part(root,"box",Vector3(-.246,1.54,-.198),Vector3(.102,.054,.025),SHIRT,Vector3(0,-.49,-.13))
	street.part(root,"box",Vector3(0,1.567,-.301),Vector3(.062,.301,.023),Color("#cc3154"))
	street.part(root,"box",Vector3(0,1.749,-.309),Vector3(.075,.075,.029),Color("#e04855"),Vector3(0,0,.785))
	for y in [1.27,1.136,1.002]:
		street.part(root,"ball",Vector3(0,y,-.224),Vector3(.055,.055,.045),Color("#dfc695"))
	# Swept hair, sideburns and brows. Keep the face open above the collar.
	const HAIR := Color("#382f42")
	shape(root,HAIR,[Vector4(1.94,.216,.198,.049),Vector4(2.15,.256,.231,.026),
		Vector4(2.3,.18,.162,.04)],2.05)
	street.part(root,"ball",Vector3(0,2.221,0),Vector3(.54,.31,.502),HAIR)
	for i in 5:
		street.part(root,"ball",Vector3(-.162+i*.078,2.206+i*.022,-.155),Vector3(.128,.25,.164),
			Color("#46384a") if i==2 else HAIR,Vector3(.19,0,-.65))
	for side in [-1.,1.]:
		street.part(root,"box",Vector3(side*.092,2.033,-.21),Vector3(.087,.026,.024),HAIR,Vector3(0,-side*.29,side*.13))
		street.part(root,"ball",Vector3(side*.092,1.981,-.205),Vector3(.052,.042,.026),HAIR)
	street.part(root,"box",Vector3(0,1.862,-.196),Vector3(.092,.017,.023),Color("#734745"))

static func trousers(street, root: Node3D):
	shape(root,TROUSER,[Vector4(-.649,.106,.13,0),Vector4(-.57,.105,.128,0),
		Vector4(-.32,.104,.122,0),Vector4(-.115,.122,.14,0),Vector4(.111,.158,.168,0)])
	for side in [-1.,1.]:
		street.part(root,"box",Vector3(0,-.344,side*.133),Vector3(.024,.54,.022),SATIN)
		street.part(root,"box",Vector3(side*.112,-.337,0),Vector3(.018,.56,.038),STITCH)
	shape(root,SATIN,[Vector4(-.65,.11,.135,0),Vector4(-.624,.11,.135,0)])
	street.part(root,"ball",Vector3(0,-.72,-.073),Vector3(.244,.189,.437),Color("#242232"))
	street.part(root,"box",Vector3(0,-.798,-.064),Vector3(.224,.05,.386),Color("#594339"))

static func sleeve(street, root: Node3D, index: int):
	# These parts follow each arm through the entire attack animation.
	match index:
		1:
			for i in 2:
				var y := -.108 + i*.101
				shape(root, Color("#a73642"), [Vector4(y,.16,.18,0),Vector4(y+.095,.143,.157,0),
					Vector4(y+.19,.09,.10,0),Vector4(y+.21,0,0,0)])
				shape(root, Color("#eac17a"), [Vector4(y,.165,.184,0),Vector4(y+.029,.154,.177,0)])
		2:
			street.part(root,"flare",Vector3(0,-.15,0),Vector3(.279,.335,.281),Color("#e6ca96"))
		3:
			street.part(root,"flare",Vector3(0,-.27,0),Vector3(.274,.259,.265),Color("#684236"))
		SUIT:
			shape(root,WOOL,[Vector4(-.407,.14,.14,0),Vector4(-.16,.143,.141,0),
				Vector4(.013,.147,.156,0),Vector4(.087,.11,.114,0),Vector4(.104,0,0,0)])
			shape(root,STITCH,[Vector4(.026,.146,.155,0),Vector4(.078,.121,.125,0)])
			var outside := 1. if root.get_parent().name == "SwordArm" else -1.
			street.part(root,"box",Vector3(outside*.141,-.164,0),Vector3(.022,.385,.057),STITCH)
			for i in 3:
				street.part(root,"ball",Vector3(outside*.128,-.37+i*.045,.053),Vector3(.039,.035,.039),SATIN)
			street.part(root,"cylinder",Vector3(0,-.423,0),Vector3(.274,.075,.274),SHIRT)
			return
	var cuff: Color = [Color.WHITE,Color("#eac17a"),Color("#55abad"),Color("#c4b583")][index]
	street.part(root,"cylinder",Vector3(0,-.397,0),Vector3(.261,.044,.262),cuff)
