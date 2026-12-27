extends RefCounted

var g
var h:
	get: return g.home
var s:
	get: return g.story
var music_player: AudioStreamPlayer
var hit := 0
const DROP_START := 2.85
const IMPACT := 3.74
var drop: Label3D
var contact := Vector3.ZERO
var tip := Vector3.ZERO
var knife: Node3D
var embracing := false
var from_size := 0.
var block_direction := Vector3.ZERO
var panel_center := Vector3.ZERO
var panel_width := 0.
var cast_turn := 0.
var contact_phase := .33
var flank_at := Vector3.INF
var sparks: MultiMeshInstance3D


func setup(game, _level):
	g = game

func music():
	music_player = AudioStreamPlayer.new()
	music_player.stream = g.audio.sounds.revival
	music_player.pitch_scale = .72
	music_player.volume_db = -8.
	g.audio.add_child(music_player)
	if g.audio.enabled: music_player.play()

func stop_music():
	if is_instance_valid(music_player):
		music_player.stop()
		music_player.queue_free()
		music_player = null
	if is_instance_valid(knife): knife.queue_free()
	if is_instance_valid(drop): drop.queue_free()
	if is_instance_valid(sparks): sparks.queue_free()

func view(at: Vector3, size: float, direction := Vector3.ZERO):
	var offset: Vector3 = g.PITCH.rotated(Vector3.UP,PI) if direction.is_zero_approx() else direction
	g.camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	g.camera.near = .1
	g.camera.far = 900.
	g.camera_at = at
	g.camera.position = at + offset.normalized() * minf(11.,size*1.8+3.)
	g.camera.size = size
	g.camera.look_at(at,Vector3.UP)
	g.engraving.set_shader_parameter("cell",clampf(56./size,6.,14.)*g.ASCII_CELL_SCALE)

func controls(stage: String):
	g.camera.h_offset = 0.
	g.camera.v_offset = 0.
	h.set_stage(stage)
	g.camera_view(1.,true)
	g.camera.reset_physics_interpolation()

func tick(dt: float):
	var t: float = h.elapsed
	match h.stage:
		"interlude":
			if t >= 8.4:
				var equipment: Dictionary = h.gear()
				g.begin(true,g.hard_mode,g.perfect_mode,true)
				g.home.start(g,{},equipment)
		"encounter": arrival(t,dt)
		"barrier": barrier(t,dt)
		"awaken": awaken(t,dt)
		"title":
			if t >= 4.8:
				controls("travel")
				g.spawn_in = 1.
		"failed":
			if t >= 2.2: g.finish_run()
		"escape": escape(t,dt)

