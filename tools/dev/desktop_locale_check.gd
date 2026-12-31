extends SceneTree
# godot --headless --audio-driver Dummy --script res://tools/dev/desktop_locale_check.gd
# Exercise real desktop menu actions and checkpoints. No player files are opened.
const Words := preload("res://scripts/words.gd")
const Type := preload("res://scripts/fonts.gd")
const Host := preload("res://scripts/host.gd")
const Game := preload("res://scripts/arcade_cards.gd")
const Menus := preload("res://scripts/menus.gd")

class Preferences extends "res://scripts/main.gd":
	var cfg := ConfigFile.new()
	func _settings() -> ConfigFile: return cfg
	func _save_setting(section: String, key: String, value) -> void:
		cfg.set_value(section, key, value)

var failures := 0
var checks := 0
var type := Type.new()
var tokens := RegEx.create_from_string("%[-+.0-9]*[sdfi%]")


func _test(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		if failures < 15:
			push_error(Words.locale + " " + context)
		failures += 1


func _format(s: String) -> Array:
	var slots := []
	for entry in tokens.search_all(s):
		slots.append(entry.get_string())
	return slots


func _catalog() -> void:
	var glyphs := {}
	for source: String in Words.Data.TEXT:
		var text := Words.t(source)
		_test(not text.strip_edges().is_empty() and _format(source) == _format(text), source)
		for c in text:
			if not glyphs.has(c) and c != "\n":
				glyphs[c] = true
				var code := c.unicode_at(0)
				var ok := Type.FACE.has_char(code)
				for font in Words.EAST_ASIAN:
					ok = ok or font.has_char(code)
				_test(ok, "missing glyph " + c)
		if text.length() > 32:
			var lines := type.rows(text, "body", 164)
			var joined := "".join(lines).replace(" ", "")
			_test(joined == text.replace("\n", "").replace(" ", ""), "dropped characters in " + source)
			for line in lines:
				_test(type.width(line, "body") <= 165, "line overflow " + line)


func _play(code: String) -> void:
	var prefs := Preferences.new()
	var host := Host.new()
	host.touch = false
	host.best = {"cards_unlocked": Game.UNLOCKS.duplicate()}
	var menu := Menus.new(host, prefs)
	var g := Game.new(host)
	g.rng.seed = 87644
	g._fresh_run()
	g.round_no = 3
	g.rounds_done = 2
	g.beaten = ["Sorrel", "The Moth Queen, Crowned"]
	g.dealer = "puck"
	g.gold = 107
	g.dealer_stack = 63
	g.queen_full = 106
	g.phase = "bet"
	g.patrons = ["harper", "horn"]
	g.harp_stacks = 2
	var snapshot := g._snapshot("bet")
	menu.open("settings")
	menu.press("language")
	_test(menu.top() == "language", "language picker")
	menu.press("locale/" + code)
	_test(Words.locale == code and menu.top() == "settings", "selected language")
	Words.choose("en")
	prefs._load_settings()
	_test(Words.locale == code, "persisted language")
	_test(snapshot == g._snapshot("bet"), "locale changed checkpoint")
	host.best["glimmerjack_market"] = snapshot
	var restored := Game.new(host)
	_test(restored.gold == 107 and restored.dealer_stack == 63 and restored.beaten == g.beaten, "checkpoint after switching")
	_test(restored._name() == "Puck" and restored.patrons == g.patrons and restored.harp_stacks == 2, "names and bonuses")
	g.felt_at = Rect2(10, 29, 456, 319)
	g.phase = "turn"
	g.stake = 6
	g.patrons = []
	g.mine = [g._sample(10, 1), g._sample(10, 2)]
	g.theirs = [g._sample(10, 0), g._sample(9, 2)]
	for left in [1, 3]:
		var ember := g._sample(12, 1)
		ember["ember"] = left
		_test(g._card_tip(ember).contains(str(left)), "remaining Ember wins on a court card")
	g._finish()
	_test(g.gold == 113 and g.last_how == "win" and g.dealer_stack == 57, "hand settlement")
	_test(g.message.contains(Words.t("%d beats %d.") % [20,19]), "result " + g.message)
	for form: String in Words.REASONS:
		var example := form.replace("%s", "The Moth Queen, Crowned").replace("%d", "-12")
		var expected := Words.t(form).replace("%s", Words.t("The Moth Queen, Crowned")).replace("%d", "-12")
		_test(Words.result(example) == expected, example)
	var tie := "Five cards: the Toad makes it 20.  20 all: the Clurichaun calls it a loss."
	_test(Words.result(tie).contains(Words.t("the Clurichaun calls it a loss")), "Clurichaun + Toad")
	_test(g._card_tip({"rank": 2, "suit": 1, "star": false, "neg": false, "gilt": false, "clover": true}).contains("10"), "Lucky payout")
	for id in g.PATRONS:
		var name: String = g._describe("patron/" + id)[1]
		_test(name == Words.t(g.PATRONS[id][0]) and type.width(name, "strong") <= 304, "inspector " + name)
	for list in [g.PATRONS, g.SPELLS, g.CHARMS, g.WAGERS, g.PACKS, g.DEALERS]:
		for id in list:
			for field in [0,1]:
				var source: String = list[id][field]
				if not source.is_empty():
					_test(Words.Data.TEXT.has(source), "untranslated " + source)
	# Replay is also available with a controller and in narrow touch layouts.
	var lesson = g.first_hand
	lesson.pages = lesson.REPLAY.duplicate()
	lesson.index = lesson.pages.find("spells")
	var tip: String = lesson.line(g)
	_test(tip.contains("18") and tip.contains("17"), "practice totals")
	for w in [128, 150]:
		var available := 108 if w == 128 else 90
		var rows := type.rows(tip, "body", w)
		if rows.size() * 15 > available:
			rows = type.rows(tip, "label", w)
			_test(rows.size() * 13 <= available, "practice tip too tall")
		if code == "zh":
			_test(rows.any(func(row): return row.contains("18") and row.contains("17")), "keep both scores on one line")
	_catalog()
	prefs.free()
	host.free()


func _initialize() -> void:
	Words.choose("zh-Hans-CN")
	_test(Words.locale == "zh", "script and region")
	Words.choose("es_MX")
	_test(Words.locale == "es", "region")
	Words.choose("xx")
	_test(Words.locale == "en", "fallback")
	for code in Words.CODES:
		_play(code)
	print("Desktop localization: ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)
