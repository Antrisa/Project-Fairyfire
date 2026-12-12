extends CanvasLayer
# The studio splash before the title (Z, 12 Dec: "sure"): Z's Zauberfest wave from the ZAUBERFEST_Studios_v7 pack.
# package.png is the backdrop; a 96 x 88 frame of wave_sheet.png (16 x 15 frames, 60 fps, 0-239) sits on it at
# (174, 162). It fades in, plays once, holds the last frame, fades out. Any key or click skips it.
# Shown once per launch (a static flag, so Settings > Reset save's reload doesn't play it again).
signal finished

const FPS := 60.0
const FRAMES := 240
const FADE_IN := 0.35
const HOLD := 0.7
const FADE_OUT := 0.45
static var shown := false

var t := 0.0
var leaving := -1.0              # when the fade out began
var back: Texture2D = preload("res://art/arcade/ui/splash/package.png")
var sheet: Texture2D = preload("res://art/arcade/ui/splash/wave_sheet.png")
var view: Control


func _ready() -> void:
	layer = 100
	shown = true
	view = Control.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_STOP
	view.draw.connect(_draw_view)
	add_child(view)


func _process(delta: float) -> void:
	t += delta
	var play := FADE_IN + FRAMES / FPS
	if leaving < 0.0 and t >= play + HOLD:
		leaving = t
	if leaving >= 0.0 and t >= leaving + FADE_OUT:
		finished.emit()
		queue_free()
		return
	view.queue_redraw()


func _input(event: InputEvent) -> void:
	if leaving >= 0.0:
		return
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) \
			or (event is InputEventScreenTouch and event.pressed) or (event is InputEventJoypadButton and event.pressed):
		leaving = t
		get_viewport().set_input_as_handled()


func _draw_view() -> void:
	var size := view.size
	view.draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var a := clampf(t / FADE_IN, 0.0, 1.0)
	if leaving >= 0.0:
		a = minf(a, 1.0 - clampf((t - leaving) / FADE_OUT, 0.0, 1.0))
	a = a * a * (3.0 - 2.0 * a)          # eased
	var s := floorf(minf(size.x, size.y) / 340.0)
	s = maxf(s, minf(size.x, size.y) / 340.0) if s < 1.0 else s
	var at := ((size - Vector2(320, 320) * s) / 2.0).round()
	var tint := Color(1, 1, 1, a)
	view.draw_texture_rect(back, Rect2(at, Vector2(320, 320) * s), false, tint)
	var f := clampi(int((t - FADE_IN) * FPS), 0, FRAMES - 1)
	var src := Rect2((f % 16) * 96, (f / 16) * 88, 96, 88)
	view.draw_texture_rect_region(sheet, Rect2(at + Vector2(174, 162) * s, Vector2(96, 88) * s), src, tint)