func arrival(t: float, dt: float):
	var feet: Vector3 = g.hero.position
	# Land four metres ahead, on the open side of the pair. A straight-on
	# approach would put the impact directly behind the swordsman's hat.
	var approach: Vector3 = s.forward * .8 + s.right * .6
	var mark: Vector3 = s.local(h.START) - approach * 4.
	var centre: Vector3 = feet + Vector3.UP*g.PLAYER_CENTER
	if t < DROP_START:
		var p := smoothstep(0.,DROP_START,t)
		# Approach from outside the facade. Swing behind the pair only
		# after the camera is closer to them than the palace is.
		var orbit := smoothstep(.68,1.,p)
		var angle := lerpf(deg_to_rad(39.),PI,orbit)
		var offset: Vector3 = s.right*sin(angle)-s.forward*cos(angle)+Vector3.UP*(.64-.25*p)
		var aim: Vector3 = s.local(s.MANSION + Vector2(0.,38.)) + Vector3.UP*12.
		var distance := 352. * pow(16.4/352.,p)
		g.camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		g.camera.fov = 30.
		g.camera.near = .3
		g.camera.far = 950.
		s.waterfront.show()
		g.floor_mesh.hide()
		s.sea.set_shader_parameter("clock",s.ENDING_DURATION+t)
		aim = aim.lerp(centre,smoothstep(0.,.62,p))
		g.camera.position = aim + offset*distance
		g.camera.look_at(aim,Vector3.UP)
		var pace: Vector3 = -s.forward*.55
		g.hero.position = s.local(h.START) - pace*(DROP_START-t)
		s.lini.position = g.hero.position + s.right*.97
		s.lini.animate_walk(.55*dt,t,dt)
		g.pose(g.hero,sin(t*6.)*.46,0.,0.,0.)
		g.coat.update_motion(pace,t,dt)

		return
	if s.waterfront.visible:
		g.floor_mesh.show()
		s.waterfront.hide()
		stop_music()
		g.pose(g.hero,0.,0.,0.,0.)
		g.audio.play("bell",.54)
		g.hero.position = s.local(h.START)
		g.hero.reset_physics_interpolation()
		s.lini.position = g.hero.position + s.right*.97
		s.lini.reset_physics_interpolation()
		centre = g.hero.position + Vector3.UP*g.PLAYER_CENTER
	g.coat.update_motion(Vector3.ZERO,t,dt)
	if t < IMPACT:
		if not is_instance_valid(drop):
			drop = Label3D.new()
			drop.text = "@"
			drop.font = g.hud.mono
			drop.font_size = 80
			drop.pixel_size = .0075
			drop.modulate = Color("#ff3647")
			drop.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			drop.shaded = false
			drop.outline_modulate = Color("#b7142c")
			drop.outline_size = 2
			g.street.add_child(drop)
		var fall := inverse_lerp(DROP_START,IMPACT,t)
		drop.position = mark + Vector3.UP * lerpf(6.7,.22,fall*fall)
	elif h.first == null:
		if is_instance_valid(drop):
			drop.queue_free()
			drop = null
		h.first = g.add_foe(0,mark)
		h.first.delay = 1.72
		g.audio.play("fire",.76)
	if h.first != null:
		h.first.rise(dt)
		h.first.eyes.visible = t >= 5.6
		if t >= 5.6 and hit == 0:
			hit = 1
			g.audio.play("ready",.66)
	var close := smoothstep(5.6,6.1,t) * (1.-smoothstep(6.84,8.22,t))
	var face: Vector3 = mark + Vector3.UP*1.61 + approach*.18
	var direction: Vector3 = s.forward.lerp(approach,close) + Vector3.UP * (.39 + .21*close)
	view(centre.lerp(face,close),lerpf(g.zoom,1.1,close),direction)
	# Zoom by projection only. The near plane must never sweep through Lini.
	g.camera.position = g.camera_at + direction.normalized()*11.
	# Fade detail before Lini comes back into frame. Avoid switching the
	# whole character from a filled silhouette to sparse ink in one frame.
	g.engraving.set_shader_parameter("reunion",false)
	g.engraving.set_shader_parameter("encounter_detail",1.-smoothstep(6.84,7.42,t))
	var quake := smoothstep(3.35,3.85,t)*(1.-smoothstep(4.15,5.,t))
	g.camera.h_offset = sin(t*57.)*.064*quake
	g.camera.v_offset = sin(t*88.)*.075*quake
	if t > 6.6:
		s.walk_to(s.lini,g.hero.position + s.forward*1.28 + s.right*1.13,dt,-s.forward)
	if t >= 8.25:
		hit = 0
		controls("first")

func cast_position() -> Vector3:
	return g.hero.position + (s.right*1.29 + s.forward*.43).rotated(Vector3.UP,cast_turn)

func prepare_block():
	# Protect the whole walk to the sword. The closest edge of the triangle
	# gives a separating plane for both characters and the casting position.
	var soldier: Vector3 = h.first.body.position
	var hero: Vector3 = g.hero.position
	var lini: Vector3 = s.lini.position
	var nearest := Geometry3D.get_closest_point_to_segment(soldier,hero,lini)
	cast_turn = 0.
	var approach := cast_position()
	for endpoint in [hero,lini]:
		var point := Geometry3D.get_closest_point_to_segment(soldier,endpoint,approach)
		if point.distance_squared_to(soldier) < nearest.distance_squared_to(soldier): nearest = point
	# If the player ran around the soldier, present the sword on Lini's
	# current side instead of asking her to cross the soldier's position.
	var needs_turn := nearest.distance_to(soldier) < 1.15
	for point: Vector3 in [hero,lini,approach]:
		if (point-nearest).dot(soldier-nearest) > .001: needs_turn = true
	if needs_turn:
		cast_turn = (approach-hero).signed_angle_to(lini-hero,Vector3.UP)
		approach = cast_position()
		nearest = Geometry3D.get_closest_point_to_segment(soldier,hero,lini)
	block_direction = nearest.direction_to(soldier)
	if block_direction.is_zero_approx(): block_direction = -h.first.body.basis.z.normalized()
	var side := Vector3.UP.cross(block_direction)
	var gap := nearest.distance_to(soldier)
	var left := 0.
	var right := 2.5 # Leave room for the outward sweep of the soldier's blade.
	for point: Vector3 in [hero,lini,approach]:
		var lateral := (point-nearest).dot(side)
		left = minf(left,lateral-.92)
		right = maxf(right,lateral+.92)
	panel_width = right-left
	var centre := nearest + side*(left+right)*.5
	var clearance := .0
	for point: Vector3 in [hero,lini,approach]:
		var x := (point-centre).dot(side)
		var depth: float = g.FrostShield.arc_surface(x,panel_width*.5,panel_width*g.FrostShield.ARC_RATIO)
		clearance = maxf(clearance,(point-centre).dot(block_direction)+.75-depth)
	panel_center = centre + block_direction*minf(clearance,gap*.56)
	h.first.velocity = Vector3.ZERO
	g.Cut.reset(h.first.body)

