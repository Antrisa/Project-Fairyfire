extends SceneTree
# Headless regression for Android's inset bridge and the transform shared by the
# title, game and touch input. No Android runtime, rendering or player save needed.
const Bars = preload("res://scripts/window_bars.gd")
const Layout = preload("res://scripts/mobile_layout.gd")
const PHONE := Vector2(2340, 1080)
const LEFT_CAMERA := Rect2(84, 0, 2256, 1080)
const RIGHT_CAMERA := Rect2(0, 0, 2256, 1080)

# Stand in for the Android activity, decor view and insets. Stable metrics
# remain nonzero after the player returns to immersive mode.
class AndroidWindow:
	var visible := Vector4i.ZERO
	func getWindow(): return self
	func peekDecorView(): return self
	func getRootWindowInsets(): return self
	func getWidth() -> int: return 2340
	func getHeight() -> int: return 1080
	func getStableInsetTop() -> int: return 72
	func getStableInsetRight() -> int: return 84
	func getStableInsetLeft() -> int: return 0
	func getSystemWindowInsetLeft() -> int: return visible.x
	func getSystemWindowInsetTop() -> int: return visible.y
	func getSystemWindowInsetRight() -> int: return visible.z
	func getSystemWindowInsetBottom() -> int: return visible.w

var bars := Bars.new()
var phone := AndroidWindow.new()
var failed := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(detail)


func _sample(visible: Vector4i, camera: Rect2, expected: Rect2) -> void:
	phone.visible = visible
	bars.pending = true
	bars._read(phone, 0)
	await process_frame
	await process_frame
	var usable := bars.usable(PHONE, camera)
	_check(not bars.pending, "UI sample completed")
	_check(usable == expected, "Expected %s, got %s" % [expected, usable])
	var layout := Layout.fit(PHONE, usable)
	var t: Transform2D = layout.transform
	var frame := t * Rect2(Vector2.ZERO, layout.size)
	_check(frame.get_center().distance_to(expected.get_center()) < 1.0, "Centered on visible area")
	_check(expected.grow(0.5).encloses(frame), "Game stays inside current insets")
	if visible == Vector4i.ZERO:
		_check(frame.position.y == 0 and frame.end.y == PHONE.y, "Hidden bars leave no vertical gap")
		_check(t.x.x == 3.0, "Restore full scale after bars hide")
	print("Visible LTRB ", visible, "  game ", frame)


func _run() -> void:
	await _sample(Vector4i.ZERO, LEFT_CAMERA, LEFT_CAMERA)
	await _sample(Vector4i(0, 72, 84, 0), LEFT_CAMERA, Rect2(84, 72, 2172, 1008))
	await _sample(Vector4i(0, 0, 84, 0), LEFT_CAMERA, Rect2(84, 0, 2172, 1080))
	await _sample(Vector4i.ZERO, LEFT_CAMERA, LEFT_CAMERA)
	await _sample(Vector4i(84, 72, 0, 0), RIGHT_CAMERA, Rect2(84, 72, 2172, 1008))
	await _sample(Vector4i.ZERO, RIGHT_CAMERA, RIGHT_CAMERA)
	await _sample(Vector4i(84, 0, 0, 36), LEFT_CAMERA, Rect2(84, 0, 2256, 1044))
	await _sample(Vector4i.ZERO, Rect2(), Rect2(Vector2.ZERO, PHONE))
	var smaller := Rect2(0, 0, 1560, 720)
	_check(bars.usable(smaller.size, smaller) == smaller, "No stale insets after resize")
	print("Window bars ", checks, " checks, ", failed, " failures")
	quit(1 if failed else 0)
