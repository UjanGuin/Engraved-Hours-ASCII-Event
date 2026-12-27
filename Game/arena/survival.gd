extends "res://world_view.gd"

const Fighter = preload("res://arena/fighter.gd")
const Overlay = preload("res://arena/hud.gd")
const Story = preload("res://arena/palace_story.gd")
const RunMap = preload("res://arena/run_map.gd")
const Knives = preload("res://arena/throwing_knives.gd")
const FrostShield = preload("res://arena/frost_shield.gd")
const Armoury = preload("res://arena/armoury.gd")
const Store = preload("res://arena/sword_store.gd")
const BladeSkin = preload("res://arena/blade_skin.gd")
var armoury := Armoury.new()
var skin := BladeSkin.new()
var banked := true
var encounters := preload("res://arena/encounters.gd").new()
const PITCH = Vector3(7.8, 6.7, 15.5)
const GRID = 13.0
const PALACE_PANORAMA := 101.0
const REBASE_CELLS := 8
var active_cell := Vector2i.ZERO
const SLATE_TILES := Vector2i(10, 20)
const ASCII_CELL_SCALE := 0.84
var hud:= Overlay.new()
var pistol:= preload("res://arena/sidearm.gd").new()
var knives := Knives.new()
var frost_shield := FrostShield.new()
var foes: Array = []
var reserve: Array = []
var shops: Array[Node3D] = []
var cells: Array[Vector2i] = []
var exhausted: Dictionary = {}
var slate := ShaderMaterial.new()
var bushes := preload("res://arena/bushes.gd").new()
var map_origin := Vector2i.ZERO:
	set(value):
		map_origin = value
		# Keep the stone IDs stable and small even on very long runs.
		var chunk := Vector2i(posmod(value.x, 256), posmod(value.y, 256))
		slate.set_shader_parameter("tile_origin", Vector2((chunk * SLATE_TILES) % 256))
var last_shop:= Vector2i(2147483647, 0)
var score:= 0
var coins:= 0
var kills:= 0
const UNIT := Fighter.UNIT
const START_POWER := 100.
const MAX_POWER := 160. * UNIT
var maximum := START_POWER
var power := START_POWER
var rest:= 0.0
const SHIELD_HITS:= 3
const SHIELD_SECONDS:= 7.0
const BODY_RADIUS:= 0.48
const LEG_EXTENSION := .47
const TORSO_EXTENSION := .19
const ARM_LENGTH := .64
const SUIT_ARM_EXTRA := .04
const SleeveJoints = preload("res://arena/sleeve_joints.gd")
var sleeve_joints := SleeveJoints.new()
var sleeve_rigs: Array[Node3D] = []
var suit_height_adjusted := false
const HEIGHT_GAIN := LEG_EXTENSION + TORSO_EXTENSION
const PLAYER_CENTER := 1.14 + HEIGHT_GAIN * .5
const HIDDEN_SECONDS:= 3.0
const CAMOUFLAGE_FADE := .5
var stored_shields:= 0
var shield_debt := 0
var shield_partial := 0
var shield_used := false
var split_shield := FrostShield.new()
var smoke_left := 0.
var shield:= 0
var shield_left:= 0.0
var timer:= 0.0
var spawn_in:= 1.0
var wave:= 0
const Cut=preload("res://arena/sword_cut.gd")
var cut := Cut.new()
const StrikeAim = preload("res://arena/strike_aim.gd")
var sword_aim := StrikeAim.new()
var swing:= 0.0
var cut_landed:=false
var hit_pause:=0.
var coat:=preload("res://arena/coat.gd").new()
var effects:=preload("res://arena/contact_effects.gd").new()
var dash_left:=0.
var dash_cooldown:=0.
var dash_direction:=Vector3.FORWARD
const DASH_TIME:=.21
const DASH_COOLDOWN:=7.
var facing:= Vector3.FORWARD
var notice:= ""
var notice_time:= 0.0
var idle_time:= 0.0
var hidden_now:= false
var hidden_left:= 0.0
const CAMOUFLAGE_COOLDOWN := 30.0
var cooldown_left:= 0.0
var holding_camo:= false
var camouflage:= 0.0
var last_seen:= Vector3.ZERO
var coat_colors: Dictionary = {}
var floor_mesh:= MeshInstance3D.new()
var guard_ring: MeshInstance3D
const STATS_FILE := "user://engraved-hours.cfg"
var sound_button := Button.new()
var best:= 0
var wins := 0
const ReturnJourney = preload("res://arena/return_journey.gd")
var home := ReturnJourney.new()
var home_wins := 0
var checkpoint := {}
var shield_fx := preload("res://arena/shield_effects.gd").new()
var walk_vector := Vector2.ZERO
var run_rng:= RandomNumberGenerator.new()
var in_test:= false
var play_counter := preload("res://arena/play_counter.gd").new()
var story := Story.new()
var story_run := false
var story_zoom_locked := false
var hard_mode := false
var perfect_mode := false
var perfect := preload("res://arena/perfect_run.gd").new()
var map_looks := 0
var boss_shield_hits := 0
const Outfits = preload("res://arena/outfits.gd")
const COSTUME_BASE := Color("#c9c7bd")
const COSTUME_PALETTES := [
	[Color("#263744"), Color("#405968"), Color("#738693")],
	[Color("#67323a"), Color("#a64b43"), Color("#d4ad6c")],
	[Color("#785434"), Color("#ad804b"), Color("#ddbd7b")],
	[Color("#183d3c"), Color("#37746a"), Color("#b6d3ba")],
	[Outfits.WOOL, Outfits.SATIN, Outfits.SHIRT],
	[Color("#29203e"), Color("#665499"), Color("#b7aaed")]
]
const COSTUME_NAMES := Outfits.NAMES
var field_gear: Array[Node3D] = []
var costume_materials: Dictionary = {}
var costume_parts: Array[Array] = []
var costume_index := 0
var suit_legs: Array[Array] = []
var boot_legs: Array[Array] = []
var free_hand: Node3D
var gait_cycle := 0.
var gait_stride := 2.90
var outfit_controls: Control
var outfit_label: Label
var outfit_prev: Button
var outfit_next: Button

func _ready():
	var args:= OS.get_cmdline_user_args()
	in_test = args.has("--arena-test") or args.has("--arena-preview") or args.has("--benchmark")
	if not in_test: load_stats()
	setup_window()
	setup_scene()
	get_window().title = "Engraved Hours"
	get_window().close_requested.connect(get_tree().quit)
	resize_world()
	add_child(audio)
	add_child(play_counter)
	add_child(ui)
	add_child(hud)
	hud.game = self
	setup_sound_button()
	title_screen()
	if in_test: call_deferred("run_tests", args)

func setup_sound_button():
	sound_button.name = "Sound"
	sound_button.focus_mode = Control.FOCUS_NONE
	sound_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed"]:
		var style := ui.slab(Color("#101719ed"),ui.LINE if state == "normal" else ui.GOLD,1)
		style.set_corner_radius_all(22)
		sound_button.add_theme_stylebox_override(state,style)
	ui.anchored(sound_button,self,1.,1.,1.,1.,-68,-62,-24,-18)
	sound_button.draw.connect(draw_speaker)
	sound_button.pressed.connect(func():
		set_muted(not AudioServer.is_bus_mute(0))
		save_stats()
	)
	set_muted(AudioServer.is_bus_mute(0))

func set_muted(muted: bool):
	# The game's master bus includes sound effects and ongoing cinematic music.
	AudioServer.set_bus_mute(0,muted)
	sound_button.tooltip_text = "Unmute sound" if muted else "Mute sound"
	sound_button.queue_redraw()

func draw_speaker():
	var b := sound_button
	var muted := AudioServer.is_bus_mute(0)
	var ink := ui.MUTE if muted else ui.GOLD
	b.draw_colored_polygon(PackedVector2Array([Vector2(11,19),Vector2(15,19),Vector2(21,14),
		Vector2(21,30),Vector2(15,25),Vector2(11,25)]),ink)
	if muted:
		b.draw_line(Vector2(25,19),Vector2(32,26),ui.PALE,2.,true)
		b.draw_line(Vector2(25,26),Vector2(32,19),ui.PALE,2.,true)
	else:
		for r in [6.,11.]:
			b.draw_arc(Vector2(21,22),r,-.77,.77,16,ink,2.,true)

func load_stats(path := STATS_FILE):
	var cfg := ConfigFile.new()
	var status := cfg.load(path)
	if status != OK and status != ERR_FILE_NOT_FOUND: return
	set_muted(cfg.get_value("audio","muted",false) == true)
	best = cfg.get_value("run", "best", 0)
	wins = cfg.get_value("run", "wins", 0)
	home_wins = cfg.get_value("run","home_wins",0)
	var saved = cfg.get_value("run","home",{})
	checkpoint = saved if ReturnJourney.valid_save(saved) else {}
	armoury.read_config(cfg)
	costume_index = armoury.outfit_equipped
	if not cfg.has_section_key("armoury","coins"): save_stats(path)

func save_stats(path := STATS_FILE) -> bool:
	if in_test and path == STATS_FILE: return true
	var cfg := ConfigFile.new()
	var status := cfg.load(path)
	if status != OK and status != ERR_FILE_NOT_FOUND:
		push_warning("Could not read existing player stats.")
		return false
	cfg.set_value("audio","muted",AudioServer.is_bus_mute(0))
	cfg.set_value("run", "best", best)
	cfg.set_value("run", "wins", wins)
	cfg.set_value("run","home_wins",home_wins)
	cfg.set_value("run","home",checkpoint)
	armoury.write_config(cfg)
	if home.active and home.original_weapon >= 0:
		cfg.set_value("armoury","equipped",armoury.KEYS[home.original_weapon])
	var temp := path + ".tmp"
	if cfg.save(temp) != OK or DirAccess.rename_absolute(temp,path) != OK:
		push_warning("Could not save player stats.")
		return false
	return true

func bank_run():
	if banked: return
	banked = true
	armoury.balance += coins
	save_stats()

func _exit_tree():
	if not in_test: bank_run()

