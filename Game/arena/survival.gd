extends "res://world_view.gd"

const Fighter = preload("res://arena/fighter.gd")
const Overlay = preload("res://arena/hud.gd")
const Story = preload("res://arena/palace_story.gd")
const RunMap = preload("res://arena/run_map.gd")
const VITALS = [24, 48, 96]
const TINT = [Color("#bc6959"), Color("#cf8557"), Color("#dfb174")]
const PITCH = Vector3(7.8, 6.7, 15.5)
const GRID = 13.0
var hud:= Overlay.new()
var pistol:= preload("res://arena/sidearm.gd").new()
var foes: Array = []
var shops: Array[Node3D] = []
var cells: Array[Vector2i] = []
var exhausted: Dictionary = {}
var map_origin:= Vector2i.ZERO
var last_shop:= Vector2i(2147483647, 0)
var score:= 0
var coins:= 0
var kills:= 0
var maximum:= 100
var power:= 100.0
var rest:= 0.0
const SHIELD_HITS:= 3
const SHIELD_SECONDS:= 7.0
const BODY_RADIUS:= 0.48
const HIDDEN_SECONDS:= 3.0
var stored_shields:= 0
var shield:= 0
var shield_left:= 0.0
var timer:= 0.0
var spawn_in:= 1.0
var wave:= 0
const Cut=preload("res://arena/sword_cut.gd")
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
const CAMOUFLAGE_COOLDOWN:= 45.0
var cooldown_left:= 0.0
var holding_camo:= false
var camouflage:= 0.0
var last_seen:= Vector3.ZERO
var coat_colors: Dictionary = {}
var floor_mesh:= MeshInstance3D.new()
var guard_ring: MeshInstance3D
var best:= 0
var run_rng:= RandomNumberGenerator.new()
var in_test:= false
var story := Story.new()
var story_run := false
var map_seen := false
var boss_shield_hits := 0

func _ready():
	var args:= OS.get_cmdline_user_args()
	in_test = args.has("--arena-test") or args.has("--arena-preview") or args.has("--benchmark")
	if not in_test:
		var cfg:= ConfigFile.new()
		if cfg.load("user://engraved-hours.cfg") == OK: best = cfg.get_value("run", "best", 0)
	setup_window()
	setup_scene()
	get_window().title = "Engraved Hours"
	get_window().close_requested.connect(get_tree().quit)
	engraving.shader = preload("res://arena/ink.gdshader")
	engraving.set_shader_parameter("atlas", preload("res://art/type.png"))
	resize_world()
	add_child(audio)
	add_child(ui)
	add_child(hud)
	hud.game = self
	title_screen()
	if in_test: call_deferred("run_tests", args)

func setup_cast():
	var ground:= PlaneMesh.new()
	ground.size = Vector2(100, 100)
	floor_mesh.mesh = ground
	var slate:= ShaderMaterial.new()
	slate.shader = preload("res://arena/slate.gdshader")
	floor_mesh.material_override = slate
	street.add_child(floor_mesh)
	hero = street.person(Color("#c9c7bd"), true, true)
	var body:= hero.get_node("Body")

	street.part(body, "cylinder", Vector3(0, 2.17, 0), Vector3(1.31, 0.038, 1.06), Color("#f4e7ce"), Vector3(0, 0, - 0.07))
	street.part(body, "box", Vector3(0.1, 1.97, - 0.215), Vector3(0.095, 0.027, 0.045), Color("#fce3ad"))
	for leg_name in ["LegL", "LegR"]:
		var leg:= body.get_node(NodePath(leg_name))
		for y in [ - 0.29, - 0.49, - 0.61]:
			street.part(leg, "cylinder", Vector3(0, y, 0), Vector3(0.255, 0.045, 0.255), Color("#948f81"))
	for m: MeshInstance3D in hero.find_children("*", "MeshInstance3D", true, false):
		var mat: StandardMaterial3D = m.material_override
		coat_colors[mat] = mat.albedo_color
	body.add_child(coat)
	street.add_child(effects)
	street.add_child(pistol)
	pistol.setup(self)
	guard_ring = ring_mesh(0.76, 0.81, TAU, Color("#76e3ba"))
	hero.add_child(guard_ring)
	guard_ring.position.y = 0.05
	guard_ring.hide()
	for i in 9:
		var pickup:= Node3D.new()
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

