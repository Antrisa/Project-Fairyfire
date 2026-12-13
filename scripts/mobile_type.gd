extends RefCounted
# Alternate drawing path for phone displays. Positions stay in table units.
# Request a glyph raster for the physical display scale, keeping the art pixelated.
const FACE := preload("res://art/fonts/Signika.ttf")
# Font size, baseline from top of the old label cell, weight.
const STYLES := {
	"micro": Vector3i(10, 10, 550),
	"rank": Vector3i(11, 9, 700),
	"mark": Vector3i(8, 8, 550),
	"label": Vector3i(11, 12, 550),
	"body": Vector3i(13, 14, 550),
	"strong": Vector3i(15, 15, 700),
	"read": Vector3i(16, 16, 500),
	"story": Vector3i(21, 20, 500),
	"headline": Vector3i(22, 20, 700),
	"title": Vector3i(22, 21, 700),
}
var scale := 1.0
var zoom := 1.0  # extra canvas transform for enlarged cards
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


func draw(cv: CanvasItem, at: Vector2, s: String, key: String, ink: Color, shadow: bool) -> void:
	if s.is_empty():
		return
	var style: Vector3i = STYLES[key]
	var font: Font = faces[style.z]
	var pixels := scale * zoom
	var origin := ((at + Vector2(0, style.y)) * pixels).round() / pixels
	if shadow and ink.get_luminance() > 0.35 and ink.a > 0.5:
		_line(cv, font, origin + Vector2(0, 1.0 / pixels), s, style.x, Color(0.03, 0.02, 0.07, 0.8 * ink.a), pixels)
	_line(cv, font, origin, s, style.x, ink, pixels)


func _line(cv: CanvasItem, font: Font, origin: Vector2, s: String, size: int, ink: Color, pixels: float) -> void:
	cv.draw_string(font, origin, s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, ink,
			TextServer.JUSTIFICATION_WORD_BOUND, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, pixels)