func setup_cast():
	var ground:= PlaneMesh.new()
	ground.size = Vector2(680, 680)
	floor_mesh.mesh = ground
	slate.shader = preload("res://arena/slate.gdshader")
	slate.set_shader_parameter("tiles_per_unit", Vector2(SLATE_TILES) / GRID)
	floor_mesh.material_override = slate
	street.add_child(floor_mesh)
	street.add_child(bushes)
	hero = street.person(Color("#c9c7bd"), true, true, false)
	var body:= hero.get_node("Body")

	street.part(body.get_node("Hat"), "cylinder", Vector3(0, 2.17, 0), Vector3(1.31, 0.038, 1.06), Color("#f4e7ce"), Vector3(0, 0, - 0.07))
	# The original pivots remain as targets for the sword stance.
	for leg_name in ["LegL", "LegR"]:
		body.get_node(leg_name).hide()
	free_hand = body.get_node("OffArm").get_child(1)
	for m: MeshInstance3D in hero.find_children("*", "MeshInstance3D", true, false):
		var mat: StandardMaterial3D = m.material_override
		coat_colors[mat] = mat.albedo_color
		if mat.albedo_color.is_equal_approx(COSTUME_BASE): costume_materials[mat] = 0
		elif mat.albedo_color.is_equal_approx(COSTUME_BASE.lightened(0.16)): costume_materials[mat] = 1
		elif mat.albedo_color.is_equal_approx(COSTUME_BASE.lightened(0.32)): costume_materials[mat] = 2
	build_costumes(body)
	for m: MeshInstance3D in hero.find_children("*", "MeshInstance3D", true, false):
		var mat: StandardMaterial3D = m.material_override
		if not coat_colors.has(mat): coat_colors[mat] = mat.albedo_color
	body.add_child(coat)
	# Stretch clothing vertically about the hip. Translate the face and
	# shoulder joints as a unit so weapons and facial features stay rigid.
	for part: Node3D in body.get_children():
		if part.name == "LegL" or part.name == "LegR":
			part.scale.y = (part.position.y + LEG_EXTENSION) / part.position.y
		elif part.name in ["Face","SuitFace","Hat","SwordArm","OffArm"]:
			part.position.y += TORSO_EXTENSION
		elif part not in field_gear and part != suit_legs[0][0] and part != suit_legs[1][0]:
			var stretch := 1. + TORSO_EXTENSION / (1.69 - .83)
			part.position.y = .83 + (part.position.y - .83) * stretch
			part.scale.y *= stretch
		part.position.y += LEG_EXTENSION
	# Extend sleeves and move the hands and grips together. Keep the blade,
	# pistol and hand meshes at their original proportions.
	for arm_name in ["SwordArm", "OffArm"]:
		var arm: Node3D = body.get_node(arm_name)
		var reach_scale := ARM_LENGTH / .5
		for piece: Node3D in arm.get_children():
			piece.position.y *= reach_scale
			if piece.name != "Sword" and not (piece is MeshInstance3D and piece.position.y < -.6):
				piece.scale.y *= reach_scale
			if piece is MeshInstance3D and piece.position.y < -.6:
				piece.scale *= 1.1
	setup_sleeve_joints(body)
	apply_costume(costume_index)
	street.add_child(effects)
	street.add_child(pistol)
	pistol.setup(self)
	skin.setup(pistol.sword)
	street.add_child(knives)
	knives.setup(self)
	street.add_child(frost_shield)
	frost_shield.setup()
	street.add_child(split_shield)
	split_shield.setup()
	guard_ring = ring_mesh(0.76, 0.81, TAU, Color("#76e3ba"))
	hero.add_child(guard_ring)
	guard_ring.position.y = 0.05
	guard_ring.hide()
	for i in 9:
		var pickup:= Node3D.new()
		pickup.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		street.add_child(pickup)
		var edge:= Color("#6bdbb4")
		var plate_color:= Color("#326c5d")
		street.part(pickup, "flare", Vector3(0, 0.69, 0), Vector3(0.7, 0.66, 0.16), plate_color, Vector3(PI, 0, 0))
		street.part(pickup, "box", Vector3(0, 0.98, 0), Vector3(0.7, 0.27, 0.16), plate_color)
		for s in [-1, 1]:
			street.part(pickup, "box", Vector3(s * 0.245, 0.63, - 0.095), Vector3(0.065, 0.56, 0.06), edge, Vector3(0, 0, - s * 0.4))
		street.part(pickup, "box", Vector3(0, 1.09, - 0.095), Vector3(0.73, 0.06, 0.06), edge)
		street.part(pickup, "box", Vector3(0, 0.82, - 0.1), Vector3(0.05, 0.42, 0.035), edge)
		street.part(pickup, "box", Vector3(0, 0.89, - 0.1), Vector3(0.33, 0.05, 0.035), edge)
		shops.append(pickup)
		cells.append(Vector2i.ZERO)
	street.add_child(story)
	story.setup(self)
	street.add_child(perfect)
	perfect.setup(self)
	# Build the first wave of each rank before play, away from the frame budget.
	for rank_id in Fighter.HEALTH.size():
		reserve.append([])
		for i in (3 if rank_id < Fighter.SCOUT else 1):
			var model := soldier_model(rank_id)
			model.hide()
			reserve[rank_id].append(model)

func ring_mesh(inner: float, outer: float, arc: float, tint: Color) -> MeshInstance3D:
	var mesh:= ImmediateMesh.new()
	var mat:= StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = tint
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, mat)
	for i in 41:
		var a: float = - arc * 0.5 + arc * i / 40.0
		for r in [inner, outer]: mesh.surface_add_vertex(Vector3(sin(a) * r, 0, - cos(a) * r))
	mesh.surface_end()
	var result:= MeshInstance3D.new()
	result.mesh = mesh
	return result

const RedeemPanel = preload("res://arena/redeem_panel.gd")
var redeem_panel: RedeemPanel

func title_screen():
	walk_vector = Vector2.ZERO
	free_hand.position.y = -arm_length()
	reset_home()
	effects.clear()
	coat.reset_motion()
	pistol.reset()
	knives.reset()
	mode = "title"
	map_origin = Vector2i.ZERO
	camera_at = Vector3( - 0.65, 1.18, 0.2)
	hero.position = Vector3.ZERO
	reveal()
	hero.rotation.y = 2.6
	zoom = 4.2
	for pickup in shops: pickup.hide()
	clear_shield()
	Cut.reset(hero)
	clean_foes()
	story_run = false
	perfect_mode = false
	perfect.reset(false)
	bushes.hide()
	story.reset(false)
	ui.clear_screen()
	ui.layer = Control.new()
	ui.stretch(ui.layer, ui)
	var panel:= Control.new()
	ui.anchored(panel, ui.layer, 0, 0, 0.66, 1, 0, 0, 0, 0)
	ui.gradient(panel, Color("#040608"), Color("#04060800"), true)
	var stack:= VBoxContainer.new()
	stack.add_theme_constant_override("separation", 15)
	ui.anchored(stack, ui.layer, 0, 0.5, 0, 0.5, 64, -268, 675, 268)
	var heading := ui.text("Engraved Hours", 80, ui.PALE, ui.serif)
	stack.add_child(heading)
	stack.add_child(ui.text("Simple auto-aims. Hard and Perfect use the cursor.\nPerfect has no map. Level II flags cost 25 coins.", 18, ui.MUTE, ui.normal, true))
	var buttons:= ui.vbox(stack, 8)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_mode_choices(buttons, "I   Face the Truth", true)
	if wins > 0:
		add_mode_choices(buttons, "II  The Long Way Home", true, true)
		if not checkpoint.is_empty():
			var resume := ui.button(buttons, "Continue Level II", continue_home)
			shape_mode_button(resume,14,14)
	else:
		buttons.add_child(ui.text("Win Level I to unlock The Long Way Home",16,ui.MUTE,ui.normal))
	add_mode_choices(buttons, "Practice", false)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 24)
	buttons.add_child(footer)
	var quit := ui.button(footer, "Quit", func(): get_tree().quit())
	quit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	quit.custom_minimum_size.x = 90
	shape_mode_button(quit, 15, 15)
	var victories := ui.text("Level I: %d    Level II: %d" % [wins,home_wins], 18, ui.GOLD, ui.mono)
	victories.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(victories)
	redeem_panel = RedeemPanel.new()
	stack.add_child(redeem_panel)
	redeem_panel.setup(self,heading)
	camera_view(1.0, true)
	create_outfit_controls()
	skin.apply(armoury)
	Store.add_wallet(self)
	hud.queue_redraw()

func open_store():
	if mode != "title": return
	mode = "store"
	ui.clear_screen()
	var shop := Store.new()
	shop.game = self
	ui.layer = shop
	ui.stretch(shop,ui)

func arm_length() -> float:
	return ARM_LENGTH + (SUIT_ARM_EXTRA if costume_index == Outfits.SUIT else 0.)

func setup_sleeve_joints(body: Node3D):
	for arm_name in ["SwordArm", "OffArm"]:
		var arm: Node3D = body.get_node(arm_name)
		# Replace the original single-piece sleeve, retaining the hand and grip.
		if arm.get_child(0) is MeshInstance3D: arm.get_child(0).hide()
		for i in costume_parts.size():
			for old: Node3D in costume_parts[i].duplicate():
				if old.get_parent() == arm:
					old.hide()
					costume_parts[i].erase(old)
			var palette: Array = COSTUME_PALETTES[i]
			var side := 1. if arm_name == "SwordArm" else -1.
			var extra := SUIT_ARM_EXTRA if i == Outfits.SUIT else 0.
			var rig := sleeve_joints.create(arm, palette[0], palette[2], side, extra)
			costume_parts[i].append(rig)
			sleeve_rigs.append(rig)
			for mesh: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
				var mat: StandardMaterial3D = mesh.material_override
				coat_colors[mat] = mat.albedo_color

func update_sleeve_joints():
	for rig in sleeve_rigs:
		if not rig.visible: continue
		var arm: Node3D = rig.get_parent()
		var side := 1. if arm.name == "SwordArm" else -1.
		var back := arm.basis.orthonormalized().inverse() * Vector3(side*.65,-.15,.8)
		var pole := Vector3(side*.65,-.05,.8) + back * .35
		var target: Vector3 = free_hand.position if side < 0. else Vector3(0,-arm_length(),-.03)
		sleeve_joints.pose(rig, target, pole)

func build_costumes(body: Node3D):
	for i in COSTUME_NAMES.size():
		var outfit := Node3D.new()
		outfit.name = COSTUME_NAMES[i].replace(" ", "")
		body.add_child(outfit)
		costume_parts.append([outfit])
		if i == 0:
			costume_parts[i].append(body.get_node("Hat"))
			# Only the scout wears the original flared tunic and wide belt.
			for mesh in body.get_children():
				if mesh is MeshInstance3D and mesh.position.y < 1.8:
					costume_parts[i].append(mesh)
		else:
			if i == Outfits.SUIT:
				for leg_name in ["LegL","LegR"]:
					var leg := body.get_node(NodePath(leg_name))
					var boots := Outfits.boots(street,body)
					boot_legs.append(boots)
					field_gear.append(boots[0])
					var joints := Outfits.trousers(street,body,signf(leg.position.x))
					suit_legs.append(joints)
					costume_parts[i].append(joints[0])
			else:
				Outfits.tunic(street, outfit, i)
			for arm in ["OffArm", "SwordArm"]:
				var sleeve := Node3D.new()
				body.get_node(NodePath(arm)).add_child(sleeve)
				costume_parts[i].append(sleeve)
				Outfits.sleeve(street, sleeve, i)
		match i:
			0:
				street.part(outfit, "flare", Vector3(0, 1.57, .16), Vector3(.98, .74, .34), Color("#243643"))
				street.part(outfit, "box", Vector3(0, 1.86, -.29), Vector3(.46, .16, .12), Color("#6c7779"))
				street.part(outfit, "flare", Vector3(0, 2.28, .02), Vector3(.67, .28, .61), Color("#263a49"))
				for side in [-1, 1]: street.part(outfit, "box", Vector3(side * .26, 2.02, .03), Vector3(.13, .48, .29), Color("#243643"))
			1: Outfits.guard(street, outfit)
			2: Outfits.wanderer(street, outfit)
			3: Outfits.ranger(street, outfit)
			Outfits.SUIT: Outfits.suit(street, outfit)
			Outfits.VEIL: Outfits.moonveil(street, outfit)
	Outfits.face(street,body)
	Outfits.suit_face(street,body)

func apply_costume(index: int):
	costume_index = posmod(index, COSTUME_NAMES.size())
	# Midnight's tailored trousers use shorter bones. Lower its shoulders
	# and jacket with the hips, keeping the head, hands and feet aligned.
	var use_suit_height := costume_index == Outfits.SUIT
	hero.get_node("Body/Face").visible = not use_suit_height
	hero.get_node("Body/SuitFace").visible = use_suit_height
	if use_suit_height != suit_height_adjusted:
		var shift := -Outfits.SUIT_DROP if use_suit_height else Outfits.SUIT_DROP
		var wrist_shift := -SUIT_ARM_EXTRA if use_suit_height else SUIT_ARM_EXTRA
		var body: Node3D = hero.get_node("Body")
		for node: Node3D in [body.get_node("SuitFace"), body.get_node("SwordArm"),
				body.get_node("OffArm"), costume_parts[Outfits.SUIT][0]]:
			node.position.y += shift
		for arm_name in ["SwordArm", "OffArm"]:
			for piece: Node3D in body.get_node(arm_name).get_children():
				if piece.name == "Sword" or piece == pistol.held or (piece is MeshInstance3D and piece.position.y < -.6):
					piece.position.y += wrist_shift
		suit_height_adjusted = use_suit_height
	var palette: Array = COSTUME_PALETTES[costume_index]
	for mat in costume_materials:
		var role: int = costume_materials[mat]
		var color: Color = palette[role]
		coat_colors[mat] = color
		mat.albedo_color = color.lerp(Color("#17191b"), camouflage)
	coat.visible = costume_index != Outfits.SUIT
	for item in field_gear: item.visible = coat.visible
	coat.cloth.set_shader_parameter("outfit", costume_index)
	for i in costume_parts.size():
		for part in costume_parts[i]: part.visible = i == costume_index

	gait_cycle = 0.
	walk_vector = Vector2.ZERO
	pose_legs(0.)