func title_screen():
	effects.clear()
	pistol.reset()
	mode = "title"
	camera_at = Vector3( - 0.65, 1.18, 0.2)
	hero.position = Vector3.ZERO
	reveal()
	hero.rotation.y = 2.6
	zoom = 3.65
	for pickup in shops: pickup.hide()
	guard_ring.hide()
	Cut.reset(hero)
	clean_foes()
	story_run = false
	story.reset(false)
	ui.clear_screen()
	ui.layer = Control.new()
	ui.stretch(ui.layer, ui)
	var panel:= Control.new()
	ui.anchored(panel, ui.layer, 0, 0, 0.66, 1, 0, 0, 0, 0)
	ui.gradient(panel, Color("#040608"), Color("#04060800"), true)
	var stack:= VBoxContainer.new()
	stack.add_theme_constant_override("separation", 15)
	ui.anchored(stack, ui.layer, 0, 0.5, 0, 0.5, 64, -230, 550, 250)
	stack.add_child(ui.text("Engraved Hours", 80, ui.PALE, ui.serif))
	stack.add_child(ui.text("Find Lini at the palace, or see how long you can survive.", 20, ui.MUTE, ui.normal, true))
	var buttons:= ui.vbox(stack, 8)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ui.button(buttons, "Face the Truth     →", begin.bind(true), true)
	ui.button(buttons, "Practice", begin)
	ui.button(buttons, "Quit", func(): get_tree().quit())
	camera_view(1.0, true)
	hud.queue_redraw()

func clean_foes():
	for f in foes: f.body.queue_free()
	foes.clear()

func begin(with_story := false):
	dash_left=0.
	dash_cooldown=0.
	effects.clear()
	coat.drift=Vector2.ZERO
	coat.velocity=Vector2.ZERO
	pistol.reset()
	ui.clear_screen()
	clean_foes()
	mode = "run"
	story_run = with_story
	map_seen = false
	boss_shield_hits = 0
	score = 0
	kills = 0
	coins = 0
	maximum = 100
	power = maximum
	shield = 0
	shield_left = 0.0
	stored_shields = 0
	cooldown_left = 0.0
	rest = 0
	wave = 0
	timer = 0.0
	spawn_in = 0.7
	swing = 0.0
	hit_pause = 0.0
	zoom = 5.75
	map_origin = Vector2i.ZERO
	exhausted.clear()
	hero.position = Vector3.ZERO
	last_seen = hero.position
	last_shop = Vector2i(2147483647, 0)
	facing = Vector3.FORWARD
	guard_ring.hide()
	Cut.reset(hero)
	reveal()
	face(hero, story.forward if story_run else facing, 1.0)
	if story_run: facing = story.forward
	story.reset(story_run)
	update_shops()
	if story_run: message("", 0.0)
	else: message("Left-click to swing your sword.", 3.2)
	camera_view(1.0, true)

func message(value: String, duration:= 1.3):
	notice = value
	notice_time = duration

func screen_pos(p: Vector3) -> Vector2:
	return camera.unproject_position(p) / Vector2(surface.size) * size

func camera_view(dt: float, snap:= false):
	var focus:= hero.position + Vector3.UP * 1.14
	if mode == "title": focus = hero.position + Vector3(-1.26, 1.15, 0.48)
	var k:= 1.0 - exp( - dt * 10.0)
	camera_at = focus if snap else camera_at.lerp(focus, k)
	var target_zoom := zoom
	if story_run:
		var at := story.route(hero.position + story.origin())
		if not story.inside and at.distance_to(Story.GATE) < 14.0: target_zoom = maxf(zoom, 8.6)
		elif is_instance_valid(story.lini) or (story.king != null and hero.position.distance_to(story.king.body.position) < 9.0): target_zoom = maxf(zoom, 9.2)
		elif at.distance_to(Story.DOOR) < 14.0: target_zoom = maxf(zoom, 8.6)
	camera.size = target_zoom if snap else lerpf(camera.size, target_zoom, k)
	camera.position = camera_at + PITCH
	camera.look_at(camera_at, Vector3.UP)
	engraving.set_shader_parameter("cell", clampf(56.0 / camera.size, 6.0, 19.0))

