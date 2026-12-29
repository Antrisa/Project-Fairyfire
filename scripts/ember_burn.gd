extends RefCounted
## Paper left on an Ember card. The burn starts in the lower right, away
## from the printed rank. The same pixel cuts trim the paper, foil and shadow.
const FIRST := 10
const LAST := 20
const GONE := 34
const END := 39
const SCORCHED := [42,42,42,42,42,42,42,42,41,40,39,39,38,39,38,37,36,35,33,34,33,30,30,31,30,27,27,26,24,23]
const CHARRED := [35,34,34,36,36,35,36,35,32,32,29,29,30,30,28,27,27,25,26,25,22,21,21,23,22,21,19,18,17,14]
static var slices := {}


static func height_at(x: int, step: int) -> int:
	if step <= 0: return 42
	if step >= GONE: return 0
	var a := 42
	var b := int(SCORCHED[x])
	var t := float(step) / FIRST
	if step > LAST:
		a = int(CHARRED[x])
		b = 0
		t = float(step - LAST) / (GONE - LAST)
	elif step > FIRST:
		a = int(SCORCHED[x])
		b = int(CHARRED[x])
		t = float(step - FIRST) / (LAST - FIRST)
	# Slightly stagger adjoining columns. The edge only ever travels upwards.
	var wobble := sin(t*PI) * (0.12 if step<=LAST else 0.08)
	return clampi(roundi(lerpf(a,b,t+wobble*sin(1.71*x+0.4))), b, a)


static func stage(c: Dictionary, clock: float) -> int:
	if c.get("spent","") == "ember":
		return clampi(LAST + floori((clock-float(c.spent_at))*23.0), LAST, END)
	var left := int(c.get("ember",0))
	if left <= 0 or left >= 3 or c.has("spent"): return 0
	var start := 0 if left == 2 else FIRST
	if c.has("ember_wait"): return start
	if not c.has("ember_at"): return start + FIRST
	return start + clampi(floori((clock-float(c.ember_at))*26.0),0,FIRST)


static func charges(c: Dictionary, step: int) -> int:
	if c.has("spent"): return 0
	if step < FIRST: return 3
	return 2 if step < LAST else 1


# Cache only the cuts, never a texture per card. A single broad strip draws
# the undamaged top. Smaller strips draw the jagged lower edge.
static func regions(step: int) -> Array:
	if slices.has(step): return slices[step]
	var parts: Array = []
	var top := 42
	for x in 30:
		top = mini(top, height_at(x,step))
	if top > 0: parts.append(Rect2(0,0,30,top))
	var begin := 0
	while begin < 30:
		var end := begin+1
		var h := height_at(begin,step)
		while end < 30 and height_at(end,step) == h:
			end += 1
		if h > top: parts.append(Rect2(begin,top,end-begin,h-top))
		begin = end
	slices[step] = parts
	return parts


static func paper(cv, tex: Texture2D, at: Vector2, source: Vector2, step: int) -> void:
	for patch: Rect2 in regions(step):
		cv.draw_texture_rect_region(tex,Rect2(at+patch.position,patch.size),Rect2(source+patch.position,patch.size))
