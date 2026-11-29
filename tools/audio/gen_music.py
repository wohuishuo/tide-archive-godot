"""Procedural music generator for Tide Archive (8 OGG tracks)."""

from __future__ import annotations

import math
from pathlib import Path

import numpy as np

from synth_lib import (
    SR,
    adsr_env,
    apply_sox_fx,
    biquad_df2t,
    biquad_sweep,
    bronze_bell_note,
    encode_mastered_ogg,
    fm_piano_note,
    fm_rhodes_note,
    glass_harmonic_note,
    make_rng,
    make_seamless_loop,
    midi_to_hz,
    noise_brown,
    noise_pink,
    noise_white,
    osc_saw,
    osc_sine,
    osc_tri,
    pan_stereo,
    place_event,
    stereo_widen,
    unison_pad,
)

ROOT = Path(r"C:\Users\艾莉\Documents\Codex\2026-11-28\tide-archive-godot-github-log-app")
OUT_DIR = ROOT / "audio" / "music"


def _sub_drone(midi_seq: list[tuple[float, float, float]], total_s: float) -> np.ndarray:
    n = int(round(total_s * SR))
    buf = np.zeros((2, n), dtype=np.float64)
    for start_s, dur_s, midi in midi_seq:
        ns = int(round(dur_s * SR))
        f0 = midi_to_hz(midi)
        t = np.arange(ns) / SR
        sig = 0.78 * osc_sine(f0, ns) + 0.22 * osc_tri(f0 * 2.0, ns)
        # Gentle slow breathing modulation
        sig *= 0.92 + 0.08 * np.sin(2.0 * np.pi * 0.17 * t)
        env = adsr_env(ns, attack_s=min(1.4, dur_s * 0.25), decay_s=0.3, sustain=0.88, release_s=min(1.6, dur_s * 0.3))
        place_event(buf, pan_stereo(sig * env, 0.0), start_s, gain=0.65)
    return buf


def _chord_pad_layer(
    chords: list[tuple[float, float, list[float]]],
    total_s: float,
    rng: np.random.Generator,
    wave: str = "saw",
    detune_cents: float = 12.0,
    attack_s: float = 1.4,
    release_s: float = 1.8,
) -> np.ndarray:
    n = int(round(total_s * SR))
    buf = np.zeros((2, n), dtype=np.float64)
    for start_s, dur_s, notes in chords:
        for i, m in enumerate(notes):
            pad = unison_pad(
                m,
                dur_s,
                rng,
                n_voices=4,
                detune_cents=detune_cents,
                wave=wave,
                attack_s=attack_s,
                release_s=release_s,
                lfo_hz=0.11 + 0.03 * i,
            )
            place_event(buf, pad, start_s, gain=0.35 / max(1, len(notes) ** 0.5))
    return buf


def _drum_thump(dur_s: float, f_start: float, f_end: float, rng: np.random.Generator, snap: float = 0.2) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    freq = f_end + (f_start - f_end) * np.exp(-t / 0.038)
    body = osc_sine(freq, n) * np.exp(-t / 0.14)
    if snap > 0:
        ns = min(n, int(0.05 * SR))
        sn = biquad_df2t(noise_pink(ns, rng), "bandpass", 900.0, q=1.2) * np.exp(-np.arange(ns) / (0.011 * SR))
        body[:ns] += snap * sn
    body *= np.minimum(1.0, t / 0.002)
    return pan_stereo(body, 0.0)


def _clock_tick(is_tock: bool, rng: np.random.Generator) -> np.ndarray:
    n = int(0.065 * SR)
    t = np.arange(n) / SR
    fc = 1650.0 if is_tock else 2350.0
    wood = np.sin(2.0 * np.pi * (820.0 if is_tock else 1080.0) * t) * np.exp(-t / 0.012)
    click = biquad_df2t(noise_white(n, rng), "bandpass", fc, q=3.2) * np.exp(-t / 0.006)
    sig = (0.45 * wood + 0.65 * click) * np.minimum(1.0, t / 0.001)
    return pan_stereo(sig, -0.18 if is_tock else 0.18)


