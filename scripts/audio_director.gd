class_name AudioDirector
extends Node
## Manages 21 orchestral Music tracks, 5 looping Ambiences, 65 pooled SFX,
## multi-voice Voiceover (VO), stinger/VO ducking, heartbeat & low-SAN madness
## crossfade layers, automatic context BGM routing, and real-time spectrum telemetry.

signal vo_started(vo_id: String)
signal vo_finished(vo_id: String)

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_AMBIENCE := &"Ambience"
const BUS_SFX := &"SFX"
const BUS_VOICE := &"Voice"

const SFX_POOL_SIZE := 8
const DUCK_DB := -8.0
const VO_DUCK_DB := -7.5

const _SPECTRUM_MIN_DB := 56.0
const _VO_SPECTRUM_MIN_DB := 52.0

const MUSIC_TRACKS: PackedStringArray = [
	"title",
	"investigation_calm",
	"investigation_tense",
	"danger",
	"eerie",
	"bell_theme",
	"deep_sea_oath",
	"yellow_sanatorium",
	"ending_good",
	"ending_bad",
	"western_theme",
	"beneath_ground_theme",
	"task_timer",
	"boss_mythos",
	"reef_oath_abyss",
	"carcosa_snow",
	"evacuation_chase",
	"deduction_clockwork",
	"armory_noir",
	"madness_drone",
	"tragedy_requiem",
]

const AMBIENCE_TRACKS: PackedStringArray = [
	"bell_wind",
	"bell_forest",
	"bell_cave",
	"amb_blizzard",
	"amb_abyss_depths",
]

const SFX_LIBRARY: PackedStringArray = [
	# Core UI & Dice (original 29)
	"ui_hover",
	"ui_click",
	"ui_open",
	"ui_close",
	"page_turn",
	"type_tick",
	"dice_rattle",
	"roll_success",
	"roll_critical",
	"roll_fail",
	"roll_fumble",
	"push_roll",
	"luck_spend",
	"hurt",
	"heal",
	"sanity_drop",
	"heartbeat",
	"trust_up",
	"trust_down",
	"clock_warning",
	"game_over",
	"toast",
	"chapter_card",
	"gunshot",
	"revolver_cock",
	"page_flip_big",
	"menu_open",
	"save_ok",
	"investigated",
	# v5.0 systems (+6)
	"coin_bribe",
	"spell_cast",
	"psych_ping",
	"evac_heli",
	"skill_up",
	"monster_roar",
	# v5.5 studio expansion (+30 -> 65 total)
	"gun_revolver",
	"gun_shotgun",
	"gun_rifle",
	"shell_casing",
	"blade_draw",
	"blade_slash",
	"heavy_blunt",
	"armor_ricochet",
	"hit_flesh",
	"crit_gong",
	"fumble_shatter",
	"monster_roar_deep",
	"monster_shriek",
	"monster_slither",
	"monster_claw_rip",
	"monster_death",
	"dice_cup_shake",
	"dice_roll_clack",
	"dice_lock_tens",
	"dice_lock_units",
	"psych_insight",
	"clue_stamp",
	"page_flip",
	"lantern_click",
	"door_creak",
	"thunder_crack",
	"heartbeat_thump",
	"whisper_eldritch",
	"radio_static",
	"spell_chant_surge",
	# Wave 1 cinematic Foley & dramatic stings (+23 new; trust_up & trust_down upgraded -> 88 unique)
	"revolver_reload",
	"shotgun_pump",
	"cover_duck",
	"fire_ignite",
	"burn_sizzle",
	"stun_bell",
	"monster_charge",
	"critical_slash_boom",
	"psych_catch_sting",
	"push_roll_tension",
	"luck_burn_chime",
	"madness_onset",
	"madness_glitch",
	"wax_stamp_thud",
	"uv_lantern_hum",
	"map_unfold",
	"compass_click",
	"helicopter_distant",
	"boat_horn_fog",
	"glass_break",
	"chain_rattle",
	"book_slam",
	"codex_unlock",
]