func guard_normal() -> Vector3:
	return block_direction

func find_contact():
	# Stop the swing at the first intersection with the curved pane.
	var panel = g.frost_shield
	var low := .0
	var high := .33
	for i in 15:
		var phase := (low+high)*.5
		g.Cut.enemy_pose(h.first,phase)
		var tip: Vector3 = panel.to_local(g.sword_tip(h.first.weapon()))
		if tip.z > panel.surface_depth(tip.x*panel.scale.x): low = phase
		else: high = phase
	contact_phase = high

const LUNGE_PERIOD := 2.4
const LAST_BLOCK := 5.42
const STRIKE_GAP := 1.65
var unguarded_hits := 0

func approach_lini(dt: float):
	var enemy = h.first
	var delta: Vector3 = s.lini.position-enemy.body.position
	# Close from the current side. A moving player cannot drag the
	# soldier backwards by moving a scripted mark behind him.
	if delta.length() <= STRIKE_GAP:
		enemy.velocity = Vector3.ZERO
	var steer := delta
	if delta.length() > STRIKE_GAP:
		var route := delta.normalized()
		var offset: Vector3 = g.hero.position-enemy.body.position
		var ahead := offset.dot(route)
		var across := route.cross(Vector3.UP)
		var side := offset.dot(across)
		if ahead > 0. and ahead < delta.length() and absf(side) < 1.15:
			steer += across * (-1. if side > 0. else 1.) * (1.25-absf(side))*delta.length()
	g.footwork(enemy,steer,STRIKE_GAP,5.,dt)

func guard_stance(dt: float):
	var t: float = fmod(h.elapsed,LUNGE_PERIOD)
	var enemy = h.first
	approach_lini(dt)
	var delta: Vector3 = s.lini.position-enemy.body.position
	var in_reach: bool = delta.length() <= 2.25 and -enemy.body.basis.z.normalized().dot(delta.normalized()) > .8
	if in_reach:
		g.Cut.enemy_pose(enemy,clampf((t-1.18)*2.85,-1.,1.))
	else:
		g.Cut.reset(enemy.body)
	if h.elapsed >= unguarded_hits*LUNGE_PERIOD + 1.30:
		unguarded_hits += 1
		if in_reach: h.ally.damage(enemy.attack_damage(),enemy.body.position)
	s.lini.body.rotation.x = -.21*sin(h.ally.hurt*PI/.4)

func counter(t: float, dt: float):
	var enemy = h.first
	if t < .7:
		g.footwork(enemy,g.hero.position-enemy.body.position,1.3,5.,dt)
	elif t < 1.55:
		g.face(enemy.body,g.hero.position-enemy.body.position,dt)
		g.Cut.enemy_pose(enemy,clampf((t-1.17)/.38,-1.,1.))
		if t >= 1.31 and hit == 0 and enemy.body.position.distance_to(g.hero.position) < 2.25:
			hit += 1
			g.power = maxf(1.,g.power-enemy.attack_damage())
			g.audio.play("hurt")
	else:
		g.Cut.reset(enemy.body)
		# Pick the open side once. Keeping this point fixed lets the
		# player advance without continuously pushing the mark away.
		if not flank_at.is_finite():
			flank_at = s.lini.position + s.right*1.53 - s.forward*.65
		if t < 3.05 and s.lini.position.distance_to(flank_at) < 2.25:
			g.footwork(enemy,flank_at-enemy.body.position,.12,4.8,dt)
		else:
			approach_lini(dt)
		if t >= h.COUNTER_END:
			g.stored_shields = maxi(1,g.stored_shields)
			hit = 0
			h.set_stage("lesson")
			if h.shield_queued: h.raise_barrier()

func block_at(t: float, contact_time: float):
	var phase := clampf(contact_phase+(t-contact_time)*2.6,-1.,contact_phase)
	g.Cut.enemy_pose(h.first,phase)
	if t >= contact_time:
		g.absorb_hit(g.sword_tip(h.first.weapon()))
		hit += 1

