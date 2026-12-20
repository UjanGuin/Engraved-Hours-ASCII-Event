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
		"counter": counter(t,dt)
		"barrier": barrier(t,dt)
		"awaken": awaken(t,dt)
		"title":
			if t >= 4.8:
				controls("travel")
				g.spawn_in = 1.
				h.snapshot()
		"failed":
			if t >= 2.2: g.continue_home()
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
		g.audio.play("fire",.76)
	if h.first != null:
		h.first.rise(dt)
		var body: Node3D = h.first.body.get_node("Body")
		body.rotation.x = -.38 * (1.-smoothstep(4.84,5.64,t))
		h.first.eyes.visible = t >= 5.6
		if t >= 5.6 and hit == 0:
			hit = 1
			g.audio.play("ready",.66)
	var close := smoothstep(5.6,6.1,t) * (1.-smoothstep(6.84,8.22,t))
	var face: Vector3 = mark + Vector3.UP*1.61 + approach*.18
	var direction: Vector3 = s.forward.lerp(approach,close) + Vector3.UP * .39
	view(centre.lerp(face,close),lerpf(g.zoom,1.1,close),direction)
	# Keep the foreground weapon out of the eye close-up.
	g.camera.near = .1 + 3. * close
	g.engraving.set_shader_parameter("reunion",t < 6.84 or close > .2)
	var quake := smoothstep(3.35,3.85,t)*(1.-smoothstep(4.15,5.,t))
	g.camera.h_offset = sin(t*57.)*.064*quake
	g.camera.v_offset = sin(t*88.)*.075*quake
	if t > 6.6:
		s.walk_to(s.lini,g.hero.position + s.forward*1.28 + s.right*1.13,dt)
		g.face(s.lini,-s.forward,dt)
	if t >= 8.25:
		hit = 0
		controls("first")

func counter(t: float, dt: float):
	var enemy = h.first
	enemy.distortion = maxf(0.,1.-t)
	var torso: Node3D = enemy.body.get_node("Body")
	torso.position.x = .105 * sin(t*70.) * enemy.distortion
	if t < .7:
		g.footwork(enemy,g.hero.position-enemy.body.position,1.3,5.,dt)
	elif t < 1.55:
		g.face(enemy.body,g.hero.position-enemy.body.position,dt)
		g.Cut.enemy_pose(enemy,clampf((t-1.17)/.38,-1.,1.))
		if t >= 1.31 and hit == 0:
			hit += 1
			g.power = maxf(1.,g.power-enemy.attack_damage())
			g.audio.play("hurt")
			g.pose(g.hero,0.,0.,.23,0.)
	else:
		g.Cut.reset(enemy.body)
		g.pose(g.hero,0.,0.,0.,0.)
		var approach: Vector3 = s.lini.position + s.right*1.17 - s.forward*.9
		g.footwork(enemy,approach-enemy.body.position,.02,2.,dt)
		if t > 3.: g.face(enemy.body,s.lini.position-enemy.body.position,dt)
		if t >= h.COUNTER_END:
			g.stored_shields = maxi(1,g.stored_shields)
			hit = 0
			controls("lesson")
			if h.shield_queued: h.raise_barrier()

func barrier(t: float, dt: float):
	var enemy = h.first
	var panel: Vector3 = g.frost_shield.position.slide(Vector3.UP)
	var normal: Vector3 = g.frost_shield.basis.z.normalized()
	# At phase .33 the light soldier's tip reaches 2.71 units forward
	# and .39 to his sword side. Centre that contact on the curved glass.
	var side: Vector3 = g.frost_shield.basis.x.normalized()
	var target: Vector3 = panel + (normal*2.71 - side*.39)*enemy.body.scale.x
	if t < .6:
		enemy.body.position = enemy.body.position.move_toward(target,dt*9.)
		g.face(enemy.body,-normal,dt)
		g.face(g.hero,normal,dt*.55)
	elif t < 3.6:
		g.face(enemy.body,-normal,1.)
		var phase := fmod(t-.6,1.)
		var contact_now := hit < 3 and t >= 1.02 + .33/2.6 + hit
		g.Cut.enemy_pose(enemy,.33 if contact_now else clampf((phase-.42)*2.6,-1.,1.))
		if contact_now:
			g.absorb_hit(g.sword_tip(enemy.weapon()))
			hit += 1
	else:
		g.Cut.reset(enemy.body)
		# Present the grip to Lini from the same side, regardless of mouse aim.
		g.facing = (s.forward + s.right * .82).normalized()
		g.face(g.hero,g.facing,dt*.28)
		if t > 5.1:
			hit = 0
			h.set_stage("awaken",true)
			if h.weapon == "Knife":
				knife = g.knives.knife_model(g.pistol.arm)
				knife.position = Vector3(0,-.5,0)
				knife.rotation.x = 1.3
				g.pistol.sword.hide()
				g.pistol.held.hide()

