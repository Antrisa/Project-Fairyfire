extends CanvasLayer
# The studio splash before the title (Z, 12 Dec: "sure"): Z's Zauberfest wave from the ZAUBERFEST_Studios_v7 pack.
# package.png is the backdrop; a 96 x 88 frame of wave_sheet.png (16 x 15 frames, 60 fps, 0-239) sits on it at
# (174, 162). It fades in, plays once, holds the last frame, fades out. Any key or click skips it.
# On black, full screen, without the pack's space backdrop (Z, 12 Dec: "change the zauberfest logo in the beginning so
# its not space themed and isent just a sqaure, either just black..."): the badge is cut out of package.png when the
# splash opens (the file itself is unchanged) and drawn as large as fits.
# Shown once per launch (a static flag, so Settings > Reset save's reload doesn't play it again).
signal finished

const FPS := 60.0
const FRAMES := 240
const FADE_IN := 0.35
const HOLD := 0.7
const FADE_OUT := 0.45
static var shown := false
# In a browser (scripts/main.gd is_web) the splash first waits on black for a click or a key: the browser keeps the
# sound off until the page is clicked, and the click also gives the game the keyboard.
var wait_click := false
var host                          # scripts/host.gd (its text renderer draws the "click to play" words)
var words: Node2D

var t := 0.0
var leaving := -1.0              # when the fade out began
var back: Texture2D               # package.png with the space around the badge made clear (_cut_badge)
var badge := Rect2(0, 0, 320, 320)  # the badge's bounds in package.png
var sheet: Texture2D = preload("res://art/arcade/ui/splash/wave_sheet.png")
var view: Control
# The astronaut's sounds (Z, 12 Dec): his hop up into the window from frame 8, his wave from frame 78
# (tools/dev/gloaming_sounds.py splash). [frame, sound, played]
var cues := [[8, "gt_splash_hop", false], [78, "gt_splash_wave", false]]


func _ready() -> void:
	layer = 100
	shown = true
	_cut_badge(preload("res://art/arcade/ui/splash/package.png").get_image())
	view = Control.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_STOP
	view.draw.connect(_draw_view)
	add_child(view)
	words = Node2D.new()
	words.draw.connect(_draw_words)
	add_child(words)


func _process(delta: float) -> void:
	if wait_click:
		t = 0.0
		view.queue_redraw()
		words.queue_redraw()
		return
	words.visible = false
	t += delta
	var play := FADE_IN + FRAMES / FPS
	if leaving < 0.0 and t >= play + HOLD:
		leaving = t
	if leaving >= 0.0 and t >= leaving + FADE_OUT:
		finished.emit()
		queue_free()
		return
	var f := int((t - FADE_IN) * FPS)
	for cue in cues:
		if not cue[2] and f >= int(cue[0]) and leaving < 0.0:
			cue[2] = true
			_play(str(cue[1]))
	view.queue_redraw()


func _play(sound: String) -> void:
	var path := "res://audio/%s.wav" % sound
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.bus = "Sounds" if AudioServer.get_bus_index("Sounds") >= 0 else "Master"
	p.volume_db = -3.0
	add_child(p)
	p.play()


func _input(event: InputEvent) -> void:
	if leaving >= 0.0:
		return
	if event is InputEventJoypadButton and event.pressed:
		host.pad.connected(host, event.device, true)
	if wait_click:
		if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) \
				or (event is InputEventScreenTouch and event.pressed) or (event is InputEventJoypadButton and event.pressed):
			wait_click = false           # (this click lets the sound start; the splash plays from here)
			get_viewport().set_input_as_handled()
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
	var s := minf(size.x * 0.9 / badge.size.x, size.y * 0.92 / badge.size.y)
	s = floorf(s * 2.0) / 2.0 if s >= 1.0 else s     # (whole or half steps, so the pixels stay even-ish)
	s *= 0.5                                          # half that size (Z, 12 Dec: "too big, smaller by like 50%")
	var at := ((size - badge.size * s) / 2.0 - badge.position * s).round()
	var tint := Color(1, 1, 1, a)
	view.draw_texture_rect(back, Rect2(at, Vector2(320, 320) * s), false, tint)
	var f := clampi(int((t - FADE_IN) * FPS), 0, FRAMES - 1)
	var src := Rect2((f % 16) * 96, (f / 16) * 88, 96, 88)
	view.draw_texture_rect_region(sheet, Rect2(at + Vector2(174, 162) * s, Vector2(96, 88) * s), src, tint)


# The space backdrop goes: everything reached from the picture's edge without crossing the badge's orange frame (its
# colours are all red-heavy) is made clear, then any small specks left (stars, the sun) go too.
func _cut_badge(img: Image) -> void:
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var clear := PackedByteArray()
	clear.resize(w * h)
	var stack: Array[int] = []
	for x in w:
		stack.append(x)
		stack.append((h - 1) * w + x)
	for y in h:
		stack.append(y * w)
		stack.append(y * w + w - 1)
	while not stack.is_empty():
		var i: int = stack.pop_back()
		if clear[i] == 1:
			continue
		var x := i % w
		var y := i / w
		if img.get_pixel(x, y).r8 > 120 and y > 60 and y < h - 10:
			continue                     # the frame
		clear[i] = 1
		if x > 0: stack.append(i - 1)
		if x < w - 1: stack.append(i + 1)
		if y > 0: stack.append(i - w)
		if y < h - 1: stack.append(i + w)
	# specks: pieces left standing that are small and apart from the badge
	var seen := PackedByteArray()
	seen.resize(w * h)
	var lo := Vector2i(w, h)
	var hi := Vector2i(-1, -1)
	for start in w * h:
		if clear[start] == 1 or seen[start] == 1:
			continue
		var part: Array[int] = [start]
		seen[start] = 1
		var k := 0
		while k < part.size():
			var i: int = part[k]
			k += 1
			var x := i % w
			for n in [i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1, i - w, i + w]:
				if n >= 0 and n < w * h and clear[n] == 0 and seen[n] == 0:
					seen[n] = 1
					part.append(n)
		if part.size() < 400:
			for i in part:
				clear[i] = 1
		else:
			for i in part:
				lo = Vector2i(mini(lo.x, i % w), mini(lo.y, i / w))
				hi = Vector2i(maxi(hi.x, i % w), maxi(hi.y, i / w))
	for i in w * h:
		if clear[i] == 1:
			img.set_pixel(i % w, i / w, Color(0, 0, 0, 0))
	back = ImageTexture.create_from_image(img)
	if hi.x >= lo.x:
		badge = Rect2(lo, hi - lo + Vector2i.ONE)


func _draw_words() -> void:
	if host == null or not wait_click:
		return
	var keep = host.canvas
	host.canvas = words
	var c := view.size / 2.0
	host.txt_c(c.x, c.y - 26, "Glimmerjack", "title", host.GOLD)
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 400.0)
	host.txt_c(c.x, c.y + 14, "A  PLAY" if host.pad.active else "CLICK TO PLAY", "strong", Color(host.INK, pulse))
	host.canvas = keep