func add_foe(tier: int, p: Vector3, scale_override := 0.0):
	var actor:= street.person(TINT[tier], tier == 2, true)
	actor.scale = Vector3.ONE * (scale_override if scale_override > 0.0 else [0.79, 0.94, 1.12][tier])
	if tier > 0:
		street.part(actor.get_node("Body"), "box", Vector3(0, 1.52, - 0.26), Vector3(0.44, 0.45, 0.05), TINT[tier].lightened(0.22))
	var outward: Vector3 = (p - hero.position).normalized()
	if outward.is_zero_approx(): outward = Vector3.RIGHT
	while not body_fits(actor, p):
		p += outward * 2.3
	actor.position = p
	var f:= Fighter.new(actor, tier, VITALS[tier])
	f.delay = run_rng.randf_range(0.7, 1.2)
	f.step = run_rng.randf() * TAU
	foes.append(f)
	return f

func body_fits(actor: Node3D, p: Vector3) -> bool:
	for i in range(-1, foes.size()):
		var other: Node3D = hero if i < 0 else foes[i].body
		var radius:= BODY_RADIUS * (actor.scale.x + other.scale.x)
		if p.distance_squared_to(other.position) < radius * radius: return false
	return true


func move_fighter(actor: Node3D, motion: Vector3):
	for attempt in 4:
		var length_sq:= motion.length_squared()
		if length_sq < 1e-12: return
		var first:= 1.0
		var normal:= Vector3.ZERO
		for i in range(-1, foes.size()):
			var other: Node3D = hero if i < 0 else foes[i].body
			if other == actor: continue
			var offset:= actor.position - other.position
			var approach:= offset.dot(motion)
			if approach >= 0.0: continue
			var radius:= BODY_RADIUS * (actor.scale.x + other.scale.x)
			var gap:= offset.length_squared() - radius * radius
			var discriminant:= approach * approach - length_sq * gap
			if discriminant <= 0.0: continue
			var contact:= maxf(0.0, gap / ( - approach + sqrt(discriminant)))
			if contact < first:
				first = contact
				normal = (offset + motion * first).normalized()
		var next := actor.position + motion * first
		if story_run: next = story.limit_motion(actor.position, next, BODY_RADIUS * actor.scale.x + .44)
		actor.position = next
		if first == 1.0: return
		motion = (motion * (1.0 - first)).slide(normal)

func spawn_wave():
	var budget:= clampi(1 + int(kills / 4) + int(timer / 65.0), 1, 9)
	if power < maximum * 0.36: budget = maxi(1, budget - 2)
	var angle:= run_rng.randf() * TAU
	for i in 3:
		if budget <= 0 or foes.size() >= 8: break
		var tier:= 0
		if wave % 2 == 1:
			tier = 2 if budget >= 4 else (1 if budget >= 2 else 0)
		elif budget >= 5: tier = 1
		var cost: int = 1 << tier
		var a: float = angle + i * 0.74
		var spawn := hero.position + Vector3(cos(a), 0, sin(a)) * run_rng.randf_range(7.0, 9.0)
		if story_run: spawn = story.limit_motion(hero.position, spawn, 1.1)
		add_foe(tier, spawn)
		budget -= cost
	wave += 1

func nearest_foe():
	var nearest = null
	var distance:= INF
	for f in foes:
		var d:= hero.position.distance_squared_to(f.body.position)
		if d < distance:
			nearest = f
			distance = d
	return nearest

func strike():
	if mode != "run" or swing > 0.0: return
	reveal()
	last_seen = hero.position
	swing=Cut.DURATION
	cut_landed=false
	hit_pause=0.
	var target=nearest_foe()
	if target!=null and hero.position.distance_to(target.body.position)<3.:
		facing=hero.position.direction_to(target.body.position)
		face(hero,facing,1.)

