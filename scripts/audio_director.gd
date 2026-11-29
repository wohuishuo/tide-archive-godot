class_name AudioDirector
extends Node
## Manages Music, Ambience, SFX pooling, stinger ducking, and heartbeat loops.

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_AMBIENCE := &"Ambience"
const BUS_SFX := &"SFX"

const SFX_POOL_SIZE := 6
const DUCK_DB := -8.0

var _setup_done := false

var _music_players: Array[AudioStreamPlayer] = []
var _music_active_idx := 0
var _current_music_id := ""
var _music_tween: Tween

var _ambience_players: Array[AudioStreamPlayer] = []
var _ambience_active_idx := 0
var _current_ambience_id := ""
var _ambience_tween: Tween

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_next_idx := 0

var _stinger_player: AudioStreamPlayer
var _stinger_gen := 0
var _stinger_ducked := false
var _duck_tween: Tween

var _heartbeat_player: AudioStreamPlayer
var _heartbeat_active := false
var _heartbeat_tween: Tween

var _music_base_db := 0.0
var _music_muted := false
var _warned_missing: Dictionary = {}
var _stream_cache: Dictionary = {}


func setup() -> void:
	if AudioServer.get_bus_index(BUS_MUSIC) == -1:
		for bus_name in [BUS_MUSIC, BUS_AMBIENCE, BUS_SFX]:
			if AudioServer.get_bus_index(bus_name) == -1:
				var idx := AudioServer.bus_count
				AudioServer.add_bus(idx)
				AudioServer.set_bus_name(idx, bus_name)
				AudioServer.set_bus_send(idx, BUS_MASTER)

	if _setup_done:
		return
	_setup_done = true

	for i in 2:
		var mp := AudioStreamPlayer.new()
		mp.name = "MusicPlayer_%d" % i
		mp.bus = BUS_MUSIC
		mp.volume_db = -80.0
		add_child(mp)
		_music_players.append(mp)

	for i in 2:
		var ap := AudioStreamPlayer.new()
		ap.name = "AmbiencePlayer_%d" % i
		ap.bus = BUS_AMBIENCE
		ap.volume_db = -80.0
		add_child(ap)
		_ambience_players.append(ap)

	for i in SFX_POOL_SIZE:
		var sp := AudioStreamPlayer.new()
		sp.name = "SFXPool_%d" % i
		sp.bus = BUS_SFX
		add_child(sp)
		_sfx_pool.append(sp)

	_stinger_player = AudioStreamPlayer.new()
	_stinger_player.name = "StingerPlayer"
	_stinger_player.bus = BUS_SFX
	_stinger_player.finished.connect(_on_stinger_finished)
	add_child(_stinger_player)

	_heartbeat_player = AudioStreamPlayer.new()
	_heartbeat_player.name = "HeartbeatPlayer"
	_heartbeat_player.bus = BUS_SFX
	_heartbeat_player.volume_db = -80.0
	add_child(_heartbeat_player)


func apply_volumes(music: int, ambience: int, sfx_vol: int) -> void:
	if not _setup_done:
		setup()

	var m_clamped := clampi(music, 0, 100)
	_music_muted = m_clamped <= 0
	_music_base_db = -80.0 if _music_muted else linear_to_db(float(m_clamped) / 100.0)
	_apply_music_bus_volume()

	_set_bus_volume(BUS_AMBIENCE, ambience)
	_set_bus_volume(BUS_SFX, sfx_vol)


func play_music(id: String, fade: float = 1.6) -> void:
	if not _setup_done:
		setup()

	var clean_id := _normalize_id(id)
	if clean_id.is_empty():
		if _current_music_id.is_empty():
			return
		_current_music_id = ""
		_fade_out_player(_music_players[_music_active_idx], fade, true)
		return

	var cur_player := _music_players[_music_active_idx]
	if clean_id == _current_music_id and cur_player.playing:
		return

	var path := "res://audio/music/%s.ogg" % clean_id
	var stream := _load_stream(clean_id, [path])
	if stream == null:
		return
	_enable_loop(stream)

	_current_music_id = clean_id
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()

	var outgoing := _music_players[_music_active_idx]
	_music_active_idx = 1 - _music_active_idx
	var incoming := _music_players[_music_active_idx]

	incoming.stream = stream
	if fade <= 0.01:
		incoming.volume_db = 0.0
		incoming.play()
		if outgoing.playing:
			outgoing.stop()
		outgoing.volume_db = -80.0
		return

	incoming.volume_db = -80.0
	incoming.play()
	_music_tween = create_tween().set_parallel(true)
	_tween_player_gain(_music_tween, incoming, 0.0, 1.0, fade)
	if outgoing.playing:
		var out_start := clampf(db_to_linear(outgoing.volume_db), 0.0, 1.0)
		_tween_player_gain(_music_tween, outgoing, out_start, 0.0, fade)
		_music_tween.chain().tween_callback(outgoing.stop)


