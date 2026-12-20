extends RefCounted

const GOLD := Color("#ffd38a")
const RED := Color("#ed525b")
const PALE := Color("#f0e9db")
const DARK := Color("#06090bea")
const MINT := Color("#80e5be")
const GLYPHS := "x+/.~:HN@"

func line(hud, text: String, y: float, size: int, tint: Color, title := false):
	hud.draw_string(hud.serif if title else hud.mono,Vector2(0.,y),text,HORIZONTAL_ALIGNMENT_CENTER,hud.size.x,size,tint)

func caption(hud, value: String, tint := PALE):
	if value.is_empty(): return
	var px := 20
	var width: float = hud.mono.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var centre: Vector2 = hud.size * Vector2(.5,.86)
	var box := Rect2(centre - Vector2(width*.5+22,25),Vector2(width+44,50))
	hud.draw_rect(box,DARK)
	hud.draw_rect(Rect2(box.position,Vector2(3.,50.)),tint)
	line(hud,value,centre.y+7.,px,tint)

func banner(hud, top: String, bottom: String, alpha: float, tint := GOLD):
	var centre: Vector2 = hud.size*.5
	var unit := minf(1.,hud.size.x/1200.)
	line(hud,top,centre.y-35.*unit,roundi(24*unit),Color(tint,alpha))
	line(hud,bottom,centre.y+46.*unit,roundi(70*unit),Color(PALE,alpha),true)
	for side in [-1.,1.]:
		hud.draw_line(centre+Vector2(96.*side,-43.)*unit,centre+Vector2(204.*side,-43.)*unit,Color(tint,alpha*.65),1.5)
		hud.draw_circle(centre+Vector2(96.*side,-43.)*unit,2.4,Color(tint,alpha))

func cloud(hud, centre: Vector2, t: float, radius: float, tint: Color, count: int, lift := 0.):
	for i in count:
		var p := fposmod(i*.618+t,1.)
		var offset := Vector2.from_angle(i*2.4+t*.65) * (radius*p) - Vector2.UP * (-lift*p)
		hud.draw_char(hud.mono,centre+offset,GLYPHS[i%9],12,Color(tint,tint.a*sin(p*PI)))

func ring(hud, g, at: Vector3, radius: float, tint: Color, width := 1.5):
	var points := PackedVector2Array()
	for i in 49:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/48.)
		points.append(g.screen_pos(at+ray*radius))
	hud.draw_polyline(points,tint,width,true)

func weapon(hud,g,base: Vector3,tip: Vector3,amount: float):
	var a: Vector2 = g.screen_pos(base)
	var b: Vector2 = g.screen_pos(tip)
	var normal := (b-a).normalized().orthogonal()
	for side in [-1.,1.]:
		hud.draw_line(a+normal*side*4.,b,Color(GOLD,.48*amount),1.5,true)
	for i in 6:
		var p := fposmod(g.timer*.23+i/6.,1.)
		hud.draw_char(hud.mono,a.lerp(b,p)+Vector2(-3,4),"+x*/:o"[i],12,Color(GOLD,.86*amount*sin(p*PI)))

func edge_pointer(hud, point: Vector2, color: Color, label := ""):
	var middle: Vector2 = hud.size * .5
	var bounds := middle - Vector2(42.,136.)
	var delta := point - middle
	var scale := maxf(absf(delta.x)/bounds.x,absf(delta.y)/bounds.y)
	if scale < 1.: return
	var end := middle + delta/scale
	var d := delta.normalized()
	var n := d.orthogonal()
	hud.draw_colored_polygon(PackedVector2Array([end+d*9.,end-d*8.-n*6.,end-d*8.+n*6.]),color)
	if not label.is_empty():
		hud.draw_string(hud.mono,end-d*45.-Vector2(18,-5),label,HORIZONTAL_ALIGNMENT_LEFT,-1,16,color)

