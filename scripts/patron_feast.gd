extends RefCounted
## The chest has one physical seat. Its meal is an effect, never a second
## Patron that can be sold, rented out, or copied by Echo Bell.
const ANIMATED := ["lonelyking", "ratking", "matchmaker", "goldsmith", "mimic"]
const MEALS := {
	"magpie": "Each winning Shadow adds two Low bets. Banshee doubles this.",
	"hare": "Each Spring card adds x1 to the win multiplier.",
	"bee": "Each winning Summer card adds x0.2 to all wins this run.",
	"cat": "Win every tie.",
	"harper": "Each winning natural 21 adds x1 to all wins this run.",
	"moth": "Raise your bust limit by 2.",
	"squirrel": "After each round, gain 2 gold per 5 held, up to 200.",
	"spider": "Each spell gets two extra casts per dealer.",
	"mouse": "Save 20% on losses. Pay at least 1 gold.",
	"dragonfly": "Wins on exactly 21 pay x6.",
	"thorn": "Wins and bust costs are both x4.",
	"wisp": "Wins pay x4. Dealer cards stay hidden.",
	"pixie": "Start each round with 6 extra gold. Losses cost 2 more.",
	"redcap": "Doubled wins pay x6. Doubling costs 20% more.",
	"hobgoblin": "Wagers cost and pay x4.",
	"bowerbird": "Gain two charm slots.",
	"moonhare": "Win twice for x2. Each further win adds x1. A loss resets it.",
	"horn": "Wins gain 40% per table cleared. Dealers start with twice the gold.",
	"leprechaun": "Bank 20% of each win. Grow the pot 20% per round. Sell to collect.",
	"fetch": "Copy your last charm twice each round. Charms cost 4 gold to use.",
	"gancanagh": "One Queen pays x4, two pay x6. Add x2 per extra Queen.",
	"salamander": "One 7 pays x4, two pay x6 and three pay x10.",
	"heron": "Win on 16 or less for x4.",
	"cusith": "After a lost hand, your next win pays x4.",
	"ghillie": "Four light cards in a win add two Low bets. Toad needs four.",
	"knocker": "Each gilded card pays 2 gold when you beat a dealer.",
	"hedgehog": "Keep up to two more cards from each pack.",
	"clurichaun": "Wins pay x4. Ties are losses.",
}


static func selected(g) -> bool:
	if g.phase != "shop" or g.deck_view or g.mimic_meal != "" or not g.sell_what.begins_with("seat/"):
		return false
	var i: int = g.patrons.find("mimic")
	return i >= 0 and g.sell_what == "seat/%d" % i


static func neighbor(g) -> String:
	var i: int = g.patrons.find("mimic")
	if i < 0 or g.mimic_meal != "" or i + 1 >= g.patrons.size():
		return ""
	return str(g.patrons[i + 1])


static func problem(g) -> String:
	var target := neighbor(g)
	if target == "":
		return "Place a Patron on its right."
	if not MEALS.has(target):
		return "Incompatible Patron."
	if g.dark.has("patron/" + target):
		return "A Shadow has no slot to eat."
	return ""


static func ready(g) -> bool:
	return selected(g) and problem(g) == ""


static func previewing(g) -> bool:
	return ready(g) and g.mimic_preview == neighbor(g)


static func feed(g) -> bool:
	# Recheck both seats on confirmation. Never redirect a stale click after
	# a reorder, a sale, or a switch to a different phase.
	if not previewing(g):
		return false
	var meal := neighbor(g)
	var i: int = g.patrons.find("mimic")
	g._end_rental("patron", meal)
	g._remove_patron_at(i + 1)
	g.seats -= 1
	g.mimic_meal = meal
	g.mimic_preview = ""
	g.sell_what = ""
	g.mimic_at = g.clock
	g.seat_pop["mimic"] = g.clock
	if g.prism.has(meal) and not g.patrons.has(meal):
		g.prism["mimic"] = int(g.prism.get("mimic", 0)) + int(g.prism[meal])
		g.prism.erase(meal)
	g.host.sfx("gt_pt_mimic")
	g._sparks(g._seat_rect(i).get_center(), 16, Color("#ffb65c"), 56.0)
	return true


static func status(g, id: String, adding: bool) -> String:
	match id:
		"lonelyking":
			var empty := maxi(0, int(g.seats) - int(g._seats_used()) - int(adding))
			return g._patron_text("x%d / %d empty") % [1 + empty, empty]
		"ratking":
			return g._patron_text("%d wagers won / -%d gold") % [g.rat_wins, g._rat_damage()]
		"goldsmith":
			return g._patron_text("%d gilded") % g.deck.filter(func(c): return bool(c["gilt"])).size()
		"mimic":
			if g.mimic_meal != "":
				var meal: String = g.mimic_meal
				var name: String = g._patron_text(g.PATRONS[meal][0])
				var now: String = g._patron_value(meal)
				if meal == "spider":
					now = g._patron_text("%d charges per refill") % (1 + g._n("spider"))
				if meal == "leprechaun":
					now = g._patron_text("%d gold") % g.lep_pot
				return name if now == "" else "%s / %s" % [name, now]
			if not adding:
				var reason := problem(g)
				if reason != "":
					return g._patron_text(reason)
				return g._patron_text("Feed on %s") % g._patron_text(g.PATRONS[neighbor(g)][0])
	return ""


# The jaws have a transparent window. The real Patron keeps its motion in
# the opening. Bite once on feeding, then only when the player inspects it.
static func draw_meal(g, pic: Rect2, beat: float, accent: Color, kind: int) -> bool:
	var prize = g.PatronMotion.get_strip(g.mimic_meal)
	var frame = g.PatronMotion.get_strip("mimic")
	if prize == null or frame == null:
		return false
	var elapsed: float = g.clock - g.mimic_at
	var biting: bool = elapsed >= 0.0 and elapsed < g.PatronMotion.SPAN
	var progress := clampf(elapsed / g.PatronMotion.SPAN, 0.0, 1.0) if biting else beat
	var jaw: int = g.PatronMotion.pose_index(progress)
	var cv: CanvasItem = g.host.canvas
	var dst := Rect2((pic.position + pic.size * Vector2(7.0 / 60.0, 24.0 / 84.0)).floor(), (pic.size * Vector2(46.0 / 60.0, 40.0 / 84.0)).ceil() + Vector2.ONE)
	cv.draw_rect(pic, Color("#140916"))
	var ink := Rect2(60 * jaw, 16, 60, 52)
	if biting and progress < 0.39:
		# The meal slips left behind the teeth. Only reveal pixels already inside.
		var enter := ease(progress / 0.39, 0.4)
		dst.position.x += dst.size.x * (1.0 - enter)
		dst.size.x *= enter
		ink.size.x *= enter
	if ink.size.x > 0:
		cv.draw_texture_rect_region(prize, dst, ink)
	cv.draw_texture_rect_region(preload("res://art/arcade/patrons/mimic_jaws.png"), pic, Rect2(60 * jaw, 0, 60, 84))
	g.PatronMotion._inlay(cv, pic, frame, kind, accent.r > accent.b and accent.g > 0.62)
	return true
