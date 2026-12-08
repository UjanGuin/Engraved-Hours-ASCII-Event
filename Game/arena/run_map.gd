extends Control

var game
const PAPER := Color("#e9e2d2")
const GOLD := Color("#d8b779")
const MINT := Color("#88c7ab")
const SILVER := Color("#a6b5bc")

func _ready():
	var shade := ColorRect.new()
	shade.color = Color("#05080deb")
	game.ui.stretch(shade, self)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", game.ui.slab(Color("#13191d"), GOLD, 1, 24))
	game.ui.anchored(panel, shade, .5, .5, .5, .5, -485, -310, 485, 310)
	var stack: VBoxContainer = game.ui.vbox(panel, 12)
	stack.add_child(game.ui.text("Palace map" if game.story_run else "Practice map", 38, PAPER, game.ui.serif))
	stack.add_child(game.ui.text("One look per run. The fight is paused while this map is open.", 18, SILVER))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(columns)
	add_chart(columns, true)
	add_chart(columns, false)
	stack.add_child(game.ui.text("● You    ■ Landmark    ◆ Pistol    + Shield    ▪ Ammo    ▲ Knives", 17, PAPER, game.ui.mono))
	game.ui.button(stack, "Close map     M / Esc", game.resume_run, true)

func add_chart(parent: Control, is_overview: bool):
	var chart := Control.new()
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart.draw.connect(draw_chart.bind(chart, is_overview))
	chart.resized.connect(chart.queue_redraw)
	parent.add_child(chart)

func project(at: Vector2, world: Rect2, plot: Rect2) -> Vector2:
	var uv := (at - world.position) / world.size
	return plot.position + Vector2(uv.x, 1.0 - uv.y) * plot.size

func label(chart: Control, at: Vector2, value: String, color := PAPER):
	chart.draw_string(game.ui.mono, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, color)

func marker(chart: Control, plot: Rect2, world: Rect2, point: Vector2, kind: String, name := ""):
	if not world.grow(.01).has_point(point): return
	var at := project(point, world, plot)
	var tint := PAPER
	match kind:
		"you": chart.draw_circle(at, 5, PAPER)
		"shield":
			tint = MINT
			chart.draw_line(at - Vector2(4, 0), at + Vector2(4, 0), tint, 2)
			chart.draw_line(at - Vector2(0, 4), at + Vector2(0, 4), tint, 2)
		"pistol":
			tint = GOLD
			chart.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(6, 0), at + Vector2(0, 6), at + Vector2(-6, 0)]), tint)
		"ammo":
			tint = GOLD
			chart.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), tint)
		"knives":
			tint = GOLD
			chart.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(5, 4), at + Vector2(-5, 4)]), tint)
		_:
			tint = SILVER
			chart.draw_rect(Rect2(at - Vector2(5, 4), Vector2(10, 8)), tint)
	if not name.is_empty():
		var width: float = game.ui.mono.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var x := at.x + 10 if at.x + width + 12 < plot.end.x else at.x - width - 10
		label(chart, Vector2(maxf(plot.position.x, x), clampf(at.y - 8, plot.position.y + 12, plot.end.y)), name, tint)

func draw_chart(chart: Control, is_overview: bool):
	chart.draw_rect(Rect2(Vector2.ZERO, chart.size), Color("#0a1015"))
	chart.draw_rect(Rect2(Vector2.ZERO, chart.size), Color("#39444a"), false)
	label(chart, Vector2(14, 23), "OVERVIEW" if is_overview else "NEARBY", GOLD)
	var plot := Rect2(Vector2(27, 42), chart.size - Vector2(54, 64))
	if plot.size.x < 1 or plot.size.y < 1: return
	for n in range(7):
		var fraction := n / 6.0
		var x := plot.position.x + plot.size.x * fraction
		var y := plot.position.y + plot.size.y * fraction
		chart.draw_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y), Color("#202b30"))
		chart.draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color("#202b30"))
	var story = game.story
	var origin: Vector3 = story.origin()
	var at: Vector2 = story.route(game.hero.position + origin)
	var pistol: Vector2 = story.route(game.pistol.stall.position + origin)
	var world := Rect2(at - Vector2(37, 34), Vector2(74, 68))
	if is_overview:
		var from := Vector2.ZERO.min(at)
		var to := Vector2.ZERO.max(at)
		if not game.pistol.owned:
			from = from.min(pistol)
			to = to.max(pistol)
		if game.story_run: to = to.max(story.MANSION)
		world = Rect2(from - Vector2(22, 24), to - from + Vector2(44, 48))
		if game.story_run:
			chart.draw_dashed_line(project(story.GATE, world, plot), project(story.MANSION, world, plot), Color("#735e43"), 2, 7)
		marker(chart, plot, world, Vector2.ZERO, "spawn", "Start")
	else:
		var center := Vector2i(roundi((game.hero.position.x + origin.x) / game.GRID), roundi((game.hero.position.z + origin.z) / game.GRID))
		for y in range(center.y - 5, center.y + 6):
			for x in range(center.x - 5, center.x + 6):
				if not game.shield_available(Vector2i(x, y)): continue
				marker(chart, plot, world, story.route(game.shield_world(Vector2i(x, y))), "shield")
	if game.story_run:
		marker(chart, plot, world, story.GATE, "gate", "Gate")
		var mansion_label := "Mansion (knives inside)" if not game.knives.owned else "Mansion"
		marker(chart, plot, world, story.MANSION if is_overview else story.DOOR, "mansion", mansion_label if is_overview else "Mansion")
	if not game.pistol.owned: marker(chart, plot, world, pistol, "pistol", "Pistol")
	if not game.knives.owned and not is_overview:
		marker(chart, plot, world, story.route(game.knives.stall.position + origin), "knives", "Knives")
	if game.pistol.ammo_crate.visible:
		marker(chart, plot, world, story.route(game.pistol.ammo_crate.position + origin), "ammo", "Ammo")
	marker(chart, plot, world, at, "you", "You")