func advance_cut(dt:float):
	if swing<=0.: return
	if pistol.equipped:
		swing=0.
		Cut.reset(hero)
		return
	var paused:=minf(dt,hit_pause)
	hit_pause-=paused
	var remaining:=dt-paused
	# Substeps keep the fast-moving tip from jumping over a thin target.
	while remaining>.000001 and swing>0.:
		var step:=minf(remaining,1./240.)
		swing=maxf(0.,swing-step)
		var phase:=1.-swing/Cut.DURATION
		var previous_tip:=pistol.sword.to_global(Vector3.UP*1.83)
		Cut.apply_pose(hero,phase)
		if phase>=Cut.CUT_START and phase<=Cut.CUT_END: effects.streak(previous_tip,pistol.sword.to_global(Vector3.UP*1.83))
		if not cut_landed and phase>=Cut.CUT_START and phase<=Cut.CUT_END:
			cut_landed=blade_contact()
			if cut_landed:
				hit_pause=.033
				return
		remaining-=step
	if paused>=dt: Cut.apply_pose(hero,1.-swing/Cut.DURATION)
	if swing<=0.: Cut.reset(hero)

func blade_contact()->bool:
	var blade:Node3D=pistol.sword
	var base:=blade.to_global(Vector3.UP*.20)
	var tip:=blade.to_global(Vector3.UP*1.83)
	var first=null
	var nearest:=INF
	var hit_spot:=Vector3.ZERO
	for f in foes:
		var foot:Vector3=f.body.position
		var scale_y:float=f.body.scale.y
		var contact:=Geometry3D.get_closest_points_between_segments(base,tip,foot+Vector3.UP*.50*scale_y,foot+Vector3.UP*1.90*scale_y)
		var radius:=.38*scale_y+.075
		if contact[0].distance_squared_to(contact[1])>radius*radius: continue
		var along:=base.distance_squared_to(contact[0])
		if along<nearest:
			nearest=along
			first=f
			hit_spot=contact[0]
	if first==null: return false
	var push:=hero.position.direction_to(first.body.position)
	effects.mark(hit_spot,push)
	hit_foe(first,sword_damage(),push*.26/float(first.body.scale.x))
	return true

func sword_damage() -> float:
	return 18.0 + minf(12.0, (maximum - 100) * 0.24)

func hit_foe(f, damage: float, knockback: Vector3):
	f.power -= damage
	f.hurt = 0.2
	f.quiet = 3.0
	f.recoil+=knockback
	audio.play("strike", 1.25)
	if f.power <= 0: reward(f)

func reward(f):
	var value: int = f.maximum
	score += value
	coins += int(value / 12)
	kills += 1
	maximum = 100 + mini(60, int(kills / 4) * 5)
	message("+%d score     +%d coins" % [value, int(value / 12)])
	f.body.queue_free()
	foes.erase(f)
	if story_run: story.defeated(f.role)

func set_ink(t: float):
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
	var t:= clampf((idle_time - 0.48) / 0.82, 0.0, 1.0)
	if absf(t - camouflage) > 0.024 or (t == 1.0 and not hidden_now): set_ink(t)
	if t == 1.0 and not hidden_now:
		hidden_now = true
		hidden_left = HIDDEN_SECONDS
		cooldown_left = CAMOUFLAGE_COOLDOWN
		last_seen = hero.position
		for f in foes:
			if f.role == "king": continue
			f.windup = false
			f.delay = maxf(0.7, f.delay)

func activate_shield():
	if shield > 0: return
	if stored_shields == 0:
		message("Walk over a shield to buy it for 6 coins")
		return
	stored_shields -= 1
	shield = SHIELD_HITS
	boss_shield_hits = 0
	shield_left = SHIELD_SECONDS
	guard_ring.show()
	audio.play("parry")
	message("Shield active • 7 seconds")

func receive_damage(value: float, from_king := false):
	if hidden_now or mode != "run": return
	if shield > 0:
		shield -= 1
		if from_king:
			boss_shield_hits += 1
			if boss_shield_hits >= 2: shield = 0
		if shield == 0: shield_left = 0.0
		guard_ring.visible = shield > 0
		message("The king broke your shield" if from_king and shield == 0 else "Shield absorbed a hit")
		audio.play("parry")
		return
	power = maxf(0.0, power - value)
	rest = 3.0
	audio.play("hurt")
	if power <= 0.0: finish_run()

