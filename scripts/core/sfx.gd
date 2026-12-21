extends Node
## Audio feedback autoload: a small pool of players plus music: the title
## theme (one track, looping) or the in-game playlist (each track once, then
## the next, round and round; it carries on where it was between matches).
## The Sound settings can pick one song to play everywhere ("music_song"),
## repeat the song that's playing ("music_loop") and shuffle what comes next
## ("music_shuffle"); apply_music_settings() takes a change in at once.
## Missing files are reported once and then skipped, never fatal.

signal track_changed(path: String)

const POOL := 10
const DIR := "res://assets/sfx/"
const TITLE_THEME := "res://assets/music/sneak_rat.ogg"
## Mechanical Menagerie: calm by day, driving during the night raids.
const DAY_PLAYLIST := ["res://assets/music/rat_grass_valley.ogg", "res://assets/music/sprinkle_ring.ogg"]
const NIGHT_PLAYLIST := ["res://assets/music/ratcano_run.ogg", "res://assets/music/mr_bones.ogg"]
const GAME_PLAYLIST := ["res://assets/music/mr_bones.ogg", "res://assets/music/ratcano_run.ogg", "res://assets/music/rat_grass_valley.ogg", "res://assets/music/sprinkle_ring.ogg"]
## Every song, in the order the Sound settings' picker lists them.
const SONGS := [TITLE_THEME, "res://assets/music/mr_bones.ogg", "res://assets/music/ratcano_run.ogg", "res://assets/music/rat_grass_valley.ogg", "res://assets/music/sprinkle_ring.ogg"]

var _players: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _missing: Dictionary = {}
var _next := 0
var _music: AudioStreamPlayer
var _wanted: Array = []          # what the game asked for (the title theme, a match's or the Menagerie's playlist)
var _playlist: Array = []        # what is played in turn: _wanted, or the picked song then the rest (_order)
var _track := -1                 # which of them is playing
var music_path := ""             # what's playing now


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Config.apply_audio()   # makes sure the Music and SFX buses exist
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	_music.finished.connect(_on_music_finished)
	get_tree().node_added.connect(_on_node_added)


const UI_CLICK_DB := -12.0   # a pressed button's paper click (ui_click), soft


func _on_node_added(n: Node) -> void:
	## Every button, menu or HUD, clicks like a flicked index card when
	## pressed (the menus were silent). A button with the meta "no_click"
	## stays quiet.
	if n is BaseButton and not n.has_meta("no_click"):
		(n as BaseButton).pressed.connect(_ui_click)


func _ui_click() -> void:
	play("ui_click", UI_CLICK_DB, 1.0, 0.05)


func _exit_tree() -> void:
	# closing: stop and let go of every stream so nothing is left playing
	_music.stop()
	_music.stream = null
	for p in _players:
		p.stop()
		p.stream = null
	_cache.clear()


const COOLDOWN := 0.05   # the same sound again within this many seconds is dropped (a volley of sentries, a big blast)
const VOICES := 3        # at most this many copies of one sound at once

var _last_at: Dictionary = {}   # sound -> when it last started (msec)
var dropped := 0                # plays skipped by the cooldown or the voice cap (tests, perf readout)


func allowed(sound: String, stream: AudioStream, now_ms: int) -> bool:
	## The cooldown and the voice cap: lots of the same sound in one moment
	## crackles and costs CPU on a weak machine, and adds nothing you can hear.
	if now_ms - int(_last_at.get(sound, -100000)) < int(COOLDOWN * 1000.0):
		return false
	var playing := 0
	for q in _players:
		if q.playing and q.stream == stream:
			playing += 1
	return playing < VOICES


func play(sound: String, volume_db := 0.0, pitch := 1.0, jitter := 0.08) -> void:
	var stream := _load(DIR + sound + ".wav")
	if stream == null:
		return
	var now := Time.get_ticks_msec()
	if not allowed(sound, stream, now):
		dropped += 1
		return
	_last_at[sound] = now
	# a free player if there is one, else the oldest (round robin)
	var p := _players[_next]
	for k in POOL:
		var q := _players[(_next + k) % POOL]
		if not q.playing:
			p = q
			_next = (_next + k) % POOL
			break
	_next = (_next + 1) % POOL
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = maxf(0.2, pitch + randf_range(-jitter, jitter))
	p.play()


func play_music(path: String) -> void:
	## One track, round and round (the title theme). Already playing it: carries on.
	play_playlist([path])


