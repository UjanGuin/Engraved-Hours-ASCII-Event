extends Control

var game
const PAPER := Color("#e9e2d2")
const GOLD := Color("#d8b779")
const MINT := Color("#88c7ab")
const SILVER := Color("#a6b5bc")
const MAP_INK := Color("#11191b")
const MAP_LINE := Color("#253033")

func _ready():
	var shade := ColorRect.new()
	shade.color = Color("#05080deb")
	game.ui.stretch(shade, self)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", game.ui.slab(Color("#13191d"), GOLD, 1, 22))
	game.ui.anchored(panel, shade, .5, .5, .5, .5, -520, -360, 520, 360)
	var stack: VBoxContainer = game.ui.vbox(panel, 10)
	stack.add_child(game.ui.text("Route map" if game.story_run else "Arena map", 36, PAPER, game.ui.serif))
	var subtitle := "Face the Truth  ·  1,000 km to the palace  ·  One look per run" if game.story_run else "Practice  ·  Shows your start, equipment, and nearby shields"
	stack.add_child(game.ui.text(subtitle, 17, SILVER))
	var chart := Control.new()
	chart.custom_minimum_size = Vector2(920, 385)
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart.draw.connect(draw_map.bind(chart))
	chart.resized.connect(chart.queue_redraw)
	stack.add_child(chart)
	stack.add_child(game.ui.text("● You     ■ Landmark     ◆ Pistol     ▲ Knives     + Shield     ▪ Ammo", 16, PAPER, game.ui.mono))
	game.ui.button(stack, "Close map     M / Esc", game.resume_run, true)

func project(at: Vector2, world: Rect2, plot: Rect2) -> Vector2:
	var uv := (at - world.position) / world.size
	return plot.position + Vector2(uv.x, 1.0 - uv.y) * plot.size

func label(chart: Control, at: Vector2, value: String, color := PAPER, size := 15):
	chart.draw_string(game.ui.mono, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func current_world_points(at: Vector2, origin: Vector3) -> Array[Vector2]:
	var story = game.story
	var points: Array[Vector2] = [Vector2.ZERO, at]
	if game.story_run:
		points.append(story.GATE)
		points.append(story.MANSION)
	if not game.pistol.owned: points.append(story.route(game.pistol.stall.position + origin))
	if not game.knives.owned: points.append(story.route(game.knives.stall.position + origin))
	if game.pistol.ammo_crate.visible: points.append(story.route(game.pistol.ammo_crate.position + origin))
	for pickup in game.shops:
		if pickup.visible: points.append(story.route(pickup.position + origin))
	return points

func map_bounds(points: Array[Vector2]) -> Rect2:
	var low := points[0]
	var high := points[0]
	for point in points:
		low = low.min(point)
		high = high.max(point)
	if game.story_run:
		low.x = minf(low.x, -22.0)
		high.x = maxf(high.x, 22.0)
		low.y = minf(low.y, -85.0)
		high.y = maxf(high.y, game.story.MANSION.y + 55.0)
	else:
		low -= Vector2(18, 18)
		high += Vector2(18, 18)
	if high.x - low.x < 32.0:
		low.x -= 16.0
		high.x += 16.0
	if high.y - low.y < 32.0:
		low.y -= 16.0
		high.y += 16.0
	return Rect2(low, high - low)

func marker(chart: Control, plot: Rect2, world: Rect2, point: Vector2, kind: String, name := "", offset := Vector2(10, -8)):
	if not world.grow(.01).has_point(point): return
	var at := project(point, world, plot)
	match kind:
		"you":
			chart.draw_circle(at, 7, PAPER)
			chart.draw_arc(at, 11, 0, TAU, 24, GOLD, 1.5, true)
		"shield":
			chart.draw_line(at - Vector2(5, 0), at + Vector2(5, 0), MINT, 3, true)
			chart.draw_line(at - Vector2(0, 5), at + Vector2(0, 5), MINT, 3, true)
		"pistol":
			chart.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(7, 0), at + Vector2(0, 7), at + Vector2(-7, 0)]), GOLD)
		"knives":
			chart.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(7, 6), at + Vector2(-7, 6)]), GOLD)
		"ammo":
			chart.draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), GOLD)
		"gate":
			chart.draw_rect(Rect2(at - Vector2(6, 5), Vector2(12, 10)), SILVER)
			chart.draw_line(at + Vector2(-5, -8), at + Vector2(5, -8), GOLD, 2)
		"mansion":
			chart.draw_rect(Rect2(at - Vector2(8, 7), Vector2(16, 14)), Color("#818b8b"))
			chart.draw_line(at + Vector2(-9, -8), at, GOLD, 2)
			chart.draw_line(at, at + Vector2(9, -8), GOLD, 2)
		_:
			chart.draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), SILVER)
	if not name.is_empty(): label(chart, at + offset, name, GOLD if kind in ["pistol", "knives"] else PAPER, 15)

