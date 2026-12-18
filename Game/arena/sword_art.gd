extends Control

const A = preload("res://arena/armoury.gd")
var index := 0
var large := false
var time := 0.
var halo: GradientTexture2D

static func coin(view: Control, center: Vector2, radius: float):
	view.draw_circle(center + Vector2.DOWN*1.6,radius,Color("#966026"),true,-1.,true)
	view.draw_circle(center,radius,Color("#ffdb85"),true,-1.,true)
	view.draw_circle(center,radius*.78,Color("#c38937"),true,-1.,true)
	view.draw_arc(center,radius*.76,.3,4.3,28,Color("#8e5721"),1.3,true)
	var dx := Vector2.RIGHT*radius*.34
	var dy := Vector2.DOWN*radius*.44
	var stamp := PackedVector2Array([center-dx-dy,center+dx-dy,center-dx+dy,center+dx+dy,center-dx-dy])
	view.draw_polyline(stamp,Color("#ffdf8f"),maxf(1.5,radius*.15),true)

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo = GradientTexture2D.new()
	halo.width = 256
	halo.height = 256
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(.5,.5)
	halo.fill_to = Vector2(1.,.5)
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0.,.5,1.])
	halo.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.32),Color.TRANSPARENT])

func _process(dt: float):
	time += dt
	queue_redraw()

func polygon(points: Array, color: Color):
	draw_colored_polygon(PackedVector2Array(points),color)

func gem(at: Vector2, w: float, h: float, colour: Color):
	var left := at - Vector2.RIGHT*w
	var right := at + Vector2.RIGHT*w
	var top := at - Vector2.DOWN*h
	var bottom := at + Vector2.DOWN*h
	polygon([left,top,bottom],colour.lightened(.32))
	polygon([top,right,bottom],colour.darkened(.28))

func _draw():
	var tint: Color = A.COLORS[index]
	var center := size*.5
	var unit := minf(size.x/216.,size.y/158.)
	var r := 76.*unit
	draw_texture_rect(halo,Rect2(center-Vector2.ONE*r,Vector2.ONE*2.*r),false,Color(tint,.21))
	if large:
		draw_arc(center,r*.9,0,TAU,96,Color(tint,.21),1.,true)
		draw_arc(center,r*.82,0,TAU,96,Color(tint,.10),1.,true)
		for i in 48:
			var dir := Vector2.from_angle(TAU*i/48.)
			draw_line(center+dir*r*.9,center+dir*r*(.84 if i%6==0 else .88),Color(tint,.31),1.,true)
		for i in 4:
			gem(center+Vector2.from_angle(i*PI*.5)*r*.9,3.,5.,tint)
	for i in (38 if large else 12):
		var phase := fposmod(i*.618+time*.18,1.)
		var spark := Vector2(174.*(fposmod(i*.371,1.)-.5),62.-phase*126.)
		var light := Color(tint,sin(PI*phase)*.65)
		var p := center+spark*unit
		draw_rect(Rect2(p,Vector2.ONE*(2. if large else 1.5)),light)
		if i%7==0:
			draw_line(p-Vector2.UP*3.,p+Vector2.UP*3.,light,1.,true)
			draw_line(p-Vector2.RIGHT*3.,p+Vector2.RIGHT*3.,light,1.,true)
	draw_set_transform(center+Vector2.UP*sin(time*1.6+index)*unit*1.4,.79,Vector2.ONE*unit)
	var width: float = [7.,9.,5.,7.,8.,11.][index]
	var metal := Color("#d6ac6c") if index in [A.STEEL,A.JADE,A.EMBER,A.SUN] else Color("#acbad8")
	var dark := tint.darkened(.74)
	var bright := tint.lightened(.65)
	var hilt := Vector2(0,46)
	if index != A.STEEL:
		for side: float in [-1.,1.]:
			for i in 16:
				var y := 40.-i*6.7
				var a := i*1.74+side*3.-time*4.2
				var x: float = side*(width-1.+2.*sin(a))
				var tip := Vector2(x+side*(5.+4.*sin(a)),y-11.)
				if index == A.EMBER:
					tip += Vector2(4.*sin(a*2.),-9.-6.*sin(a*.7))
					var root := Vector2(side*width,y)
					var flicker := Vector2(side*(7.+3.*sin(a)),-7.)
					polygon([root+Vector2.DOWN*5.,root+flicker,tip],Color("#ff591d86"))
					polygon([root,root+flicker*.72,root.lerp(tip,.6)],Color("#ffbe505c"))
				elif index == A.RIME: tip.x += side*5.
				elif index == A.DUSK: tip.x += 5.*sin(a*.3)
				polygon([Vector2(x*.48,y+5.),Vector2(x+side*3.,y-3.),tip],Color(tint,.24+.16*sin(a)))
	# Forged facets, a darker central channel and an asymmetric point.
	var tip := Vector2(0,-80)
	var bevel := -56.
	var bend := 0.
	match index:
		A.RIME: bevel = -42.
		A.DUSK: tip.x = 9.
		A.JADE: bend = 6.
		A.EMBER: tip.x = -5.
		A.SUN: bevel = -63.
	for side in [-1.,1.]:
		var shoulder := Vector2(width*side,40)
		var edge := Vector2(width*side+bend,bevel)
		var mid := Vector2(bend*.7,bevel+6.)
		var color := tint.lightened(.16) if side < 0 else tint.darkened(.42)
		polygon([Vector2(0,44),shoulder,edge,tip,mid],color)
		draw_polyline(PackedVector2Array([shoulder,edge,tip]),bright if side < 0 else tint,1.35,true)
		if index in [A.SUN,A.RIME]:
			for j in 3:
				var y := 32.-j*12.
				polygon([Vector2(width*side,y),Vector2((width+4.-j)*side,y-12.),Vector2((width-3.)*side,y-6.)],metal if index==A.SUN else tint)
	draw_line(Vector2(0,40),Vector2(bend*.7,bevel+6.),dark,2.,true)
	for i in 3: gem(Vector2(bend*.15,22.-i*10.),2.,4.,bright)
	draw_line(hilt,Vector2(0,76),dark,8.,true)
	for i in 6:
		var y := 50.+i*4.
		draw_line(Vector2(-3.,y),Vector2(3.,y-2.),metal.darkened(.22),1.5,true)
	gem(Vector2(0,77),6.,7.,metal)
	gem(Vector2(0,77),3.,4.,tint)
	for side in [-1.,1.]:
		var wing: float = [3.,15.,20.,10.,14.,22.][index]
		polygon([Vector2(0,48),Vector2(side*19.,46.),Vector2(side*25.,43.-wing),Vector2(side*14.,39.),Vector2(0,39.)],metal)
		polygon([Vector2(0,48),Vector2(side*19.,46.),Vector2(side*25.,43.-wing),Vector2(side*14.,43.)],metal.darkened(.45))
		if index in [A.DUSK,A.SUN,A.JADE]:
			gem(Vector2(side*14.,36.),4.,9.,tint)
	gem(Vector2(0,43),10.,12.,metal)
	gem(Vector2(0,43),7.,9.,dark)
	gem(Vector2(0,43),4.,6.,tint)
	draw_set_transform(Vector2.ZERO)