def build_title(seed: int = 1001) -> tuple[np.ndarray, float]:
    """Haunting coastal archive piano + low strings drone (74s)."""
    rng = make_rng(seed)
    loop_s = 74.0
    xfade_s = 3.0
    total_s = loop_s + xfade_s
    n = int(round(total_s * SR))
    t = np.arange(n) / SR

    # D Dorian / D minor harmonic plan: A (0..36s) -> B (36..66s) -> A' tail (66..77s)
    sub = _sub_drone(
        [
            (0.0, 12.0, 38), (11.0, 12.0, 36), (22.0, 14.0, 34),
            (35.0, 10.0, 34), (44.0, 10.0, 31), (53.0, 11.0, 33),
            (63.0, 14.0, 38),
        ],
        total_s,
    )
    pads = _chord_pad_layer(
        [
            (0.0, 12.5, [50, 57, 60, 64]),   # Dm9
            (11.5, 12.5, [48, 55, 60, 62]),  # Csus2
            (23.0, 13.5, [46, 53, 57, 60]),  # Bbmaj7
            (35.5, 10.5, [46, 53, 58, 62]),  # Bbmaj9 (Section B)
            (45.0, 10.0, [43, 50, 55, 58]),  # Gm7
            (54.0, 10.5, [45, 52, 57, 60]),  # Am7
            (63.5, 13.5, [50, 57, 62, 65]),  # Dm
        ],
        total_s,
        rng,
        wave="saw",
        detune_cents=13.5,
    )
    # Slow coastal tide lowpass sweep on strings pad
    fc_sweep = 260.0 + 420.0 * (0.5 - 0.5 * np.cos(2.0 * np.pi * (t / 18.5)))
    fc_sweep[int(35 * SR) : int(62 * SR)] += 260.0
    pads = biquad_sweep(pads, "lowpass", fc_sweep, q=0.9)

    # Subtle coastal mist / distant surf noise bed
    surf = np.stack([noise_pink(n, rng), noise_pink(n, rng)], axis=0)
    surf_fc = 320.0 + 280.0 * (0.5 + 0.5 * np.sin(2.0 * np.pi * 0.08 * t))
    surf = biquad_sweep(surf, "bandpass", surf_fc, q=0.8) * 0.07

    # Haunting felt piano motif
    piano_buf = np.zeros((2, n), dtype=np.float64)
    motif_a = [
        (1.2, 62, 0.68, -0.15), (2.7, 65, 0.62, 0.12), (4.2, 69, 0.72, -0.05),
        (6.0, 76, 0.66, 0.18), (7.6, 72, 0.58, -0.1), (9.4, 69, 0.52, 0.05),
        (12.8, 60, 0.64, -0.12), (14.4, 67, 0.60, 0.15), (16.2, 74, 0.68, -0.08),
        (18.5, 72, 0.55, 0.1), (20.8, 67, 0.50, -0.12),
        (24.0, 65, 0.66, 0.08), (25.6, 69, 0.62, -0.14), (27.4, 72, 0.70, 0.12),
        (29.8, 69, 0.56, -0.06), (32.0, 64, 0.50, 0.04),
    ]
    motif_b = [
        (36.5, 70, 0.72, -0.15), (38.0, 74, 0.74, 0.15), (39.6, 77, 0.78, 0.0),
        (41.8, 76, 0.68, 0.2), (43.5, 72, 0.64, -0.18),
        (46.0, 67, 0.70, -0.12), (47.5, 70, 0.66, 0.14), (49.2, 74, 0.75, 0.0),
        (51.4, 72, 0.64, 0.18), (53.2, 69, 0.60, -0.1),
        (55.2, 64, 0.68, -0.14), (56.8, 69, 0.65, 0.12), (58.6, 72, 0.72, 0.05),
        (60.8, 67, 0.58, -0.08),
        (64.5, 62, 0.64, 0.0), (66.5, 69, 0.58, 0.1), (69.0, 65, 0.52, -0.1), (71.5, 64, 0.45, 0.05),
    ]
    for st, midi, vel, pan in motif_a + motif_b:
        note = fm_piano_note(midi, 4.2, rng, vel=vel, pan=pan, felt=True)
        place_event(piano_buf, note, st, gain=0.85)
        if st >= 36.0 and st < 63.0:
            # Soft octave shimmer in Section B
            hi = fm_piano_note(midi + 12, 3.0, rng, vel=vel * 0.42, pan=-pan, felt=True)
            place_event(piano_buf, hi, st + 0.02, gain=0.45)

    mix = 0.55 * sub + 0.90 * pads + 0.95 * piano_buf + surf
    mix = stereo_widen(mix, width=1.18)
    mix = apply_sox_fx(mix, ["reverb", "58", "48", "82", "100", "20", "-2", "gain", "-n", "-3"], "music_title")
    return make_seamless_loop(mix, loop_s, xfade_s), loop_s


