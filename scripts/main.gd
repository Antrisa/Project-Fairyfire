extends Node
const Words := preload("res://scripts/words.gd")
# Glimmerjack: Fae Casino, standalone. The root of the game: it sets up the window, the sound and music buses, loads
# the sounds and the save, and opens the table (scripts/host.gd), which runs the game (scripts/arcade_cards.gd).
# Echo Landing's main.gd did these jobs for the arcade cabinet; this is only the Glimmerjack part of it.
#   user://glimmerjack.cfg   the save: [progress] best = the host's best dictionary (best run, wins, decks, tips
#                            seen, the market snapshot). Written to a .tmp file first, the last good one kept as .bak.
#   user://settings.cfg      yours, not the run's: [volume] master/music/sounds, [music] on, [window] fullscreen.
#                            [window] fullscreen, scale (the window is 640 x 360 times this).
# Keys: F11 fullscreen or a window, M music off and on, Esc the pause menu in a run (scripts/menus.gd).
# In a browser (the itch.io build, Z 12 Dec; is_web()): no Quit, the page owns the window (fullscreen is only asked for
# from a click and never saved, no window size), and the splash waits for a click so the browser lets the sound play.
# A run saved when the game was left (the market, or the start of a hand) waits in saved_run while the title is up,
# so the title and its menu come first; Continue puts it back and the game deals you in (arcade_cards.gd _init).
const Host = preload("res://scripts/host.gd")
const MusicPlayer = preload("res://scripts/music_player.gd")
const Menus = preload("res://scripts/menus.gd")
const Splash = preload("res://scripts/splash.gd")

const SAVE_PATH := "user://glimmerjack.cfg"
const SAVE_VERSION := 1
const SETTINGS_PATH := "user://settings.cfg"
const RUN_KEY := "glimmerjack_market"     # where the game keeps a left run in the save (arcade_cards.gd save_market)

# The credits screen: [heading, lines]. (A first version: Z to check the wording and names.)
const CREDITS := [            # (Z, 12 Dec: Zauberfest Studios; the AI use is disclosed on the store page, so one line here)
	["presents", ["Glimmerjack: Fae Casino"]],
	["Created by", ["Zauberfest Studios"]],
	["Made with", ["Godot Engine"]],
	["", ["This game was programmed", "with help from AI."]],
	["Also from Zauberfest Studios", ["Try our other game,", "Echo Landing, on PC!"]],
	["", ["Thank you for playing."]],
]

