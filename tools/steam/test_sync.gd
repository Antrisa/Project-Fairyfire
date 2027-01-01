extends SceneTree
const Sync = preload("res://scripts/achievement_sync.gd")
const C = preload("res://scripts/achievement_catalog.gd")
var n := 0
var errors := 0

class Client:
	extends RefCounted
	signal user_stats_received(game: int, result: int, who: int)
	signal user_stats_stored(game: int, result: int)
	var app := 6044270
	var user := 123
	var remote := {"GJ_FIRST_GOLD":true}
	var cache := {}
	var unavailable := {}
	var reject := {}
	var ready := false
	var offline := false
	var callbacks := 0
	var writes := 0
	var stores := 0
	var reads := 0
	var closed := false

	func getSteamID() -> int: return user
	func getAppID() -> int: return app
	func run_callbacks() -> void: callbacks += 1
	func steamShutdown() -> void: closed = true
	func getAchievement(id: String) -> Dictionary:
		reads += 1
		return {"ret":ready and not unavailable.has(id), "achieved":cache.has(id) or remote.has(id)}
	func setAchievement(id: String) -> bool:
		if not ready or reject.has(id): return false
		writes += 1
		cache[id] = true
		return true
	func storeStats() -> bool:
		stores += 1
		return not offline
	func receive() -> void:
		ready = true
		user_stats_received.emit(app,1,user)
	func finish(result: int) -> void:
		if result == 1: remote.merge(cache)
		user_stats_stored.emit(app,result)

func check(ok: bool, label: String) -> void:
	n += 1
	if not ok:
		errors += 1
		push_error(label)

func _initialize() -> void:
	var s := Sync.new()
	var api := Client.new()
	s.earned = {"GJ_BACK_UNDER":true,"GJ_POT_OF_GOLD":true}
	s.tick(1.0)
	check(s.earned.size()==2 and s.api==null,"Offline profile")
	api.app = 480
	check(s.attach(api)=="" and s.api==null,"No wrong AppID")
	api.app = 6044270
	api.user = 0
	check(s.attach(api)=="" and s.api==null,"No guest writes")
	api.user = 123
	check(s.attach(api)!="", "Bound to valid user")
	s.tick(0.1)
	check(api.writes==0 and api.stores==0 and api.reads==20,"Schema missing, defer submission")
	for i in 30: s.tick(0.01)
	check(api.reads==20 and api.callbacks==31,"No polling storm")
	api.receive()
	api.offline = true
	s.tick(0.1)
	check(s.earned.has("GJ_FIRST_GOLD"),"Remote awards restored")
	check(api.stores==1 and api.writes==2,"Single batch for missing awards")
	check(s._pending.size()==2 and s._sending.is_empty(),"StoreStats returned false")
	api.offline = false
	api.receive()
	s.tick(0.1)
	check(api.stores==2 and s._sending.size()==2,"Retry despite dirty local Steam cache")
	api.user_stats_stored.emit(480,1)
	check(not s._sending.is_empty(),"No acceptance of other games' callbacks")
	api.finish(2)
	check(s._sending.is_empty() and s._pending.size()==2,"Asynchronous failure retained")
	s.tick(75)
	check(api.stores==3, "Retry on failed callback")
	s.earned.GJ_HARE_RAISING = true
	s.changed()
	s.tick(0.01)
	check(api.stores==3,"Serialize stores")
	api.finish(1)
	s.tick(0.01)
	check(api.stores==4 and s._sending.keys()==["GJ_HARE_RAISING"],"New award queued behind store")
	s.tick(31)
	s.tick(75)
	check(api.stores==5 and s._sending.size()==1,"Recover from dropped callback")
	api.finish(1)
	check(s._pending.is_empty(),"Acknowledged")
	var reads := api.reads
	for i in 60: s.tick(1)
	check(api.reads==reads and api.stores==5,"No repeated reads or writes")
	api.unavailable["GJ_ROYAL_MATCH"] = true
	api.reject["GJ_TABLE_TURNS"] = true
	s.earned.GJ_ROYAL_MATCH = true
	s.earned.GJ_TABLE_TURNS = true
	api.receive()
	s.tick(1.0)
	check(api.stores==5 and s._dirty, "Invalid ID and rejected SetAchievement both need retry")
	api.reject.clear()
	s.tick(70)
	check(api.stores==6 and s._sending.keys()==["GJ_TABLE_TURNS"],"Available subset can proceed")
	api.finish(1)
	api.unavailable.clear()
	s.tick(70)
	check(api.stores==7 and s._sending.keys()==["GJ_ROYAL_MATCH"],"Late definition retried")
	api.finish(1)
	s.earned.GJ_NAME_RECLAIMED = true
	s.changed()
	api.user = 999
	s.tick(1)
	check(api.stores==7,"No writes to switched account")
	api.user = 123
	s.tick(70)
	api.finish(1)
	check(api.remote==s.earned, "Converged")
	for id in C.GOALS:
		s.earned[id] = true
	s.changed()
	s.close()
	check(api.stores==9 and api.closed,"Submit on quit")
	# Simulate sudden exit before the last callback and a cold Steam cache.
	api.cache.clear()
	var resumed := Sync.new()
	resumed.attach(api)
	resumed.earned = s.earned.duplicate()
	resumed.tick(1.0)
	check(api.stores==10 and resumed._sending.size()==20-api.remote.size(),"Reconcile unconfirmed on launch")
	api.finish(1)
	check(api.remote.size()==20,"All 20 restored")
	resumed.close()
	quit(0 if errors==0 else 1)
	print("Steam adapter: ",n," checks, ",errors," failures (fake client).")
