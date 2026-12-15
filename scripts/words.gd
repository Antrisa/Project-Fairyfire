extends RefCounted
## Display language only. Never localize save keys, deck IDs, or settlement rules.
const Data := preload("res://scripts/locale_data.gd")
const CODES := ["en", "es", "zh", "ko"]
const NAMES := ["English", "Español", "简体中文", "한국어"]
const EAST_ASIAN: Array[Font] = [
	preload("res://art/fonts/GlimmerjackSC.ttf"),
	preload("res://art/fonts/GlimmerjackKR.ttf"),
]

static var locale := "en"
static var _strings := {}


static func choose(language: String) -> void:
	var code := language.to_lower().replace("-", "_").get_slice("_", 0)
	var index := CODES.find(code)
	locale = code if index > 0 else "en"
	_strings.clear()
	if index <= 0:
		return
	for source: String in Data.TEXT:
		var value: String = Data.TEXT[source][index - 1]
		_strings[source] = value
		if not source.contains("%") and not _strings.has(source.to_upper()):
			_strings[source.to_upper()] = value.to_upper()


static func native_name() -> String:
	return NAMES[CODES.find(locale)]


static func t(source: String) -> String:
	if locale == "en":
		return source
	if _strings.has(source):
		return _strings[source]
	if source.ends_with(", Crowned"):
		return t(source.trim_suffix(", Crowned")) + t(", Crowned")
	return source


# Results are stored as canonical English phrases so the Cat, Toad, Bogle,
# Clurichaun and minus-21 rules stay identical in every language. Translate
# the final reason once, after settlement and before adding gold or modifiers.
const REASONS := [
	"Bust at %d.", "%s busts with %d.", "%s turns over twenty-one.",
	"%d beats %d.", "%d loses to %d.", "%d all. The Cat takes ties.",
	"%d all. The Cat yawns: a push.", "%d all. The Hag has your Cat: ties are hers.",
	"%d all: a push.",
]
static var _patterns := {}


static func result(reason: String) -> String:
	if locale == "en" or _strings.has(reason):
		return t(reason)
	for prefix: String in ["Four cards: the Ghillie Dhu and the Toad make it 20.  ", "Five cards: the Toad makes it 20.  "]:
		if reason.begins_with(prefix):
			return t(prefix) + result(reason.trim_prefix(prefix))
	const CHANGE := "the Clurichaun calls it a loss"
	if reason.contains(CHANGE):
		return result(reason.replace(CHANGE, "a push")).replace(t("a push"), t(CHANGE))
	for form: String in REASONS:
		if not _patterns.has(form):
			_patterns[form] = RegEx.create_from_string("^" + form.replace(".", "\\.").replace("%d", "(-?\\d+)").replace("%s", "(.+)") + "$")
		var match_result: RegExMatch = _patterns[form].search(reason)
		if match_result != null:
			var values := []
			for i in range(1, match_result.get_group_count() + 1):
				var value := match_result.get_string(i)
				values.append(int(value) if value.is_valid_int() else t(value))
			return t(form) % values
	return reason