# The table's sounds (Echo Landing's ARCADE_SOUNDS, tools/dev/gloaming_sounds.py), plus the three plain ones the game
# borrows. Each is audio/<name>.ogg or .wav, or several takes audio/<name>_1.ogg, _2.ogg ... played at random.
const SOUNDS := ["riders_horn", "gt_low_purse", "click", "deny", "hurt",
	"gt_card", "gt_flip", "gt_chip", "gt_coins", "gt_dice", "gt_win", "gt_twentyone", "gt_lose", "gt_bust", "gt_push",
	"gt_stamp", "gt_spell", "gt_ward", "gt_shatter", "gt_talk", "gt_shop", "gt_buy", "gt_pack", "gt_house", "gt_over", "gt_minus21",
	"gt_hover", "gt_tick", "gt_patron", "gt_shuffle", "gt_arrive", "gt_glamour", "gt_reroll", "gt_sell", "gt_sparkle",
	# (10 Dec, later) each dealer's voice (six takes), laugh, gasp and hmph; each spell, patron and table move its own
	"gt_v_selkie", "gt_laugh_selkie", "gt_gasp_selkie", "gt_hmph_selkie",
	"gt_v_lamplighter", "gt_laugh_lamplighter", "gt_gasp_lamplighter", "gt_hmph_lamplighter",
	"gt_v_sorrel", "gt_laugh_sorrel", "gt_gasp_sorrel", "gt_hmph_sorrel", "gt_v_thorn_queen", "gt_laugh_thorn_queen",
	"gt_gasp_thorn_queen", "gt_hmph_thorn_queen", "gt_v_winter_king", "gt_laugh_winter_king", "gt_gasp_winter_king",
	"gt_hmph_winter_king", "gt_v_glamourer", "gt_laugh_glamourer", "gt_gasp_glamourer", "gt_hmph_glamourer",
	"gt_v_puck", "gt_laugh_puck", "gt_gasp_puck", "gt_hmph_puck", "gt_v_moth_queen", "gt_laugh_moth_queen",
	"gt_gasp_moth_queen", "gt_hmph_moth_queen", "gt_v_piper", "gt_laugh_piper", "gt_gasp_piper", "gt_hmph_piper",
	"gt_v_spider", "gt_laugh_spider", "gt_gasp_spider", "gt_hmph_spider", "gt_v_coin_hag", "gt_laugh_coin_hag",
	"gt_gasp_coin_hag", "gt_hmph_coin_hag", "gt_v_changeling", "gt_laugh_changeling", "gt_gasp_changeling",
	"gt_hmph_changeling", "gt_v_queen", "gt_laugh_queen", "gt_gasp_queen", "gt_hmph_queen",
	"gt_v_shadow_queen", "gt_laugh_shadow_queen", "gt_gasp_shadow_queen", "gt_hmph_shadow_queen", "gt_v_brollachan", "gt_laugh_brollachan", "gt_gasp_brollachan", "gt_hmph_brollachan", "gt_v_mirror_maid", "gt_laugh_mirror_maid", "gt_gasp_mirror_maid", "gt_hmph_mirror_maid", "gt_v_huntress", "gt_laugh_huntress", "gt_gasp_huntress", "gt_hmph_huntress", "gt_v_spinner", "gt_laugh_spinner", "gt_gasp_spinner", "gt_hmph_spinner", "gt_v_bean_nighe", "gt_laugh_bean_nighe", "gt_gasp_bean_nighe", "gt_hmph_bean_nighe", "gt_v_glaistig", "gt_laugh_glaistig", "gt_gasp_glaistig", "gt_hmph_glaistig", "gt_v_cailleach", "gt_laugh_cailleach", "gt_gasp_cailleach", "gt_hmph_cailleach", "gt_v_morrigan", "gt_laugh_morrigan", "gt_gasp_morrigan", "gt_hmph_morrigan", "gt_v_erl_queen", "gt_laugh_erl_queen", "gt_gasp_erl_queen", "gt_hmph_erl_queen", "gt_v_moth_empress", "gt_laugh_moth_empress", "gt_gasp_moth_empress", "gt_hmph_moth_empress", "gt_crack", "gt_sp_flip", "gt_sp_redraw", "gt_sp_peek", "gt_sp_echo", "gt_sp_nudge", "gt_sp_ward",
	"gt_sp_trim", "gt_sp_tithe", "gt_sp_glimpse", "gt_pt_lonelyking", "gt_pt_ratking", "gt_pt_matchmaker", "gt_pt_goldsmith", "gt_pt_mimic",
	"gt_pt_magpie", "gt_pt_hare", "gt_pt_bee", "gt_pt_fox", "gt_pt_owl",
	"gt_pt_moth", "gt_pt_firefly", "gt_pt_squirrel", "gt_pt_toad", "gt_pt_spider", "gt_pt_wren", "gt_pt_mouse",
	"gt_pt_dragonfly", "gt_pt_thorn", "gt_pt_wisp", "gt_pt_banshee", "gt_pt_kelpie", "gt_pt_pixie", "gt_pt_redcap",
	"gt_pt_crow", "gt_pt_hobgoblin", "gt_pt_jay", "gt_pt_weasel", "gt_sp_swap", "gt_sp_hush", "gt_sp_goldleaf", "gt_pt_bowerbird", "gt_pt_fetch", "gt_pt_moonhare", "gt_pt_echo", "gt_pt_horn", "gt_pt_pool", "gt_pt_leprechaun", "gt_pt_cat", "gt_pt_brownie", "gt_pt_harper", "gt_pack_shake", "gt_pack_burst", "gt_fx_gilt", "gt_fx_clover", "gt_fx_bloom", "gt_fx_silver", "gt_fx_charm", "gt_op_hit", "gt_op_stand", "gt_op_double",
	"gt_op_split", "gt_op_insure", "gt_op_gem_on", "gt_op_gem_off", "gt_press", "gt_dark", "gt_trash",
	"gt_score", "gt_mult", "gt_drain", "gt_tension", "gt_heart", "gt_roll", "gt_pay_1", "gt_pay_2", "gt_pay_3", "gt_pay_4", "gt_ding",
	# (12 Dec) Z's After Dark pack: cues for card breaks, pack seals, farewells, rares and tips
	"gt_af_chip", "gt_af_fan", "gt_af_farewell", "gt_af_gilt", "gt_af_glass", "gt_af_patron", "gt_af_rare", "gt_af_smoke",
	# (12 Dec) the full version's new spells, patrons and charms (tools/dev/gloaming_sounds.py full)
	"gt_sp_hex", "gt_sp_fortune", "gt_sp_wane", "gt_pt_gancanagh", "gt_pt_salamander", "gt_pt_heron", "gt_pt_cusith", "gt_pt_bogle", "gt_pt_ghillie", "gt_pt_knocker", "gt_pt_hedgehog", "gt_pt_clurichaun", "gt_pt_wyrm", "gt_fx_crystal", "gt_fx_ember", "gt_fx_moon", "gt_fx_drops",
	"gt_af_tip", "gt_af_wax"]

