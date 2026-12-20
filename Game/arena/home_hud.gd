extends RefCounted

const GOLD := Color("#ffd38a")
const RED := Color("#ed525b")
const PALE := Color("#f0e9db")
const DARK := Color("#06090bea")
const MINT := Color("#80e5be")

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
	var lini: Vector2 = g.screen_pos(g.story.lini.position+Vector3.UP*1.57)
	if g.mode == "run":
		edge_pointer(hud,lini,RED if l.down() else GOLD,"LINI")
		for marker in g.perfect.markers:
			if not marker.is_visible_in_tree(): continue
			var spot: Vector2 = g.screen_pos(marker.position + Vector3.UP * 1.62)
			if Rect2(98,125,hud.size.x-196,hud.size.y-220).has_point(spot):
				hud.words(spot-Vector2(77,0),"CHECKPOINT · 25",16,GOLD)
	for f in g.foes:
		if f.emerging > 0.:
			edge_pointer(hud,g.screen_pos(f.body.position),Color(RED,.42+.4*sin(f.emerging*14.)))
	if h.stage == "defend":
		for i in h.wards:
			var p: Vector2 = g.screen_pos(g.story.local(h.exit_at + Vector2((i*2.-1.)*2.,.6))+Vector3.UP*1.35)
			hud.draw_colored_polygon(PackedVector2Array([p+Vector2(-12,-12),p+Vector2(12,-12),p+Vector2(10,5),p+Vector2(0,14),p+Vector2(-10,5)]),Color("#76c8e1ba"))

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
		"awaken":
			if t < 1.65: caption(hud,"Lini: Let me try something.",GOLD)
		"title":
			if t < 1.: return
			var a := smoothstep(1.5,2.4,t)*(1.-smoothstep(4.,4.8,t))
			hud.draw_rect(area,Color(0.,0.,0.,a*.72))
			banner(hud,"LEVEL II","The Long Way Home",a)
		"failed":
			hud.draw_rect(area,Color("#090409ec"))
			banner(hud,"RETURNING TO CHECKPOINT" if h.has_checkpoint else "NO CHECKPOINT","Lini has fallen" if h.ally.down() else "You Died!",1.,RED)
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
		else:
			var cost := ceili(l.rescue_cost())
			var price := "  ·  %d HP" % cost if cost > 0 else ""
			caption(hud,"Hold E for 2s%s  ·  %ds left" % [price,ceili(l.fallen)],GOLD)
		hud.bar(Vector2(x-130,hud.size.y*.91),260,l.rescue/2.,MINT)
	elif h.stage in ["counter","lesson"]:
		var pulse := .5+.5*cos(h.elapsed*5.2)
		var tint: Color = GOLD.lerp(PALE,maxf(pulse*.73,h.hint_flash/.52))
		if l.hurt > 0.: tint = tint.lerp(RED,l.hurt/.4)
		var hint := "My attacks pass through him!" if h.stage == "counter" else "Shield Lini  ·  Right-click or Enter"
		caption(hud,hint,tint)
	elif h.stage == "first": caption(hud,"Attack the red-eyed soldier")
	elif g.hero.position.distance_to(g.story.lini.position) > 8.: caption(hud,"Stay close to Lini.",RED)
	elif h.stage == "defend" and h.defence >= h.hold_time and g.foes.is_empty(): caption(hud,"Reach the exit together.",GOLD)
	elif h.interrupt > 0.: caption(hud,"Casting interrupted  ·  Protect Lini!",RED)
	elif l.danger > 0.: caption(hud,"Lini is under attack!",RED)
	elif not g.story.caption.is_empty(): hud.story_caption()
	elif g.notice_time > 0.: caption(hud,g.notice,GOLD)