func vignette(hud):
	var outer := Color(.48,.01,.035,.78)
	var clear := Color(outer,0.)
	var corners := [Vector2.ZERO,Vector2(hud.size.x,0.),hud.size,Vector2(0.,hud.size.y)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i+1)%4]
		var inset_a := a.move_toward(hud.size*.5,155.)
		var inset_b := b.move_toward(hud.size*.5,155.)
		hud.draw_polygon(PackedVector2Array([a,b,inset_b,inset_a]),PackedColorArray([outer,outer,clear,clear]))

func world(hud,g):
	var h = g.home
	if h.stage == "interlude": return
	var l = h.ally
	var t: float = h.elapsed
	var hero: Vector2 = g.screen_pos(g.hero.position+Vector3.UP*1.35)
	var lini: Vector2 = g.screen_pos(g.story.lini.position+Vector3.UP*1.57)
	if g.mode == "run" and (l.down() or l.danger > 0. or g.hero.position.distance_to(g.story.lini.position) > 8.):
		edge_pointer(hud,lini,RED if l.down() else GOLD,"LINI")
	for step in l.steps:
		var foot: Vector2 = g.screen_pos(step.at)
		hud.draw_char(hud.mono,foot,"/" if step.side > 0 else "\\",14,Color(GOLD,.32*step.life))
	if h.enchanted and g.hero.visible:
		var amount := 1.-smoothstep(6.,11.,t) if h.stage == "escape" else 1.
		if g.pistol.equipped:
			weapon(hud,g,g.pistol.held.global_position,g.pistol.held.to_global(Vector3.FORWARD*.38),amount)
		else:
			var blade: Transform3D = g.pistol.sword.get_global_transform_interpolated()
			weapon(hud,g,blade*(Vector3.UP*.2),blade*(Vector3.UP*1.83),amount)
		for shot in g.knives.airborne: cloud(hud,g.screen_pos(shot.view.position),t*2.,13.,GOLD,8)
		for shot in g.pistol.rounds: cloud(hud,g.screen_pos(shot.view.position),t*2.,11.,GOLD,6)
	for f in g.foes:
		var ground: Vector2 = g.screen_pos(f.body.position)
		if f.emerging > 0.: edge_pointer(hud,ground,Color(RED,.42+.4*sin(f.emerging*14.)))
		if not Rect2(Vector2.ZERO,hud.size).grow(240.).has_point(ground): continue
		var torso: Vector2 = g.screen_pos(f.body.position+Vector3.UP*1.4*f.body.scale.y)
		if f.emerging > 0.:
			var rise := 1.-float(f.emerging)/1.5
			var radius := 85.*smoothstep(0.,.28,rise)
			for i in 12:
				var dir := Vector2.from_angle(2.4*i)*Vector2(1.,.38)
				var middle: Vector2 = ground + dir*radius*.5 + dir.orthogonal()*sin(i*4.)*11.
				var edge: Vector2 = ground+dir*radius
				hud.draw_polyline(PackedVector2Array([ground,middle,edge]),Color("#050406af"),8.)
				hud.draw_polyline(PackedVector2Array([ground,middle,edge]),Color(RED,sin(rise*PI)),1.5)
			cloud(hud,ground,rise,90.,Color("#251921"),80,100.)
			continue
		if f.cloak > .6: continue
		if f.eyes.visible and -f.body.basis.z.normalized().dot(g.camera.global_basis.z) > .28:
			for eye in f.eyes.get_children():
				var p: Vector2 = g.screen_pos(eye.global_position)
				hud.draw_circle(p,7.,Color("#f20e263c"))
				hud.draw_line(p-Vector2(3,0),p+Vector2(3,0),RED,2.)
		cloud(hud,torso,g.timer*.7,47.,Color("#231c24ac"),12,45.)
		if f.distortion > 0.:
			for i in 12:
				var a: Vector2 = torso + Vector2(-32.+sin(t*43.+i)*10.,i*8.-53.)
				hud.draw_line(a,a+Vector2(61.,0.),Color(.1,.05,.07,f.distortion),3.)
		for i in mini(6,f.fractures):
			var ray := Vector2.from_angle(i*2.4+.35)
			hud.draw_polyline(PackedVector2Array([torso,torso+ray*12.+ray.orthogonal()*5.,torso+ray*35.]),Color("#ffcf79bb"),1.3,true)
		if f.targeting_lini and f.windup:
			hud.draw_dashed_line(torso,lini,Color("#eb555e9b"),1.4,6.)
	if l.recovery > 0.:
		for i in 23:
			var p := fposmod(g.timer*1.5+i*.618,1.)
			hud.draw_char(hud.mono,lini.lerp(hero,p)+Vector2(sin(i)*9.,-sin(p*PI)*48.),"+",14,MINT if i%2 else GOLD)
	if l.grace > 0. or l.invulnerable > 0.: cloud(hud,hero,g.timer,73.,GOLD,36,32.)
	if l.touch > 0. or l.exhausted > 0.: cloud(hud,lini,g.timer,48.,GOLD,28,45.)
	if h.ward_hits > 0 or l.protection > 0.:
		hud.draw_arc(lini,76.,0.,TAU,64,Color("#96defdd6"),2.,true)
		ring(hud,g,g.story.lini.position,.94,MINT)
	if h.stage == "defend":
		for i in h.wards:
			var p: Vector2 = g.screen_pos(g.story.local(h.exit_at + Vector2((i*2.-1.)*2.,.6))+Vector3.UP*1.35)
			hud.draw_colored_polygon(PackedVector2Array([p+Vector2(-12,-12),p+Vector2(12,-12),p+Vector2(10,5),p+Vector2(0,14),p+Vector2(-10,5)]),Color("#76c8e1ba"))
		if l.channeling:
			for arm in g.story.lini.arms:
				cloud(hud,g.screen_pos(arm.to_global(Vector3.DOWN*.8)),t,28.,GOLD,18)


