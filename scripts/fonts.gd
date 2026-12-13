extends RefCounted
# Lay out in table units. Only the glyphs are rasterized at the display resolution.
# Signika variable font (SIL OFL 1.1, art/fonts/Signika-OFL.txt).
const FACE := preload("res://art/fonts/Signika.ttf")
# Font size, baseline from top of the old label cell, weight.
const STYLES := {
	"compact": Vector3i(9, 9, 550),
	"micro": Vector3i(10, 9, 550),
	"rank": Vector3i(11, 9, 700),
	"label": Vector3i(11, 11, 550),
	"body": Vector3i(13, 13, 550),
	"strong": Vector3i(15, 15, 700),
	"title": Vector3i(22, 21, 700),
}
var faces := {}
var widths := {}


func _init() -> void:
	for key in STYLES:
		var style: Vector3i = STYLES[key]
		if not faces.has(style.z):
			var font := FontVariation.new()
			font.base_font = FACE
			font.variation_opentype = {"weight": style.z}
			faces[style.z] = font
		widths[key] = {}


func width(s: String, key: String) -> float:
	var cache: Dictionary = widths[key]
	if not cache.has(s):
		var style: Vector3i = STYLES[key]
		var font: Font = faces[style.z]
		if cache.size() >= 1024:
			cache.clear()  # dynamic totals and hand messages need a bounded cache
		cache[s] = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, style.x).x
	return cache[s]


func draw(cv: CanvasItem, at: Vector2, s: String, key: String, ink: Color, shadow: bool, zoom: float = 1.0) -> void:
	if s.is_empty():
		return
	var style: Vector3i = STYLES[key]
	var font: Font = faces[style.z]
	# This includes both integer and fractional window scaling, even on the splash layer.
	var pixels := maxf(1.0, cv.get_viewport().get_stretch_transform().get_scale().x * zoom)
	var origin := ((at + Vector2(0, style.y)) * pixels).round() / pixels
	if shadow and ink.get_luminance() > 0.35 and ink.a > 0.5:
		_line(cv, font, origin + Vector2(0, 1.0 / pixels), s, style.x, Color(0.03, 0.02, 0.07, 0.8 * ink.a), pixels)
	_line(cv, font, origin, s, style.x, ink, pixels)


func _line(cv: CanvasItem, font: Font, origin: Vector2, s: String, size: int, ink: Color, pixels: float) -> void:
	cv.draw_string(font, origin, s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, ink,
			TextServer.JUSTIFICATION_WORD_BOUND, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, pixels)