def build_investigation_calm(seed: int = 1002) -> tuple[np.ndarray, float]:
    """Subtle moody investigative pulse + Rhodes/bell plucks (72s)."""
    rng = make_rng(seed)
    loop_s = 72.0
    xfade_s = 3.0
    total_s = loop_s + xfade_s
    n = int(round(total_s * SR))
    beat = 60.0 / 76.0  # ~0.789s

    # Subtle investigative bass pulse + soft vinyl/room air
    pulse_buf = np.zeros((2, n), dtype=np.float64)
    prog_a = [45, 45, 41, 41, 38, 38, 40, 40]  # Am - F - Dm - E (per 2-bar blocks)
    prog_b = [47, 40, 45, 43, 41, 38, 40, 45]  # Bm - E - Am - G - F - Dm - E - Am
    seq = prog_a + prog_b + prog_a[:4]
    step_s = beat * 2.0
    cur = 0.0
    idx = 0
    while cur < total_s - 0.5:
        root = seq[idx % len(seq)]
        # Soft muted pulse on 8th-feel
        for sub_i in range(4):
            st = cur + sub_i * (beat * 0.5)
            if st >= total_s - 0.2:
                break
            vel = 0.72 if sub_i == 0 else (0.42 if sub_i == 2 else 0.28)
            ns = int(0.42 * SR)
            f0 = midi_to_hz(root + (12 if sub_i == 2 else 0))
            p = osc_tri(f0, ns) * adsr_env(ns, 0.008, 0.14, 0.2, 0.2)
            p = biquad_df2t(p, "lowpass", 420.0, q=0.8)
            place_event(pulse_buf, pan_stereo(p, 0.0), st, gain=vel * 0.55)
        cur += step_s
        idx += 1

    # Rhodes & bell investigative plucks
    rhodes_buf = np.zeros((2, n), dtype=np.float64)
    chords_a = [
        [57, 60, 64, 67, 71],  # Am9
        [53, 57, 60, 64, 69],  # Fmaj7
        [50, 57, 60, 64, 65],  # Dm9
        [52, 57, 59, 64, 68],  # E7sus4->E
    ]
    chords_b = [
        [59, 62, 65, 69],      # Bm7b5
        [52, 56, 59, 64],      # E7
        [57, 60, 64, 67],      # Am7
        [55, 59, 62, 67],      # G6
    ]
    bar = beat * 4.0
    num_bars = int(total_s / bar)
    for b in range(num_bars):
        b_start = b * bar
        in_b = 8 <= b < 18
        pool = chords_b[(b - 8) % len(chords_b)] if in_b else chords_a[b % len(chords_a)]
        # Rhodes soft chord on beat 1
        for ni, m in enumerate(pool[:3]):
            rn = fm_rhodes_note(m, bar * 0.9, rng, vel=0.52 if not in_b else 0.62, pan=-0.2 + 0.2 * ni)
            place_event(rhodes_buf, rn, b_start + ni * 0.03, gain=0.48)
        # Bell / Rhodes inquisitive pluck pattern
        for k in range(4):
            if rng.random() < 0.78:
                m = pool[(k * 2 + b) % len(pool)] + (12 if (in_b and k % 2 == 1) else 0)
                st = b_start + k * beat + (0.5 * beat if k % 2 == 1 else 0.0)
                if st < total_s - 0.5:
                    ev = fm_rhodes_note(m, 1.8, rng, vel=0.56, pan=rng.uniform(-0.45, 0.45))
                    place_event(rhodes_buf, ev, st, gain=0.45)

    # Warm pad in Section B
    pad_b = _chord_pad_layer(
        [(24.0, 12.0, [59, 62, 65]), (36.0, 12.0, [57, 60, 64]), (48.0, 12.0, [53, 57, 60]), (60.0, 14.0, [52, 57, 60])],
        total_s,
        rng,
        wave="tri",
        detune_cents=9.0,
        attack_s=2.0,
    )
    pad_b = biquad_sweep(pad_b, "lowpass", 650.0, q=0.7)

    room = np.stack([noise_pink(n, rng), noise_pink(n, rng)], axis=0)
    room = biquad_sweep(room, "bandpass", 520.0, q=0.6) * 0.025

    mix = 0.72 * pulse_buf + 0.95 * rhodes_buf + 0.65 * pad_b + room
    mix = stereo_widen(mix, width=1.15)
    mix = apply_sox_fx(mix, ["reverb", "44", "52", "75", "100", "18", "-3", "gain", "-n", "-3"], "music_inv_calm")
    return make_seamless_loop(mix, loop_s, xfade_s), loop_s