func scene(hud,g):
	var h = g.home
	var t: float = h.elapsed
	var area := Rect2(Vector2.ZERO,hud.size)
	match h.stage:
		"interlude":
			hud.draw_rect(area,Color(0.,0.,0.,smoothstep(0.,.86,t)*.94))
			if t < 7.:
				banner(hud,"LEVEL I","Completed",smoothstep(0.,1.,t)*(1.-smoothstep(5.5,7.,t)))
				line(hud,"♥",hud.size.y*.5+117.,37,Color(RED,1.-smoothstep(5.5,7.,t)))
			else: banner(hud,"LEVEL II","☠",1.,RED)
		"encounter":
			if t < .75: hud.draw_rect(area,Color(0.,0.,0.,1.-smoothstep(0.,.75,t)))
			if t > 2.85 and t < 3.74:
				var p: Vector2 = g.screen_pos(h.scenes.focus)
				p.y = lerpf(-30.,p.y,pow((t-2.85)/.89,2.))
				hud.draw_char(hud.mono,p,"@",38,RED)
		"counter":
			if t < 1.45: cloud(hud,g.screen_pos(h.smoke),t,68.,Color("#241924"),85,80.)
			if t > .55: caption(hud,"My sword went right through him…")
		"barrier":
			if t > 3.: caption(hud,"Lini: Let me try something.",GOLD)
		"awaken":
			var point: Vector2 = g.screen_pos(g.story.lini.arms[1].to_global(Vector3.DOWN*.81))
			cloud(hud,point,-t*.7,82.,GOLD,52)
			if t > 2.:
				weapon(hud,g,h.scenes.contact,h.scenes.contact.lerp(h.scenes.tip,smoothstep(3.,4.5,t)),1.)
			if t >= 4.5 and t < 5.5:
				ring(hud,g,g.hero.position,(t-4.5)*5.,Color(GOLD,5.5-t),4.)
			if t > 5.5: hud.draw_rect(area,Color(GOLD,.6*sin((t-5.5)*PI/1.3)))
		"title":
			if t < 1.: return
			for i in 8:
				var centre: Vector2 = hud.size * Vector2(.12+.107*i,.26+sin(i*12.)*.09)
				for sign_x in [-1,1]: hud.draw_circle(centre+Vector2(6.*sign_x,0.),2.,Color(RED,smoothstep(1.,1.6,t)))
			var a := smoothstep(1.5,2.4,t)*(1.-smoothstep(4.,4.8,t))
			hud.draw_rect(area,Color(0.,0.,0.,a*.72))
			banner(hud,"LEVEL II","The Long Way Home",a)
		"failed":
			hud.draw_rect(area,Color("#090409ec"))
			banner(hud,"RETURNING TO CHECKPOINT","Lini has fallen" if h.ally.down() else "You Died!",1.,RED)
		"escape":
			if t > 1. and t < 3.8: caption(hud,"Lini: Are we finally safe?")
			if t >= 4. and t < 7.: caption(hud,"We're going home.",GOLD)
			hud.draw_rect(area,Color(0.,0.,0.,smoothstep(12.,14.5,t)))

