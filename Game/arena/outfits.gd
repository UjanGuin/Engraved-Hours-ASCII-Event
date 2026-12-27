extends RefCounted

const NAMES := ["Night Scout", "Royal Guard", "Desert Wanderer", "Forest Ranger", "Midnight Suit", "Moonveil"]
enum { SCOUT, GUARD, DESERT, RANGER, SUIT, VEIL }
const COLORS := [Color("#ccd4de"), Color("#ff9289"), Color("#ffcc78"), Color("#7ee5b2"), Color("#afbfff"), Color("#cfadff")]
const PRICES := [[0,2500,4500],[7000,4000,6000],[8500,5000,7500],[10500,6500,8500],[5500,3000,5000], [11500,6500,9000]]
const POWERS := [[0,25,50],[20,35,50],[6,7,8],[15,30,45],[1,2,3], [4,5,6]]
const VEIL_START_HP := [130., 140., 150.]
const TEXT := [
	"Sword hits push enemies back %d%% farther.",
	"Sword rate +%d%%. Pistol recovery time drops by the same percentage.",
	"Stand still and hold G to hide for up to %d seconds.",
	"Run %d%% faster in any direction.",
	"Reduce dash cooldown by %d s. Stacks with Duskwing.",
	"Hold G to hide yourself and Lini for %d s.\nStart Level II from the menu with %d HP."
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

static func face(street, body: Node3D):
	# One tapered face, with the eyes below the lowest hat brim.
	var head := Node3D.new()
	head.name = "Face"
	body.add_child(head)
	const SKIN := Color("#e5af89")
	const HAIR := Color("#312936")
	const LASH := Color("#261e2b")
	shape(head,SKIN,[Vector4(1.783,.025,.046,-.073),Vector4(1.815,.118,.137,-.062),
		Vector4(1.9,.195,.182,-.038),Vector4(1.981,.224,.211,-.016),
		Vector4(2.094,.225,.218,-.005),Vector4(2.198,.187,.196,.002),Vector4(2.264,0,0,.01)])
	shape(head,HAIR,[Vector4(1.845,.158,.161,.064),Vector4(1.97,.238,.231,.024),
		Vector4(2.145,.236,.229,.022),Vector4(2.256,.174,.154,.017),Vector4(2.283,0,0,.02)],2.24)
	for side in [-1.,1.]:
		var turn: float = -side*.37
		street.part(head,"ball",Vector3(side*.215,1.947,.004),Vector3(.073,.125,.077),Color("#c58970"))
		street.part(head,"box",Vector3(side*.197,2.022,-.118),Vector3(.035,.146,.067),HAIR,Vector3(0,-side*.64,side*.12))
		street.part(head,"box",Vector3(side*.096,2.056,-.214),Vector3(.127,.032,.027),HAIR,Vector3(0,turn,side*.16))
		street.part(head,"ball",Vector3(side*.095,1.996,-.214),Vector3(.116,.057,.031),Color("#fff0da"),Vector3(0,turn,side*.06))
		street.part(head,"ball",Vector3(side*.086,1.995,-.233),Vector3(.051,.057,.029),LASH)
		street.part(head,"box",Vector3(side*.096,2.021,-.223),Vector3(.124,.014,.025),LASH,Vector3(0,turn,side*.1))
		street.part(head,"ball",Vector3(side*.078,2.004,-.248),Vector3(.016,.016,.012),Color("#fff5dc"))
	street.part(head,"ball",Vector3(0,1.938,-.228),Vector3(.05,.074,.053),Color("#d09070"))
	street.part(head,"ball",Vector3(0,1.87,-.223),Vector3(.098,.021,.027),Color("#894b4d"))

static func suit_face(street, body: Node3D):
	var head := Node3D.new()
	head.name = "SuitFace"
	body.add_child(head)
	const SKIN := Color("#cb936f")
	const INK := Color("#291f28")
	# Broad chin, recessed temples and a darker plane along the jaw.
	shape(head,Color("#835d50"),[Vector4(1.784,.074,.077,-.125),
		Vector4(1.823,.149,.16,-.064),Vector4(1.9,.19,.198,-.029)])
	shape(head,SKIN,[Vector4(1.847,.155,.175,-.053),Vector4(1.93,.198,.207,-.028),
		Vector4(1.982,.205,.196,-.023),Vector4(2.04,.202,.211,-.018),
		Vector4(2.135,.205,.212,0),Vector4(2.234,0,0,0)])
	shape(head,Color("#302836"),[Vector4(1.876,.165,.162,.052),
		Vector4(2.04,.227,.215,.032),Vector4(2.177,.22,.211,.018)],2.22)
	for side: float in [-1.,1.]:
		var turn := -side*.38
		street.part(head,"ball",Vector3(side*.195,1.958,0),Vector3(.069,.124,.073),Color("#ac755c"))
		street.part(head,"box",Vector3(side*.181,2.038,-.109),Vector3(.035,.166,.072),INK,Vector3(0,-side*.64,side*.1))
		street.part(head,"ball",Vector3(side*.084,2.002,-.202),Vector3(.108,.035,.027),Color("#c5af99"),Vector3(0,turn,0))
		street.part(head,"ball",Vector3(side*.079,2.004,-.217),Vector3(.036,.036,.018),INK)
		street.part(head,"box",Vector3(side*.086,2.036,-.213),Vector3(.125,.023,.022),INK,Vector3(0,turn,side*.135))
	shape(head,Color("#b67a59"),[Vector4(1.925,.03,.018,-.227),Vector4(1.939,.032,.032,-.241),
		Vector4(2.036,.016,.014,-.218)])
	street.part(head,"ball",Vector3(0,1.882,-.234),Vector3(.123,.014,.013),Color("#653b35"))

static func tunic(street, root: Node3D, index: int):
	var fabric: Color = [Color.WHITE,Color("#462238"),Color("#80472e"),Color("#173435"),Color.WHITE,Color("#312845")][index]
	var metal: Color = [Color.WHITE,Color("#dfaf62"),Color("#59aeac"),Color("#d3b076"),Color.WHITE,Color("#dbc7f4")][index]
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
	# Swept hair and sideburns. Keep the face open above the collar.
	const HAIR := Color("#382f42")
	shape(root,HAIR,[Vector4(1.94,.216,.198,.049),Vector4(2.15,.256,.231,.026),
		Vector4(2.3,.18,.162,.04)],2.05)
	street.part(root,"ball",Vector3(0,2.221,0),Vector3(.54,.31,.502),HAIR)
	for i in 5:
		street.part(root,"ball",Vector3(-.162+i*.078,2.206+i*.022,-.155),Vector3(.128,.25,.164),
			Color("#46384a") if i==2 else HAIR,Vector3(.19,0,-.65))

static func moonveil(street, root: Node3D):
	const INDIGO := Color("#352959")
	const IRIS := Color("#8168bb")
	const SILVER := Color("#d8d3ff")
	# High hood, layered shoulder mantle and a crescent brooch.
	shape(root,INDIGO,[Vector4(1.76,.305,.26,.04),Vector4(2.06,.304,.306,.028),
		Vector4(2.31,.257,.244,.06),Vector4(2.46,.12,.135,.09),Vector4(2.51,0,0,.12)],2.4)
	shape(root,IRIS,[Vector4(1.97,.298,.31,.018),Vector4(2.22,.284,.301,.033),
		Vector4(2.36,.23,.206,.067),Vector4(2.46,.121,.14,.09)],2.45)
	shape(root,INDIGO,[Vector4(1.54,.454,.29,0),Vector4(1.75,.407,.275,0),Vector4(1.91,.207,.21,0)],PI,.105)
	shape(root,SILVER,[Vector4(1.53,.457,.292,0),Vector4(1.56,.452,.29,0)],PI,.105)
	for side in [-1.,1.]:
		street.part(root,"box",Vector3(side*.118,1.45,-.235),Vector3(.053,.45,.034),IRIS,Vector3(0,0,-side*.49))
		street.part(root,"box",Vector3(side*.156,1.49,.218),Vector3(.041,.47,.045),IRIS,Vector3(.08,0,side*.62))
	for i in 13:
		var a := lerpf(1.03,TAU-1.03,i/12.)
		street.part(root,"ball",Vector3(.089*cos(a),1.68+.089*sin(a),-.303),Vector3(.045,.045,.045),SILVER)
	street.part(root,"box",Vector3(.029,1.68,-.309),Vector3(.055,.055,.033),Color("#8df9ee"),Vector3(0,0,PI/4))

const SUIT_DROP := .10
const THIGH := .55
const SHIN := .535
const ANKLE := .128

static func boots(street, root: Node3D) -> Array[Node3D]:
	var thigh := Node3D.new()
	var knee := Node3D.new()
	var ankle := Node3D.new()
	root.add_child(thigh)
	thigh.add_child(knee)
	knee.add_child(ankle)
	knee.position.y = -THIGH-SUIT_DROP*.5
	ankle.position.y = -SHIN-SUIT_DROP*.5
	shape(thigh,street.DARK,[Vector4(knee.position.y,.11,.115,0),Vector4(-.26,.128,.14,0),Vector4(.07,.135,.15,0)])
	street.part(knee,"ball",Vector3.ZERO,Vector3(.231,.236,.248),street.DARK)
	shape(knee,street.DARK,[Vector4(-.54,.104,.111,0),Vector4(-.21,.126,.135,.009),Vector4(.012,.11,.117,0)])
	for h in [-.17,-.36,-.49]:
		street.part(knee,"cylinder",Vector3(0,h,.005),Vector3(.256,.043,.267),Color("#948f81"))
	street.part(ankle,"ball",Vector3(0,.015,-.063),Vector3(.25,.237,.44),street.INK)
	street.part(ankle,"box",Vector3(0,-.095,-.067),Vector3(.245,.066,.42),street.INK)
	return [thigh,knee,ankle]

static func trousers(street, root: Node3D, side: float) -> Array[Node3D]:
	var thigh := Node3D.new()
	var knee := Node3D.new()
	var ankle := Node3D.new()
	root.add_child(thigh)
	thigh.add_child(knee)
	knee.add_child(ankle)
	shape(thigh,TROUSER,[Vector4(-.456,.116,.122,0),Vector4(-.393,.123,.141,-.008),
		Vector4(-.225,.139,.157,0),Vector4(.08,.164,.175,0)])
	street.part(knee,"ball",Vector3(0,0,-.009),Vector3(.238,.251,.272),TROUSER)
	# A soft fold across the kneecap breaks the long pressed crease.
	shape(knee,STITCH,[Vector4(-.062,.116,.128,-.008),Vector4(-.037,.122,.139,-.01)],PI,.018)
	shape(knee,TROUSER,[Vector4(-.37,.105,.129,0),Vector4(-.223,.112,.132,.013),
		Vector4(-.127,.115,.136,.013),Vector4(-.038,.107,.119,0),Vector4(.025,.113,.127,0)])
	street.part(thigh,"box",Vector3(side*.14,-.188,0),Vector3(.019,.39,.038),STITCH)
	street.part(knee,"box",Vector3(side*.111,-.207,.008),Vector3(.019,.291,.036),STITCH)
	street.part(thigh,"box",Vector3(0,-.216,-.151),Vector3(.024,.334,.022),SATIN,Vector3(-.073,0,0))
	street.part(knee,"box",Vector3(0,-.212,-.122),Vector3(.022,.26,.018),STITCH,Vector3(.024,0,0))
	shape(knee,SATIN,[Vector4(-.375,.112,.137,0),Vector4(-.346,.111,.134,0)])
	# Lengthen the trouser panels and seams in bone space before attaching shoes.
	for segment: Node3D in [thigh,knee]:
		var stretch := THIGH / .452 if segment == thigh else SHIN / .443
		for part in segment.get_children():
			if part is MeshInstance3D:
				part.transform = part.transform.scaled(Vector3(1.,stretch,1.))
	knee.position.y = -THIGH
	ankle.position.y = -SHIN
	street.part(ankle,"ball",Vector3(0,-.01,-.073),Vector3(.244,.201,.437),Color("#242232"))
	street.part(ankle,"box",Vector3(0,-.1,-.064),Vector3(.224,.056,.386),Color("#594339"))
	return [thigh,knee,ankle]

# Solve the knee from the hip and shoe positions. The knee folds toward
# the toes while the foot stays level independently of the shin.
static func pose_leg(joints: Array, hip: Vector3, foot: Vector3, pitch: float):
	var thigh: Node3D = joints[0]
	var knee: Node3D = joints[1]
	var ankle: Node3D = joints[2]
	var axis := hip.direction_to(foot)
	var upper := -knee.position.y
	var shin := -ankle.position.y
	var reach := clampf(hip.distance_to(foot),.1,upper+shin-.0005)
	var along := (upper*upper - shin*shin + reach*reach)/(2.*reach)
	var bend := Vector3.FORWARD.slide(axis).normalized()
	var joint := axis*along + bend*sqrt(maxf(0.,upper*upper-along*along))
	thigh.position = hip
	thigh.quaternion = Quaternion(Vector3.DOWN,joint.normalized())
	var lower := Quaternion(Vector3.DOWN,(axis*reach-joint).normalized())
	knee.quaternion = thigh.quaternion.inverse()*lower
	ankle.quaternion = lower.inverse()*Quaternion(Vector3.RIGHT,pitch)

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
		VEIL:
			shape(root,Color("#36294f"),[Vector4(-.39,.112,.122,0),Vector4(-.21,.137,.134,0),Vector4(.035,.158,.158,0)])
			for i in 2:
				street.part(root,"cylinder",Vector3(0,-.255+i*.085,0),Vector3(.28,.025,.286),Color("#af95dd"))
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
	var cuff: Color = [Color.WHITE,Color("#eac17a"),Color("#55abad"),Color("#c4b583"),Color.WHITE,Color("#d8d3ff")][index]
	street.part(root,"cylinder",Vector3(0,-.397,0),Vector3(.261,.044,.262),cuff)