def build_investigation_tense(seed: int = 1003) -> tuple[np.ndarray, float]:
    """Clock-like ticking pulse + dark cello/pad tension (74s)."""
    rng = make_rng(seed)
    loop_s = 74.0
    xfade_s = 3.0
    total_s = loop_s + xfade_s
    n = int(round(total_s * SR))
    t = np.arange(n) / SR
    beat = 60.0 / 88.0  # ~0.6818s

    # Clockwork tick-tock
    clock_buf = np.zeros((2, n), dtype=np.float64)
    tick_ev = _clock_tick(False, rng)
    tock_ev = _clock_tick(True, rng)
    step = 0
    cur = 0.0
    while cur < total_s - 0.2:
        in_b = 34.0 <= cur < 62.0
        place_event(clock_buf, tock_ev if step % 2 else tick_ev, cur, gain=0.62 if in_b else 0.52)
        if in_b and step % 2 == 1:
            # Double-time subtle escapement ghost tick in Section B
            place_event(clock_buf, tick_ev, cur + beat * 0.25, gain=0.25)
        cur += beat * 0.5
        step += 1

    # Dark cello / tense low strings
    sub = _sub_drone(
        [(0.0, 18.0, 36), (17.0, 18.0, 32), (34.0, 14.0, 35), (47.0, 14.0, 31), (60.0, 17.0, 36)],
        total_s,
    )
    cello = _chord_pad_layer(
        [
            (0.0, 18.0, [48, 55, 63]),    # Cm
            (17.0, 17.5, [44, 51, 60]),   # Ab/C
            (33.5, 14.5, [47, 54, 62]),   # B dim / chromatic tension (B section)
            (47.0, 14.0, [43, 50, 59, 65]),  # G7b9
            (60.0, 17.0, [48, 55, 63]),   # Cm
        ],
        total_s,
        rng,
        wave="saw",
        detune_cents=15.0,
        attack_s=1.2,
    )
    fc = 240.0 + 780.0 * (0.5 - 0.5 * np.cos(2.0 * np.pi * t / 16.0))
    fc[int(34 * SR) : int(62 * SR)] += 450.0
    cello = biquad_sweep(cello, "lowpass", fc, q=1.15)

    # Low piano / pizzicato stabs on beats in Section B
    stab_buf = np.zeros((2, n), dtype=np.float64)
    stabs = [(34.0, 48), (36.8, 49), (39.5, 51), (42.2, 47), (47.0, 43), (50.0, 50), (53.0, 56), (56.0, 55)]
    for st, m in stabs:
        place_event(stab_buf, fm_piano_note(m, 2.2, rng, vel=0.78, pan=rng.uniform(-0.25, 0.25), felt=False), st, gain=0.7)

    mix = 0.65 * clock_buf + 0.55 * sub + 0.95 * cello + 0.60 * stab_buf
    mix = stereo_widen(mix, width=1.2)
    mix = apply_sox_fx(mix, ["reverb", "38", "45", "72", "100", "15", "-3", "gain", "-n", "-3"], "music_inv_tense")
    return make_seamless_loop(mix, loop_s, xfade_s), loop_s


