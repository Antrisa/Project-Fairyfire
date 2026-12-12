extends Node
# Glimmerjack: Fae Casino, standalone. The root of the game: it sets up the window, the sound and music buses, loads
# the sounds and the save, and opens the table (scripts/host.gd), which runs the game (scripts/arcade_cards.gd).
# Echo Landing's main.gd did these jobs for the arcade cabinet; this is only the Glimmerjack part of it.
#   user://glimmerjack.cfg   the save: [progress] best = the host's best dictionary (best run, wins, decks, tips
#                            seen, the market snapshot). Written to a .tmp file first, the last good one kept as .bak.
#   user://settings.cfg      yours, not the run's: [volume] master/music/sounds, [music] on, [window] fullscreen.
# Keys: F11 fullscreen or a window, M music off and on, Esc leave (back to the title; on the title, quit).
const Host = preload("res://scripts/host.gd")
const MusicPlayer = preload("res://scripts/music_player.gd")

const SAVE_PATH := "user://glimmerjack.cfg"
const SAVE_VERSION := 1
const SETTINGS_PATH := "user://settings.cfg"

# The table's sounds (Echo Landing's ARCADE_SOUNDS, tools/dev/gloaming_sounds.py), plus the three plain ones the game
# borrows. Each is audio/<name>.ogg or .wav, or several takes audio/<name>_1.ogg, _2.ogg ... played at random.
const SOUNDS := ["click", "deny", "hurt",
	"gt_card", "gt_flip", "gt_chip", "gt_coins", "gt_dice", "gt_win", "gt_twentyone", "gt_lose", "gt_bust", "gt_push",
	"gt_stamp", "gt_spell", "gt_ward", "gt_shatter", "gt_talk", "gt_shop", "gt_buy", "gt_pack", "gt_house", "gt_over", "gt_minus21",
	"gt_hover", "gt_tick", "gt_patron", "gt_shuffle", "gt_arrive", "gt_glamour", "gt_reroll", "gt_sell", "gt_sparkle",
	# (10 Dec, later) each dealer's voice (six takes), laugh, gasp and hmph; each spell, patron and table move its own
	"gt_v_sorrel", "gt_laugh_sorrel", "gt_gasp_sorrel", "gt_hmph_sorrel", "gt_v_thorn_queen", "gt_laugh_thorn_queen",
	"gt_gasp_thorn_queen", "gt_hmph_thorn_queen", "gt_v_winter_king", "gt_laugh_winter_king", "gt_gasp_winter_king",
	"gt_hmph_winter_king", "gt_v_glamourer", "gt_laugh_glamourer", "gt_gasp_glamourer", "gt_hmph_glamourer",
	"gt_v_puck", "gt_laugh_puck", "gt_gasp_puck", "gt_hmph_puck", "gt_v_moth_queen", "gt_laugh_moth_queen",
	"gt_gasp_moth_queen", "gt_hmph_moth_queen", "gt_v_piper", "gt_laugh_piper", "gt_gasp_piper", "gt_hmph_piper",
	"gt_v_spider", "gt_laugh_spider", "gt_gasp_spider", "gt_hmph_spider", "gt_v_coin_hag", "gt_laugh_coin_hag",
	"gt_gasp_coin_hag", "gt_hmph_coin_hag", "gt_v_changeling", "gt_laugh_changeling", "gt_gasp_changeling",
	"gt_hmph_changeling", "gt_v_queen", "gt_laugh_queen", "gt_gasp_queen", "gt_hmph_queen",
	"gt_v_shadow_queen", "gt_laugh_shadow_queen", "gt_gasp_shadow_queen", "gt_hmph_shadow_queen", "gt_v_brollachan", "gt_laugh_brollachan", "gt_gasp_brollachan", "gt_hmph_brollachan", "gt_crack", "gt_sp_flip", "gt_sp_redraw", "gt_sp_peek", "gt_sp_echo", "gt_sp_nudge", "gt_sp_ward",
	"gt_sp_trim", "gt_sp_tithe", "gt_sp_glimpse", "gt_pt_magpie", "gt_pt_hare", "gt_pt_bee", "gt_pt_fox", "gt_pt_owl",
	"gt_pt_moth", "gt_pt_firefly", "gt_pt_squirrel", "gt_pt_toad", "gt_pt_spider", "gt_pt_wren", "gt_pt_mouse",
	"gt_pt_dragonfly", "gt_pt_thorn", "gt_pt_wisp", "gt_pt_banshee", "gt_pt_kelpie", "gt_pt_pixie", "gt_pt_redcap",
	"gt_pt_crow", "gt_pt_hobgoblin", "gt_pt_jay", "gt_pt_weasel", "gt_sp_swap", "gt_sp_hush", "gt_sp_goldleaf", "gt_pt_bowerbird", "gt_pt_fetch", "gt_pt_moonhare", "gt_pt_echo", "gt_pt_horn", "gt_pt_pool", "gt_pt_leprechaun", "gt_pt_cat", "gt_pt_brownie", "gt_pt_harper", "gt_pack_shake", "gt_pack_burst", "gt_fx_gilt", "gt_fx_clover", "gt_fx_bloom", "gt_fx_silver", "gt_fx_charm", "gt_op_hit", "gt_op_stand", "gt_op_double",
	"gt_op_split", "gt_op_insure", "gt_op_gem_on", "gt_op_gem_off", "gt_press", "gt_dark", "gt_trash",
	"gt_score", "gt_mult", "gt_drain", "gt_tension", "gt_heart", "gt_roll", "gt_pay_1", "gt_pay_2", "gt_pay_3", "gt_pay_4", "gt_ding",
	# (12 Dec) Z's After Dark pack: cues for card breaks, pack seals, farewells, rares and tips
	"gt_af_chip", "gt_af_fan", "gt_af_farewell", "gt_af_gilt", "gt_af_glass", "gt_af_patron", "gt_af_rare", "gt_af_smoke",
	"gt_af_tip", "gt_af_wax"]