func set_ambience(id: String, fade: float = 1.2) -> void:
	if not _setup_done:
		setup()

	var clean_id := _normalize_id(id)
	if clean_id.is_empty():
		if _current_ambience_id.is_empty():
			return
		_current_ambience_id = ""
		_fade_out_player(_ambience_players[_ambience_active_idx], fade, false)
		return

	var cur_player := _ambience_players[_ambience_active_idx]
	if clean_id == _current_ambience_id and cur_player.playing:
		return

	var stream := _load_sfx_or_ambience(clean_id)
	if stream == null:
		return
	_enable_loop(stream)

	_current_ambience_id = clean_id
	if _ambience_tween and _ambience_tween.is_valid():
		_ambience_tween.kill()

	var outgoing := _ambience_players[_ambience_active_idx]
	_ambience_active_idx = 1 - _ambience_active_idx
	var incoming := _ambience_players[_ambience_active_idx]

	incoming.stream = stream
	if fade <= 0.01:
		incoming.volume_db = 0.0
		incoming.play()
		if outgoing.playing:
			outgoing.stop()
		outgoing.volume_db = -80.0
		return

	incoming.volume_db = -80.0
	incoming.play()
	_ambience_tween = create_tween().set_parallel(true)
	_tween_player_gain(_ambience_tween, incoming, 0.0, 1.0, fade)
	if outgoing.playing:
		var out_start := clampf(db_to_linear(outgoing.volume_db), 0.0, 1.0)
		_tween_player_gain(_ambience_tween, outgoing, out_start, 0.0, fade)
		_ambience_tween.chain().tween_callback(outgoing.stop)


func sfx(id: String, pitch_jitter: float = 0.0, db: float = 0.0) -> void:
	if not _setup_done:
		setup()

	var clean_id := _normalize_id(id)
	if clean_id.is_empty():
		return

	var stream := _load_sfx_or_ambience(clean_id)
	if stream == null:
		return

	var player := _acquire_sfx_player()
	player.stream = stream
	player.volume_db = db
	if pitch_jitter > 0.0:
		player.pitch_scale = maxf(0.25, 1.0 + randf_range(-pitch_jitter, pitch_jitter))
	else:
		player.pitch_scale = 1.0
	player.play()


func ui(id: String) -> void:
	sfx(id, 0.025, 0.0)


func stinger(id: String) -> void:
	if not _setup_done:
		setup()

	var clean_id := _normalize_id(id)
	if clean_id.is_empty():
		return

	var stream := _load_sfx_or_ambience(clean_id)
	if stream == null:
		return

	_stinger_gen += 1
	_stinger_ducked = true
	_duck_music_bus(true)

	_stinger_player.stop()
	_stinger_player.stream = stream
	_stinger_player.volume_db = 0.0
	_stinger_player.pitch_scale = 1.0
	_stinger_player.play()


func heartbeat(active: bool) -> void:
	if not _setup_done:
		setup()

	if active:
		if _heartbeat_active and _heartbeat_player.playing:
			return
		var stream := _load_sfx_or_ambience("heartbeat")
		if stream == null:
			return
		_enable_loop(stream)
		_heartbeat_active = true
		if _heartbeat_tween and _heartbeat_tween.is_valid():
			_heartbeat_tween.kill()
		var start_lin := clampf(db_to_linear(_heartbeat_player.volume_db), 0.0, 1.0) if _heartbeat_player.playing else 0.0
		_heartbeat_player.stream = stream
		if not _heartbeat_player.playing:
			_heartbeat_player.volume_db = -80.0
			_heartbeat_player.play()
		_heartbeat_tween = create_tween()
		_tween_player_gain(_heartbeat_tween, _heartbeat_player, start_lin, 1.0, 0.25)
	else:
		_heartbeat_active = false
		if not _heartbeat_player.playing:
			return
		if _heartbeat_tween and _heartbeat_tween.is_valid():
			_heartbeat_tween.kill()
		var cur_lin := clampf(db_to_linear(_heartbeat_player.volume_db), 0.0, 1.0)
		_heartbeat_tween = create_tween()
		_tween_player_gain(_heartbeat_tween, _heartbeat_player, cur_lin, 0.0, 0.45)
		_heartbeat_tween.chain().tween_callback(_heartbeat_player.stop)