var host                        # scripts/host.gd
var music_director              # scripts/music_player.gd (the game asks it for the title's timing)
var volumes := {"master": 1.0, "music": 0.8, "sounds": 1.0}
var fullscreen := true
static var web := OS.has_feature("web")   # the itch.io browser build
var _last_window_size := Vector2i.ZERO
var window_scale := 2           # the window's size: 640 x 360 times this
var saved_run = null            # a run left earlier, held back while the title is up (Continue brings it back)
var menu                        # scripts/menus.gd
var sounds := {}                # name -> [AudioStreamPlayer, ...] (a few each, so quick repeats overlap)
var sound_takes := {}           # name -> [AudioStream, ...] when it has several takes
var last_take := {}
var _saved_text := ""           # the save as last written, to write only when it changed
var _save_wait := 0.0
var _quitting := false


func _ready() -> void:
	if not web and not OS.has_feature("mobile"):
		get_tree().auto_accept_quit = false
	_setup_input()
	_load_settings()
	_setup_buses()
	_setup_sounds()
	music_director = MusicPlayer.new()
	add_child(music_director)
	music_director.on = bool(_settings().get_value("music", "on", true))
	host = Host.new()
	add_child(host)
	host.set_process_unhandled_input(false)
	host.main = self
	host.best = _load_save()
	_saved_text = var_to_str(host.best)
	host.achievements.account = host.achievements.sync.open()
	host.left.connect(_on_left)
	music_director.host = host
	menu = Menus.new(host, self)
	host.menu = menu
	_apply_window()
	_fit_scale()
	if Splash.shown:
		_open_title()
	else:
		var splash = Splash.new()        # the studio splash first, once a launch (Z, 12 Dec)
		splash.host = host
		splash.wait_click = web          # (a browser keeps the sound off until the first click)
		splash.finished.connect(_open_title)
		add_child(splash)


# The title: any run left from before waits in saved_run (and stays in the save file) until Continue or a new run.
func _open_title() -> void:
	if host.best.has(RUN_KEY):
		saved_run = host.best[RUN_KEY]
		host.best.erase(RUN_KEY)
	host.start("cards")


func continue_run() -> void:
	if saved_run == null:
		return
	host.best[RUN_KEY] = saved_run
	saved_run = null
	menu.stack.clear()
	host.start("cards")                  # the game finds the run and deals you back in


# From the title to the deck screen. The saved run is only let go once a new run really starts (_process).
func new_run() -> void:
	var g = host.game
	if g == null:
		return
	menu.stack.clear()
	if g.opening != null and is_instance_valid(g.opening):
		g.opening.get_node("Music").stop()
	g._opening_close()
	g._to_decks()


# Settings > Reset save (Z, 12 Dec: "a debug to reset save so I can try out classic for the first time again"):
# every win, deck, oath, stat and the left run are wiped; the old save stays one step back as glimmerjack.cfg.bak.
func reset_save() -> void:
	if host == null:
		return
	host.best = {}
	saved_run = null
	save_game()
	get_tree().call_deferred("reload_current_scene")


func quit_game() -> void:
	if _quitting:
		return
	if host != null and host.game != null:
		host.game.save_market()
	save_game()
	if web:
		return                           # (a browser page can't close itself; the menus show no Quit there)
	var tree := get_tree()
	_quitting = true
	if not tree.auto_accept_quit:
		# Give the audio thread a chance to release active streams before shutdown.
		tree.paused = true
		for player in find_children("*", "AudioStreamPlayer", true, false):
			player.stop()
		await tree.create_timer(0.08, true, false, true).timeout
	tree.quit()


static func is_web() -> bool:
	return web