func play_playlist(paths: Array) -> void:
	## Each track in turn, round and round. Already playing this list: carries
	## on with the current track (a new match doesn't restart the music).
	if paths == _wanted and _music.playing:
		return
	var picked := String(Config.get_value("music_song")) in SONGS
	_wanted = paths.duplicate()
	if picked and _music.playing and _playlist.size() == SONGS.size():
		return   # a picked song plays everywhere: day turning to night doesn't restart it
	_playlist = _order(_wanted)
	_track = 0
	_start(String(_playlist[0]))


func apply_music_settings() -> void:
	## The Sound settings changed: a newly picked song starts now (or, back to
	## "the game chooses", the game's own music); Loop and Shuffle just change
	## what happens when this song ends.
	if _wanted.is_empty():
		return
	var song := String(Config.get_value("music_song"))
	_playlist = _order(_wanted)
	var keep := music_path == song if song in SONGS else music_path in _wanted
	if keep and _music.playing:
		_track = maxi(0, _playlist.find(music_path))
		return
	_track = 0
	_start(String(_playlist[0]))


static func _order(wanted: Array) -> Array:
	## What plays in turn: the picked song first and then every other song,
	## or what the game wanted. Shuffle mixes the order (a picked song stays first).
	var song := String(Config.get_value("music_song"))
	var shuffle := bool(Config.get_value("music_shuffle"))
	if song in SONGS:
		var rest: Array = SONGS.filter(func(p: String) -> bool: return p != song)
		if shuffle:
			rest.shuffle()
		return [song] + rest
	var list := wanted.duplicate()
	if shuffle:
		list.shuffle()
	return list


func title_theme() -> void:
	hurry(false, true)
	play_music(TITLE_THEME)


func game_music() -> void:
	hurry(false, true)
	play_playlist(GAME_PLAYLIST)


var hurrying := false
var _hurry_tw: Tween


func hurry(on: bool, now := false) -> void:
	## Match point: the music plays a little faster (Config.HURRY_PITCH) until
	## the match ends or a new one starts.
	if on == hurrying and not now:
		return
	hurrying = on
	if _hurry_tw != null and _hurry_tw.is_valid():
		_hurry_tw.kill()
	var to := Config.HURRY_PITCH if on else 1.0
	if now:
		_music.pitch_scale = to
		return
	_hurry_tw = create_tween()
	_hurry_tw.tween_property(_music, "pitch_scale", to, 0.8)


func day_music() -> void:
	play_playlist(DAY_PLAYLIST)


func night_music() -> void:
	play_playlist(NIGHT_PLAYLIST)


func _start(path: String) -> void:
	var stream := _load(path)
	music_path = path
	if stream == null:
		_music.stop()
		return
	# the file's own loop setting decides nothing: we loop or move on ourselves
	if "loop" in stream:
		stream.set("loop", false)
	_music.stream = stream
	_music.play()
	track_changed.emit(path)


func _on_music_finished() -> void:
	if bool(Config.get_value("music_loop")) or _playlist.size() < 2:
		_music.play()   # Loop on (or only one song): this one again
		return
	_advance()


func _advance() -> void:
	## On to the next song. Shuffle: any other song, never the same twice in a row.
	if _playlist.size() < 2:
		return
	if bool(Config.get_value("music_shuffle")):
		var pick := randi() % (_playlist.size() - 1)
		_track = pick if pick < _track else pick + 1
	else:
		_track = (_track + 1) % _playlist.size()
	_start(String(_playlist[_track]))


func preload_sounds() -> void:
	## Every sound effect loaded now (behind a loading screen), so the first
	## explosion or break mid-game doesn't wait on the disk.
	for f: String in ResourceLoader.list_directory(DIR):
		if f.get_extension() == "wav":
			_load(DIR + f)


func duck_music(seconds: float) -> void:
	## Music down low for a moment (the win or lose sting plays over it).
	var tw := create_tween()
	tw.tween_property(_music, "volume_db", -22.0, 0.3)
	tw.tween_interval(seconds)
	tw.tween_property(_music, "volume_db", 0.0, 1.5)


func next_track() -> void:
	## Skip to the next song (the Sound settings' button), even with Loop on.
	_advance()


func can_skip() -> bool:
	return _playlist.size() > 1


static func track_name(path: String) -> String:
	## "res://assets/music/ratcano_run.ogg" -> "Ratcano Run"
	return path.get_file().get_basename().replace("_", " ").capitalize() if path != "" else "Nothing"


func set_music_volume(v: float) -> void:
	## (The Music bus carries the volume; Config holds the value.)
	Config.apply_audio()
	_music.stream_paused = v <= 0.001


func _load(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	if _missing.has(path):
		return null
	if not ResourceLoader.exists(path):
		_missing[path] = true
		Log.warn("missing audio asset: " + path)
		return null
	var pt := Prof.t()
	var s: AudioStream = load(path)
	_cache[path] = s
	Prof.lap("sfx.load", pt)
	return s