func advance_gait(velocity: Vector3, dt: float):
	var local := (hero.basis.inverse()*velocity).slide(Vector3.UP).limit_length(run_speed())
	var speed := local.length()
	var travel := Vector2(local.x,-local.z).normalized()
	walk_vector = walk_vector.move_toward(travel*minf(speed/2.2,1.),dt*10.)
	var fast := clampf((speed-4.8)/1.92,0.,1.)
	var distance := lerpf(1.54,2.90,smoothstep(1.,4.8,speed)) + .61*fast
	# One cycle is a pair of steps. Limit the stance length to leg reach.
	gait_stride = move_toward(gait_stride,distance,dt*9.)
	gait_cycle = fposmod(gait_cycle + speed*dt/gait_stride,1.)
	stride = TAU*(gait_cycle - stance()*.5) + PI

func stance() -> float:
	# Shorter contact during a sidestep leaves room for the trailing boot.
	return minf(.56,lerpf(.86,.51,absf(walk_vector.x))/gait_stride)

func swing_arms():
	var body: Node3D = hero.get_node("Body")
	var moving := walk_vector.length()
	var forward := walk_vector.y
	var lateral := walk_vector.x
	# Right leg forward brings the free left arm forward. The weapon arm
	# has a shorter swing, keeping its blade on guard through each step.
	var swing_wave := -sin(stride-.16)
	var drive := swing_wave * forward
	var free: Node3D = body.get_node("OffArm")
	free.rotation = Vector3(.27*moving+.61*drive,.11*drive,-.16*moving+.12*lateral*swing_wave)
	free_hand.position.y = -arm_length()+.095*moving+.048*drive
	if not pistol.equipped:
		body.get_node("SwordArm").rotation = Vector3(.10*moving-.23*drive,-.085*drive,-.13+.24*moving-.08*lateral*swing_wave)
	var hip_y := hip_height()
	body.rotation = Vector3(-.104*forward,.088*drive,.024*swing_wave*moving-.064*lateral)
	var pivot := Vector3.UP*hip_y
	body.position = pivot-body.basis*pivot
	body.position.x += .035*cos(stride)*moving + .11*lateral*cos(2.*stride)
	var compression := .5+.5*cos(2.*stride)
	body.position.y -= moving*(.059+.071*compression)

func hip_height() -> float:
	return .83+LEG_EXTENSION-(Outfits.SUIT_DROP if costume_index==Outfits.SUIT else 0.)

func pose_legs(attack: float):
	var body: Node3D = hero.get_node("Body")
	var moving := walk_vector.length()
	var direction := Vector3(walk_vector.x,0.,-walk_vector.y).normalized()
	var legs := suit_legs if costume_index == Outfits.SUIT else boot_legs
	var to_body := body.transform.affine_inverse()
	var contact := stance()
	for i in 2:
		var side := -1. if i == 0 else 1.
		var phase := fposmod(gait_cycle + i*.5,1.)
		var t := maxf(0.,(phase-contact)/(1.-contact))
		# Travel backwards at ground speed while planted. Recover with
		# the heel tucked under the knee before reaching for the next step.
		var offset := gait_stride*(contact*.5-phase+smoothstep(0.,1.,t))
		var lift := sin(PI*t)*sin(PI*t)*moving
		var width := .17+.21*absf(walk_vector.x)
		var foot := Vector3(side*width,Outfits.ANKLE,side*.035) + direction*offset*moving
		if foot.x*side < .115:
			foot.z -= (.115-side*foot.x)*.48
			foot.x = side*.115
		var pitch := -lift*(.40+.65*cos(PI*t))*direction.dot(Vector3.FORWARD)
		foot.y += lift*(.31+.14*cos(PI*t))
		foot.y = maxf(foot.y,Outfits.ANKLE*cos(pitch)+maxf(-.29*sin(pitch),.15*sin(pitch)))
		var hip := body.transform * Vector3(side*.17,hip_height(),0.)
		if attack > 0.:
			var leg: Node3D = body.get_node("LegL" if i == 0 else "LegR")
			var planted := hip - body.basis * leg.basis.y.normalized() * (hip.y-Outfits.ANKLE)
			planted.y = Outfits.ANKLE
			foot = foot.lerp(planted,attack)
			pitch *= 1.-attack
		Outfits.pose_leg(legs[i],hip,foot,pitch)
		var thigh: Node3D = legs[i][0]
		thigh.transform = to_body*thigh.transform

func outfit_power(kind: int) -> float:
	if costume_index != kind: return 0.
	var rank: int = armoury.outfit_levels[kind]
	return Outfits.POWERS[kind][rank-1] if rank > 0 else 0.

func run_speed() -> float:
	return 4.8 * (1. + outfit_power(Outfits.RANGER)*.01)

func cycle_outfit(step: int):
	var next := costume_index
	for i in COSTUME_NAMES.size():
		next = posmod(next + step,COSTUME_NAMES.size())
		if armoury.outfit_levels[next] > 0: break
	if next == costume_index or not armoury.outfit_transact(next,false,save_stats): return
	apply_costume(next)
	outfit_label.text = COSTUME_NAMES[costume_index]

func outfit_arrow(step: int) -> Button:
	var b := ui.button(outfit_controls, "<" if step < 0 else ">", cycle_outfit.bind(step))
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color", ui.GOLD)
	b.add_theme_color_override("font_hover_color", Color("#121719"))
	b.add_theme_color_override("font_pressed_color", Color("#121719"))
	b.add_theme_stylebox_override("normal", ui.slab(Color("#0b1115e8"), Color("#b19565"), 1))
	b.add_theme_stylebox_override("hover", ui.slab(ui.GOLD))
	b.add_theme_stylebox_override("pressed", ui.slab(ui.PALE))
	b.size = Vector2(54, 54)
	shape_mode_button(b, 27, 27)
	return b

func create_outfit_controls():
	outfit_controls = Control.new()
	outfit_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.stretch(outfit_controls, ui.layer)
	outfit_prev = outfit_arrow(-1)
	outfit_next = outfit_arrow(1)
	outfit_next.visible = armoury.outfit_levels.count(0) < COSTUME_NAMES.size()-1
	outfit_prev.visible = outfit_next.visible
	outfit_label = ui.text(COSTUME_NAMES[costume_index], 22, ui.PALE, ui.serif)
	outfit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outfit_label.add_theme_color_override("font_outline_color", Color("#05080b"))
	outfit_label.add_theme_constant_override("outline_size", 5)
	outfit_controls.add_child(outfit_label)
	outfit_label.size = Vector2(290, 36)
	outfit_controls.hide()

func update_outfit_controls(cursor: Vector2, dt: float):
	# Project the spine, independent of the idle turn, so arrows stay still.
	var feet := screen_pos(hero.position)
	var head := screen_pos(hero.position + Vector3.UP * (2.7 + HEIGHT_GAIN))
	var center := screen_pos(hero.position + Vector3.UP * PLAYER_CENTER)
	var height := feet.y - head.y
	var radius := height * .30
	var dress := Rect2(center.x-radius, head.y-12, radius*2., height+36.)
	# Keep a continuous path from the fabric to both controls and the caption.
	var reach := dress.grow_individual(96, 8, 96, 68) if outfit_controls.visible else dress
	outfit_controls.visible = reach.has_point(cursor)
	if not outfit_controls.visible:
		var idle_yaw := 2.55 + sin(clock * .31) * .43
		hero.rotation.y = lerp_angle(hero.rotation.y, idle_yaw, 1.0 - exp(-5.5 * dt))
		return
	var distance := minf(radius + 50., size.x - center.x - 34.)
	outfit_prev.position = (center - Vector2(distance, 0) - outfit_prev.size*.5).round()
	outfit_next.position = (center + Vector2(distance, 0) - outfit_next.size*.5).round()
	outfit_label.position = Vector2(center.x - outfit_label.size.x*.5, feet.y + 32.).round()
	# On narrower screens the buttons can sit inside the projected dress.
	if outfit_prev.visible and (outfit_prev.get_rect().has_point(cursor) or outfit_next.get_rect().has_point(cursor)): return
	if dress.has_point(cursor):
		facing = -hero.basis.z
		face(hero, aim_direction(cursor), dt)

func add_mode_choices(parent: Control, name: String, with_story: bool, second := false):
	var action := begin_home if second else begin
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	parent.add_child(row)
	var label := ui.text(name, 20, ui.PALE, ui.serif)
	label.custom_minimum_size.x = 225
	row.add_child(label)
	var simple := ui.button(row, "Simple", action.bind(with_story, false))
	shape_mode_button(simple, 19, 3)
	if with_story:
		var perfect_button := ui.button(row, "Perfect", action.bind(true, true, true), true)
		var bold_font := ui.mono.duplicate() as SystemFont
		bold_font.font_weight = 700
		perfect_button.add_theme_font_override("font", bold_font)
		shape_mode_button(perfect_button, 3, 3)
	var hard := ui.button(row, "Hard", action.bind(with_story, true))
	shape_mode_button(hard, 3, 19)

func shape_mode_button(button: Button, left_radius: int, right_radius: int):
	for state in ["normal", "hover", "pressed", "focus"]:
		var source := button.get_theme_stylebox(state)
		if source is StyleBoxFlat:
			var style := source.duplicate() as StyleBoxFlat
			style.corner_radius_top_left = left_radius
			style.corner_radius_bottom_left = left_radius
			style.corner_radius_top_right = right_radius
			style.corner_radius_bottom_right = right_radius
			button.add_theme_stylebox_override(state, style)

func retire_foe(f):
	encounters.release(f)
	f.set_cloak(0.)
	if f.role == "king" or f.corrupted or reserve[f.kind].size() >= 5:
		f.body.queue_free()
		return
	f.body.hide()
	effects.tracks.erase(f.body.get_node("Body/SwordArm/Sword").get_instance_id())
	if f.kind == Fighter.TWIN:
		effects.tracks.erase(f.body.get_node("Body/OffArm/Sword").get_instance_id())
	reserve[f.kind].append(f.body)

func clean_foes():
	for f in foes: retire_foe(f)
	foes.clear()

func reset_home():
	if home.active:
		home.cleanup()
		home = ReturnJourney.new()
	shield_fx.reset()
	engraving.set_shader_parameter("dawn",0.)

func begin_home(_story: bool, hard: bool, perfect_run := false):
	if wins <= 0: return
	begin(true,hard,perfect_run,true)
	home.start(self)

func continue_home():
	if wins <= 0 or checkpoint.is_empty(): return
	begin(true,checkpoint.hard,checkpoint.perfect,true)
	home.start(self,checkpoint)

func begin(with_story := false, with_hard := false, with_perfect := false, returning := false):
	reset_home()
	stride = 0.
	gait_cycle = 0.
	gait_stride = 2.90
	walk_vector = Vector2.ZERO
	dash_left=0.
	dash_cooldown=0.
	effects.clear()
	coat.reset_motion()
	pistol.reset()
	knives.reset()
	ui.clear_screen()
	clean_foes()
	mode = "run"
	story_run = with_story
	story_zoom_locked = false
	perfect_mode = with_story and with_perfect
	perfect.reset(perfect_mode)
	hard_mode = with_hard or perfect_mode
	map_looks = 0
	boss_shield_hits = 0
	score = 0
	kills = 0
	coins = 0
	banked = false
	armoury.progress = 0
	maximum = START_POWER
	power = maximum
	clear_shield()
	stored_shields = 0
	shield_debt = 0
	shield_partial = 0
	smoke_left = 0.
	cooldown_left = 0.0
	rest = 0
	wave = 0
	encounters.reset()
	timer = 0.0
	spawn_in = 0.7
	cut = Cut.new()
	sword_aim = StrikeAim.new()
	swing = 0.0
	hit_pause = 0.0
	zoom = 5.75
	map_origin = Vector2i.ZERO
	exhausted.clear()
	hero.position = Vector3.ZERO
	last_seen = hero.position
	last_shop = Vector2i(2147483647, 0)
	facing = story.forward
	Cut.reset(hero)
	reveal()
	face(hero, facing, 1.0)
	story.reset(story_run and not returning)
	active_cell = Vector2i.ZERO
	bushes.show()
	bushes.populate(self)
	update_shops()
	if story_run: message("", 0.0)
	else: message("Aim and left-click to swing your sword." if hard_mode else "Left-click to swing your sword.", 3.2)
	camera_view(1.0, true)
	street.reset_physics_interpolation()
	if not perfect_mode and not returning: show_map()