func barrier(t: float, dt: float):
	var enemy = h.first
	var normal := guard_normal()
	if t < .8:
		# Only close excess distance when the player queued the shield while running.
		var gap: float = (enemy.body.position-panel_center).dot(normal)
		if gap > 1.86:
			g.footwork(enemy,-normal*gap,1.84,5.,dt)
		else:
			enemy.velocity = Vector3.ZERO
			g.face(enemy.body,-normal,dt)
		g.face(g.hero,normal,dt*.55)
		s.lini.body.rotation.x = move_toward(s.lini.body.rotation.x,0.,dt)
		return
	g.face(enemy.body,-normal,1.)
	if t-dt < .8: find_contact()
	block_at(t,1.38)
	if hit == 1:
		g.facing = (s.forward + s.right * .82).normalized().rotated(Vector3.UP,cast_turn)
		h.set_stage("awaken",true)
		if h.weapon == "Knife":
			knife = g.knives.knife_model(g.pistol.arm)
			knife.position = Vector3(0,-g.arm_length(),0)
			knife.rotation.x = 1.3
			g.pistol.sword.hide()
			g.pistol.held.hide()

func casting_guard(t: float):
	# Finish each swing before loading the next. The last block coincides
	# with the final spark disappearing from the blade.
	var previous := (hit-1)*LAST_BLOCK/3.
	if t-previous < .26:
		g.Cut.enemy_pose(h.first,lerpf(contact_phase,-1.,smoothstep(0.,.26,t-previous)))
	elif hit < 4:
		block_at(t,hit*LAST_BLOCK/3.)
	else:
		g.Cut.reset(h.first.body)

func enchantment(weapon: Node3D, t: float):
	if t < 1.35: return
	if t >= LAST_BLOCK:
		if is_instance_valid(sparks):
			sparks.queue_free()
			sparks = null
		return
	if not is_instance_valid(sparks):
		sparks = MultiMeshInstance3D.new()
		var dust := MultiMesh.new()
		dust.transform_format = MultiMesh.TRANSFORM_3D
		dust.mesh = BoxMesh.new()
		dust.instance_count = 56
		sparks.multimesh = dust
		var gold := StandardMaterial3D.new()
		gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gold.albedo_color = Color("#ffe09a")
		sparks.material_override = gold
		sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		weapon.add_child(sparks)
	# Follow the animated palm and blade in weapon space. Stagger the
	# motes along both edges and converge exactly at the point.
	var palm := weapon.to_local(s.lini.hands[1].global_position)
	var sword: bool = weapon == g.pistol.sword
	var guard := Vector3.UP*.2 if sword else Vector3.ZERO
	var strength := smoothstep(1.35,2.12,t)*(1.-smoothstep(4.65,5.42,t))
	var front := smoothstep(2.1,4.5,t)
	for i in 56:
		var p := fposmod(i*.618 + t*(.54 + .08*(i%4)),1.)
		var at: Vector3
		if i < 14:
			at = palm.lerp(guard,p) + Vector3.UP*sin(PI*p)*(.03+.012*(i%5))
		else:
			var u := p*front
			var width := .134*minf(1.-.44*u,(1.-u)*2.86)
			if g.armoury.equipped == g.Armoury.SUN: width *= 1.45
			if g.armoury.equipped == g.Armoury.RIME: width *= .74
			var side := (-1. if i%2 else 1.)*(width+.048*(1.-u))
			if g.armoury.equipped == g.Armoury.JADE: side += .09*sin(PI*u)
			at = Vector3(side,.2+1.63*u,.045*sin(i*8.)*(1.-u)) if sword else Vector3(side*.36,.055,-.36*u)
		var size := maxf(.0001,strength*(.029+.012*(i%4))*sin(p*PI))
		var shape := Basis(Vector3.FORWARD,.78).scaled(Vector3(size,size*1.45,size))
		sparks.multimesh.set_instance_transform(i,Transform3D(shape,at))