func enemy_turn(f, dt: float):
	if f.role == "king":
		king_turn(f, dt)
		return
	if f.role == "guard" and not story.guards_awake: return
	if f.cut_time>0.:
		var phase:float=1.-f.cut_time/Cut.DURATION
		Cut.apply_pose(f.body,phase)
		if not f.landed and not hidden_now and phase>=Cut.CUT_START and phase<=Cut.CUT_END:
			var blade:Node3D=f.body.get_node("Body/SwordArm/Sword")
			var contact:=Geometry3D.get_closest_points_between_segments(blade.to_global(Vector3.UP*.20),blade.to_global(Vector3.UP*1.83),hero.position+Vector3.UP*.50,hero.position+Vector3.UP*1.90)
			if contact[0].distance_to(contact[1])<.46:
				f.landed=true
				if shield==0: effects.mark(contact[0],f.body.position.direction_to(hero.position))
				receive_damage([9,16,26][f.tier])
		f.cut_time=maxf(0.,f.cut_time-dt)
		if f.cut_time<=0.: Cut.reset(f.body)
		return
	if not f.recoil.is_zero_approx():
		var impulse:Vector3=f.recoil*(1.-exp(-24.*dt))
		f.recoil-=impulse
		move_fighter(f.body,impulse)
	f.quiet = maxf(0.0, f.quiet - dt)
	if f.quiet <= 0.0: f.power = minf(f.maximum, f.power + f.maximum * 0.055 * dt)
	f.hurt = maxf(0.0, f.hurt - dt)
	var target:= hero.position
	if hidden_now:
		var a: float = f.step + timer * 0.32
		target = last_seen + Vector3(cos(a), 0, sin(a)) * (3.5 + f.tier)
	var delta: Vector3 = target - f.body.position
	var distance:= delta.length()
	var direction:= delta.normalized()
	if distance > 1.35 and not f.windup and f.hurt <= 0.0:
		var steer:= direction
		for other in foes:
			if other == f: continue
			var spacing: Vector3 = f.body.position - other.body.position
			if spacing.length_squared() < 0.83: steer += spacing.normalized() * 0.9
		move_fighter(f.body, steer.normalized() * dt * ([2.72, 2.42, 1.98][f.tier] if not hidden_now else 1.1))
	face(f.body, delta, dt)
	pose(f.body, sin(timer * 8.0 + f.step) * 0.8 if distance > 1.35 else 0.0, 1.8 if f.windup else 0.0, - f.hurt * 1.6, 0.0)
	f.delay -= dt
	if hidden_now: return
	if f.windup and f.delay <= 0.0:
		f.windup = false
		f.delay = 1.42 + f.tier * 0.13
		f.cut_time=Cut.DURATION
		f.landed=false
	elif not f.windup and distance < 1.85 and f.delay <= 0.0:
		f.windup = true
		f.delay = 0.5 + f.tier * 0.12
		audio.play("ready", 0.84 + f.tier * 0.11)