func message(value: String, duration:= 1.3):
	notice = value
	notice_time = duration

func screen_pos(p: Vector3) -> Vector2:
	return camera.unproject_position(p) / Vector2(surface.size) * size

func aim_direction(cursor := Vector2.INF) -> Vector3:
	if size.x <= 0.0 or size.y <= 0.0: return facing
	if cursor == Vector2.INF: cursor = get_local_mouse_position()
	var pixel := cursor / size * Vector2(surface.size)
	var aim_plane := Plane(Vector3.UP, hero.position.y + PLAYER_CENTER)
	var point: Variant = aim_plane.intersects_ray(camera.project_ray_origin(pixel), camera.project_ray_normal(pixel))
	if point == null: return facing
	var offset: Vector3 = point - hero.position
	offset.y = 0.0
	return offset.normalized() if offset.length_squared() > .04 else facing

func attack_direction(max_distance := INF, cursor := Vector2.INF) -> Vector3:
	if hard_mode: return aim_direction(cursor)
	var target = nearest_foe()
	if target != null and hero.position.distance_to(target.body.position) < max_distance:
		return hero.position.direction_to(target.body.position)
	return facing

func move_input() -> Vector3:
	var side := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var forward := Input.is_physical_key_pressed(KEY_W)
	var backward := Input.is_physical_key_pressed(KEY_S)
	var heading := facing
	if hard_mode and swing <= 0.0: heading = aim_direction()
	elif not hard_mode and story_run and not story.inside and story.guards_left == 0:
		heading = story.forward
	var movement := story.right * side
	if home.active:
		movement = -movement
		if not hard_mode: heading = -story.forward
	if forward and not backward: movement += heading
	elif backward and not forward: movement -= heading
	return movement.normalized()

func camera_view(dt: float, snap:= false):
	if mode == "home_scene": return
	if mode == "ending":
		story.frame_reunion(camera)
		engraving.set_shader_parameter("cell", 6. * ASCII_CELL_SCALE)
		return
	if camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.near = .1
	var focus:= hero.position + Vector3.UP * PLAYER_CENTER
	if home.active and home.stage in ["travel","defend"]:
		var separation: Vector3 = story.lini.position - hero.position
		var weight := smoothstep(.30, .68, separation.length()/zoom)
		focus += separation.limit_length(zoom*.43)*(.46*weight)
	if mode == "title": focus = hero.position + Vector3(-1.26, PLAYER_CENTER, 0.48)
	var k:= 1.0 - exp( - dt * 10.0)
	camera_at = focus if snap else camera_at.lerp(focus, k)
	var target_zoom := zoom
	if story_run and not story_zoom_locked:
		var at := story.route(hero.position + story.origin())
		if not story.inside and at.distance_to(Story.GATE) < 14.0: target_zoom = maxf(zoom, 8.6)
		elif story.king != null and hero.position.distance_to(story.king.body.position) < 9.0: target_zoom = maxf(zoom, 9.2)
		elif at.distance_to(Story.DOOR) < 14.0: target_zoom = maxf(zoom, 8.6)
	camera.size = target_zoom if snap else lerpf(camera.size, target_zoom, k)
	# Only manual zoom beyond the usual limit opens the palace panorama.
	var wide := maxf(0.0, camera.size - 9.0)
	var target := camera_at + Vector3.UP * (wide * .36)
	# Leave room between the orthographic near plane and the gate parapet
	# until the entire wall has scrolled past the bottom of the view.
	var clearance := 2.0 if story_run else 1.0
	var pitch := PITCH.rotated(Vector3.UP,PI) if home.active else PITCH
	var distance := pitch.length() * (clearance + wide * .09)
	if home.active:
		# Keep the palace arch behind the camera at departure. Once clear,
		# restore full depth so passing towers scroll off before being clipped.
		# Orthographic framing stays identical along this axis.
		var travelled := ReturnJourney.START.y - home.here().y
		distance = lerpf(11. + wide * .65,distance,smoothstep(0.,45.,travelled))
	camera.position = target + pitch.normalized() * distance
	camera.far = 120.0 + wide * 4.0
	camera.look_at(target, Vector3.UP)
	var tremor := story.camera_shake(dt) if story_run and not snap else Vector2.ZERO
	camera.h_offset = tremor.x
	camera.v_offset = tremor.y
	engraving.set_shader_parameter("cell", clampf(56.0 / camera.size, 6.0, 19.0) * ASCII_CELL_SCALE)

func lock_story_zoom():
	story_zoom_locked = true
	zoom = camera.size

func soldier_model(kind: int) -> Node3D:
	var tier: int = Fighter.RANK[kind]
	var tint := Color(Fighter.TINT[kind])
	var actor := street.person(tint, kind == Fighter.HEAVY, true)
	var body := actor.get_node("Body")
	if tier > 0:
		street.part(body, "box", Vector3(0, 1.52, - 0.26), Vector3(0.44, 0.45, 0.05), tint.lightened(0.22))
	match kind:
		Fighter.SCOUT:
			street.part(body, "flare", Vector3(0,2.15,.04), Vector3(.68,.55,.61), tint.darkened(.32))
			street.part(body, "box", Vector3(0,2.01,-.28), Vector3(.35,.04,.05), Color("#e6c2ff"))
			street.part(body, "flare", Vector3(0,1.18,.29), Vector3(1.,1.5,.22), tint)
		Fighter.TWIN:
			street.equip_sword(body.get_node("OffArm"))
			street.part(body, "cylinder", Vector3(0,2.13,0), Vector3(.61,.12,.61), Color("#e7a95f"))
		Fighter.IRON:
			var arm := body.get_node("OffArm")
			street.part(arm, "box", Vector3(.13,-.4,-.44), Vector3(.86,1.25,.13), tint.darkened(.36))
			for side in [-1,1]:
				street.part(arm, "box", Vector3(.13+.4*side,-.4,-.52), Vector3(.055,1.25,.05), Color("#b7d7e6"))
			street.part(arm, "square", Vector3(.13,-.4,-.55), Vector3(.44,.13,.58), street.BRASS, Vector3(PI*.5,0,0))
		Fighter.HUNTER:
			street.part(body, "flare", Vector3(0,1.77,0), Vector3(1.1,.32,.72), Color("#d79a56"))
			street.part(body, "box", Vector3(-.21,2.36,.08), Vector3(.11,.64,.15), Color("#ffd48d"), Vector3(.48,0,.25))
		Fighter.KNIGHT:
			street.part(body, "cylinder", Vector3(0,2.11,0), Vector3(.61,.58,.6), street.SLATE)
			street.part(body, "box", Vector3(0,2.05,-.3), Vector3(.46,.06,.04), Color("#f7925e"))
			for side in [-1,1]:
				street.part(body, "cone", Vector3(side*.32,2.43,0), Vector3(.22,.54,.2), street.BRASS, Vector3(0,0,-side*.42))
				street.part(body, "flare", Vector3(side*.46,1.78,0), Vector3(.5,.36,.54), street.STONE)
		Fighter.HEALER:
			street.part(body, "cylinder", Vector3(0,2.28,0), Vector3(.79,.075,.79), Color("#89e2bd"))
			for side in [-1,1]:
				for angle in [0., PI*.5]:
					street.part(body, "box", Vector3(0,1.52,side*.31), Vector3(.11,.44,.06), Color("#d4ffe1"),Vector3(0,0,angle))
	return actor

func add_foe(kind: int, p: Vector3, scale_override := 0.0):
	var tier: int = Fighter.RANK[kind]
	var actor: Node3D = soldier_model(kind) if reserve[kind].is_empty() else reserve[kind].pop_back()
	actor.rotation = Vector3.ZERO
	actor.scale = Vector3.ONE * (scale_override if scale_override > 0.0 else [0.79, 0.94, 1.12][tier])
	Cut.reset(actor)
	pose(actor,0.,0.,0.,0.)
	var outward: Vector3 = (p - hero.position).normalized()
	if outward.is_zero_approx(): outward = Vector3.RIGHT
	while not body_fits(actor, p):
		p += outward * 2.3
	actor.position = p
	actor.show()
	var f:= Fighter.new(actor, kind)
	if home.active: f.corrupt(street)
	if f.fast(): encounters.pursuer = f
	f.delay = run_rng.randf_range(0.7, 1.2)
	f.step = run_rng.randf() * TAU
	f.gait_phase = f.step
	face(actor, -outward, 1.)
	actor.reset_physics_interpolation()
	foes.append(f)
	return f

func body_fits(actor: Node3D, p: Vector3) -> bool:
	if home.active and p.distance_squared_to(story.lini.position) < 1.6: return false
	for tower in home.towers:
		if tower.visible and p.distance_to(tower.position) < home.Tower.RADIUS+BODY_RADIUS*actor.scale.x: return false
	if shield > 0:
		for pane in [frost_shield,split_shield]:
			if pane.visible and pane.overlaps_body(p,BODY_RADIUS*actor.scale.x): return false
	for i in range(-1, foes.size()):
		var other: Node3D = hero if i < 0 else foes[i].body
		if other == actor: continue
		var radius:= BODY_RADIUS * (actor.scale.x + other.scale.x)
		if p.distance_squared_to(other.position) < radius * radius: return false
	return true


func move_fighter(actor: Node3D, motion: Vector3):
	var companion: bool = home.active and actor == story.lini
	var body_radius := .42 if companion else BODY_RADIUS*actor.scale.x
	var carried := frost_shield if actor == hero else (split_shield if companion else null)
	for attempt in 4:
		var length_sq:= motion.length_squared()
		if length_sq < 1e-12: return
		var first:= 1.0
		var normal:= Vector3.ZERO
		if shield > 0:
			for pane in [frost_shield,split_shield]:
				if pane == carried or not pane.visible: continue
				var hit: Plane = pane.sweep(actor.position,motion,body_radius)
				if hit.d < first:
					first = hit.d
					normal = hit.normal
		var start := -2 - home.towers.size() if home.active else -1
		for i in range(start, foes.size()):
			if i >= 0 and foes[i].emerging > .56: continue
			var other: Node3D
			if i < -2:
				other = home.towers[-3-i]
				if not other.visible: continue
			elif i == -2: other = story.lini
			elif i == -1: other = hero
			else: other = foes[i].body
			if other == actor: continue
			# Reverse the sweep for a moving pane against a stationary body.
			if i >= -2 and shield > 0 and carried != null and carried.visible:
				var r := .42 if i == -2 else BODY_RADIUS*other.scale.x
				var hit := carried.sweep(other.position,-motion,r)
				if hit.d < first:
					first = hit.d
					normal = -hit.normal
			var offset:= actor.position - other.position
			var approach:= offset.dot(motion)
			if approach >= 0.0: continue
			var radius:= BODY_RADIUS * (actor.scale.x + other.scale.x)
			if home.active and (actor == story.lini or other == story.lini):
				radius = .42 + BODY_RADIUS * (other.scale.x if actor == story.lini else actor.scale.x)
			if i < -2: radius = home.Tower.RADIUS+body_radius
			if home.stage in ["counter","lesson"] and (actor == hero or other == hero):
				# Reserve space for the barrier before anyone raises it.
				radius = maxf(radius,1.1)
			var gap:= offset.length_squared() - radius * radius
			var discriminant:= approach * approach - length_sq * gap
			if discriminant <= 0.0: continue
			var contact:= maxf(0.0, gap / ( - approach + sqrt(discriminant)))
			if contact < first:
				first = contact
				normal = (offset + motion * first).normalized()
		var next := actor.position + motion * first
		if story_run:
			var radius := .48 if companion else BODY_RADIUS * actor.scale.x
			next = story.limit_motion(actor.position, next, radius, 0. if companion else Story.WALL_PADDING)
		if home.active and actor == hero and not (home.stage == "defend" and home.defence < home.hold_time):
			next = home.limit_step(next)
		actor.position = next
		if first == 1.0: return
		motion = (motion * (1.0 - first)).slide(normal)