# One line about the saved run, under Continue.
func saved_run_line() -> String:
	if not saved_run is Dictionary:
		return ""
	var r: Dictionary = saved_run
	var deck := str(r.get("deck_id", "fair"))
	var deck_name: String = str(host.game.DECKS[deck][0]) if host.game != null and host.game.DECKS.has(deck) else deck.capitalize()
	var where := Words.t("In the market") if str(r.get("at", "shop")) == "shop" else Words.t("Game %d") % int(r.get("game_no", 1))
	return Words.t("%s.  Dealer %d.  %s.  %d gold") % [Words.t(deck_name), int(r.get("rounds_done", 0)) + 1, where, int(r.get("gold", 0))]


func _process(delta: float) -> void:
	if host != null and host.achievements.enabled:
		host.achievements.sync.tick(delta)
	# An integer-scaled viewport can stay 640 x 360 through a window resize.
	# The viewport's size_changed signal can miss that change, especially on Web.
	if get_window().size != _last_window_size:
		_fit_scale()
	# the game writes into host.best as it goes (a run's end, a deck picked, a tip seen): save soon after it changes
	var g = host.game if host != null else null
	if saved_run != null and g != null and not str(g.phase) in ["title", "decks", "book"]:
		saved_run = null                 # a new run has begun: the old one is gone
	_save_wait -= delta
	if _save_wait <= 0.0:
		_save_wait = 1.0
		if g != null and saved_run == null:
			g.save_market()              # the run as it stands (the start of this hand), in case the game is closed hard
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android's back gesture does what Esc does (pause in a run, back from the deck screen, quit box on the title)
		var back := InputEventAction.new()
		back.action = "cancel"
		back.pressed = true
		Input.parse_input_event(back)
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		if host != null and host.game != null:
			host.game.save_market()      # (only keeps anything while the market is open, as in Echo Landing)
		save_game()


func toggle_music() -> void:
	music_director.on = not music_director.on
	_save_setting("music", "on", music_director.on)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if host != null:
			host.pad.release(host)
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			set_fullscreen(not fullscreen)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_M:
			toggle_music()
			get_viewport().set_input_as_handled()
			return
	if host != null and host.open:
		host.handle_input(event)


# The game closed itself (Save and leave in the pause menu, or Esc on the deck screen): back to the title.
func _on_left(_from_phase: String) -> void:
	save_game()
	_open_title()
	menu.skip_intro = true               # the intro was seen at launch: straight to the settled title


# ---------------------------------------------------------------- the save
func _load_save() -> Dictionary:
	for path in [SAVE_PATH, SAVE_PATH + ".bak"]:
		var cfg := ConfigFile.new()
		if cfg.load(path) == OK:
			var b = cfg.get_value("progress", "best", null)
			if b is Dictionary:
				return b
	return {}


func save_game() -> void:
	if host == null:
		return
	var data: Dictionary = host.best.duplicate(true)
	if saved_run != null:
		data[RUN_KEY] = saved_run        # (held back while the title is up, but still saved)
	var text := var_to_str(data)
	if text == _saved_text:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", SAVE_VERSION)
	cfg.set_value("progress", "best", data)
	var tmp := SAVE_PATH + ".tmp"
	if cfg.save(tmp) != OK:
		return
	var dir := DirAccess.open("user://")
	if dir == null:
		return
	if dir.file_exists(SAVE_PATH.get_file()):
		if dir.file_exists(SAVE_PATH.get_file() + ".bak"):
			dir.remove(SAVE_PATH.get_file() + ".bak")
		dir.rename(SAVE_PATH.get_file(), SAVE_PATH.get_file() + ".bak")
	dir.rename(tmp.get_file(), SAVE_PATH.get_file())
	_saved_text = text


# ---------------------------------------------------------------- settings, window and buses
func _settings() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	return cfg


func _save_setting(section: String, key: String, value) -> void:
	var cfg := _settings()
	cfg.set_value(section, key, value)
	cfg.save(SETTINGS_PATH)


func _load_settings() -> void:
	var cfg := _settings()
	Words.choose(str(cfg.get_value("language", "locale", OS.get_locale_language())))
	for k in volumes:
		volumes[k] = clampf(float(cfg.get_value("volume", k, volumes[k])), 0.0, 1.0)
	fullscreen = bool(cfg.get_value("window", "fullscreen", fullscreen))
	if web:
		fullscreen = false               # (a page can only go fullscreen from a click)
	window_scale = int(cfg.get_value("window", "scale", window_scale))


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply_window()
	if not web:
		_save_setting("window", "fullscreen", fullscreen)