var _setup_done := false
var _effects_attached := false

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

var _voice_player: AudioStreamPlayer
var _vo_gen := 0
var _vo_ducked := false
var _vo_headless_playing := false
var _current_vo_id := ""
var _voice_base_db := 0.0
var _voice_muted := false

var _heartbeat_player: AudioStreamPlayer
var _heartbeat_active := false
var _heartbeat_tween: Tween

var _madness_player: AudioStreamPlayer
var _madness_active := false
var _madness_tween: Tween
var _sanity_ratio := 1.0

var _music_base_db := 0.0
var _music_muted := false
var _warned_missing: Dictionary = {}
var _missing_vo_paths: Dictionary = {}
var _stream_cache: Dictionary = {}

# Audio-reactive telemetry state (headless-safe, frame-cached).
var _music_spectrum_effect: AudioEffectSpectrumAnalyzer
var _music_spectrum_instance: AudioEffectSpectrumAnalyzerInstance
var _voice_spectrum_effect: AudioEffectSpectrumAnalyzer
var _voice_spectrum_instance: AudioEffectSpectrumAnalyzerInstance

var _music_sample_frame := -1
var _music_last_usec := 0
var _music_bass := 0.0
var _music_mid := 0.0
var _music_high := 0.0
var _music_pulse := 0.0
var _music_bass_avg := 0.0

var _vo_sample_frame := -1
var _vo_last_usec := 0
var _vo_env_smooth := 0.0


func _exit_tree() -> void:
	shutdown()


func setup() -> void:
	for bus_name: StringName in [BUS_MUSIC, BUS_AMBIENCE, BUS_SFX, BUS_VOICE]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, BUS_MASTER)

	if not _setup_done:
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

		_madness_player = AudioStreamPlayer.new()
		_madness_player.name = "MadnessDronePlayer"
		_madness_player.bus = BUS_AMBIENCE
		_madness_player.volume_db = -80.0
		add_child(_madness_player)

		_voice_player = AudioStreamPlayer.new()
		_voice_player.name = "VoicePlayer"
		_voice_player.bus = BUS_VOICE
		_voice_player.volume_db = 0.0
		_voice_player.finished.connect(_on_voice_finished)
		add_child(_voice_player)

	if not _effects_attached:
		_attach_spectrum_analyzers()


func apply_volumes(music: int, ambience: int, sfx_vol: int, voice_vol: int = -1) -> void:
	if not _setup_done:
		setup()

	var m_clamped := clampi(music, 0, 100)
	_music_muted = m_clamped <= 0
	_music_base_db = -80.0 if _music_muted else linear_to_db(float(m_clamped) / 100.0)
	_apply_music_bus_volume()

	_set_bus_volume(BUS_AMBIENCE, ambience)
	_set_bus_volume(BUS_SFX, sfx_vol)
	if voice_vol >= 0:
		apply_voice_volume(voice_vol)


func apply_voice_volume(vol: int) -> void:
	if not _setup_done:
		setup()
	var clamped := clampi(vol, 0, 100)
	_voice_muted = clamped <= 0
	_voice_base_db = -80.0 if _voice_muted else linear_to_db(float(clamped) / 100.0)
	var idx := AudioServer.get_bus_index(BUS_VOICE)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, _voice_muted)
	AudioServer.set_bus_volume_db(idx, _voice_base_db)


