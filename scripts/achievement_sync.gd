extends RefCounted
## Steam is an optional mirror. Never make the game wait for a client, the
## network, a new schema or the acknowledgment of an individual unlock.
const Catalog = preload("res://scripts/achievement_catalog.gd")
const APP_ID := 6044270
const OK_RESULT := 1
var api
var account := 0
var earned := {}
var _known := {}
var _pending := {}    # SetAchievement may already be true in the local Steam cache.
var _sending := {}
var _delay := 0.0
var _timeout := 0.0
var _retry := 2.0
var _dirty := true
var _reported := false

func open() -> String:
	if OS.has_feature("editor") or DisplayServer.get_name() == "headless":
		return ""
	if not Engine.has_singleton("Steam"):
		return ""
	if OS.get_environment("SteamAppId") != str(APP_ID) and OS.get_environment("SteamGameId") != str(APP_ID):
		return ""
	var client = Engine.get_singleton("Steam")
	var init: Dictionary = client.steamInitEx(APP_ID, false)
	if int(init.get("status", -1)) != 0:
		push_warning("Steam unavailable. Achievements will be saved locally.")
		return ""
	var token := attach(client)
	if token == "":
		client.steamShutdown()
	return token

func attach(client) -> String:
	if int(client.getAppID()) != APP_ID or int(client.getSteamID()) <= 0:
		return ""
	api = client
	account = int(api.getSteamID())
	api.user_stats_stored.connect(_stored)
	api.user_stats_received.connect(_received)
	return ("Glimmerjack/%d" % account).sha256_text()

func close() -> void:
	if api == null:
		return
	# One last chance on a same-frame quit. The save is the durable retry queue.
	tick(0.0)
	api.user_stats_stored.disconnect(_stored)
	api.user_stats_received.disconnect(_received)
	api.steamShutdown()
	api = null

func changed() -> void:
	_dirty = true

func _again() -> void:
	_dirty = true
	_delay = _retry
	_retry = minf(60.0, _retry * 2.0)

func _received(game: int, result: int, who: int) -> void:
	if game == APP_ID and who == account and result == OK_RESULT:
		_known.clear()
		_delay = 0.0
		changed()

func _stored(game: int, result: int) -> void:
	if game != APP_ID or _sending.is_empty():
		return
	if result == OK_RESULT:
		for key in _sending:
			_known[key] = true
			_pending.erase(key)
		_retry = 2.0
	else:
		_again()
	_sending.clear()

func tick(delta: float) -> void:
	if api == null:
		return
	api.run_callbacks()
	if not _sending.is_empty():
		_timeout -= delta
		if _timeout > 0.0:
			return
		_sending.clear()
		_again()
		return
	_delay -= delta
	if not _dirty or _delay > 0.0:
		return
	_dirty = false
	if int(api.getSteamID()) != account or int(api.getAppID()) != APP_ID:
		_again()
		return
	var retry := false
	for id in Catalog.GOALS:
		if not _known.has(id):
			var state: Dictionary = api.getAchievement(id)
			if not state.get("ret", false):
				retry = true
				continue
			_known[id] = bool(state.get("achieved", false)) and not _pending.has(id)
		if _known[id]:
			earned[id] = true  # recover previously earned badges even after a local reset
		elif earned.has(id):
			if api.setAchievement(id):
				_pending[id] = true
				_sending[id] = true
			else:
				retry = true
	if not _reported and _known.size() == Catalog.GOALS.size():
		print("Steam achievements ready (%d definitions)." % _known.size())
		_reported = true
	if not _sending.is_empty():
		_timeout = 30.0
		if not api.storeStats():
			_sending.clear()
			retry = true
	if retry:
		_again()