def build_danger(seed: int = 1004) -> tuple[np.ndarray, float]:
    """Urgent low percussion + dissonant brass/string swells (72s)."""
    rng = make_rng(seed)
    loop_s = 72.0
    xfade_s = 3.0
    total_s = loop_s + xfade_s
    n = int(round(total_s * SR))
    t = np.arange(n) / SR
    beat = 60.0 / 112.0  # ~0.5357s

    # Urgent low percussion
    perc_buf = np.zeros((2, n), dtype=np.float64)
    heavy_hit = _drum_thump(0.45, 115.0, 40.0, rng, snap=0.35)
    soft_hit = _drum_thump(0.28, 95.0, 48.0, rng, snap=0.18)
    rim = biquad_df2t(noise_white(int(0.05 * SR), rng), "bandpass", 1450.0, q=2.8) * np.exp(-np.arange(int(0.05 * SR)) / (0.008 * SR))
    rim_st = pan_stereo(rim, 0.28)

    # 4-beat urgent pattern
    b_idx = 0
    cur = 0.0
    while cur < total_s - 0.3:
        in_b = 34.0 <= cur < 62.0
        pos = b_idx % 8
        if pos in (0, 3, 6):
            place_event(perc_buf, heavy_hit, cur, gain=0.88 if in_b else 0.74)
        elif pos in (2, 4, 7):
            place_event(perc_buf, soft_hit, cur, gain=0.52)
        if in_b and pos in (1, 5):
            place_event(perc_buf, rim_st, cur, gain=0.45)
        if pos == 0:
            place_event(perc_buf, rim_st, cur + beat * 0.5, gain=0.28)
        cur += beat * 0.5
        b_idx += 1

    # Dissonant brass/string swells (E Phrygian: E-F-Bb-B)
    brass = _chord_pad_layer(
        [
            (0.0, 17.0, [40, 47, 52, 53]),     # E + F cluster
            (16.5, 17.5, [41, 46, 52, 58]),    # F + Bb tritone cluster
            (33.5, 14.5, [40, 46, 53, 59]),    # Climactic Section B dissonance
            (47.0, 15.0, [43, 49, 55, 61]),    # Diminished surge
            (61.5, 13.5, [40, 47, 52, 55]),    # Resolve back to Em
        ],
        total_s,
        rng,
        wave="saw",
        detune_cents=17.0,
        attack_s=1.1,
        release_s=1.5,
    )
    # Swelling resonant filter
    fc = 200.0 + 1350.0 * (0.5 - 0.5 * np.cos(2.0 * np.pi * t / 8.5)) ** 1.4
    fc[int(34 * SR) : int(61 * SR)] += 500.0
    brass = biquad_sweep(brass, "lowpass", fc, q=1.35)

    sub = _sub_drone([(0.0, 34.0, 40), (34.0, 28.0, 41), (61.0, 14.0, 40)], total_s)

    mix = 0.78 * perc_buf + 0.90 * brass + 0.50 * sub
    mix = stereo_widen(mix, width=1.22)
    mix = apply_sox_fx(mix, ["reverb", "42", "45", "78", "100", "16", "-3", "gain", "-n", "-3"], "music_danger")
    return make_seamless_loop(mix, loop_s, xfade_s), loop_s