func set_sanity_ratio(ratio_01: float) -> void:
	if not _setup_done:
		setup()
	_sanity_ratio = clampf(ratio_01, 0.0, 1.0)
	var low := _sanity_ratio < 0.35
	var intensity := 0.0
	if _sanity_ratio < 0.50:
		intensity = clampf((0.50 - _sanity_ratio) / 0.50, 0.0, 1.0)

	# Heartbeat kicks in cleanly below 0.35 SAN
	heartbeat(low)

	# Progressive madness drone layer fades in below 0.50 SAN
	if intensity > 0.01:
		var target_lin := clampf(intensity * 0.72, 0.05, 0.72)
		var stream := _load_stream("madness_drone", ["res://audio/music/madness_drone.ogg"])
		if stream == null:
			return
		_enable_loop(stream)
		_madness_active = true
		if _madness_tween and _madness_tween.is_valid():
			_madness_tween.kill()
		_madness_player.stream = stream
		if _is_headless_or_dummy():
			return
		var start_lin := clampf(db_to_linear(_madness_player.volume_db), 0.0, 1.0) if _madness_player.playing else 0.0
		if not _madness_player.playing:
			_madness_player.volume_db = -80.0
			_madness_player.play()
		_madness_tween = create_tween()
		_tween_player_gain(_madness_tween, _madness_player, start_lin, target_lin, 0.85)
	elif _madness_active:
		_madness_active = false
		if _madness_tween and _madness_tween.is_valid():
			_madness_tween.kill()
		if not _madness_player.playing:
			return
		var cur_lin := clampf(db_to_linear(_madness_player.volume_db), 0.0, 1.0)
		_madness_tween = create_tween()
		_tween_player_gain(_madness_tween, _madness_player, cur_lin, 0.0, 0.90)
		_madness_tween.chain().tween_callback(_madness_player.stop)


func get_sanity_ratio() -> float:
	return _sanity_ratio


func play_scene_bgm(case_id: String, mood: String = "calm", fallback_music: String = "", fade: float = 1.6) -> void:
	var cid := case_id.strip_edges().to_lower()
	var m := mood.strip_edges().to_lower()
	var chosen := fallback_music.strip_edges()

	match m:
		"boss", "mythos_boss":
			chosen = "boss_mythos"
		"combat", "danger":
			chosen = "danger"
		"evac", "escape", "chase":
			chosen = "evacuation_chase"
		"shop", "armory":
			chosen = "armory_noir"
		"deduction", "clue":
			chosen = "deduction_clockwork"
		"madness":
			chosen = "madness_drone"
		"ending_good":
			chosen = "ending_good"
		"ending_bad", "tragic":
			chosen = "tragedy_requiem"
		_:
			if chosen.is_empty():
				if cid == "reef_oath":
					chosen = "reef_oath_abyss" if m == "eerie" else "deep_sea_oath"
				elif cid == "black_goat_sanatorium":
					chosen = "carcosa_snow" if m in ["eerie", "tense"] else "yellow_sanatorium"
				elif cid == "thirteenth_bell":
					chosen = "bell_theme"
				elif cid == "bulltown_revolver":
					chosen = "western_theme"
				elif cid == "beneath_ground":
					chosen = "beneath_ground_theme"
				elif m == "eerie":
					chosen = "eerie"
				elif m == "tense":
					chosen = "investigation_tense"
				else:
					chosen = "investigation_calm"
	play_music(chosen, fade)


func play_combat_bgm(is_boss: bool = false, fade: float = 1.0) -> void:
	play_music("boss_mythos" if is_boss else "danger", fade)


func play_evac_bgm(fade: float = 1.0) -> void:
	play_music("evacuation_chase", fade)


func play_armory_bgm(fade: float = 1.2) -> void:
	play_music("armory_noir", fade)


func play_deduction_bgm(fade: float = 1.2) -> void:
	play_music("deduction_clockwork", fade)


func play_ending_bgm(is_good: bool, tragic: bool = false, fade: float = 1.4) -> void:
	if is_good:
		play_music("ending_good", fade)
	else:
		play_music("tragedy_requiem" if tragic else "ending_bad", fade)