func outside_arena_view(point: Vector3) -> bool:
	# Orthographic projection. Include the entire soldier and drawn weapon.
	var viewport := Vector2(surface.size)
	var margin := 2.1 * viewport.y / camera.size
	var center := camera.unproject_position(point + Vector3.UP * 1.45)
	return not Rect2(Vector2.ZERO, viewport).grow(margin).has_point(center)

func offscreen_enemy_spawn(direction: Vector3) -> Vector3:
	var ray := direction
	ray.y = 0.0
	if ray.length_squared() < 0.001: ray = facing
	ray = ray.normalized()
	var start_radius := maxf(camera.size * .7, 5.)
	var step := maxf(camera.size * .16, 1.)
	for direction_try in 16:
		var candidate := hero.position + ray * start_radius
		for distance_try in 28:
			if story_run: candidate = story.limit_motion(hero.position, candidate, 1.1)
			if outside_arena_view(candidate):
				if not story_run or not story.inside or story.route(candidate + story.origin()).y > story.gate_at().y + 1.2:
					return candidate
				break
			candidate += ray * step
		ray = ray.rotated(Vector3.UP, TAU / 16.0)
	return hero.position + ray * (start_radius + step * 28.0)

func nearest_foe():
	var nearest = null
	var distance:= INF
	for f in foes:
		if f.cloak > .6 or f.emerging > 0.: continue
		var d:= hero.position.distance_squared_to(f.body.position)
		if d < distance:
			nearest = f
			distance = d
	return nearest

func strike(cursor := Vector2.INF):
	if mode != "run" or swing > 0.0: return
	reveal()
	last_seen = hero.position
	sword_aim = StrikeAim.new()
	sword_aim.pick(self,cursor,3.)
	var direction := sword_aim.direction(hero.position) if sword_aim.target else attack_direction(3.,cursor)
	var point := sword_aim.point
	if not hard_mode and not sword_aim.target:
		var nearest = nearest_foe()
		if nearest and hero.position.distance_to(nearest.body.position) < 3.:
			point = nearest.body.to_global(Vector3.UP * 1.65)
	cut.begin(hero,direction,point)
	if home.active and home.ally.speed > 0.: cut.duration /= 1.30
	cut.duration /= 1. + outfit_power(Outfits.GUARD)*.01
	swing = cut.duration
	cut_landed = false
	hit_pause = 0.

# Use the same constrained blade for hit tests, clash prediction and trails.
func pose_cut(phase: float):
	cut.apply_pose(hero, phase)
	Cut.clear_walls(pistol.sword, hero, self)

func pose_enemy_cut(f, phase: float):
	Cut.enemy_pose(f, phase)
	Cut.clear_walls(f.weapon(), f.body, self)

func advance_cut(dt:float):
	if swing<=0.: return
	if pistol.equipped:
		swing=0.
		Cut.reset(hero)
		return
	var paused:=minf(dt,hit_pause)
	hit_pause-=paused
	var remaining:=dt-paused
	# Restore the actual start of this arc after the walk cycle posed the arm.
	pose_cut(1.0 - swing / cut.duration)
	# Substeps keep the fast-moving tip from jumping over a thin target.
	while remaining>.000001 and swing>0.:
		var step:=minf(remaining,1./240.)
		# Sample the exact mid-cut as well as the regular collision substeps.
		var to_contact := swing - cut.duration*.515
		if to_contact > .000001: step = minf(step,to_contact)
		swing=maxf(0.,swing-step)
		var phase:=1.-swing/cut.duration
		var blade: Node3D = pistol.sword
		var previous_tip := sword_tip(blade)
		pose_cut(phase)
		facing = -hero.basis.z
		var current_tip := sword_tip(blade)
		if phase>=Cut.CUT_START and phase<=Cut.CUT_END and not home.intangible():
			effects.streak(blade, previous_tip, current_tip, step, remaining - step)
		if not cut_landed and phase >= .10 and phase <= Cut.CUT_END and try_clash(): return
		if not cut_landed and phase>=Cut.CUT_START and phase<=Cut.CUT_END:
			var landed := blade_contact(phase)
			if landed:
				cut_landed = true
				hit_pause=.033
				return
		remaining-=step
	if swing<=0.: Cut.reset(hero)

func sword_tip(blade: Node3D) -> Vector3:
	blade.force_update_transform()
	return blade.to_global(Vector3.UP * 1.83)

func try_clash(only_foe = null) -> bool:
	if home.intangible(): return false
	if swing <= 0.0 or cut_landed or pistol.equipped or hidden_now: return false
	var phase := 1.0 - swing / cut.duration
	for foe in foes:
		if only_foe != null and foe != only_foe: continue
		if foe.cut_time <= 0.0 or foe.landed: continue
		var other_phase: float = foe.cut_phase()
		if absf((phase-.49)*cut.duration - (other_phase-.35)*foe.cut_duration()) > .13: continue
		if hero.position.distance_squared_to(foe.body.position) > pow(2.3 + foe.body.scale.x, 2): continue
		var spark: Variant = blade_intersection(foe, phase, other_phase)
		if spark == null: continue
		cut_landed = true
		foe.landed = true
		if armoury.equipped == Armoury.STEEL:
			cooldown_left = maxf(0.,cooldown_left-armoury.power_value())
		foe.impact_pause = .055
		foe.push(hero.position.direction_to(foe.body.position) * .08)
		if foe.role == "king": story.danger.hide()
		hit_pause = .055
		effects.clash(spark)
		audio.play("parry", 1.16)
		message("Blades clash", .85)
		return true
	return false

func blade_intersection(foe, phase: float, other_phase: float) -> Variant:
	var enemy_blade: Node3D = foe.weapon()
	var target: Vector3 = foe.body.position
	var toward := hero.position.direction_to(target)
	var reach: float = 1.35 + .85 * foe.body.scale.x
	var opposed := hero.position.distance_squared_to(target) <= reach * reach and toward.dot(-hero.basis.z) >= .68 and toward.dot(foe.body.basis.z.normalized()) >= .68
	var spark: Variant = null
	# Check a few poses ahead so the blade contact takes precedence over a body hit.
	for glimpse in [0.0, .018, .036, .054, .072]:
		var a: float = phase + glimpse / cut.duration
		var b: float = other_phase + glimpse / foe.cut_duration()
		if a < Cut.CUT_START or b < Cut.ENEMY_START or a > Cut.CUT_END or b > Cut.ENEMY_END: continue
		pose_cut(a)
		pose_enemy_cut(foe,b)
		var hero_base := pistol.sword.to_global(Vector3.UP * .20)
		var hero_tip := pistol.sword.to_global(Vector3.UP * 1.83)
		var enemy_base := enemy_blade.to_global(Vector3.UP * .20)
		var enemy_tip := enemy_blade.to_global(Vector3.UP * 1.83)
		var points := Geometry3D.get_closest_points_between_segments(hero_base, hero_tip, enemy_base, enemy_tip)
		var tolerance: float = .21 + .06 * foe.body.scale.x
		if points[0].distance_squared_to(points[1]) <= tolerance * tolerance:
			spark = (points[0] + points[1]) * .5
			break
		# Close head-on swings can pass on opposite sides of the same centerline.
		# Treat them as a clash when one blade is about to reach the opposing fighter.
		if opposed and (blade_threatens(hero_base, hero_tip, target, foe.body.scale.y) or blade_threatens(enemy_base, enemy_tip, hero.position, 1.0)):
			spark = hero.position.lerp(target, .52) + Vector3.UP * 1.37
			break
	pose_cut(phase)
	pose_enemy_cut(foe,other_phase)
	return spark

func blade_threatens(base: Vector3, tip: Vector3, foot: Vector3, scale_y: float) -> bool:
	var contact := Geometry3D.get_closest_points_between_segments(base, tip, foot + Vector3.UP * .50 * scale_y, foot + Vector3.UP * 1.90 * scale_y)
	var radius := .38 * scale_y + .075
	return contact[0].distance_squared_to(contact[1]) <= radius * radius

func blade_contact(phase: float)->bool:
	var blade:Node3D=pistol.sword
	var base:=blade.to_global(Vector3.UP*.20)
	var tip:=blade.to_global(Vector3.UP*1.83)
	var first=null
	var nearest:=INF
	var hit_spot:=Vector3.ZERO
	for f in foes:
		if f.emerging > 0.: continue
		var body: Node3D = f.body.get_node("Body")
		var scale_y: float = f.body.scale.y
		var spot := Vector3.INF
		if f == sword_aim.target:
			var marked := body.to_global(sword_aim.local)
			var closest := Geometry3D.get_closest_point_to_segment(marked,base,tip)
			if closest.distance_to(marked) <= .054*scale_y: spot = closest
			elif phase < .48499: continue
		if not spot.is_finite():
			var contact := Geometry3D.get_closest_points_between_segments(base,tip,body.to_global(Vector3.UP*.18),body.to_global(Vector3.UP*2.09))
			var radius := StrikeAim.width(body.to_local(contact[1]).y)*scale_y + .045
			if contact[0].distance_squared_to(contact[1]) > radius*radius: continue
			spot = contact[0]
		var along:=base.distance_squared_to(spot)
		if along<nearest:
			nearest=along
			first=f
			hit_spot=spot
	if home.active and home.ally.friendly_contact(base,tip) < sqrt(nearest):
		home.ally.friendly_hit(sword_damage() * (1.35 if home.ally.strength > 0. else 1.))
		return true
	if first==null: return false
	var push:=hero.position.direction_to(first.body.position)
	var damage := sword_aim.damage(first,hit_spot,sword_damage(),maximum)
	if home.active and home.ally.strength > 0.: damage *= 1.35
	if home.intangible():
		home.pass_through()
		cut_landed = true
		return false
	if armoury.strike(self,first,damage,push*.26*(1. + outfit_power(Outfits.SCOUT)*.01)): effects.mark(hit_spot,push)
	return true

func sword_damage() -> float:
	var progression := clampf((maximum - START_POWER) / (MAX_POWER - START_POWER), 0., 1.)
	return lerpf(18. * UNIT, 30., progression)

func hit_foe(f, damage: float, knockback: Vector3) -> bool:
	if f.emerging > 0.: return false
	if home.intangible():
		home.pass_through()
		return false
	if home.active: home.redirect(f)
	if f.blocks(knockback):
		effects.clash(f.body.position + Vector3.UP * 1.4 - f.body.basis.z * .53)
		audio.play("parry", .83)
		message("Iron Guard  ·  Flank or strike while he swings", 1.35)
		return false
	f.set_cloak(0.)
	f.flank_left = 0.
	f.dash_prep = 0.
	if home.active: home.impact(minf(f.power,damage))
	f.power -= damage
	f.hurt = 0.2
	f.quiet = 3.0
	f.push(knockback)
	audio.play("strike", 1.25)
	if f.power <= 0: reward(f)
	return true

func reward(f):
	effects.disintegrate(f, camera.global_basis.y)
	var value := roundi(f.maximum / UNIT)
	# Pay only newly crossed hundreds, including several from one kill.
	var bonus := int((score + value) / 100) - int(score / 100)
	var earned := int(value / 12) + bonus
	score += value
	coins += earned
	kills += 1
	# Grow from the actual starting or checkpoint HP, including Moonveil.
	if (kills - perfect.kills_at_return) % 4 == 0:
		maximum = minf(MAX_POWER, maximum + 5. * UNIT)
	message("+%d score     +%d coins" % [value, earned])
	encounters.defeated(f)
	retire_foe(f)
	foes.erase(f)
	if home.active: home.defeated()
	elif story_run: story.defeated(f.role)

