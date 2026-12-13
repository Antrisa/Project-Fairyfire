extends SceneTree
# Run with a rendering driver. Draw the production encounter at fixed timestamps
# on a transparent table, independent of monitor refresh and player saves.
const Host = preload("res://scripts/host.gd")
const Game = preload("res://scripts/arcade_cards.gd")
const Intro = preload("res://scripts/boss_intro.gd")
var view := SubViewport.new()
var canvas := Node2D.new()
var host := Host.new()
var game
var failed := false
var checks := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed = true
		push_error(what)


func _initialize() -> void:
	call_deferred("_run")


func _draw() -> void:
	game._draw_af_encounter(Rect2(0, -149, 456, 319))


func _frame(age: float) -> Image:
	game.clock = game.af_at + age
	canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()


# Compare the bright strokes, not the glowing enamel underneath them. Permit
# a few 8-bit steps on antialiased edges. A one-pixel shift fails this check.
func _steady_name(a: Image, b: Image) -> bool:
	var strokes := 0
	for y in range(106, 144):
		for x in range(250, 662):
			var pa := a.get_pixel(x, y)
			var pb := b.get_pixel(x, y)
			if maxi(pa.g8, pb.g8) <= 188:
				continue
			strokes += 1
			if absi(pa.g8 - pb.g8) > 4 or absi(pa.r8 - pb.r8) > 4 or absi(pa.b8 - pb.b8) > 4:
				return false
	return strokes > 1200


func _run() -> void:
	root.add_child(view)
	view.size = Vector2i(912, 240)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	view.add_child(canvas)
	canvas.scale = Vector2(2, 2)
	host.canvas = canvas
	game = Game.new(host)
	game.rng.seed = 5218
	game._fresh_run()
	canvas.draw.connect(_draw)
	await process_frame
	var tiles := {}
	for id in Intro.TITLES:
		game.dealer = "queen" if id == "shadow_queen" else id
		game.clock = 42
		game._af_encounter(Game.AF_CAST.find(id), 0.3)
		var state: int = game.rng.state
		var before := await _frame(-0.12)
		var first := await _frame(0.0)
		var opening := await _frame(0.31)
		var full := await _frame(1.8)
		var later := await _frame(2.25)
		var fade := await _frame(2.7)
		var after := await _frame(3.01)
		_check(before.is_invisible() and first.is_invisible() and after.is_invisible(), "Timed boundaries " + id)
		_check(not opening.is_invisible() and not full.is_invisible() and not fade.is_invisible(), "Visible reveal " + id)
		_check(opening.get_data() != full.get_data() and full.get_data() != later.get_data(), "Moving details " + id)
		_check(full.get_pixel(456, 120).a > fade.get_pixel(456, 120).a, "Fading plate " + id)
		# The lettering has settled, while the outside emblems still move.
		_check(_steady_name(full, later), "Steady lettering " + id)
		_check(is_equal_approx(game.boss_intro.scale, 2) and game.boss_intro.title_size >= 27, "Display-scale name " + id)
		_check(game.rng.state == state, "Drawing never rolls game RNG " + id)
		tiles[game.boss_intro.plate.resource_path] = true
		game.boss_hide_at = game.af_at + 0.89
		var early := await _frame(0.94)
		var clear := await _frame(1.08)
		_check(not early.is_invisible() and clear.is_invisible(), "Quick bet fade " + id)
	_check(tiles.size() == 10, "Ten distinct emblems")
	game._fresh_run()
	game.phase = "bet"
	game._af_encounter(10)
	game.clock += 0.2
	game._bet(0)
	_check(game.phase == "deal" and game.boss_hide_at == game.clock, "Betting stays live")
	var dealt := await _frame(0.4)
	_check(dealt.is_invisible(), "Clear before the first card")
	canvas.draw.disconnect(_draw)
	game = null
	host.free()
	view.queue_free()
	await process_frame
	print("Boss intro checks ", "FAIL" if failed else "PASS", " (", checks, ")")
	quit(1 if failed else 0)