def build_eerie(seed: int = 1005) -> tuple[np.ndarray, float]:
    """Spectral glass/bowed harmonic drones + deep sub (76s)."""
    rng = make_rng(seed)
    loop_s = 76.0
    xfade_s = 3.0
    total_s = loop_s + xfade_s
    n = int(round(total_s * SR))
    t = np.arange(n) / SR

    # Deep sub-bass binaural beating drone (F#1 ~ 46.25 Hz)
    f_sub = midi_to_hz(30)  # F#1 = 46.25 Hz
    sub_l = 0.7 * osc_sine(f_sub, n) + 0.25 * osc_tri(f_sub * 2.0, n)
    sub_r = 0.7 * osc_sine(f_sub + 0.28, n) + 0.25 * osc_tri((f_sub + 0.14) * 2.0, n)
    sub = np.stack([sub_l, sub_r], axis=0) * (0.85 + 0.15 * np.sin(2.0 * np.pi * 0.06 * t))

    # Spectral bowed glass harmonics
    glass_buf = np.zeros((2, n), dtype=np.float64)
    # Section A: sparse F# minor spectral tones; Section B (38..66s): denser high cluster swells
    events = [
        (1.0, 8.5, 66, 0.55, -0.45), (5.5, 9.0, 73, 0.50, 0.40),
        (11.0, 10.0, 76, 0.48, -0.25), (18.5, 9.5, 72, 0.44, 0.55),  # tritone C5
        (25.0, 11.0, 69, 0.52, -0.50), (31.0, 8.0, 66, 0.45, 0.20),
        # Section B
        (38.0, 11.0, 78, 0.62, -0.6), (39.5, 10.5, 79, 0.58, 0.6),   # G5 + F#5 eerie beating
        (45.0, 10.0, 84, 0.55, -0.35), (49.0, 11.0, 81, 0.52, 0.45),
        (55.0, 11.0, 76, 0.56, -0.5), (58.0, 10.0, 72, 0.50, 0.35),
        (65.0, 12.0, 66, 0.48, 0.0),
    ]
    for st, dur, m, vel, pan in events:
        place_event(glass_buf, glass_harmonic_note(m, dur, rng, vel=vel, pan=pan), st, gain=0.75)

    # Whispering spectral wind resonances
    whisp = np.stack([noise_pink(n, rng), noise_pink(n, rng)], axis=0)
    fc_w = 550.0 + 850.0 * (0.5 + 0.5 * np.sin(2.0 * np.pi * 0.055 * t))
    whisp = biquad_sweep(whisp, "bandpass", fc_w, q=3.8) * 0.14

    mix = 0.62 * sub + 0.95 * glass_buf + whisp
    mix = stereo_widen(mix, width=1.32, haas_ms=4.0)
    mix = apply_sox_fx(mix, ["reverb", "72", "55", "90", "100", "25", "-2", "gain", "-n", "-3"], "music_eerie")
    return make_seamless_loop(mix, loop_s, xfade_s), loop_s