var veiled_ally: Node3D
var ally_colors: Dictionary = {}

func lini_hidden() -> bool:
	return hidden_now and is_instance_valid(veiled_ally)

func update_veil(t: float):
	if t > 0. and costume_index == Outfits.VEIL and home.active and not is_instance_valid(veiled_ally):
		if not is_instance_valid(story.lini) or not story.lini.visible: return
		veiled_ally = story.lini
		home.ally.steps.clear()
		home.ally.detail.hide_traces()
		ally_colors.clear()
		for mesh in veiled_ally.find_children("*","MeshInstance3D",true,false):
			var material = mesh.material_override
			if material is StandardMaterial3D: ally_colors[material] = material.albedo_color
	if not is_instance_valid(veiled_ally):
		ally_colors.clear()
		return
	for material: StandardMaterial3D in ally_colors:
		var original: Color = ally_colors[material]
		material.albedo_color = original.lerp(Color("#17191b"),t)
	veiled_ally.visible = t < 1.
	if t == 0.:
		veiled_ally = null
		ally_colors.clear()

func set_ink(t: float):
	update_veil(t)
	skin.fade(t)
	coat.cloth.set_shader_parameter("fade",t)
	camouflage = t
	for mat: StandardMaterial3D in coat_colors:
		var c: Color = coat_colors[mat]
		mat.albedo_color = c.lerp(Color("#17191b"), t)
	hero.visible = t < 1.0

func reveal():
	hidden_left = 0.0
	holding_camo = false
	idle_time = 0.0
	hidden_now = false
	if camouflage > 0.0: set_ink(0.0)
	hero.show()

func stealth(dir: Vector3, dt: float):
	cooldown_left = maxf(0.0, cooldown_left - dt)
	if dir != Vector3.ZERO or swing > 0.0:
		reveal()
		last_seen = hero.position
		return
	if hidden_now:
		hidden_left = maxf(0.0, hidden_left - dt)
		if hidden_left < 1e-06:
			reveal()
		return
	if not holding_camo: return
	idle_time += dt
	var t := smoothstep(0., CAMOUFLAGE_FADE, idle_time)
	if absf(t - camouflage) > 0.024 or (t == 1.0 and not hidden_now): set_ink(t)
	if t == 1.0 and not hidden_now:
		hidden_now = true
		rest = 0.
		hidden_left = maxf(HIDDEN_SECONDS,maxf(outfit_power(Outfits.DESERT),outfit_power(Outfits.VEIL)))
		cooldown_left = CAMOUFLAGE_COOLDOWN
		last_seen = hero.position
		for f in foes:
			if f.role == "king": continue
			if lini_hidden(): f.targeting_lini = false
			if f.windup: Cut.reset(f.body)
			f.windup = false
			if f.cut_time <= 0.: f.follow_up = false
			f.dash_prep = 0.
			f.delay = maxf(0.7, f.delay)

func activate_shield(cursor := Vector2.INF):
	if home.stage == "lesson":
		home.raise_barrier()
		return
	if home.intangible(): return
	if shield > 0: return
	if stored_shields == 0:
		message("Walk over a shield to buy it for 6 coins")
		return
	stored_shields -= 1
	shield = 4 if home.active else SHIELD_HITS
	boss_shield_hits = 0
	shield_left = 8. if home.active else SHIELD_SECONDS
	shield_used = false
	if armoury.shield_equipped == 1: shield_left += armoury.shield_power()
	if hard_mode and swing <= 0.0:
		facing = aim_direction(cursor)
		face(hero, facing, 1.0)
	update_shield_view()
	audio.play("parry")
	if home.active: message("Shared shield  ·  8 seconds")
	else: message("Front shield active • 7 seconds" if hard_mode else "Shield active • 7 seconds")

func clear_shield():
	shield = 0
	shield_left = 0.0
	update_shield_view()

func update_shield_view():
	var panel := hard_mode or home.active or armoury.shield_equipped >= 0
	guard_ring.visible = shield > 0 and not panel
	var direction := facing
	var partner := hero.position if home.active else Vector3.INF
	var origin := hero.position
	var lesson_width := 0.
	if home.active and shield > 0:
		var offset := story.lini.position - hero.position
		if home.intangible():
			# Keep the lesson shield between the pair and the soldier even
			# when the cursor moves or the hero turns to present his sword.
			direction = home.scenes.guard_normal()
			partner = Vector3.INF
			origin = home.scenes.panel_center
			lesson_width = home.scenes.panel_width
		elif not hard_mode:
			var threat = nearest_foe()
			if threat: direction = hero.position.direction_to(threat.body.position)
			if offset.length() <= 3. and offset.dot(direction) <= FrostShield.FRONT_OFFSET:
				partner = story.lini.position
		elif offset.length() <= 3.5 and offset.dot(direction) <= FrostShield.FRONT_OFFSET:
			partner = story.lini.position
	var split := armoury.shield_equipped == 4 and home.active and not home.intangible()
	if split: partner = Vector3.INF
	if armoury.shield_equipped == 4 and not hard_mode and not home.intangible():
		var threat = nearest_foe()
		if threat: direction = hero.position.direction_to(threat.body.position)
	var tint: Color = equipped_shield_color()
	frost_shield.tint(tint,armoury.shield_equipped)
	frost_shield.update_guard(origin,direction,shield > 0 and panel and hero.visible,partner,lesson_width)
	split_shield.tint(Color("#ffafc3"),4)
	if split and shield > 0 and is_instance_valid(story.lini):
		split_shield.update_guard(story.lini.position,partner_direction(),true)
	else: split_shield.hide()
	if shield > 0 and not home.intangible():
		for f in foes:
			if f.emerging > .56: continue
			var radius: float = BODY_RADIUS*f.body.scale.x
			if frost_shield.visible: frost_shield.fit_against(hero.position,f.body.position,radius)
			if split_shield.visible: split_shield.fit_against(story.lini.position,f.body.position,radius)

	frost_shield.glass_ink.set_shader_parameter("damage",0. if shield == 0 else 1. - shield / (4. if home.active else 3.))

func equipped_shield_color() -> Color:
	return Armoury.SHIELD_COLORS[armoury.shield_equipped] if armoury.shield_equipped >= 0 else Color("#8cddff")

func partner_direction() -> Vector3:
	var direction := facing
	var distance := INF
	for f in foes:
		if not f.targeting_lini: continue
		var delta: Vector3 = f.body.position - story.lini.position
		if delta.length_squared() < distance:
			distance = delta.length_squared()
			direction = delta.normalized()
	return direction

func shield_covers(source: Variant, companion := false) -> bool:
	if shield <= 0: return false
	if armoury.shield_equipped == 4 and source != null and not home.intangible():
		var centre: Vector3 = story.lini.position if companion else hero.position
		var direction: Vector3 = partner_direction() if companion else frost_shield.basis.z.normalized()
		return centre.direction_to(source).dot(direction) >= cos(deg_to_rad(armoury.shield_power()*.5))
	if home.active: return home.covers(source,companion)
	if not hard_mode: return true
	return source != null and frost_shield.blocks(hero.position, facing, source)

func receive_damage(value: float, from_king := false, source: Variant = null):
	if hidden_now or mode != "run": return
	if home.active and (home.ally.protection > 0. or home.ally.invulnerable > 0.): return
	if shield_covers(source):
		absorb_hit(source,from_king)
		return
	audio.play("hurt")
	lose_power(value, from_king)

func absorb_hit(source, from_king := false, attacker = null, damage := 0.):
	shield_used = true
	shield -= 1
	if attacker != null and not home.intangible():
		if not from_king:
			attacker.recoil += (attacker.body.position-hero.position).normalized() * (1.1 if attacker.tier < 2 else .65)
			attacker.hurt = .28
		if armoury.shield_equipped == 0 and attacker.kind == Fighter.HEALER:
			attacker.special_wait = maxf(attacker.special_wait,armoury.shield_power())
		if armoury.shield_equipped == 2:
			var reflected: float = damage * armoury.shield_power() * .01
			attacker.power -= reflected
			attacker.quiet = 3.
			if attacker.power <= 0.: reward(attacker)
	if shield == 0 and armoury.shield_equipped == 3 and not home.intangible():
		smoke_left = armoury.shield_power()
		last_seen = hero.position
	if from_king:
		boss_shield_hits += 1
		if boss_shield_hits >= 2: shield = 0
	shield_fx.impact(self,source,shield == 0)
	if shield == 0: clear_shield()
	elif home.active: update_shield_view()
	message("The king broke your shield" if from_king and shield == 0 else "Shield absorbed a hit")
	audio.play("parry")

func lose_power(value: float, from_king: bool):
	if home.active:
		if home.ally.invulnerable > 0. or home.ally.protection > 0.: return
		home.ally.rescue = 0.
		if value >= power:
			if home.tutorial() and home.stage != "first":
				power = 1.
				return
			if home.ally.last_prayer(): return
			home.fail()
			return
	power = maxf(0.0, power - value)
	rest = 3.0
	if power <= 0.0:
		if perfect_mode and not from_king and perfect.begin_revival(): return
		finish_run()

func wind_up(f, dt: float):
	var victim: Vector3 = story.lini.position if f.targeting_lini else hero.position
	var phase: float = -clampf(f.delay / f.windup_duration(),0.,1.)
	if f.fast() and not hidden_now:
		# Stay on the runner's heels, then commit the direction of the cut.
		var to_player: Vector3 = victim - f.body.position
		if phase < -.22: f.turn_toward(to_player, dt)
		if to_player.dot(-f.body.basis.z.normalized()) > 1.12:
			move_fighter(f.body, -f.body.basis.z.normalized() * minf(to_player.length() - 1.1, 5.25 * dt))
	if f.role != "king" and phase < -.42:
		f.turn_toward(victim - f.body.position,dt)
	pose_enemy_cut(f,phase)
	if f.delay > 0.: return
	f.windup = false
	f.landed = false
	f.auto_guard_attempt = f.first_strike and not f.targeting_lini
	if not f.targeting_lini: f.first_strike = false
	f.impact_pause = 0.
	f.cut_time = f.cut_duration()
	if f.role == "king":
		f.delay = 2.05
	else:
		f.delay = 1.42 + f.tier * .13

func enemy_cut(f, dt: float):
	var king: bool = f.role == "king"
	var blade: Node3D = f.weapon()
	var pause := minf(dt,f.impact_pause)
	f.impact_pause -= pause
	var remaining := dt - pause
	while remaining > .000001 and f.cut_time > 0.:
		var step := minf(remaining,1./240.)
		var previous := sword_tip(blade)
		var before: float = f.cut_phase()
		f.cut_time = maxf(0.,f.cut_time-step)
		var phase: float = f.cut_phase()
		pose_enemy_cut(f,phase)
		remaining -= step
		if king and before < .35 and phase >= .35:
			story.king_attack(f.body.position.distance_to(hero.position))
		if phase > Cut.ENEMY_END:
			if king: story.danger.hide()
			continue
		if phase < Cut.ENEMY_START: continue
		var tip := sword_tip(blade)
		effects.streak(blade,previous,tip,step,remaining)
		if f.landed or (hidden_now and not f.targeting_lini): continue
		if not hidden_now and try_clash(f): return
		var victim: Vector3 = story.lini.position if f.targeting_lini else hero.position
		var delta: Vector3 = victim - f.body.position
		if king and (delta.length() > Story.BOSS_RANGE or f.aim.dot(delta.normalized()) < cos(Story.BOSS_ARC*.5)): continue
		var contact := Geometry3D.get_closest_points_between_segments(
			blade.to_global(Vector3.UP*.20),tip,victim+Vector3.UP*.50,
			victim+Vector3.UP*(1.90+HEIGHT_GAIN))
		if contact[0].distance_to(contact[1]) > .38 + .075 * f.body.scale.x: continue
		f.landed = true
		if king: story.danger.hide()
		f.impact_pause = .05 if king else .024
		if f.targeting_lini:
			home.ally.damage(f.attack_damage(),f.body.position,f)
			return
		if home.active and (home.ally.protection > 0. or home.ally.invulnerable > 0.): return
		var damage: float = maximum*.76 if king else f.attack_damage()
		if shield_covers(f.body.position):
			absorb_hit(f.body.position,king,f,damage)
		elif king or not try_auto_guard(f,contact[0]):
			effects.mark(contact[0],delta.normalized())
			receive_damage(damage,king,f.body.position)
		return
	if f.cut_time <= 0.:
		f.lean = 0.
		f.bank = 0.
		f.gait_vector = Vector2.ZERO
		Cut.reset(f.body)
		pose(f.body,0.,0.,0.,0.)
		if f.kind == Fighter.TWIN:
			f.follow_up = not f.follow_up and not hidden_now and f.hurt <= 0.
			if f.follow_up:
				f.windup = true
				f.delay = f.windup_duration()
				f.windup_step = 0.
				f.windup_side = 0.
				audio.play("ready", 1.3)