func awaken(t: float, dt: float):
	casting_guard(t)
	if t < 1.: g.face(g.hero,g.facing,dt*.55)
	var hand: Node3D = g.pistol.arm
	var present := smoothstep(0.,.72,t) * (1. - smoothstep(5.55,6.76,t))
	hand.rotation.x = .82 * present
	var weapon: Node3D = knife if is_instance_valid(knife) else (g.pistol.held if g.pistol.equipped else g.pistol.sword)
	if weapon == g.pistol.sword:
		g.skin.bless(smoothstep(2.1,4.5,t))
		var upright: Vector3 = Vector3.UP + (s.forward*.7 + s.right*.06).rotated(Vector3.UP,cast_turn)
		var local := (hand.global_basis.inverse() * upright).normalized()
		var rest := Quaternion(Vector3.UP,g.Cut.REST_BLADE.normalized())
		weapon.quaternion = rest.slerp(Quaternion(Vector3.UP,local),present)
	contact = weapon.global_position
	tip = weapon.to_global(Vector3.UP*1.83 if weapon == g.pistol.sword else Vector3.FORWARD*.36)
	var point := contact.lerp(tip,.15)
	if t < 5.5:
		s.walk_to(s.lini,cast_position(),dt,point.slide(Vector3.UP)-s.lini.position)
		h.ally.reach(point,dt)
	else:
		# Clear the player's silhouette as the flash fades and control returns.
		var turn := smoothstep(5.5,6.79,t)
		var arc := lerpf(.32+cast_turn,2.50,turn)
		var cover: Vector3 = s.right*cos(arc) + s.forward*sin(arc)
		s.walk_to(s.lini,g.hero.position + cover*lerpf(1.36,1.46,turn),dt,h.first.body.position-s.lini.position)
		g.facing = g.hero.position.direction_to(h.first.body.position)
		g.face(g.hero,g.facing,dt*.25)
		h.ally.relax(dt)
	enchantment(weapon,t)
	var focus_amount := smoothstep(.28,2.25,t)*(1.-smoothstep(4.55,5.65,t))
	var centre: Vector3 = g.hero.position + Vector3.UP*g.PLAYER_CENTER
	view(centre.lerp(contact.lerp(tip,.45),focus_amount),lerpf(g.zoom,3.45,focus_amount))
	g.engraving.set_shader_parameter("encounter_detail",focus_amount)
	if t >= 2.1 and t-dt < 2.1: g.audio.play("revival")
	if t >= 4.5 and t-dt < 4.5: g.audio.play("bell",1.6)
	if t >= 6.8:
		if is_instance_valid(knife):
			knife.queue_free()
			knife = null
		g.pistol.equip(g.pistol.equipped)
		if g.pistol.equipped and g.pistol.ammo == 0: g.pistol.equip(false)
		g.Cut.reset(g.hero)
		g.pose(g.hero,0.,0.,0.,0.)
		h.enchanted = true
		g.skin.bless(1.)
		g.audio.play("parry",1.4)
		g.rest = 0.
		controls("duel")
		s.start_lines(["Lini: Now!"])

func escape(t: float, dt: float):
	g.skin.bless(1.-smoothstep(6.,11.,t))
	var gate: Vector3 = s.local(h.exit_at)
	if not embracing:
		embracing = true
		from_size = g.camera.size
		h.gate_glow.hide()
		h.seal.hide()
		g.pistol.equip(false)
		g.pistol.clear_flights()
		g.knives.clear_flights()
		for shop in g.shops: shop.hide()
		g.pistol.hide()
		g.knives.hide()
	s.gate_push = smoothstep(.2,4.,t)
	s.refresh_geometry()
	h.ally.relax(dt)
	var embrace: Vector3 = gate + s.forward*1.5
	var past := smoothstep(6.,12.,t)*10.
	var couple: Vector3 = embrace - s.forward*past
	var spacing := .44 + .31*smoothstep(4.,6.,t)
	s.walk_to(s.lini,couple + s.right*spacing,dt,-s.forward)
	s.walk_to(g.hero,couple - s.right*spacing,dt)
	var embrace_weight := smoothstep(.46,1.4,t)*(1.-smoothstep(3.6,5.5,t))
	s.lini.body.rotation.x = .18*embrace_weight
	s.lini.body.rotation.z = -.13*embrace_weight
	var arm: Node3D = g.hero.get_node("Body/OffArm")
	arm.rotation.x = 1.1*embrace_weight
	arm.rotation.z = -.72*embrace_weight
	g.face(g.hero,-s.forward,dt)
	g.coat.update_motion(-s.forward*minf(2.5,past),t,dt)
	var rise := smoothstep(4.,14.,t)
	var aim: Vector3 = couple + Vector3.UP*1.18
	view(aim,lerpf(from_size,28.,rise),s.forward*(1.-.84*rise)+s.right*.32*(1.-rise)+Vector3.UP*(.47+rise*1.55))
	g.engraving.set_shader_parameter("dawn",smoothstep(4.,12.,t))
	if t >= 14.8: h.complete()