func set_window_scale(n: int) -> void:
	window_scale = clampi(n, 1, max_window_scale())
	_apply_window()
	_save_setting("window", "scale", window_scale)


# The biggest whole multiple of 640 x 360 that fits the screen (with room for the title bar).
func max_window_scale() -> int:
	if DisplayServer.get_name() == "headless":
		return 6
	var screen := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	return maxi(1, mini(floori(screen.size.x / 640.0), floori((screen.size.y - 40) / 360.0)))


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if Engine.is_embedded_in_editor():
		return                           # (run inside the editor's Game tab, the editor owns the window's size)
	if web:
		# the page owns the canvas's size; fullscreen is the browser's, asked for from a click (Settings or F11)
		var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if fullscreen != is_full:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		window_scale = clampi(window_scale, 1, max_window_scale())
		var size := Vector2i(640, 360) * window_scale
		DisplayServer.window_set_size(size)
		var screen := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)


# The 640 x 360 table is shown at a whole multiple when that nearly fills the window, so every pixel is the same size
# and the text stays crisp. When a whole multiple would leave a wide black border (Z, 12 Dec: "full screen is not full
# screen": 1228 x 691 only fits 1x), it is scaled to fill instead.
func _fit_scale() -> void:
	if web:                              # (the browser's own Esc or F11 may have left fullscreen)
		fullscreen = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	var root := get_tree().root
	_last_window_size = root.size
	var w := Vector2(_last_window_size)
	var fit := minf(w.x / 640.0, w.y / 360.0)
	var whole := floorf(fit)
	var sharp := whole >= 1.0 and whole / fit >= 0.85
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if sharp else Window.CONTENT_SCALE_STRETCH_FRACTIONAL


func _setup_input() -> void:
	if not InputMap.has_action("cancel"):
		InputMap.add_action("cancel")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_ESCAPE
		InputMap.action_add_event("cancel", ev)


func _setup_buses() -> void:
	for bus_name in ["Music", "Sounds"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
	for k in volumes:
		_apply_volume(k)


func set_volume(which: String, value: float) -> void:
	if not volumes.has(which):
		return
	volumes[which] = clampf(value, 0.0, 1.0)
	_apply_volume(which)
	_save_setting("volume", which, volumes[which])


func _apply_volume(which: String) -> void:
	var idx: int = AudioServer.get_bus_index({"master": "Master", "music": "Music", "sounds": "Sounds"}[which])
	if idx == -1:
		return
	var v: float = float(volumes[which])
	AudioServer.set_bus_mute(idx, v <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.001)))


# ---------------------------------------------------------------- sounds
func _setup_sounds() -> void:
	for sound_name in SOUNDS:
		var stream = _sound_stream(sound_name)
		if stream == null:
			continue                    # no file yet: sfx() of this name stays quiet
		var pool: Array = []
		for k in 3:
			var sp := AudioStreamPlayer.new()
			sp.stream = stream
			sp.bus = "Sounds"
			add_child(sp)
			pool.append(sp)
		sounds[sound_name] = pool


func _sound_stream(sound_name: String):
	var takes: Array = []
	for k in range(1, 9):
		var take_path := "res://audio/%s_%d.ogg" % [sound_name, k]
		if not ResourceLoader.exists(take_path):
			break
		takes.append(load(take_path))
	if not takes.is_empty():
		sound_takes[sound_name] = takes
		return takes[0]
	for ext in ["ogg", "wav"]:
		var path := "res://audio/%s.%s" % [sound_name, ext]
		if ResourceLoader.exists(path):
			return load(path)
	return null


func sfx(sound_name: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not sounds.has(sound_name):
		return
	var pool: Array = sounds[sound_name]
	var p: AudioStreamPlayer = pool[0]
	for sp in pool:                     # a free player, else the one that started first
		if not (sp as AudioStreamPlayer).playing:
			p = sp
			break
	if p.playing:
		pool.push_back(pool.pop_front())
	if sound_takes.has(sound_name):
		var takes: Array = sound_takes[sound_name]
		var k := randi() % takes.size()
		if takes.size() > 1 and takes[k] == last_take.get(sound_name):     # never the same take twice in a row
			k = (k + 1) % takes.size()
		p.stream = takes[k]
		last_take[sound_name] = takes[k]
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()