func draw_map(chart: Control):
	chart.draw_rect(Rect2(Vector2.ZERO, chart.size), MAP_INK)
	chart.draw_rect(Rect2(Vector2(7, 7), chart.size - Vector2(14, 14)), Color("#59604f"), false, 1.0)
	var plot := Rect2(Vector2(28, 28), chart.size - Vector2(56, 56))
	if plot.size.x < 1 or plot.size.y < 1: return
	var origin: Vector3 = game.story.origin()
	var story = game.story
	var at: Vector2 = story.route(game.hero.position + origin)
	var pistol: Vector2 = story.route(game.pistol.stall.position + origin)
	var knives: Vector2 = story.route(game.knives.stall.position + origin)
	var points := current_world_points(at, origin)
	var world := map_bounds(points)
	for n in range(8):
		var t := float(n) / 7.0
		var x := plot.position.x + plot.size.x * t
		var y := plot.position.y + plot.size.y * t
		chart.draw_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y), MAP_LINE, 1.0)
		chart.draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), MAP_LINE, 1.0)
	for side in [-1, 1]:
		for band in range(5):
			var contour := PackedVector2Array()
			for step_id in range(33):
				var t := float(step_id) / 32.0
				var x := plot.position.x + plot.size.x * t
				var y := plot.position.y + plot.size.y * (float(band + 1) / 6.0) + sin(t * TAU + band * .65) * 12.0
				if (side < 0 and t < .46) or (side > 0 and t > .54): contour.append(Vector2(x, y))
			if contour.size() > 1: chart.draw_polyline(contour, Color("#1d292b"), 1.0, true)
	if game.story_run:
		var route_line := PackedVector2Array()
		for step_id in range(33):
			var t := float(step_id) / 32.0
			var y := lerpf(story.GATE.y, story.MANSION.y, t)
			route_line.append(project(Vector2(0, y), world, plot))
		chart.draw_polyline(route_line, Color("#36413c"), 11.0, true)
		chart.draw_polyline(route_line, Color("#907c55"), 1.5, true)
		var gate_at := project(story.GATE, world, plot)
		chart.draw_line(gate_at + Vector2(-38, 0), gate_at + Vector2(38, 0), Color("#788080"), 2.0, true)
		marker(chart, plot, world, story.GATE, "gate", "GATE", Vector2(14, -9))
		marker(chart, plot, world, story.MANSION, "mansion", "PALACE", Vector2(14, -4))
		label(chart, plot.position + Vector2(12, 22), "N  ↑", GOLD, 17)
	if not game.pistol.owned: marker(chart, plot, world, pistol, "pistol", "PISTOL", Vector2(12, -8))
	if not game.knives.owned: marker(chart, plot, world, knives, "knives", "KNIVES", Vector2(-62, 19))
	if game.pistol.ammo_crate.visible:
		marker(chart, plot, world, story.route(game.pistol.ammo_crate.position + origin), "ammo", "AMMO")
	for pickup in game.shops:
		if pickup.visible: marker(chart, plot, world, story.route(pickup.position + origin), "shield")
	marker(chart, plot, world, at, "you", "YOU", Vector2(12, -12))
	marker(chart, plot, world, Vector2.ZERO, "spawn", "START", Vector2(-55, 17))
	label(chart, Vector2(chart.size.x - 74, chart.size.y - 12), "MAP", GOLD, 13)