def build_bell_theme(seed: int = 1006) -> tuple[np.ndarray, float]:
    """Flagship case theme: solemn distant bronze toll motif + eerie mist pads (76s)."""
    rng = make_rng(seed)
    loop_s = 76.0
    xfade_s = 3.0
    total_s = loop_s + xfade_s
    n = int(round(total_s * SR))
    t = np.arange(n) / SR

    # C# minor / Dorian mountain mist pads
    sub = _sub_drone(
        [(0.0, 20.0, 37), (19.0, 19.0, 32), (37.0, 15.0, 33), (51.0, 13.0, 32), (63.0, 16.0, 37)],
        total_s,
    )
    mist_pad = _chord_pad_layer(
        [
            (0.0, 19.0, [49, 56, 61, 64]),   # C#m
            (18.0, 19.5, [44, 51, 56, 63]),  # G#m7
            (36.5, 14.5, [45, 52, 57, 61]),  # Amaj7 (Section B)
            (50.0, 13.5, [42, 49, 54, 60]),  # F#m / C dim shimmer
            (62.5, 16.5, [49, 56, 61, 64]),  # C#m
        ],
        total_s,
        rng,
        wave="saw",
        detune_cents=14.0,
        attack_s=2.0,
        release_s=2.2,
    )
    fc = 220.0 + 520.0 * (0.5 - 0.5 * np.cos(2.0 * np.pi * t / 19.0))
    fc[int(36 * SR) : int(62 * SR)] += 320.0
    mist_pad = biquad_sweep(mist_pad, "lowpass", fc, q=1.0)

    # Cold mountain mist bed
    wind = np.stack([noise_brown(n, rng), noise_brown(n, rng)], axis=0)
    wind = biquad_sweep(wind, "bandpass", 340.0 + 180.0 * np.sin(2.0 * np.pi * 0.07 * t), q=1.1) * 0.08

    # Signature distant bronze bell toll motif (C# - G# - A - G# -> Section B octave toll + piano)
    bell_buf = np.zeros((2, n), dtype=np.float64)
    bell_hits = [
        (1.5, 49, 0.85, -0.22),   # C#3
        (9.5, 56, 0.72, 0.25),    # G#3
        (18.5, 57, 0.78, -0.18),  # A3
        (27.0, 56, 0.70, 0.20),   # G#3
        # Section B deeper octave toll + high chime
        (37.5, 45, 0.90, 0.0),    # A2 deep toll
        (46.0, 61, 0.62, -0.35),  # C#4
        (52.0, 44, 0.88, 0.12),   # G#2 deep toll
        (64.5, 49, 0.80, -0.15),  # C#3 final toll
    ]
    for st, m, vel, pan in bell_hits:
        place_event(bell_buf, bronze_bell_note(m, 9.5, rng, vel=vel, pan=pan, distant=True), st, gain=0.78)

    # Muted piano counter-melody in Section B
    piano_buf = np.zeros((2, n), dtype=np.float64)
    p_notes = [
        (38.5, 64, 0.58, 0.22), (40.5, 68, 0.62, -0.15), (42.8, 73, 0.66, 0.1),
        (45.0, 71, 0.55, -0.2), (48.0, 69, 0.60, 0.15),
        (53.0, 66, 0.62, -0.18), (55.2, 68, 0.58, 0.18), (57.8, 73, 0.64, 0.0), (60.5, 68, 0.52, -0.1),
    ]
    for st, m, vel, pan in p_notes:
        place_event(piano_buf, fm_piano_note(m, 3.8, rng, vel=vel, pan=pan, felt=True), st, gain=0.65)

    mix = 0.52 * sub + 0.88 * mist_pad + wind + 0.92 * bell_buf + 0.62 * piano_buf
    mix = stereo_widen(mix, width=1.24)
    mix = apply_sox_fx(mix, ["reverb", "68", "50", "88", "100", "22", "-2", "gain", "-n", "-3"], "music_bell_theme")
    return make_seamless_loop(mix, loop_s, xfade_s), loop_s


def build_ending_good(seed: int = 1007) -> tuple[np.ndarray, float]:
    """Bittersweet dawn resolution (24s, loopable)."""
    rng = make_rng(seed)
    loop_s = 24.0
    xfade_s = 2.5
    total_s = loop_s + xfade_s
    n = int(round(total_s * SR))

    pad = _chord_pad_layer(
        [
            (0.0, 6.5, [53, 60, 64, 69]),   # Fmaj7
            (6.0, 6.5, [50, 57, 60, 64]),   # Dm9
            (12.0, 6.5, [46, 53, 58, 62]),  # Bbmaj7
            (18.0, 8.5, [48, 55, 60, 64]),  # C6
        ],
        total_s,
        rng,
        wave="tri",
        detune_cents=9.0,
        attack_s=1.2,
    )
    pad = biquad_sweep(pad, "lowpass", 1450.0, q=0.7)

    piano = np.zeros((2, n), dtype=np.float64)
    notes = [
        (0.5, 65, 0.65, -0.1), (1.8, 69, 0.62, 0.1), (3.2, 72, 0.68, 0.0), (4.8, 76, 0.60, 0.18),
        (6.8, 74, 0.64, -0.12), (8.4, 72, 0.58, 0.08), (10.2, 69, 0.54, -0.05),
        (12.6, 70, 0.62, -0.15), (14.2, 74, 0.66, 0.12), (16.0, 77, 0.64, 0.0),
        (18.5, 76, 0.62, 0.15), (20.2, 72, 0.56, -0.1), (22.0, 69, 0.50, 0.05),
    ]
    for st, m, vel, pan in notes:
        place_event(piano, fm_piano_note(m, 3.6, rng, vel=vel, pan=pan, felt=True), st, gain=0.82)

    sub = _sub_drone([(0.0, 12.0, 41), (12.0, 14.5, 36)], total_s)
    mix = 0.45 * sub + 0.85 * pad + 0.90 * piano
    mix = stereo_widen(mix, width=1.18)
    mix = apply_sox_fx(mix, ["reverb", "54", "55", "80", "100", "20", "-2", "gain", "-n", "-3"], "music_end_good")
    return make_seamless_loop(mix, loop_s, xfade_s), loop_s