func play_vo(id: String) -> bool:
	if not _setup_done:
		setup()

	var raw := id.strip_edges()
	if raw.is_empty():
		stop_vo()
		return false

	var candidates: Array[String] = []
	var clean_id := raw
	if raw.begins_with("res://"):
		candidates.append(raw)
		if not raw.ends_with(".ogg"):
			candidates.append(raw + ".ogg")
		clean_id = _normalize_vo_id(raw)
	else:
		clean_id = _normalize_vo_id(raw)
		if clean_id.is_empty():
			stop_vo()
			return false
		candidates.append("res://audio/vo/%s.ogg" % clean_id)
		if raw.ends_with(".ogg") and raw != clean_id + ".ogg":
			candidates.append("res://audio/vo/%s" % raw)

	var stream := _load_vo_stream(candidates)
	if stream == null:
		return false
	_disable_loop(stream)

	_vo_gen += 1
	_current_vo_id = clean_id
	_vo_ducked = true
	_update_music_duck()

	_voice_player.stop()
	_voice_player.stream = stream
	_voice_player.volume_db = 0.0
	_voice_player.pitch_scale = 1.0
	if _is_headless_or_dummy():
		_vo_headless_playing = true
	else:
		_voice_player.play()
	vo_started.emit(clean_id)
	return true


func stop_vo() -> void:
	var prev_id := _current_vo_id
	_vo_gen += 1
	_current_vo_id = ""
	_vo_headless_playing = false
	_vo_env_smooth = 0.0
	if _voice_player != null and is_instance_valid(_voice_player):
		if _voice_player.playing:
			_voice_player.stop()
		_voice_player.stream = null
	if _vo_ducked:
		_vo_ducked = false
		_update_music_duck()
	if not prev_id.is_empty():
		vo_finished.emit(prev_id)


func is_vo_playing() -> bool:
	if _is_headless_or_dummy():
		return _vo_headless_playing
	return _voice_player != null and is_instance_valid(_voice_player) and _voice_player.playing


func get_current_vo_id() -> String:
	return _current_vo_id


func get_vo_amplitude() -> float:
	if _is_headless_or_dummy():
		return 0.0
	if not _setup_done:
		return 0.0
	if not _effects_attached:
		_attach_spectrum_analyzers()

	var frame := Engine.get_process_frames()
	if frame == _vo_sample_frame:
		return _vo_env_smooth
	_vo_sample_frame = frame

	var now_usec := Time.get_ticks_usec()
	var dt := 0.016
	if _vo_last_usec > 0:
		dt = clampf(float(now_usec - _vo_last_usec) / 1000000.0, 0.001, 0.1)
	_vo_last_usec = now_usec

	var raw_amp := 0.0
	if is_vo_playing() and not _voice_muted:
		if _voice_spectrum_instance != null:
			var mag_vec := _voice_spectrum_instance.get_magnitude_for_frequency_range(
				120.0,
				3800.0,
				AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_MAX
			)
			var mag := maxf(mag_vec.x, mag_vec.y)
			raw_amp = _magnitude_to_energy(mag, _VO_SPECTRUM_MIN_DB)
		var bus_idx := AudioServer.get_bus_index(BUS_VOICE)
		if bus_idx != -1:
			var peak_db := maxf(
				AudioServer.get_bus_peak_volume_left_db(bus_idx, 0),
				AudioServer.get_bus_peak_volume_right_db(bus_idx, 0)
			)
			var peak_norm := clampf((_VO_SPECTRUM_MIN_DB + peak_db) / _VO_SPECTRUM_MIN_DB, 0.0, 1.0)
			raw_amp = maxf(raw_amp, peak_norm * 0.85)
		raw_amp = clampf(pow(raw_amp, 0.85), 0.0, 1.0)

	var rate := 22.2 if raw_amp > _vo_env_smooth else 11.1
	var alpha := 1.0 - exp(-dt * rate)
	_vo_env_smooth = lerpf(_vo_env_smooth, raw_amp, alpha)
	if _vo_env_smooth < 0.005 and raw_amp <= 0.0:
		_vo_env_smooth = 0.0
	return _vo_env_smooth


