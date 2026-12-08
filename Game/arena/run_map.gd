extends Control

var game
const PAPER := Color("#e9e2d2")
const GOLD := Color("#d8b779")
const MINT := Color("#88c7ab")
const SILVER := Color("#a6b5bc")
const MAP_INK := Color("#19130e")
const MAP_FIELD := Color("#211910")
const MAP_EDGE := Color("#977448")
const MAP_LINE := Color("#493823")
const MAP_LAND := Color("#2c2116")

func _ready():
	var shade := ColorRect.new()
	shade.color = Color("#05080deb")
	game.ui.stretch(shade, self)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", game.ui.slab(Color("#17130f"), MAP_EDGE, 1, 22))
	game.ui.anchored(panel, shade, .5, .5, .5, .5, -520, -360, 520, 360)
	var stack: VBoxContainer = game.ui.vbox(panel, 10)
	stack.add_child(game.ui.text("Route map" if game.story_run else "Arena map", 36, PAPER, game.ui.serif))
	var subtitle := "Face the Truth  ·  1,000 km to the palace" if game.story_run else "Practice  ·  Arena and supplies"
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

func label_box(baseline: Vector2, text_size: Vector2) -> Rect2:
	return Rect2(baseline - Vector2(4, text_size.y + 3), text_size + Vector2(8, 7))

func draw_clear_label(chart: Control, anchor: Vector2, value: String, color: Color, plot: Rect2, occupied: Array[Rect2]) -> bool:
	var text_size: Vector2 = game.ui.mono.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	var left := -text_size.x - 14.0
	var up := -text_size.y - 14.0
	var down := text_size.y + 18.0
	var offsets := [
		Vector2(14, -6), Vector2(14, down), Vector2(left, -6), Vector2(left, down),
		Vector2(-text_size.x * .5, up), Vector2(-text_size.x * .5, down),
		Vector2(18, -text_size.y * .5), Vector2(-text_size.x - 18, -text_size.y * .5),
		Vector2(28, up), Vector2(-text_size.x - 28, down)
	]
	var safe := plot.grow(-4)
	for offset in offsets:
		var baseline: Vector2 = anchor + offset
		var box := label_box(baseline, text_size)
		if not safe.encloses(box): continue
		var collision := false
		for other in occupied:
			if box.intersects(other):
				collision = true
				break
		if collision: continue
		chart.draw_rect(box, Color("#17120ee8"))
		chart.draw_rect(box, Color("#705832"), false, 1.0)
		chart.draw_string(game.ui.mono, baseline, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)
		occupied.append(box)
		return true
	return false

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

func marker(chart: Control, at: Vector2, kind: String):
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
			chart.draw_rect(Rect2(at - Vector2(8, 7), Vector2(16, 14)), Color("#b9a477"))
			chart.draw_line(at + Vector2(-9, -8), at, GOLD, 2)
			chart.draw_line(at, at + Vector2(9, -8), GOLD, 2)
		_:
			chart.draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), SILVER)

func draw_compass(chart: Control, center: Vector2):
	chart.draw_circle(center, 23, MAP_EDGE, false, 1.0, true)
	chart.draw_circle(center, 3, GOLD)
	for spoke in range(8):
		var angle := TAU * float(spoke) / 8.0 - PI * .5
		var tip := center + Vector2(cos(angle), sin(angle)) * (20.0 if spoke % 2 == 0 else 13.0)
		chart.draw_line(center, tip, MAP_EDGE, 1.0, true)
	var north := PackedVector2Array([center + Vector2(0, -21), center + Vector2(-4, -3), center, center + Vector2(4, -3)])
	chart.draw_colored_polygon(north, GOLD)