func try_auto_guard(f, at: Vector3) -> bool:
	if shield > 0 or shield_debt > 0 or armoury.shield_equipped != 5 or home.intangible(): return false
	if not f.auto_guard_attempt or f.kind not in armoury.shield_targets: return false
	f.auto_guard_attempt = false
	shield_partial += 1
	if shield_partial == 3:
		shield_partial = 0
		if stored_shields > 0: stored_shields -= 1
		else: shield_debt = 1
	f.hurt = armoury.shield_power()
	shield_fx.automatic_block(at,hero.position.direction_to(f.body.position))
	audio.play("parry")
	message("Automatic block · %d/3" % shield_partial if shield_debt == 0 else "Shield owed · 1")
	return true

func approach_direction(f, direction: Vector3) -> Vector3:
	# Give a nearby fighter ahead room before the solid body collision.
	var side := direction.cross(Vector3.UP)
	var dodge := 0.
	for other in foes:
		if other == f: continue
		var offset: Vector3 = other.body.position - f.body.position
		var clearance: float = BODY_RADIUS * (f.body.scale.x + other.body.scale.x) + .15
		if offset.length_squared() > pow(clearance + .85, 2): continue
		var ahead := offset.dot(direction)
		if ahead <= 0.: continue
		var lateral := offset.dot(side)
		if absf(lateral) >= clearance: continue
		var away := -signf(lateral) if absf(lateral) > .02 else (1. if f.step > PI else -1.)
		dodge += away * (1. - smoothstep(clearance, clearance + .85, ahead)) * (1. - smoothstep(.0, clearance, absf(lateral)))
	return (direction + side * clampf(dodge, -1.4, 1.4)).normalized()

func footwork(f, delta: Vector3, gap: float, pace: float, dt: float):
	for tower in home.towers:
		if tower.visible: delta = tower.steer(f.body.position,delta,BODY_RADIUS*f.body.scale.x)
	if f.chilled > 0.: pace *= 1. - armoury.power_value() / 100.
	var king: bool = f.role == "king"
	var accel: float = 5.8 if king else [15., 12., 9.][f.tier]
	if f.fast(): accel = 32.
	var heading := delta.normalized()
	f.turn_toward(heading, dt)
	var forward: Vector3 = -f.body.basis.z.normalized()
	var steer := heading
	if not king and pace > 0. and delta.length() > gap:
		steer = approach_direction(f, heading)
	# Leave enough distance to brake. A sharp turn costs forward speed.
	var room := maxf(0., delta.length() - gap)
	var speed := minf(pace, sqrt(2. * accel * room)) * clampf(forward.dot(steer), 0., 1.)
	var before: Vector3 = f.body.position
	f.velocity = f.velocity.move_toward(steer * speed, accel * dt)
	move_fighter(f.body, f.velocity * dt)
	var travel: Vector3 = f.body.position - before
	# Discard blocked velocity so a wall or another fighter can't store momentum.
	f.velocity = travel / maxf(.00001, dt)
	var distance := travel.length()
	if king: story.king_step(distance, hero.position.distance_to(f.body.position))
	var step_length: float = Story.KING_STRIDE if king else .96 * f.body.scale.x
	if f.fast(): step_length = 1.26
	f.gait_phase += PI * distance / step_length
	var lateral: float = f.velocity.dot(f.body.basis.x.normalized())
	var local_pace := Vector2(lateral, f.velocity.dot(forward)) / (2.18 if king else 2.72)
	f.gait_vector = f.gait_vector.move_toward(local_pace.limit_length(), dt * 9.)
	var step: Vector2 = f.gait_vector * sin(f.gait_phase) * (.55 if king else .84)
	var flinch: float = sin(PI * f.hurt / .2) * (.035 if king else .16)
	f.lean = lerpf(f.lean, -.075 * f.gait_vector.y + flinch, 1. - exp(-18. * dt))
	f.bank = lerpf(f.bank, -.06 * lateral, 1. - exp(-12. * dt))
	pose(f.body, step.y, 0., f.lean, f.bank, step.x)
	f.windup_step = step.y
	f.windup_side = step.x

func react_to_impact(f, dt: float):
	f.hurt = maxf(0., f.hurt - dt)
	if f.recoil.is_zero_approx(): return
	var impulse: Vector3 = f.recoil * (1. - exp(-24. * dt))
	f.recoil -= impulse
	move_fighter(f.body, impulse)
	if f.role == "king" and story.danger.visible:
		story.danger.position = f.body.position + Vector3.UP * .035

func enemy_turn(f, dt: float):
	if home.active:
		f.redirect = maxf(0.,f.redirect - dt)
		if f.emerging > 0.:
			# Dashing onto the warning moves the crack to clear ground and
			# restarts the warning. Once above ground the body blocks movement.
			if f.emerging > .56 and not body_fits(f.body,f.body.position):
				home.move_crack(f)
				return
			f.rise(dt)
			return
		if home.stage == "first":
			f.targeting_lini = false
		elif home.intangible(): return
		else: home.choose_target(f)
	f.chilled = maxf(0., f.chilled-dt)
	if f.role == "king":
		king_turn(f, dt)
		return
	if f.role == "guard" and not story.guards_awake: return
	f.special_wait = maxf(0., f.special_wait - dt)
	f.healing = maxf(0., f.healing - dt)
	react_to_impact(f, dt)
	if f.cut_time > 0.:
		enemy_cut(f,dt)
		return
	f.recover(dt)
	f.delay -= dt
	if f.windup:
		wind_up(f,dt)
		return
	var target := hero.position
	if f.targeting_lini:
		target = story.lini.position
		if f.kind == Fighter.SCOUT: f.flank_left = 0.
	elif hidden_now or (smoke_left > 0. and f.body.position.distance_to(hero.position) < 5.):
		var a: float = f.step + timer * .32
		target = last_seen + Vector3(cos(a), 0, sin(a)) * (3.5 + f.tier)
	else:
		if f.kind == Fighter.KNIGHT and f.hurt <= 0. and encounters.knight_dash(self, f, dt): return
		if f.kind == Fighter.HEALER and f.special_wait <= 0. and f.hurt <= 0.: encounters.heal(self, f)
		target = encounters.target(self, f, dt)
		if story_run and f.fast() and story.mansion.visible:
			target = story.king_waypoint(f.body.position, target, BODY_RADIUS * f.body.scale.x + .44)
	var delta: Vector3 = target - f.body.position
	var victim: Vector3 = story.lini.position if f.targeting_lini else hero.position
	var ready: bool = ((not hidden_now or f.targeting_lini) and (smoke_left <= 0. or f.targeting_lini or f.body.position.distance_to(hero.position) >= 5.) and f.flank_left <= 0. and f.delay <= 0. and f.hurt <= 0.
		and victim.distance_to(f.body.position) < 1.85 and encounters.available_attack(self, f))
	var pace: float = 1.1 if hidden_now and not f.targeting_lini else Fighter.PACE[f.kind]
	var gap := 1.35
	if home.stage == "first": pace = 2.4
	if f.fast() and not hidden_now:
		gap = .1 if f.flank_left > 0. else 1.1
		if home.stage != "first": pace = maxf(pace,run_speed()+.55)
	if ready and f.fast():
		delta = victim - f.body.position
		# A running slash does not require the pursuer to come to a full stop.
		f.velocity = Vector3.ZERO
	footwork(f, delta, gap, 0. if ready or f.hurt > 0. else pace, dt)
	if ready and f.velocity.length_squared() < .04 and -f.body.basis.z.normalized().dot(delta.normalized()) > .96:
		f.velocity = Vector3.ZERO
		f.windup = true
		f.delay = f.windup_duration()
		audio.play("ready", 0.84 + f.tier * 0.11)

func king_turn(f, dt: float):
	react_to_impact(f, dt)
	f.delay -= dt
	if f.cut_time > 0.0:
		enemy_cut(f,dt)
		return
	if f.windup:
		f.recover(dt)
		wind_up(f,dt)
		return
	var target := last_seen if hidden_now else hero.position
	var doorstep := story.local(Story.DOOR - Vector2(0., 3.))
	var returning := story_run and hero.position.distance_squared_to(doorstep) > Story.KING_PURSUIT_LIMIT ** 2
	if returning: target = doorstep
	var waypoint := story.king_waypoint(f.body.position, target, BODY_RADIUS * float(f.body.scale.x) + .44) if story_run else target
	var delta: Vector3 = waypoint - f.body.position
	var direct := waypoint.is_equal_approx(target)
	var ready: bool = direct and not returning and not hidden_now and f.delay <= 0. and delta.length() < 3.25
	var pace := 0. if ready or f.delay > 1.0 else 2.18
	footwork(f, delta, 2.45 if direct else .05, pace, dt)
	var walking_home: bool = returning and f.velocity.dot(delta) > 0.
	f.recover(dt, 1.2 if walking_home else 1.0)
	if ready and f.velocity.length_squared() < .04 and -f.body.basis.z.normalized().dot(delta.normalized()) > .995:
		f.velocity = Vector3.ZERO
		f.aim = -f.body.basis.z.normalized()
		f.windup = true
		f.delay = f.windup_duration()
		story.danger.position = f.body.position + Vector3.UP * .035
		story.danger.rotation.y = f.body.rotation.y
		story.danger.show()
		audio.play("ready", .64)

func shield_world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * GRID - 4.9, 0, cell.y * GRID + 4.1)

func shield_available(cell: Vector2i) -> bool:
	if cell.x % 2 != 0 or cell.y % 2 != 0 or exhausted.has(cell): return false
	var at := story.route(shield_world(cell))
	if at.distance_squared_to(knives.stall_route()) < 64.0: return false
	return not story_run or not story.mansion_blocked(at, 1.0)

func hero_cell() -> Vector2i:
	# Use a half-open range so an exact boundary cannot alternate between two cells.
	return Vector2i(floori(hero.position.x / GRID + .5), floori(hero.position.z / GRID + .5))

func update_shops():
	pistol.place_stall()
	knives.place_stall()
	var here := map_origin + hero_cell()
	var index:= 0
	for y in range(-1, 2):
		for x in range(-1, 2):
			var cell:= here + Vector2i(x, y)
			cells[index] = cell
			var pickup:= shops[index]
			pickup.position = shield_world(cell) - story.origin()
			pickup.rotation.y = (0. if home.active else PI) + .45
			pickup.visible = shield_available(cell)
			index += 1

func check_shields():
	var cell_under:= Vector2i(2147483647, 0)
	for i in shops.size():
		var pickup:= shops[i]
		if not pickup.visible or hero.position.distance_squared_to(pickup.position) > 0.76: continue
		cell_under = cells[i]
		if last_shop == cell_under: break
		if coins < 6: message("Shield costs 6 coins")
		else:
			coins -= 6
			if shield_debt > 0: shield_debt = 0
			else: stored_shields += 1
			exhausted[cell_under] = timer + 40.0
			pickup.hide()
			audio.play("found")
			message("Shield collected • %d stored" % stored_shields)
		break
	last_shop = cell_under