func get_music_energy() -> Dictionary:
	if _is_headless_or_dummy():
		return {"bass": 0.0, "mid": 0.0, "high": 0.0, "pulse": 0.0}
	if not _setup_done:
		return {"bass": 0.0, "mid": 0.0, "high": 0.0, "pulse": 0.0}
	if not _effects_attached:
		_attach_spectrum_analyzers()

	var frame := Engine.get_process_frames()
	if frame != _music_sample_frame:
		_music_sample_frame = frame
		var now_usec := Time.get_ticks_usec()
		var dt := 0.016
		if _music_last_usec > 0:
			dt = clampf(float(now_usec - _music_last_usec) / 1000000.0, 0.001, 0.1)
		_music_last_usec = now_usec

		var raw_bass := 0.0
		var raw_mid := 0.0
		var raw_high := 0.0
		if not _music_muted and _is_any_music_playing() and _music_spectrum_instance != null:
			var v_bass := _music_spectrum_instance.get_magnitude_for_frequency_range(
				20.0,
				180.0,
				AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_AVERAGE
			)
			var v_mid := _music_spectrum_instance.get_magnitude_for_frequency_range(
				180.0,
				2000.0,
				AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_AVERAGE
			)
			var v_high := _music_spectrum_instance.get_magnitude_for_frequency_range(
				2000.0,
				10000.0,
				AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_AVERAGE
			)
			raw_bass = _magnitude_to_energy(0.5 * (v_bass.x + v_bass.y), _SPECTRUM_MIN_DB)
			raw_mid = _magnitude_to_energy(0.5 * (v_mid.x + v_mid.y), _SPECTRUM_MIN_DB)
			raw_high = _magnitude_to_energy(0.5 * (v_high.x + v_high.y), _SPECTRUM_MIN_DB)

		var a_bass := 1.0 - exp(-dt * (16.0 if raw_bass > _music_bass else 7.5))
		var a_mid := 1.0 - exp(-dt * (14.0 if raw_mid > _music_mid else 7.0))
		var a_high := 1.0 - exp(-dt * (18.0 if raw_high > _music_high else 9.0))
		_music_bass = lerpf(_music_bass, raw_bass, a_bass)
		_music_mid = lerpf(_music_mid, raw_mid, a_mid)
		_music_high = lerpf(_music_high, raw_high, a_high)

		var a_avg := 1.0 - exp(-dt * 2.2)
		_music_bass_avg = lerpf(_music_bass_avg, raw_bass, a_avg)
		var onset := maxf(0.0, raw_bass - _music_bass_avg) * 2.6
		var raw_pulse := clampf(onset + _music_bass * 0.35 + _music_mid * 0.12, 0.0, 1.0)
		var a_pulse := 1.0 - exp(-dt * (22.0 if raw_pulse > _music_pulse else 6.0))
		_music_pulse = lerpf(_music_pulse, raw_pulse, a_pulse)

		if _music_bass < 0.003 and raw_bass <= 0.0:
			_music_bass = 0.0
		if _music_mid < 0.003 and raw_mid <= 0.0:
			_music_mid = 0.0
		if _music_high < 0.003 and raw_high <= 0.0:
			_music_high = 0.0
		if _music_pulse < 0.003 and raw_pulse <= 0.0:
			_music_pulse = 0.0

	return {
		"bass": _music_bass,
		"mid": _music_mid,
		"high": _music_high,
		"pulse": _music_pulse,
	}