def build_ending_bad(seed: int = 1008) -> tuple[np.ndarray, float]:
    """Bleak tragic resonance (24s, loopable)."""
    rng = make_rng(seed)
    loop_s = 24.0
    xfade_s = 2.5
    total_s = loop_s + xfade_s
    n = int(round(total_s * SR))

    sub = _sub_drone([(0.0, 13.0, 35), (12.0, 14.5, 31)], total_s)  # B1 -> G1
    pad = _chord_pad_layer(
        [
            (0.0, 7.0, [47, 54, 59, 62]),   # Bm
            (6.5, 6.5, [43, 50, 55, 62]),   # G/B
            (12.5, 6.5, [40, 47, 52, 59]),  # Em
            (18.5, 8.0, [42, 47, 54, 58]),  # F#7/Bm bleak
        ],
        total_s,
        rng,
        wave="saw",
        detune_cents=14.0,
        attack_s=1.5,
    )
    pad = biquad_sweep(pad, "lowpass", 480.0, q=0.95)

    piano_bell = np.zeros((2, n), dtype=np.float64)
    for st, m, vel, pan in [(0.8, 47, 0.72, -0.1), (6.8, 50, 0.65, 0.12), (12.8, 52, 0.68, -0.15), (18.8, 46, 0.60, 0.1)]:
        place_event(piano_bell, fm_piano_note(m, 5.5, rng, vel=vel, pan=pan, felt=True), st, gain=0.80)
    place_event(piano_bell, bronze_bell_note(47, 8.5, rng, vel=0.55, pan=0.0, distant=True), 1.0, gain=0.45)

    mix = 0.58 * sub + 0.90 * pad + 0.80 * piano_bell
    mix = stereo_widen(mix, width=1.2)
    mix = apply_sox_fx(mix, ["reverb", "66", "48", "86", "100", "22", "-2", "gain", "-n", "-3"], "music_end_bad")
    return make_seamless_loop(mix, loop_s, xfade_s), loop_s


TRACKS = [
    ("title", build_title, 1001),
    ("investigation_calm", build_investigation_calm, 1002),
    ("investigation_tense", build_investigation_tense, 1003),
    ("danger", build_danger, 1004),
    ("eerie", build_eerie, 1005),
    ("bell_theme", build_bell_theme, 1006),
    ("ending_good", build_ending_good, 1007),
    ("ending_bad", build_ending_bad, 1008),
]


def generate_all() -> dict[str, dict[str, float]]:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    results: dict[str, dict[str, float]] = {}
    for name, fn, seed in TRACKS:
        print(f"[music] synthesizing {name}...")
        audio, _ = fn(seed)
        out_path = OUT_DIR / f"{name}.ogg"
        stats = encode_mastered_ogg(
            audio,
            out_path,
            target_lufs=-20.0,
            tag=f"music_{name}",
            channels=2,
            peak_ceiling_db=-1.6,
            vorbis_q=4.0,
            is_short_sfx=False,
        )
        results[name] = stats
        print(
            f"  -> {out_path.name}: dur={stats['duration']:.2f}s size={stats['size_kb']:.1f}KB "
            f"LUFS={stats['lufs']:.2f} peak={stats['max_db']:.2f}dBFS"
        )
    return results


if __name__ == "__main__":
    generate_all()