var host                        # scripts/host.gd
var music_director              # scripts/music_player.gd (the game asks it for the title's timing)
var volumes := {"master": 1.0, "music": 0.8, "sounds": 1.0}
var fullscreen := true
var sounds := {}                # name -> [AudioStreamPlayer, ...] (a few each, so quick repeats overlap)
var sound_takes := {}           # name -> [AudioStream, ...] when it has several takes
var last_take := {}
var _saved_text := ""           # the save as last written, to write only when it changed
var _save_wait := 0.0


func _ready() -> void:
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
	host.left.connect(_on_left)
	music_director.host = host
	_apply_window()
	host.start("cards")


func _process(delta: float) -> void:
	# the game writes into host.best as it goes (a run's end, a deck picked, a tip seen): save soon after it changes
	_save_wait -= delta
	if _save_wait <= 0.0:
		_save_wait = 1.0
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if host != null and host.game != null:
			host.game.save_market()      # (only keeps anything while the market is open, as in Echo Landing)
		save_game()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			fullscreen = not fullscreen
			_apply_window()
			_save_setting("window", "fullscreen", fullscreen)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_M:
			music_director.on = not music_director.on
			_save_setting("music", "on", music_director.on)
			get_viewport().set_input_as_handled()
			return
	if host != null and host.open:
		host.handle_input(event)


# Esc in the game: from a run, back to the title (a market left open is saved and resumes); from the title, quit.
func _on_left(from_phase: String) -> void:
	save_game()
	if from_phase == "title":
		get_tree().quit()
		return
	host.start("cards")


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
	var text := var_to_str(host.best)
	if text == _saved_text:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", SAVE_VERSION)
	cfg.set_value("progress", "best", host.best.duplicate(true))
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
	for k in volumes:
		volumes[k] = clampf(float(cfg.get_value("volume", k, volumes[k])), 0.0, 1.0)
	fullscreen = bool(cfg.get_value("window", "fullscreen", fullscreen))


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1280, 720))
		var screen := DisplayServer.screen_get_usable_rect()
		DisplayServer.window_set_position(screen.position + (screen.size - Vector2i(1280, 720)) / 2)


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