func status(hud,g):
	var h = g.home
	var l = h.ally
	var x: float = hud.size.x*.5
	hud.draw_rect(Rect2(24,278,270,62),DARK)
	hud.words(Vector2(42,304),"LINI         %d / 100" % ceili(l.hp),18,PALE)
	hud.bar(Vector2(42,317),232,l.hp/100.,MINT if l.hp > 30 else RED)
	if l.visibility > 0. and h.stage != "defend":
		for i in 5:
			var name: String = l.NAMES[i] if i < 4 else "Last Prayer"
			var value: String = ("1" if l.prayer else "0") if i == 4 else ("READY" if l.cooldowns[i] <= 0. else "%ds" % ceili(l.cooldowns[i]))
			hud.words(Vector2(42,367+23*i),"✦ %-14s %s" % [name,value],15,Color(GOLD,l.visibility))
	var arrow: String = h.arrow()
	hud.draw_rect(Rect2(x-112,26,224,40),DARK)
	line(hud,"EXIT  %s  %d %s" % [arrow,h.remaining(),"m" if g.perfect_mode else "km"],53,18,GOLD)
	if not g.perfect_mode and h.stage == "travel":
		hud.words(Vector2(hud.size.x-219,177),"M  Map  ·  %d left" % maxi(0,2-g.map_looks),15,GOLD)
	if h.stage == "defend":
		hud.draw_rect(Rect2(x-202,74,404,110),DARK)
		line(hud,"PROTECT LINI",99,17,GOLD)
		line(hud,"Opening the gate   %d%%" % int(100.*h.defence/h.hold_time),125,18,PALE)
		hud.bar(Vector2(x-169,135),338,h.defence/h.hold_time,GOLD)
		line(hud,"Double right-click  ·  50 coins  ·  %d left" % h.wards if h.ward_hits == 0 else "Lini's shield  ·  %d hits" % h.ward_hits,167,15,MINT)
	if l.down():
		vignette(hud)
		line(hud,"LINI HAS FALLEN",hud.size.y*.74,29,RED,true)
		if g.hero.position.distance_to(g.story.lini.position) > 1.5:
			caption(hud,"Reach Lini  ·  %ds left" % ceili(l.fallen),RED)
		else: caption(hud,"Hold E for 2s  ·  %ds left" % ceili(l.fallen),GOLD)
		hud.bar(Vector2(x-130,hud.size.y*.91),260,l.rescue/2.,MINT)
	elif h.stage == "lesson": caption(hud,"Right-click  ·  Activate Shield — Protect Lini",GOLD)
	elif h.stage == "first": caption(hud,"Attack the red-eyed soldier")
	elif g.hero.position.distance_to(g.story.lini.position) > 8.: caption(hud,"Stay close to Lini.",RED)
	elif h.stage == "defend" and h.defence >= h.hold_time and g.foes.is_empty(): caption(hud,"Reach the exit together.",GOLD)
	elif h.interrupt > 0.: caption(hud,"Casting interrupted  ·  Protect Lini!",RED)
	elif l.danger > 0.: caption(hud,"Lini is under attack!",RED)
	elif not g.story.caption.is_empty(): hud.story_caption()
	elif g.notice_time > 0.: caption(hud,g.notice,GOLD)