func shutdown() -> void:
	for tw: Tween in [_music_tween, _ambience_tween, _duck_tween, _heartbeat_tween, _madness_tween]:
		if tw != null and tw.is_valid():
			tw.kill()
	_music_tween = null
	_ambience_tween = null
	_duck_tween = null
	_heartbeat_tween = null
	_madness_tween = null

	for mp: AudioStreamPlayer in _music_players:
		if is_instance_valid(mp):
			mp.stop()
			mp.stream = null
	for ap: AudioStreamPlayer in _ambience_players:
		if is_instance_valid(ap):
			ap.stop()
			ap.stream = null
	for sp: AudioStreamPlayer in _sfx_pool:
		if is_instance_valid(sp):
			sp.stop()
			sp.stream = null
	if _stinger_player != null and is_instance_valid(_stinger_player):
		_stinger_player.stop()
		_stinger_player.stream = null
	if _heartbeat_player != null and is_instance_valid(_heartbeat_player):
		_heartbeat_player.stop()
		_heartbeat_player.stream = null
	if _madness_player != null and is_instance_valid(_madness_player):
		_madness_player.stop()
		_madness_player.stream = null
	if _voice_player != null and is_instance_valid(_voice_player):
		_voice_player.stop()
		_voice_player.stream = null

	_detach_spectrum_analyzers()

	_current_music_id = ""
	_current_ambience_id = ""
	_current_vo_id = ""
	_vo_headless_playing = false
	_stinger_ducked = false
	_vo_ducked = false
	_heartbeat_active = false
	_madness_active = false
	_sanity_ratio = 1.0
	_music_bass = 0.0
	_music_mid = 0.0
	_music_high = 0.0
	_music_pulse = 0.0
	_music_bass_avg = 0.0
	_vo_env_smooth = 0.0
	_music_sample_frame = -1
	_vo_sample_frame = -1
	_music_last_usec = 0
	_vo_last_usec = 0

	_stream_cache.clear()
	_warned_missing.clear()
	_missing_vo_paths.clear()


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
	if _is_headless_or_dummy():
		return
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

	var stream := _load_ambience(clean_id)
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
	if _is_headless_or_dummy():
		return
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
	if not _is_headless_or_dummy():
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
	_update_music_duck()

	_stinger_player.stop()
	_stinger_player.stream = stream
	_stinger_player.volume_db = 0.0
	_stinger_player.pitch_scale = 1.0
	if not _is_headless_or_dummy():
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
		if _is_headless_or_dummy():
			return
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
		_update_music_duck()


func _on_voice_finished() -> void:
	var gen := _vo_gen
	if gen == _vo_gen:
		var finished_id := _current_vo_id
		_current_vo_id = ""
		_vo_ducked = false
		_update_music_duck()
		if not finished_id.is_empty():
			vo_finished.emit(finished_id)


func _effective_duck_db() -> float:
	if _stinger_ducked and _vo_ducked:
		return minf(DUCK_DB, VO_DUCK_DB) - 2.0
	if _stinger_ducked:
		return DUCK_DB
	if _vo_ducked:
		return VO_DUCK_DB
	return 0.0


func _update_music_duck() -> void:
	var idx := AudioServer.get_bus_index(BUS_MUSIC)
	if idx == -1 or _music_muted:
		return
	if _duck_tween and _duck_tween.is_valid():
		_duck_tween.kill()
	var duck_offset := _effective_duck_db()
	var target_db := _music_base_db + duck_offset
	var cur_db := AudioServer.get_bus_volume_db(idx)
	var ducking_down := target_db < cur_db
	var dur := 0.10 if ducking_down else 0.50
	if not is_inside_tree():
		AudioServer.set_bus_volume_db(idx, target_db)
		return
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
	var target_db := -80.0 if _music_muted else (_music_base_db + _effective_duck_db())
	AudioServer.set_bus_volume_db(idx, target_db)


func _set_bus_volume(bus_name: StringName, val: int) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped := clampi(val, 0, 100)
	var muted := clamped <= 0
	AudioServer.set_bus_mute(idx, muted)
	AudioServer.set_bus_volume_db(idx, -80.0 if muted else linear_to_db(float(clamped) / 100.0))