func finish_run(won := false):
	if mode == "over": return
	if home.active and not won:
		# Ending a run is final. Closing the app mid-run still keeps the
		# bought flag, and automatic revival never goes through this path.
		if not checkpoint.is_empty():
			var previous := checkpoint
			checkpoint = {}
			if not save_stats():
				checkpoint = previous
				mode = "pause"
				ui.page("LEVEL II", "Could not end run", "Your checkpoint is still saved.", [["Retry", finish_run, true]])
				return
		title_screen()
		return
	story.draining = false
	story.fire.stop()
	story.danger.hide()
	mode = "over"
	if score > best and not story_run:
		best = score
	bank_run()
	var result := "%d kills     %d score     %d coins saved" % [kills, score, coins]
	if won: result = "You and Lini left the palace together.\n\n" + result
	elif story_run and story.king != null and power <= 0: result = "The Demon King ended your run.\n\n" + result
	elif not story_run: result += "\nPersonal best   %d" % best
	var label := "FACE THE TRUTH" if story_run else "PRACTICE"
	label += "  ·  PERFECT" if perfect_mode else ("  ·  HARD" if hard_mode else "  ·  SIMPLE")
	ui.page(label, "Home together" if won else "Run over", result, [["Play again", begin.bind(story_run, hard_mode, perfect_mode), true], ["Title screen", title_screen]])
	hud.queue_redraw()

func dash(dir:Vector3):
	if mode!="run" or dash_cooldown>0. or home.intangible(): return
	reveal()
	dash_direction=dir.normalized() if not dir.is_zero_approx() else facing
	dash_left=DASH_TIME
	dash_cooldown = DASH_COOLDOWN - outfit_power(Outfits.SUIT)
	if armoury.equipped == Armoury.DUSK and not pistol.equipped:
		dash_cooldown -= armoury.power_value()

func recenter_world():
	var shift := hero_cell()
	var here := map_origin + shift
	if here == active_cell: return
	active_cell = here
	# Stream nearby scenery without touching camera/actor interpolation.
	# Only change coordinate systems when the simulation needs a new origin.
	var rebase := maxi(absi(shift.x),absi(shift.y)) >= REBASE_CELLS
	if rebase:
		var offset:= Vector3(shift.x * GRID, 0, shift.y * GRID)
		map_origin += shift
		hero.position -= offset
		camera_at -= offset
		camera.position -= offset
		if frost_shield.visible: frost_shield.position -= offset
		if split_shield.visible: split_shield.position -= offset
		last_seen -= offset
		for f in foes: f.body.position -= offset
		pistol.rebase(offset)
		knives.rebase(offset)
		effects.shift(offset)
		shield_fx.shift(offset)
		if home.active: home.shift(offset)
		if perfect_mode or home.active: perfect.rebase()
		if story_run:
			story.danger.position -= offset
			if story.fire.visible: story.fire.position -= offset
			story.refresh_geometry(true)
	bushes.populate(self,true)
	update_shops()
	if rebase: street.reset_physics_interpolation()

func tick_run(dir: Vector3, dt: float):
	# Rebase the previous pose before advancing, so interpolation keeps this step's motion.
	recenter_world()
	if home.active:
		home.tick(dt)
		if mode != "run": return
		if home.stage in ["counter","lesson"]: dir *= .65
	shield_fx.tick(dt)
	smoke_left = maxf(0.,smoke_left-dt)
	if shield > 0:
		shield_left -= dt
		if shield_left <= 1e-09:
			if armoury.shield_equipped == 1 and not shield_used and not home.intangible(): stored_shields += 1
			clear_shield()
	timer += dt
	notice_time -= dt
	effects.tick(dt)
	dash_cooldown=maxf(0.,dash_cooldown-dt)
	var burst:=minf(dash_left,dt)
	dash_left-=burst
	var before:=hero.position
	if burst>0.: move_fighter(hero,dash_direction*19.*burst)
	var pace := run_speed()
	move_fighter(hero,dir*pace*(dt-burst))
	var speed:Vector3=(hero.position-before)/maxf(dt,.00001)
	encounters.movement = encounters.movement.lerp(speed.limit_length(pace), 1. - exp(-12. * dt))
	for key in exhausted.keys():
		if exhausted[key] <= timer:
			exhausted.erase(key)
			update_shops()
	if swing <= 0.0:
		if hard_mode:
			facing = aim_direction()
			# Aim stays exact. Let the feet catch up to fast cursor flicks so
			# a click can start from the stance the player actually sees.
			if pistol.equipped: face(hero, facing, 1.)
			else: hero.rotation.y = rotate_toward(hero.rotation.y,atan2(-facing.x,-facing.z),dt*12.)
		elif Input.is_physical_key_pressed(KEY_W) and not Input.is_physical_key_pressed(KEY_S):
			if home.active:
				facing = -story.forward
				face(hero, facing, dt)
			elif story_run and not story.inside and story.guards_left == 0:
				facing = story.forward
				face(hero, facing, dt)
			else:
				facing = -hero.basis.z
		elif dir != Vector3.ZERO:
			facing = dir
			face(hero, facing, dt)
	var ground_speed := minf(speed.length(), pace)
	advance_gait(speed,dt)
	stealth(dir, dt)
	var step := sin(stride) * walk_vector
	cut.step = step
	pose(hero, step.y, 0., 0., 0., step.x)
	advance_cut(dt)
	if swing <= 0.:
		swing_arms()
	else:
		hero.get_node("Body/OffArm").rotation.y = 0.
		hero.get_node("Body/OffArm").rotation.z = 0.
		free_hand.position.y = -arm_length()
	var attack := sin(PI*clampf(swing/cut.duration,0.,1.)) if swing > 0. else 0.
	pose_legs(attack)
	if swing <= 0. and not pistol.equipped:
		Cut.idle_guard(pistol.sword,hero,self,dt)
		Cut.clear_walls(pistol.sword,hero,self)
	if home.active and mode == "run": home.ally.detail.update(hero,home.ally.steps,dt)
	update_shield_view()
	if mode != "run": return
	if home.stage in ["travel","defend"]:
		home.tick_towers(dt)
		if mode != "run": return
	var brush := bushes.brush_at(hero.position, timer)
	coat.update_motion(speed, timer, dt, brush)
	pistol.tick(dt)
	if mode != "run": return
	knives.tick(dt)
	if mode != "run": return
	if home.stage in ["counter","lesson"]:
		story.walk_to(story.lini,hero.position + story.forward*1.28 + story.right*1.13,dt)
		if home.stage == "counter": home.scenes.counter(home.elapsed,dt)
		else: home.scenes.guard_stance(dt)
		return
	if home.active: story.refresh_geometry()
	elif story_run: story.tick(dt, dir)
	if mode != "run": return
	if not home.active and perfect_mode and story.inside and not story.king_released:
		perfect.tick(story.route(hero.position + story.origin()))
	var waves_allowed := not story_run or (story.inside and not story.king_released)
	if home.active: waves_allowed = home.stage == "travel"
	if waves_allowed: encounters.tick(self, dt)
	rest = maxf(0.0, rest - dt)
	if rest <= 0.0:
		var recovery_rate := lerpf(6.0, 4.8, ground_speed / pace)
		power = minf(maximum, power + recovery_rate * UNIT * dt)
	for f in foes:
		enemy_turn(f, dt)
		if mode != "run": return
		if f.emerging > 0.: continue
		var attacking: bool = f.windup or f.cut_time > 0.
		if not attacking or (f.kind == Fighter.TWIN and f.follow_up):
			var main: Node3D = f.body.get_node("Body/SwordArm/Sword")
			if f.role != "king" and not attacking: Cut.idle_guard(main,f.body,self,dt)
			Cut.clear_walls(main,f.body,self)
		if f.kind == Fighter.TWIN and (not attacking or not f.follow_up):
			var second: Node3D = f.body.get_node("Body/OffArm/Sword")
			if not attacking: Cut.idle_guard(second,f.body,self,dt,true)
			Cut.clear_walls(second,f.body,self)
	check_shields()
	pistol.check_purchase()
	knives.check_purchase()

func _physics_process(dt):
	var scene_start: Vector3 = hero.position
	if mode == "run":
		if not in_test and not play_counter.attempted: play_counter.record()
		tick_run(move_input(), dt)
	elif mode == "reviving": perfect.tick_revival(dt)
	elif mode == "ascension": story.tick_ascension(dt)
	elif mode == "ending": story.tick_ending(dt)
	elif mode == "home_scene": home.scene_tick(dt)
	if mode in ["home_scene","ending","ascension"]:
		advance_gait((hero.position-scene_start)/maxf(dt,.00001),dt)
		if mode == "ending" and not walk_vector.is_zero_approx(): swing_arms()
		pose_legs(0.)
	if mode in ["run", "ending"]: camera_view(dt)

func _process(dt):
	if mode == "title":
		clock += dt
		camera_view(dt)
		update_outfit_controls(get_local_mouse_position(), dt)
		pose(hero, 0.0, sin(clock * 1.8) * 0.09, 0.0, 0.0)
		walk_vector = Vector2.ZERO
		free_hand.position.y = -arm_length()
		hero.get_node("Body/OffArm").rotation = Vector3.ZERO
		pose_legs(0.)
		coat.update_motion(Vector3.ZERO, clock, dt)
	update_sleeve_joints()
	hud.queue_redraw()

func resume_run():
	ui.close_popup()
	mode = "run"

func show_map():
	if home.active and home.stage != "travel": return
	if perfect_mode: return
	if map_looks >= 2:
		message("Your map has no looks left", 1.8)
		return
	map_looks += 1
	mode = "map"
	var map := RunMap.new()
	map.game = self
	ui.popup = map
	ui.stretch(map, ui)

func _input(event):
	if not is_node_ready() or mode == "reviving": return
	if mode == "title" and is_instance_valid(redeem_panel) and redeem_panel.visible and event is InputEventKey:
		if event.pressed and event.keycode == KEY_ESCAPE:
			redeem_panel.dismiss()
			get_viewport().set_input_as_handled()
		return
	# Let the button receive the click without also attacking or raising a shield.
	if event is InputEventMouseButton and sound_button.get_global_rect().has_point(event.position): return
	if home.stage in ["counter","lesson"] and mode in ["home_scene","run"]:
		var shield_press: bool = (
			(event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT)
			or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER])
		)
		if shield_press:
			if home.stage == "lesson": activate_shield()
			elif home.elapsed >= home.COUNTER_END - .6: home.shield_queued = true
			return
	if event is InputEventKey and event.keycode == KEY_G:
		if mode == "run" and not event.echo:
			if not event.pressed:
				reveal()
			elif cooldown_left <= 0.0 and move_input() == Vector3.ZERO and swing <= 0.0:
				holding_camo = true
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if mode == "store":
				title_screen()
				get_viewport().set_input_as_handled()
			elif mode == "run":
				reveal()
				mode = "pause"
				ui.page("ENGRAVED HOURS", "Paused", "Power returns after a few seconds without taking damage.", [["Resume", resume_run, true], ["End run", finish_run]])
			elif mode in ["pause", "map"]: resume_run()
		elif event.keycode == KEY_M:
			if mode == "run": show_map()
			elif mode == "map": resume_run()
		elif event.keycode == KEY_P and mode == "run": pistol.equip( not pistol.equipped)
		elif event.keycode == KEY_F: pistol.fire()
		elif event.keycode == KEY_Q: knives.throw_knife()
		elif event.keycode == KEY_SPACE: dash(move_input())
		elif event.keycode == KEY_ENTER and mode == "title" and get_viewport().gui_get_focus_owner() == null:
			begin(true)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and mode == "run":
		var cursor: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if pistol.equipped: pistol.fire(cursor)
				else: strike(cursor)
			MOUSE_BUTTON_RIGHT:
				activate_shield(cursor)
			MOUSE_BUTTON_WHEEL_UP: zoom = maxf(2.85, zoom * 0.87)
			MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(PALACE_PANORAMA if story_run and story.king != null else 9.0, zoom / 0.87)

func run_tests(args: PackedStringArray):
	var runner = load("res://tests/survival_check.gd").new()
	add_child(runner)
	await runner.run(self, args)

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "run": reveal()