func awaken(t: float, dt: float):
	var hand: Node3D = g.pistol.arm
	var present := smoothstep(0.,.72,t) * (1. - smoothstep(5.55,6.76,t))
	hand.rotation.x = .82 * present
	var weapon: Node3D = knife if is_instance_valid(knife) else (g.pistol.held if g.pistol.equipped else g.pistol.sword)
	if weapon == g.pistol.sword:
		var upright: Vector3 = Vector3.UP + s.forward*.7 - s.right*.16
		var local := (hand.global_basis.inverse() * upright).normalized()
		var rest := Quaternion(Vector3.UP,g.Cut.REST_BLADE.normalized())
		weapon.quaternion = rest.slerp(Quaternion(Vector3.UP,local),present)
	contact = weapon.global_position
	tip = weapon.to_global(Vector3.UP*1.83 if weapon == g.pistol.sword else Vector3.FORWARD*.36)
	var point := contact.lerp(tip,.15)
	if t < 5.5:
		var approach: Vector3 = g.hero.position + s.right*1.42 + s.forward*.36
		s.walk_to(s.lini,approach,dt)
		g.face(s.lini,point.slide(Vector3.UP)-s.lini.position,dt)
		h.ally.reach(point,dt)
	else:
		# Clear the player's silhouette as the flash fades and control returns.
		var arc := lerpf(.25,2.50,(t-5.5)/1.3)
		var cover: Vector3 = s.right*cos(arc) + s.forward*sin(arc)
		s.walk_to(s.lini,g.hero.position + cover*1.46,dt)
		g.face(s.lini,h.first.body.position-s.lini.position,dt)
		g.facing = g.hero.position.direction_to(h.first.body.position)
		g.face(g.hero,g.facing,dt*.25)
		h.ally.relax(dt)
	var focus_amount := smoothstep(.28,2.25,t)*(1.-smoothstep(4.2,5.5,t))
	var centre: Vector3 = g.hero.position + Vector3.UP*g.PLAYER_CENTER
	view(centre.lerp(contact.lerp(tip,.45),focus_amount),lerpf(g.zoom,3.45,focus_amount))
	g.engraving.set_shader_parameter("reunion",focus_amount > .2)
	if t >= 2.1 and hit == 0:
		hit = 1
		g.audio.play("revival")
	if t >= 4.5 and hit == 1:
		hit = 2
		g.audio.play("bell",1.6)
	if t >= 6.8:
		if is_instance_valid(knife):
			knife.queue_free()
			knife = null
		g.pistol.equip(g.pistol.equipped)
		if g.pistol.equipped and g.pistol.ammo == 0: g.pistol.equip(false)
		g.clear_shield()
		g.Cut.reset(g.hero)
		g.pose(g.hero,0.,0.,0.,0.)
		h.enchanted = true
		g.audio.play("parry",1.4)
		g.rest = 0.
		controls("duel")
		s.start_lines(["Lini: Now!"])

func escape(t: float, dt: float):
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
	s.walk_to(s.lini,couple + s.right*spacing,dt)
	s.walk_to(g.hero,couple - s.right*spacing,dt)
	var embrace_weight := smoothstep(.46,1.4,t)*(1.-smoothstep(3.6,5.5,t))
	s.lini.body.rotation.x = .18*embrace_weight
	s.lini.body.rotation.z = -.13*embrace_weight
	var arm: Node3D = g.hero.get_node("Body/OffArm")
	arm.rotation.x = 1.1*embrace_weight
	arm.rotation.z = -.72*embrace_weight
	g.face(s.lini,-s.forward,dt)
	g.face(g.hero,-s.forward,dt)
	g.coat.update_motion(-s.forward*minf(2.5,past),t,dt)
	var rise := smoothstep(4.,14.,t)
	var aim: Vector3 = couple + Vector3.UP*1.18
	view(aim,lerpf(from_size,28.,rise),s.forward*(1.-.84*rise)+s.right*.32*(1.-rise)+Vector3.UP*(.47+rise*1.55))
	g.engraving.set_shader_parameter("dawn",smoothstep(4.,12.,t))
	if t >= 14.8: h.complete()
