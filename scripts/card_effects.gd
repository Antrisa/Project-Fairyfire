extends RefCounted
## A playing card has a finish and an optional Rainbow Seal. Temporary status
## and rank changes are carried separately. Never use the label to settle a bet.
const FINISHES := ["ember", "crystal", "bloom", "clover", "silver", "gilt"]
const LABELS := {"gilt":"Gilded", "clover":"Lucky", "silver":"Silver", "bloom":"Bloom", "crystal":"Crystal", "ember":"Ember"}


static func finish(card: Dictionary) -> String:
	for kind in FINISHES:
		if active(card, kind):
			return kind
	return ""


static func active(card: Dictionary, kind: String) -> bool:
	if kind == "ember" or kind == "bloom":
		return int(card.get(kind, 0)) > 0
	return bool(card.get(kind, false))


static func can_gild(card: Dictionary) -> bool:
	return not card.get("star", false) and finish(card) == ""


# Keep the on-disk fields. A pre-update card may have several finishes.
# Until the player explicitly trades them, all those effects still pay.
static func apply(card: Dictionary, kind: String) -> void:
	if kind not in FINISHES or active(card, kind):
		return
	for key in FINISHES:
		card.erase(key)
	card["gilt"] = kind == "gilt"  # Some older paths read this key directly.
	match kind:
		"ember": card["ember"] = 3
		"bloom": card["bloom"] = 1
		_: card[kind] = true


# Mirror Dew duplicates the physical card, including spent Ember charges and
# accumulated Bloom gold. The copy gets its own ID and no temporary freeze.
static func mirror(source: Dictionary, copy: Dictionary) -> void:
	for key in FINISHES + ["rainbow", "die", "opts"]:
		if source.has(key):
			copy[key] = source[key].duplicate() if key == "opts" else source[key]


# The Cailleach re-deals an existing card with a different animation ID.
static func owner(card: Dictionary) -> int:
	return int(card.get("frozen_from", card.id))