func _attach_spectrum_analyzers() -> void:
	if _effects_attached or _is_headless_or_dummy():
		return

	var m_idx := AudioServer.get_bus_index(BUS_MUSIC)
	if m_idx != -1:
		var m_fx := AudioEffectSpectrumAnalyzer.new()
		m_fx.buffer_length = 0.12
		m_fx.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_512
		AudioServer.add_bus_effect(m_idx, m_fx)
		var eff_pos := AudioServer.get_bus_effect_count(m_idx) - 1
		var inst := AudioServer.get_bus_effect_instance(m_idx, eff_pos)
		_music_spectrum_effect = m_fx
		_music_spectrum_instance = inst as AudioEffectSpectrumAnalyzerInstance

	var v_idx := AudioServer.get_bus_index(BUS_VOICE)
	if v_idx != -1:
		var v_fx := AudioEffectSpectrumAnalyzer.new()
		v_fx.buffer_length = 0.08
		v_fx.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_256
		AudioServer.add_bus_effect(v_idx, v_fx)
		var v_eff_pos := AudioServer.get_bus_effect_count(v_idx) - 1
		var v_inst := AudioServer.get_bus_effect_instance(v_idx, v_eff_pos)
		_voice_spectrum_effect = v_fx
		_voice_spectrum_instance = v_inst as AudioEffectSpectrumAnalyzerInstance

	_effects_attached = true


func _detach_spectrum_analyzers() -> void:
	_music_spectrum_instance = null
	_voice_spectrum_instance = null

	if _music_spectrum_effect != null:
		_remove_bus_effect_by_ref(BUS_MUSIC, _music_spectrum_effect)
		_music_spectrum_effect = null
	if _voice_spectrum_effect != null:
		_remove_bus_effect_by_ref(BUS_VOICE, _voice_spectrum_effect)
		_voice_spectrum_effect = null

	_effects_attached = false


func _remove_bus_effect_by_ref(bus_name: StringName, target: AudioEffect) -> void:
	var bus_idx := AudioServer.get_bus_index(bus_name)
	if bus_idx == -1 or target == null:
		return
	for i in range(AudioServer.get_bus_effect_count(bus_idx) - 1, -1, -1):
		if AudioServer.get_bus_effect(bus_idx, i) == target:
			AudioServer.remove_bus_effect(bus_idx, i)


func _is_headless_or_dummy() -> bool:
	return DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy"


func _is_any_music_playing() -> bool:
	for mp: AudioStreamPlayer in _music_players:
		if is_instance_valid(mp) and mp.playing:
			return true
	return false


func _magnitude_to_energy(mag: float, min_db: float) -> float:
	if mag <= 0.000001:
		return 0.0
	var db := linear_to_db(mag)
	return clampf((min_db + db) / min_db, 0.0, 1.0)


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
	elif s.begins_with("res://audio/ambience/"):
		s = s.substr("res://audio/ambience/".length())
	elif s.begins_with("res://audio/sfx/"):
		s = s.substr("res://audio/sfx/".length())
	elif s.begins_with("res://audio/"):
		s = s.substr("res://audio/".length())
	return s


func _normalize_vo_id(raw: String) -> String:
	var s := raw.strip_edges()
	if s.ends_with(".ogg"):
		s = s.substr(0, s.length() - 4)
	if s.begins_with("res://audio/vo/"):
		s = s.substr("res://audio/vo/".length())
	elif s.begins_with("res://audio/"):
		s = s.substr("res://audio/".length())
	elif s.begins_with("audio/vo/"):
		s = s.substr("audio/vo/".length())
	return s


func _load_ambience(id: String) -> AudioStream:
	return _load_stream(id, [
		"res://audio/ambience/%s.ogg" % id,
		"res://audio/sfx/%s.ogg" % id,
		"res://audio/%s.ogg" % id,
	])


func _load_sfx_or_ambience(id: String) -> AudioStream:
	return _load_stream(id, [
		"res://audio/sfx/%s.ogg" % id,
		"res://audio/ambience/%s.ogg" % id,
		"res://audio/%s.ogg" % id,
	])


func _load_vo_stream(candidate_paths: Array[String]) -> AudioStream:
	for path: String in candidate_paths:
		if _stream_cache.has(path):
			return _stream_cache[path] as AudioStream
		if _missing_vo_paths.has(path):
			continue
		if ResourceLoader.exists(path):
			var res := load(path)
			if res is AudioStream:
				_stream_cache[path] = res
				return res as AudioStream
		_missing_vo_paths[path] = true
	return null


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


func _disable_loop(stream: AudioStream) -> void:
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = false
	else:
		stream.set("loop", false)
