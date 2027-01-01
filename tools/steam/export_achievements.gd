extends SceneTree
## Run from the project root with --headless --script res://tools/steam/export_achievements.gd -- <output-dir>
## Builds both sets of badges from the same game tiles. No system fonts or GPU needed.
const Catalog = preload("res://scripts/achievement_catalog.gd")
const Translations = preload("res://scripts/locale_data.gd")
const BADGES := "res://art/arcade/achievements/"
const DEF_HEADER := ["api_name (required, unique; the name your game passes to the API)", "setid (optional; the id of a set that already exists)", "permission (one of Client, GameServer, OfficialGameServer)", "spoiler (true or false)", "archived (true or false)", "progress_stat_name (optional; the name of a stat that already exists, blank for no progress bar)", "progress_stat_min (number, no lower than the stat's own min)", "progress_stat_max (number, above min and no higher than the stat's own max)"]
const LOC_HEADER := ["api_name (required; must match an api_name from the definitions CSV)", "field (name or description)", "english", "koreana", "latam", "schinese"]
const VIOLET := ["#261a43", "#5e418b", "#bca3f6", "#ebe0ff"]
const GOLD := ["#4b2434", "#a05428", "#ffbd4a", "#fff0a1"]
const MINT := ["#113044", "#236064", "#5bd6bf", "#eaffd2"]
const ROSE := ["#4f1937", "#993353", "#fb776b", "#ffe7ad"]
const NIGHT := Color("#0d091a")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("Supply an output directory after --")
		quit(2)
		return
	var out := args[0].replace("\\", "/")
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BADGES))
	var defs := FileAccess.open(out.path_join("achievements-definitions.csv"), FileAccess.WRITE)
	var loc := FileAccess.open(out.path_join("achievements-localization.csv"), FileAccess.WRITE)
	if not defs or not loc:
		quit(2)
		return
	defs.store_csv_line(DEF_HEADER)
	loc.store_csv_line(LOC_HEADER)
	var i := 0
	for id in Catalog.GOALS:
		var row: Array = Catalog.GOALS[id]
		defs.store_csv_line([id, "", "Client", str(id == Catalog.SECRET), "false", "", "0", "0"])
		for n in 2:
			var tr: Array = Translations.TEXT[row[n]]
			loc.store_csv_line([id, ["name", "description"][n], row[n], tr[2], tr[0], tr[1]])
		var icon := _badge(row[2], i)
		if not icon or icon.save_png(BADGES + id + ".png") != OK:
			quit(2)
			return
		icon.resize(256, 256, Image.INTERPOLATE_NEAREST)
		if icon.save_png(out.path_join(id + "_ACHIEVED.png")) != OK:
			quit(2)
			return
		i += 1
	print("Exported ", i, " achievement definitions, localized names and descriptions, and matching badges.")
	quit()

func _badge(path: String, index: int) -> Image:
	var src := Image.load_from_file(ProjectSettings.globalize_path("res://art/arcade/" + path + ".png"))
	if not src:
		return null
	src.convert(Image.FORMAT_RGBA8)
	var image := Image.create(64, 64, false, Image.FORMAT_RGB8)
	image.fill(NIGHT)
	var pal: Array = [GOLD, VIOLET, VIOLET, MINT, MINT, GOLD, MINT, ROSE, VIOLET, GOLD,
		MINT, ROSE, VIOLET, ROSE, ROSE, VIOLET, GOLD, GOLD, MINT, GOLD][index]
	# Keep both cards and the three-card combination inside the bevel.
	var mid := src.get_width() / 2
	if path in ["tiles/wager_pair", "tiles/wager_royal"]:
		mid = 71
	var width := 56
	if path == "tiles/wager_trio":
		mid = 67
		width = 78
	if path == "tiles/pack_spell":
		width = 74
	if path.begins_with("patrons/"):
		width = src.get_width()
	if path in ["tiles/gold", "tiles/spell_tithe"]:
		width = 80
	var pic := src.get_region(Rect2i(mid - width / 2, 0, width, src.get_height()))
	if width > 56:
		pic.resize(56, roundi(float(pic.get_height()) * 56.0 / width), Image.INTERPOLATE_NEAREST)
	var y0 := (64 - pic.get_height()) / 2
	for y in range(64):
		for x in range(64):
			var a := mini(x, 63 - x)
			var b := mini(y, 63 - y)
			var ring := mini(mini(a, b), (a + b - 8) / 2)
			if ring < 0:
				continue
			var tint := 0
			match ring:
				1: tint = 3 if y < 12 or (x < 3 and b > 24) else 1
				2: tint = 2
				3: tint = 1 if b < 5 else 0
				_: tint = 0
			if ring < 4:
				image.set_pixel(x, y, Color(pal[tint]))
			else:
				var base := NIGHT.lerp(Color(pal[0]), 0.65 * maxf(0, 1.0 - Vector2(a-32, b-32).length()/32.0))
				var q := pic.get_pixel(x - 4, clampi(y - y0, 0, pic.get_height() - 1))
				if width > 56 and y0 > 5:
					# Feather the outer three source rows into the velvet ground.
					q = base.lerp(q, clampf((b - y0 + 1) / 3.0, 0.0, 1.0))
				var shade := base.blend(q)
				if ring == 4:
					shade = shade.lerp(NIGHT, 0.65)
				image.set_pixel(x, y, shade)
			if a + b >= 9 and a + b <= 14 and a > 2 and b > 2:
				image.set_pixel(x, y, Color(GOLD[3 if a + b == 10 else (2 if a + b < 12 else 1)]))
			if a == 5 and b == 5:
				image.set_pixel(x, y, Color.WHITE)
			var jewel := 31 - a + b
			if jewel < 5:
				image.set_pixel(x, y, Color(GOLD[0 if jewel == 4 else (3 if jewel <= 1 else 2)]))
	return image