func draw_map(chart: Control):
	chart.draw_rect(Rect2(Vector2.ZERO, chart.size), MAP_INK)
	var outer := Rect2(Vector2(7, 7), chart.size - Vector2(14, 14))
	chart.draw_rect(outer, Color("#302316"))
	chart.draw_rect(outer.grow(-2), MAP_EDGE, false, 1.5)
	chart.draw_rect(outer.grow(-7), Color("#6e5433"), false, 1.0)
	for corner in [outer.position, Vector2(outer.end.x, outer.position.y), outer.end, Vector2(outer.position.x, outer.end.y)]:
		chart.draw_circle(corner, 2.5, GOLD)
	var plot := Rect2(Vector2(29, 27), chart.size - Vector2(58, 54))
	if plot.size.x < 1 or plot.size.y < 1: return
	chart.draw_rect(plot, MAP_FIELD)
	chart.draw_rect(plot, Color("#77603c"), false, 1.0)
	var origin: Vector3 = game.story.origin()
	var story = game.story
	var at: Vector2 = story.route(game.hero.position + origin)
	var points := current_world_points(at, origin)
	var world := map_bounds(points)

	# Hand-drawn land shapes and curved sea marks give the route chart an old-map feel.
	var landforms := [
		[Vector2(.02, .10), Vector2(.21, .05), Vector2(.34, .12), Vector2(.30, .23), Vector2(.39, .31), Vector2(.29, .40), Vector2(.35, .51), Vector2(.24, .61), Vector2(.28, .73), Vector2(.16, .86), Vector2(.03, .80), Vector2(.09, .65), Vector2(.01, .52)],
		[Vector2(.98, .13), Vector2(.83, .08), Vector2(.72, .16), Vector2(.76, .28), Vector2(.66, .37), Vector2(.73, .48), Vector2(.64, .60), Vector2(.77, .67), Vector2(.71, .81), Vector2(.88, .89), Vector2(.98, .78), Vector2(.92, .63), Vector2(1.0, .48)]
	]
	for shape in landforms:
		var land := PackedVector2Array()
		for uv in shape: land.append(plot.position + uv * plot.size)
		chart.draw_colored_polygon(land, MAP_LAND)
		land.append(land[0])
		chart.draw_polyline(land, Color("#735a37"), 1.2, true)
	for band in range(10):
		var sea_line := PackedVector2Array()
		for step_id in range(41):
			var t := float(step_id) / 40.0
			var x := plot.position.x + plot.size.x * t
			var y := plot.position.y + plot.size.y * (float(band + 1) / 11.0) + sin(t * TAU * 1.6 + band * .82) * 3.2
			sea_line.append(Vector2(x, y))
		chart.draw_polyline(sea_line, Color("#59452d55"), 1.0, true)
	for side in [-1, 1]:
		for ridge in range(5):
			var contour := PackedVector2Array()
			for step_id in range(29):
				var t := float(step_id) / 28.0
				var x := plot.position.x + plot.size.x * (0.04 + t * .29) if side < 0 else plot.position.x + plot.size.x * (.67 + t * .29)
				var y := plot.position.y + plot.size.y * (.12 + float(ridge) * .15) + sin(t * TAU + ridge * .7) * 5.0
				contour.append(Vector2(x, y))
			chart.draw_polyline(contour, Color("#81674466"), 1.0, true)
	draw_compass(chart, plot.position + Vector2(47, 47))

	if game.story_run:
		var route_line := PackedVector2Array()
		for step_id in range(41):
			var t := float(step_id) / 40.0
			var y := lerpf(story.GATE.y, story.MANSION.y, t)
			var bend := sin(t * TAU * 1.4) * plot.size.x * .012
			route_line.append(project(Vector2(bend * world.size.x / plot.size.x, y), world, plot))
		chart.draw_polyline(route_line, Color("#5c482e"), 8.0, true)
		for step_id in range(route_line.size() - 1):
			if step_id % 2 == 0: chart.draw_line(route_line[step_id], route_line[step_id + 1], GOLD, 1.5, true)

	var entries: Array[Dictionary] = []
	if game.story_run:
		entries.append({"point": story.GATE, "kind": "gate", "name": "GATE"})
		entries.append({"point": story.MANSION, "kind": "mansion", "name": "PALACE"})
	if not game.pistol.owned:
		entries.append({"point": story.route(game.pistol.stall.position + origin), "kind": "pistol", "name": "PISTOL"})
	if not game.knives.owned:
		entries.append({"point": story.route(game.knives.stall.position + origin), "kind": "knives", "name": "KNIVES"})
	if game.pistol.ammo_crate.visible:
		entries.append({"point": story.route(game.pistol.ammo_crate.position + origin), "kind": "ammo", "name": "AMMO"})
	for pickup in game.shops:
		if pickup.visible: entries.append({"point": story.route(pickup.position + origin), "kind": "shield", "name": ""})
	entries.append({"point": at, "kind": "you", "name": "YOU"})
	entries.append({"point": Vector2.ZERO, "kind": "spawn", "name": "START"})

	var used_symbols: Array[Rect2] = []
	var label_jobs: Array[Dictionary] = []
	var symbol_offsets := [Vector2.ZERO, Vector2(-16, -15), Vector2(16, -15), Vector2(-16, 15), Vector2(16, 15), Vector2(0, -23), Vector2(0, 23), Vector2(-23, 0), Vector2(23, 0), Vector2(-30, -22), Vector2(30, 22)]
	for entry in entries:
		var exact: Vector2 = project(entry.point, world, plot)
		var placed := exact
		for offset in symbol_offsets:
			var candidate: Vector2 = exact + offset
			var bounds := Rect2(candidate - Vector2(11, 11), Vector2(22, 22))
			var collision := not plot.grow(-2).encloses(bounds)
			for other in used_symbols:
				if bounds.intersects(other):
					collision = true
					break
			if not collision:
				placed = candidate
				break
		if placed.distance_to(exact) > 1.0: chart.draw_line(exact, placed, MAP_EDGE, 1.0, true)
		marker(chart, placed, entry.kind)
		used_symbols.append(Rect2(placed - Vector2(11, 11), Vector2(22, 22)))
		if not entry.name.is_empty(): label_jobs.append({"at": placed, "name": entry.name, "color": GOLD if entry.kind in ["pistol", "knives", "ammo"] else PAPER})

	var occupied_labels: Array[Rect2] = []
	for reserved in used_symbols: occupied_labels.append(reserved)
	for job in label_jobs:
		draw_clear_label(chart, job.at, job.name, job.color, plot, occupied_labels)
