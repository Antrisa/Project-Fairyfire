extends Node
# Glimmerjack's music: the Glimmerjack part of Echo Landing's music director (Project-Deneb scripts/music_director.gd).
# The game says which song it wants (scripts/arcade_cards.gd music()): the title, the two table themes that turn
# about a dealer each, and the heavier one for the hard dealers and free play. A change fades the old song out, then
# the new one starts. Songs go straight round again; the title's goes round from past its intro. While the opening
# scene is up the game asks for "" and the opening plays its own score.
# The game also asks song_time() to time the title card to the music (arcade_cards.gd _title_time), through
# host.main.music_director, which is this node.

const MUSIC_DIR := "res://audio/music/"
const BASE_DB := -6.0          # how loud the music sits under the sound effects
const FADE := 1.2              # seconds to fade a song out when the game asks for another
# song -> [file, dB above BASE_DB]. A file saved as .ogg or .wav under the same name is found too.
const SONGS := {
	"gloaming_table_main": ["gloaming_table_main.mp3", 2.0],
	"gloaming_table_main_2": ["gloaming_table_main_2.mp3", 1.0],
	"gloaming_table_boss": ["gloaming_table_boss.mp3", 1.2],
	"gloaming_table_title": ["gloaming_table_title.mp3", 2.0],
}
# Songs that go round from a point past their start (an intro that plays once): seconds.
const LOOP_FROM := {"gloaming_table_title": 18.03}

var host = null                 # scripts/host.gd
var on := true                  # M turns the music off and on (main.gd saves it)
var player: AudioStreamPlayer
var _song := ""                 # the song playing ("" none)
var _fading := false
var _streams := {}


func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.bus = "Music"
	add_child(player)
	player.finished.connect(_on_finished)


func _process(delta: float) -> void:
	var want := ""
	if on and host != null and host.open and host.game != null and host.game.has_method("music"):
		want = str(host.game.music())
		if want != "" and not _exists(want):
			want = "gloaming_table_main"
		if not _exists(want):
			want = ""
		if want == "" and _opening_done():
			# the opening's score is 40 s long and doesn't go round, but its title does (Z, 12 Dec: "the music cut
			# out"): when it ends, the title's song carries on from past its intro
			want = "gloaming_table_title"
	if want == _song and not _fading:
		return
	if _song != "" and player.playing:
		_fading = true                   # the old song fades out first
		player.volume_db -= (40.0 / FADE) * delta
		if player.volume_db > _level(_song) - 40.0:
			return
		player.stop()
	_fading = false
	_song = ""
	if want != "":
		_start(want, float(LOOP_FROM.get(want, 0.0)) if _opening_done() else 0.0)


# The opening scene is up on the title and its own score has played out.
func _opening_done() -> bool:
	var g = host.game if host != null else null
	if g == null or str(g.phase) != "title" or not "opening" in g:
		return false
	var op = g.opening
	if op == null or not is_instance_valid(op) or op.paused:
		return false
	return not op.get_node("Music").playing and float(op.time) > 20.75


func _start(song: String, from: float = 0.0) -> void:
	var stream := _stream(song)
	if stream == null:
		return
	player.stream = stream
	player.volume_db = _level(song)
	_song = song
	player.play(from)


func _on_finished() -> void:
	if _song == "":
		return
	player.play(float(LOOP_FROM.get(_song, 0.0)))     # straight round again (past an intro)


# Where the song is, in seconds, as heard; -1 when that song isn't playing.
func song_time(song: String) -> float:
	if _song != song or _fading or not player.playing:
		return -1.0
	return player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


func _level(song: String) -> float:
	return BASE_DB + float(SONGS[song][1]) if SONGS.has(song) else BASE_DB


func _exists(song: String) -> bool:
	return _path(song) != ""


func _path(song: String) -> String:
	if not SONGS.has(song):
		return ""
	var named: String = MUSIC_DIR + str(SONGS[song][0])
	for p in [named, named.get_basename() + ".ogg", named.get_basename() + ".wav"]:
		if ResourceLoader.exists(p):
			return p
	return ""


func _stream(song: String) -> AudioStream:
	if not _streams.has(song):
		_streams[song] = load(_path(song)) if _exists(song) else null
	return _streams[song]