func _on_stinger_finished() -> void:
	var gen := _stinger_gen
	if gen == _stinger_gen:
		_stinger_ducked = false
		_duck_music_bus(false)


func _duck_music_bus(duck: bool) -> void:
	var idx := AudioServer.get_bus_index(BUS_MUSIC)
	if idx == -1 or _music_muted:
		return
	if _duck_tween and _duck_tween.is_valid():
		_duck_tween.kill()
	var target_db := _music_base_db + (DUCK_DB if duck else 0.0)
	var cur_db := AudioServer.get_bus_volume_db(idx)
	var dur := 0.08 if duck else 0.55
	_duck_tween = create_tween()
	_duck_tween.tween_method(
		func(v: float) -> void:
			var bus_idx := AudioServer.get_bus_index(BUS_MUSIC)
			if bus_idx != -1:
				AudioServer.set_bus_volume_db(bus_idx, v),
		cur_db,
		target_db,
		dur
	)


func _apply_music_bus_volume() -> void:
	var idx := AudioServer.get_bus_index(BUS_MUSIC)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, _music_muted)
	var target_db := -80.0 if _music_muted else (_music_base_db + (DUCK_DB if _stinger_ducked else 0.0))
	AudioServer.set_bus_volume_db(idx, target_db)


func _set_bus_volume(bus_name: StringName, val: int) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped := clampi(val, 0, 100)
	var muted := clamped <= 0
	AudioServer.set_bus_mute(idx, muted)
	AudioServer.set_bus_volume_db(idx, -80.0 if muted else linear_to_db(float(clamped) / 100.0))


func _acquire_sfx_player() -> AudioStreamPlayer:
	for sp in _sfx_pool:
		if not sp.playing:
			return sp
	var chosen := _sfx_pool[_sfx_next_idx]
	_sfx_next_idx = (_sfx_next_idx + 1) % _sfx_pool.size()
	return chosen


func _fade_out_player(player: AudioStreamPlayer, fade: float, is_music: bool) -> void:
	if not player.playing:
		return
	if is_music and _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	elif not is_music and _ambience_tween and _ambience_tween.is_valid():
		_ambience_tween.kill()

	if fade <= 0.01:
		player.stop()
		player.volume_db = -80.0
		return

	var tween := create_tween()
	if is_music:
		_music_tween = tween
	else:
		_ambience_tween = tween
	var start_lin := clampf(db_to_linear(player.volume_db), 0.0, 1.0)
	_tween_player_gain(tween, player, start_lin, 0.0, fade)
	tween.chain().tween_callback(player.stop)


func _tween_player_gain(tween: Tween, player: AudioStreamPlayer, from_lin: float, to_lin: float, dur: float) -> void:
	tween.tween_method(
		func(lin: float) -> void:
			player.volume_db = -80.0 if lin <= 0.0001 else linear_to_db(lin),
		from_lin,
		to_lin,
		maxf(dur, 0.02)
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _normalize_id(raw: String) -> String:
	var s := raw.strip_edges()
	if s.ends_with(".ogg"):
		s = s.substr(0, s.length() - 4)
	if s.begins_with("res://audio/music/"):
		s = s.substr("res://audio/music/".length())
	elif s.begins_with("res://audio/sfx/"):
		s = s.substr("res://audio/sfx/".length())
	elif s.begins_with("res://audio/"):
		s = s.substr("res://audio/".length())
	return s


func _load_sfx_or_ambience(id: String) -> AudioStream:
	return _load_stream(id, [
		"res://audio/sfx/%s.ogg" % id,
		"res://audio/%s.ogg" % id,
	])


func _load_stream(id: String, candidate_paths: Array[String]) -> AudioStream:
	for path in candidate_paths:
		if _stream_cache.has(path):
			return _stream_cache[path] as AudioStream
		if ResourceLoader.exists(path):
			var res := load(path)
			if res is AudioStream:
				_stream_cache[path] = res
				return res as AudioStream
	if not _warned_missing.has(id):
		_warned_missing[id] = true
		push_warning("AudioDirector: missing audio asset for id '%s' (checked %s)" % [id, ", ".join(candidate_paths)])
	return null


func _enable_loop(stream: AudioStream) -> void:
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	else:
		stream.set("loop", true)
