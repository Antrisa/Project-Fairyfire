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
# Songs whose jump back is heard: they fade all the way out at their end and fade back in from the loop point
# (Z, 12 Dec: "title music loop was still a tad noticable maybe have it fade all the way out then fade in").
const FADE_LOOP := ["gloaming_table_title"]

var host = null                 # scripts/host.gd
var on := true                  # M turns the music off and on (main.gd saves it)
var player: AudioStreamPlayer   # the one playing now (song_time reads it)
var _players: Array = []        # two, so a song can cross-fade into itself at its loop, or into the next
var _gain := [0.0, 0.0]         # each player's loudness, 0..1, moving toward _goal
var _goal := [0.0, 0.0]
var _cur := 0
var _song := ""                 # the song playing ("" none)
var _streams := {}

const XFADE := 2.5              # seconds the opening's end and a change of song cross-fade over (Z, 12 Dec: "the loop is
                                # harsh"). A song going round jumps to its loop point, as its file was cut for.


func _ready() -> void:
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		p.finished.connect(_on_finished.bind(i))
		_players.append(p)
	player = _players[0]


func _process(delta: float) -> void:
	var want := ""
	var op_music: AudioStreamPlayer = _opening_music()
	if on and host != null and host.open and host.game != null and host.game.has_method("music"):
		want = str(host.game.music())
		if want != "" and not _exists(want):
			want = "gloaming_table_main"
		if not _exists(want):
			want = ""
		if want == "" and _opening_ending(op_music):
			# the opening's score is 40 s long and doesn't go round, but its title does (Z, 12 Dec: "the music cut
			# out"): as it ends, the title's song comes in under it, from past its intro, and the score fades away
			want = "gloaming_table_title"
	if op_music != null and op_music.playing and op_music.stream != null and float(op_music.get_parent().time) > 20.75 \
			and op_music.get_playback_position() >= op_music.stream.get_length() - XFADE:
		op_music.volume_db -= (40.0 / XFADE) * delta     # the score fades all the way out before the theme comes in
	if _song in FADE_LOOP and player.playing and player.stream != null \
			and player.get_playback_position() >= player.stream.get_length() - FADE - 0.3:
		_goal[_cur] = 0.0                # near its end: fade out; _on_finished brings it back in from the loop point
	if want != _song:
		_goal[_cur] = 0.0                # the old song fades out ...
		if want != "":
			var from := float(LOOP_FROM.get(want, 0.0)) if op_music != null else 0.0
			_start(want, from, 1.0 / FADE if _song == "" else 0.0)
		_song = want
	for i in 2:
		var p: AudioStreamPlayer = _players[i]
		var rate: float = (1.0 / XFADE) if _goal[i] > _gain[i] else (1.0 / FADE)
		_gain[i] = move_toward(float(_gain[i]), float(_goal[i]), rate * delta)
		if p.playing:
			p.volume_db = _level(_song if i == _cur else str(p.get_meta("song", ""))) + linear_to_db(maxf(float(_gain[i]), 0.0001))
			if float(_gain[i]) <= 0.0 and float(_goal[i]) <= 0.0 and (i != _cur or _song == ""):
				p.stop()


# The new song starts on the other player and fades in while the one before fades out.
func _start(song: String, from: float, _unused: float) -> void:
	var stream := _stream(song)
	if stream == null:
		return
	_goal[_cur] = 0.0
	_cur = 1 - _cur
	player = _players[_cur]
	player.stream = stream
	player.set_meta("song", song)
	_gain[_cur] = 0.0
	_goal[_cur] = 1.0
	player.volume_db = -60.0
	player.play(from)


# A song going round: straight on from its loop point (past an intro), on the same player.
func _on_finished(i: int) -> void:
	if i == _cur and _song != "":
		(_players[i] as AudioStreamPlayer).play(float(LOOP_FROM.get(_song, 0.0)))
		_goal[i] = 1.0                   # (a FADE_LOOP song comes back in from silence)


# The opening scene's score, while the title is up (null otherwise).
func _opening_music() -> AudioStreamPlayer:
	var g = host.game if host != null else null
	if g == null or str(g.phase) != "title" or not "opening" in g:
		return null
	var op = g.opening
	if op == null or not is_instance_valid(op) or op.paused:
		return null
	return op.get_node("Music")


# The score is in its last seconds, or over, with the title settled.
func _opening_ending(m: AudioStreamPlayer) -> bool:
	if m == null or float(m.get_parent().time) <= 20.75:
		return false
	return not m.playing               # (the theme comes in only once the score has faded out and ended)


# Where the song is, in seconds, as heard; -1 when that song isn't playing.
func song_time(song: String) -> float:
	if _song != song or not player.playing or OS.has_feature("web"):
		return -1.0                      # (in a browser the playback position isn't kept: the title keeps its own clock)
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