func king_turn(f, dt: float):
	var delta: Vector3 = hero.position - f.body.position
	var distance := delta.length()
	f.delay -= dt
	if f.cut_time > 0.0:
		var previous_tip: Vector3 = f.body.get_node("Body/SwordArm/Sword").to_global(Vector3.UP * 1.83)
		f.cut_time = maxf(0.0, f.cut_time - dt)
		var phase: float = 1.0 - f.cut_time / Cut.DURATION
		Cut.apply_pose(f.body, phase)
		if phase >= Cut.CUT_START and phase <= Cut.CUT_END:
			var tip: Vector3 = f.body.get_node("Body/SwordArm/Sword").to_global(Vector3.UP * 1.83)
			effects.streak(previous_tip, tip)
		if not f.landed and phase >= .52:
			f.landed = true
			story.danger.hide()
			if not hidden_now and distance <= Story.BOSS_RANGE and f.aim.dot(delta.normalized()) >= cos(Story.BOSS_ARC * .5):
				if shield == 0: effects.mark(hero.position + Vector3.UP * 1.05, f.aim)
				receive_damage(maximum * .76, true)
		if f.cut_time == 0.0: Cut.reset(f.body)
		return
	if f.windup:
		pose(f.body, 0.0, 1.95, -.24, 0.0)
		if f.delay <= 0.0:
			f.windup = false
			f.landed = false
			f.cut_time = Cut.DURATION
			f.delay = 2.05
		return
	var doorstep := story.local(Story.DOOR - Vector2(0, 3.0))
	if hero.position.distance_to(doorstep) > 26.0:
		var home: Vector3 = f.body.position.direction_to(doorstep)
		face(f.body, home, dt)
		var returning: bool = f.body.position.distance_to(doorstep) > 2.0
		if returning: move_fighter(f.body, home * dt * 2.18)
		pose(f.body, sin(timer * 5.1) * .55 if returning else 0.0, 0.0, 0.0, 0.0)
		return
	if hidden_now: return
	face(f.body, delta, dt)
	if distance > 2.45 and f.delay < 1.48:
		move_fighter(f.body, delta.normalized() * dt * 2.18)
	pose(f.body, sin(timer * 5.1) * .55 if distance > 2.45 else 0.0, 0.0, 0.0, 0.0)
	if f.delay <= 0.0 and distance < 3.25:
		f.aim = delta.normalized()
		face(f.body, f.aim, 1.0)
		f.windup = true
		f.delay = 1.08
		story.danger.position = f.body.position + Vector3.UP * .035
		story.danger.rotation.y = f.body.rotation.y
		story.danger.show()
		audio.play("ready", .64)

func shield_world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * GRID + 3.3, 0, cell.y * GRID - 1.25)

func shield_available(cell: Vector2i) -> bool:
	return cell.x % 2 == 0 and cell.y % 2 == 0 and not exhausted.has(cell)

func update_shops():
	pistol.place_stall()
	var here:= map_origin + Vector2i(roundi(hero.position.x / GRID), roundi(hero.position.z / GRID))
	var index:= 0
	for y in range(-1, 2):
		for x in range(-1, 2):
			var cell:= here + Vector2i(x, y)
			cells[index] = cell
			var pickup:= shops[index]
			pickup.position = shield_world(cell) - story.origin()
			pickup.rotation.y = PI + 0.45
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
			stored_shields += 1
			exhausted[cell_under] = timer + 40.0
			pickup.hide()
			audio.play("found")
			message("Shield collected • %d stored" % stored_shields)
		break
	last_shop = cell_under

func finish_run(won := false):
	mode = "over"
	if score > best and not story_run:
		best = score
		if not in_test:
			var cfg:= ConfigFile.new()
			cfg.set_value("run", "best", best)
			cfg.save("user://engraved-hours.cfg")
	var result := "%d kills     %d score     %d coins" % [kills, score, coins]
	if won: result = "You and Lini left the palace together.\n\n" + result
	elif not story_run: result += "\nPersonal best   %d" % best
	ui.page("FACE THE TRUTH" if story_run else "PRACTICE", "Home together" if won else "Run over", result, [["Play again", begin.bind(story_run), true], ["Title screen", title_screen]])
	hud.queue_redraw()

func dash(dir:Vector3):
	if mode!="run" or dash_cooldown>0.: return
	reveal()
	dash_direction=dir.normalized() if not dir.is_zero_approx() else facing
	dash_left=DASH_TIME
	dash_cooldown=DASH_COOLDOWN

