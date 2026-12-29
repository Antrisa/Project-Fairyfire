extends RefCounted
# Godot's immersive safe area includes the cutout, but Android can also
# expose system bars over that area. Both rectangles are in physical pixels.
var _window := Vector2i.ZERO
var _inside := Rect2i()
var _revision := 0
var pending := false


func refresh() -> void:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime") or pending:
		return
	var runtime = Engine.get_singleton("AndroidRuntime")
	var activity = runtime.getActivity()
	if activity == null:
		return
	pending = true
	_revision += 1
	var query := _read.bind(activity, _revision)
	activity.runOnUiThread(runtime.createRunnableFromGodotCallable(query))


# Read the View on its UI thread. Only the game thread mutates the cache.
func _read(activity, revision: int) -> void:
	var decor = activity.getWindow().peekDecorView()
	var size := Vector2i.ZERO
	var safe := Rect2i()
	if decor != null:
		var insets = decor.getRootWindowInsets()
		if insets != null:
			size = Vector2i(decor.getWidth(), decor.getHeight())
			# Transient immersive bars can cover the screen without ever
			# reporting "visible". Keep the clock and side keys clear even
			# during that swipe. A hidden bottom gesture strip needs no space.
			var left := maxi(insets.getStableInsetLeft(), insets.getSystemWindowInsetLeft())
			var top := maxi(insets.getStableInsetTop(), insets.getSystemWindowInsetTop())
			var right := maxi(insets.getStableInsetRight(), insets.getSystemWindowInsetRight())
			var bottom: int = insets.getSystemWindowInsetBottom()
			safe = Rect2i(left, top, size.x - left - right, size.y - top - bottom)
	_received.call_deferred(size, safe, revision)


func _received(size: Vector2i, safe: Rect2i, revision: int) -> void:
	if revision != _revision:
		return
	pending = false
	# A detached or rotating window can briefly have no measurements.
	if safe.has_area() and Rect2i(Vector2i.ZERO, size).encloses(safe):
		_window = size
		_inside = safe


func usable(size: Vector2, cutout: Rect2) -> Rect2:
	# Never add insets twice, or apply a full-display sample to a smaller
	# already-inset viewport. The backdrop still paints the complete window.
	if Vector2(_window) != size or not _inside.has_area():
		return cutout
	var both := Rect2(_inside).intersection(cutout)
	return both if both.has_area() else Rect2(_inside)