func tick_run(dir: Vector3, dt: float):
	if shield > 0:
		shield_left -= dt
		if shield_left <= 1e-09:
			shield_left = 0.0
			shield = 0
			guard_ring.hide()
	timer += dt
	notice_time -= dt
	effects.tick(dt)
	dash_cooldown=maxf(0.,dash_cooldown-dt)
	var burst:=minf(dash_left,dt)
	dash_left-=burst
	var before:=hero.position
	if burst>0.: move_fighter(hero,dash_direction*19.*burst)
	move_fighter(hero,dir*4.8*(dt-burst))
	var speed:Vector3=(hero.position-before)/maxf(dt,.00001)
	var shift:= Vector2i(roundi(hero.position.x / GRID), roundi(hero.position.z / GRID))
	if shift != Vector2i.ZERO:
		var offset:= Vector3(shift.x * GRID, 0, shift.y * GRID)
		map_origin += shift
		hero.position -= offset
		camera_at -= offset
		last_seen -= offset
		for f in foes: f.body.position -= offset
		pistol.rebase(offset)
		effects.shift(offset)
		if story_run:
			story.danger.position -= offset
			story.refresh_geometry(true)
		update_shops()
	for key in exhausted.keys():
		if exhausted[key] <= timer:
			exhausted.erase(key)
			update_shops()
	if dir != Vector3.ZERO and swing <= 0.0:
		facing = dir
		face(hero, dir, dt)
		stride += dt * 10.0
	stealth(dir, dt)
	pose(hero, sin(stride) * dir.length(), 0., 0.0, 0.0)
	coat.update_motion(hero.basis.inverse()*speed,timer,dt)
	advance_cut(dt)
	if mode != "run": return
	pistol.tick(dt)
	if mode != "run": return
	if story_run: story.tick(dt, speed.length_squared() > .01)
	if not story_run or (story.inside and not story.king_released): spawn_in -= dt
	if spawn_in <= 0.0:
		for i in range(foes.size() - 1, -1, -1):
			if foes[i].role.is_empty() and foes[i].body.position.distance_squared_to(hero.position) > 324.0:
				foes[i].body.queue_free()
				foes.remove_at(i)
		spawn_wave()
		spawn_in = maxf(2.15, 5.0 - kills * 0.055)
	rest = maxf(0.0, rest - dt)
	if rest <= 0.0: power = minf(maximum, power + 6.0 * dt)
	for f in foes:
		enemy_turn(f, dt)
		if mode != "run": return
	check_shields()
	pistol.check_purchase()

func _physics_process(dt):
	if mode == "run": tick_run(move_input(), dt)
	elif mode == "ending": story.tick_ending(dt)

func _process(dt):
	if mode == "title":
		clock += dt
		coat.update_motion(Vector3.ZERO,clock,dt)
		hero.rotation.y = 2.55 + sin(clock * 0.31) * 0.43
		pose(hero, 0.0, sin(clock * 1.8) * 0.09, 0.0, 0.0)
	if mode in ["run", "title", "ending"]: camera_view(dt)
	hud.queue_redraw()

func resume_run():
	ui.close_popup()
	mode = "run"

func show_map():
	if map_seen: return
	map_seen = true
	mode = "map"
	var map := RunMap.new()
	map.game = self
	ui.popup = map
	ui.stretch(map, ui)

func _input(event):
	if not is_node_ready(): return
	if event is InputEventKey and event.keycode == KEY_G:
		if mode == "run" and not event.echo:
			if not event.pressed:
				reveal()
			elif cooldown_left <= 0.0 and move_input() == Vector3.ZERO and swing <= 0.0:
				holding_camo = true
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if mode == "run":
				reveal()
				mode = "pause"
				ui.page("ENGRAVED HOURS", "Paused", "Power returns after a few seconds without taking damage.", [["Resume", resume_run, true], ["End run", finish_run]])
			elif mode in ["pause", "map"]: resume_run()
		elif event.keycode == KEY_M:
			if mode == "run": show_map()
			elif mode == "map": resume_run()
		elif event.keycode == KEY_P and mode == "run": pistol.equip( not pistol.equipped)
		elif event.keycode == KEY_F: pistol.fire()
		elif event.keycode == KEY_SPACE: dash(move_input())
		elif event.keycode == KEY_ENTER and mode == "title": begin(true)
	elif event is InputEventMouseButton and event.pressed and mode == "run":
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if pistol.equipped: pistol.fire()
				else: strike()
			MOUSE_BUTTON_RIGHT: activate_shield()
			MOUSE_BUTTON_WHEEL_UP: zoom = maxf(2.85, zoom * 0.87)
			MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(9.0, zoom / 0.87)

func run_tests(args: PackedStringArray):
	var runner = load("res://tests/survival_check.gd").new()
	add_child(runner)
	await runner.run(self, args)

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "run": reveal()
