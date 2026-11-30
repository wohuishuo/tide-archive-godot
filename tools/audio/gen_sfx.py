"""Procedural SFX generator for Tide Archive (29 OGG effects in audio/sfx/)."""

from __future__ import annotations

import argparse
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
)

ROOT = Path(r"C:\Users\艾莉\Documents\Codex\2026-11-28\tide-archive-godot-github-log-app")
OUT_DIR = ROOT / "audio" / "sfx"


def _wood_tap(dur_s: float, f0: float, rng: np.random.Generator, brightness: float = 1200.0) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    body = (
        0.7 * np.sin(2.0 * np.pi * f0 * t) * np.exp(-t / 0.014)
        + 0.3 * np.sin(2.0 * np.pi * (f0 * 2.42) * t) * np.exp(-t / 0.007)
    )
    snap = biquad_df2t(noise_pink(n, rng), "bandpass", brightness, q=1.8) * np.exp(-t / 0.006)
    return (body + 0.55 * snap) * np.minimum(1.0, t / 0.001)


def sfx_ui_hover(seed: int = 3001) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    n = int(round(0.055 * SR))
    t = np.arange(n) / SR
    brush = biquad_df2t(noise_pink(n, rng), "bandpass", 1350.0, q=1.4) * np.exp(-t / 0.014)
    tap = _wood_tap(0.055, 310.0, rng, 950.0) * 0.35
    sig = (0.75 * brush + tap) * np.minimum(1.0, t / 0.003)
    return sig, 1, True


def sfx_ui_click(seed: int = 3002) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    n = int(round(0.085 * SR))
    t = np.arange(n) / SR
    # Bakelite/brass tactile click + wood resonance
    wood = _wood_tap(0.085, 420.0, rng, 1750.0)
    tick = biquad_df2t(noise_white(n, rng), "bandpass", 3100.0, q=2.5) * np.exp(-t / 0.004)
    sig = (0.8 * wood + 0.4 * tick) * np.minimum(1.0, t / 0.0008)
    return sig, 1, True


def sfx_ui_open(seed: int = 3003) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.28
    n = int(dur * SR)
    t = np.arange(n) / SR
    # Soft folio slide + muted rising glass/Rhodes interval
    slide = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(650.0, 2100.0, n), q=1.5)
    slide *= adsr_env(n, 0.015, 0.06, 0.25, 0.14) * 0.45
    buf = pan_stereo(slide, 0.0)
    place_event(buf, fm_rhodes_note(69, 0.22, rng, vel=0.55, pan=-0.12), 0.01, gain=0.6)
    place_event(buf, fm_rhodes_note(76, 0.24, rng, vel=0.60, pan=0.14), 0.065, gain=0.65)
    buf = apply_sox_fx(buf, ["reverb", "30", "50", "65", "100", "15", "-3"], "sfx_ui_open")
    return buf, 2, True


def sfx_ui_close(seed: int = 3004) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.24
    n = int(dur * SR)
    slide = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(1800.0, 480.0, n), q=1.5)
    slide *= adsr_env(n, 0.01, 0.06, 0.2, 0.12) * 0.48
    buf = pan_stereo(slide, 0.0)
    place_event(buf, fm_rhodes_note(72, 0.18, rng, vel=0.48, pan=0.1), 0.0, gain=0.5)
    place_event(buf, pan_stereo(_wood_tap(0.12, 220.0, rng, 650.0), -0.05), 0.075, gain=0.7)
    buf = apply_sox_fx(buf, ["reverb", "26", "50", "60", "100", "12", "-3"], "sfx_ui_close")
    return buf, 2, True


def sfx_page_turn(seed: int = 3005) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.34
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    # Two-phase paper friction rustle
    p1 = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(900.0, 2900.0, n), q=1.4)
    env1 = np.exp(-((t - 0.08) / 0.045) ** 2)
    p2 = biquad_sweep(noise_white(n, rng), "bandpass", np.linspace(2400.0, 1100.0, n), q=1.6)
    env2 = np.exp(-((t - 0.19) / 0.055) ** 2)
    snap = _wood_tap(0.05, 520.0, rng, 2100.0)
    sig = 0.65 * p1 * env1 + 0.50 * p2 * env2
    sig[: len(snap)] += 0.18 * snap
    sig *= np.minimum(1.0, t / 0.008)
    return sig, 1, True


def sfx_type_tick(seed: int = 3006) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    n = int(round(0.045 * SR))
    t = np.arange(n) / SR
    mech = biquad_df2t(noise_white(n, rng), "bandpass", 2600.0, q=2.6) * np.exp(-t / 0.0035)
    bar = np.sin(2.0 * np.pi * 1120.0 * t) * np.exp(-t / 0.006)
    sig = (0.75 * mech + 0.35 * bar) * np.minimum(1.0, t / 0.0005)
    return sig, 1, True


def sfx_dice_rattle(seed: int = 3007) -> tuple[np.ndarray, int, bool]:
    """Bone/ceramic dice clatter in wooden/leather tray."""
    rng = make_rng(seed)
    dur = 0.72
    n = int(dur * SR)
    buf = np.zeros((2, n), dtype=np.float64)
    # 11 randomized bounces decelerating into final settle
    times = [0.01, 0.055, 0.095, 0.14, 0.19, 0.245, 0.31, 0.38, 0.46, 0.55, 0.61]
    for i, st in enumerate(times):
        pan = float(rng.uniform(-0.55, 0.55))
        amp = 0.9 * (0.86 ** i) * float(rng.uniform(0.75, 1.15))
        dn = int(0.065 * SR)
        t = np.arange(dn) / SR
        f1 = float(rng.uniform(980.0, 1850.0))
        f2 = f1 * float(rng.uniform(1.62, 1.94))
        ceramic = (
            0.65 * np.sin(2.0 * np.pi * f1 * t) * np.exp(-t / 0.009)
            + 0.45 * np.sin(2.0 * np.pi * f2 * t) * np.exp(-t / 0.005)
        )
        wood = biquad_df2t(noise_white(dn, rng), "bandpass", float(rng.uniform(1200, 2600)), q=2.4) * np.exp(-t / 0.004)
        ev = pan_stereo((0.7 * ceramic + 0.55 * wood) * np.minimum(1.0, t / 0.0007), pan)
        place_event(buf, ev, st, gain=amp)
    buf = apply_sox_fx(buf, ["reverb", "24", "55", "60", "100", "12", "-3"], "sfx_dice")
    return buf, 2, False


def sfx_roll_success(seed: int = 3008) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.85
    buf = np.zeros((2, int(dur * SR)), dtype=np.float64)
    place_event(buf, fm_rhodes_note(62, 0.65, rng, vel=0.72, pan=-0.2), 0.0, gain=0.75)
    place_event(buf, fm_rhodes_note(69, 0.72, rng, vel=0.78, pan=0.2), 0.09, gain=0.80)
    place_event(buf, bronze_bell_note(74, 0.75, rng, vel=0.52, pan=0.0, distant=False), 0.16, gain=0.50)
    buf = apply_sox_fx(buf, ["reverb", "40", "52", "75", "100", "18", "-3"], "sfx_roll_ok")
    return buf, 2, False


def sfx_roll_critical(seed: int = 3009) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.30
    buf = np.zeros((2, int(dur * SR)), dtype=np.float64)
    for st, m, pan in [(0.0, 62, -0.3), (0.07, 69, 0.25), (0.14, 74, -0.15), (0.21, 81, 0.2)]:
        place_event(buf, bronze_bell_note(m, 1.05, rng, vel=0.72, pan=pan, distant=False), st, gain=0.58)
        place_event(buf, fm_piano_note(m - 12, 1.0, rng, vel=0.65, pan=-pan, felt=False), st, gain=0.45)
    # Warm sub anchor
    n_sub = int(0.9 * SR)
    sub = osc_sine(midi_to_hz(38), n_sub) * adsr_env(n_sub, 0.02, 0.3, 0.3, 0.4)
    place_event(buf, pan_stereo(sub, 0.0), 0.0, gain=0.55)
    buf = stereo_widen(buf, 1.2)
    buf = apply_sox_fx(buf, ["reverb", "55", "50", "85", "100", "22", "-2"], "sfx_roll_crit")
    return buf, 2, False


def sfx_roll_fail(seed: int = 3010) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.72
    buf = np.zeros((2, int(dur * SR)), dtype=np.float64)
    place_event(buf, fm_piano_note(52, 0.55, rng, vel=0.72, pan=-0.15, felt=True), 0.0, gain=0.75)
    place_event(buf, fm_piano_note(48, 0.60, rng, vel=0.68, pan=0.15, felt=True), 0.13, gain=0.80)
    place_event(buf, pan_stereo(_wood_tap(0.18, 145.0, rng, 520.0), 0.0), 0.13, gain=0.55)
    buf = apply_sox_fx(buf, ["reverb", "42", "45", "72", "100", "16", "-3"], "sfx_roll_fail")
    return buf, 2, False


def sfx_roll_fumble(seed: int = 3011) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.20
    n = int(dur * SR)
    t = np.arange(n) / SR
    buf = np.zeros((2, n), dtype=np.float64)
    # Dissonant minor-second bronze clank + pitch-dropping sub groan
    place_event(buf, bronze_bell_note(49, 1.1, rng, vel=0.78, pan=-0.25, distant=False), 0.0, gain=0.62)
    place_event(buf, bronze_bell_note(50, 1.1, rng, vel=0.72, pan=0.25, distant=False), 0.04, gain=0.58)
    freq_drop = 92.0 * np.exp(-t / 0.55) + 34.0
    groan = biquad_sweep(osc_saw(freq_drop, n), "lowpass", np.linspace(650.0, 140.0, n), q=1.5)
    groan *= adsr_env(n, 0.02, 0.35, 0.4, 0.45)
    place_event(buf, pan_stereo(groan, 0.0), 0.0, gain=0.65)
    buf = apply_sox_fx(buf, ["reverb", "58", "45", "85", "100", "22", "-2"], "sfx_roll_fumble")
    return buf, 2, False


def sfx_push_roll(seed: int = 3012) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.60
    n = int(dur * SR)
    t = np.arange(n) / SR
    # Tense rising bow/breath swell + mechanical latch click
    breath = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(380.0, 1850.0, n), q=2.6)
    breath *= adsr_env(n, 0.25, 0.1, 0.5, 0.15)
    saw = biquad_sweep(osc_saw(np.linspace(110.0, 165.0, n), n), "lowpass", np.linspace(260.0, 1100.0, n), q=1.3)
    saw *= adsr_env(n, 0.18, 0.1, 0.5, 0.18)
    buf = pan_stereo(0.55 * breath + 0.65 * saw, 0.0)
    place_event(buf, pan_stereo(_wood_tap(0.06, 540.0, rng, 2000.0), -0.15), 0.02, gain=0.6)
    place_event(buf, pan_stereo(_wood_tap(0.07, 680.0, rng, 2400.0), 0.15), 0.28, gain=0.75)
    buf = apply_sox_fx(buf, ["reverb", "35", "50", "70", "100", "15", "-3"], "sfx_push")
    return buf, 2, False


def sfx_luck_spend(seed: int = 3013) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.68
    buf = np.zeros((2, int(dur * SR)), dtype=np.float64)
    # Pocket-watch / golden coin chime cascade
    for i, (st, m, pan) in enumerate([(0.0, 74, -0.3), (0.06, 78, 0.25), (0.12, 81, -0.15), (0.19, 86, 0.3)]):
        place_event(buf, fm_rhodes_note(m, 0.45, rng, vel=0.65, pan=pan), st, gain=0.55)
        place_event(buf, glass_harmonic_note(m + 12, 0.40, rng, vel=0.45, pan=-pan), st + 0.01, gain=0.40)
    buf = apply_sox_fx(buf, ["reverb", "46", "58", "80", "100", "20", "-3"], "sfx_luck")
    return buf, 2, False


def sfx_hurt(seed: int = 3014) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.50
    n = int(dur * SR)
    t = np.arange(n) / SR
    # Heavy visceral thud + harsh scrape transient
    f_thud = 42.0 + 135.0 * np.exp(-t / 0.03)
    thud = osc_sine(f_thud, n) * np.exp(-t / 0.11)
    scrape = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(1900.0, 420.0, n), q=1.2) * np.exp(-t / 0.08)
    dissonance = (osc_saw(155.0, n) + osc_saw(164.0, n)) * 0.22
    dissonance = biquad_df2t(dissonance, "lowpass", 680.0, q=0.9) * np.exp(-t / 0.14)
    sig = (0.85 * thud + 0.65 * scrape + dissonance) * np.minimum(1.0, t / 0.0015)
    buf = pan_stereo(sig, 0.0)
    buf = apply_sox_fx(buf, ["reverb", "32", "45", "65", "100", "14", "-3"], "sfx_hurt")
    return buf, 2, False


def sfx_heal(seed: int = 3015) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.80
    buf = np.zeros((2, int(dur * SR)), dtype=np.float64)
    place_event(buf, fm_rhodes_note(65, 0.65, rng, vel=0.58, pan=-0.2), 0.0, gain=0.65)
    place_event(buf, fm_rhodes_note(72, 0.65, rng, vel=0.62, pan=0.2), 0.10, gain=0.70)
    place_event(buf, glass_harmonic_note(77, 0.70, rng, vel=0.55, pan=0.0), 0.18, gain=0.65)
    buf = apply_sox_fx(buf, ["reverb", "52", "58", "82", "100", "22", "-2"], "sfx_heal")
    return buf, 2, False


def sfx_sanity_drop(seed: int = 3016) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.15
    n = int(dur * SR)
    t = np.arange(n) / SR
    buf = np.zeros((2, n), dtype=np.float64)
    # Unsettling whisper + detuned glass + sudden sub plunge
    whisp = np.stack([noise_pink(n, rng), noise_pink(n, rng)], axis=0)
    whisp = biquad_sweep(whisp, "bandpass", np.linspace(2600.0, 620.0, n), q=3.8)
    whisp *= adsr_env(n, 0.06, 0.3, 0.4, 0.4)[None, :]
    buf += whisp * 0.55
    place_event(buf, glass_harmonic_note(73, 0.95, rng, vel=0.65, pan=-0.55), 0.02, gain=0.6)
    place_event(buf, glass_harmonic_note(74, 0.95, rng, vel=0.62, pan=0.55), 0.04, gain=0.6)
    sub = osc_sine(36.0 + 70.0 * np.exp(-t / 0.16), n) * np.exp(-t / 0.45)
    place_event(buf, pan_stereo(sub, 0.0), 0.0, gain=0.7)
    buf = stereo_widen(buf, 1.35)
    buf = apply_sox_fx(buf, ["reverb", "68", "48", "90", "100", "24", "-2"], "sfx_sanity")
    return buf, 2, False


def sfx_heartbeat(seed: int = 3017) -> tuple[np.ndarray, int, bool]:
    """Loopable ~1.60s lub-dub heartbeat."""
    rng = make_rng(seed)
    dur = 1.60
    n = int(round(dur * SR))
    buf = np.zeros(n, dtype=np.float64)

    def _thump(t_len: float, f_hi: float, f_lo: float, tau: float) -> np.ndarray:
        m = int(round(t_len * SR))
        t = np.arange(m) / SR
        freq = f_lo + (f_hi - f_lo) * np.exp(-t / 0.032)
        body = osc_sine(freq, m) * np.exp(-t / tau)
        # Muffled chest wall thud
        chest = biquad_df2t(noise_brown(m, rng), "lowpass", 140.0, q=0.9) * np.exp(-t / (tau * 0.7))
        env = np.minimum(1.0, t / 0.012) * adsr_env(m, 0.012, 0.05, 0.5, 0.08)
        return biquad_df2t((0.82 * body + 0.35 * chest) * env, "lowpass", 170.0, q=0.8)

    lub = _thump(0.24, 68.0, 36.0, 0.075)
    dub = _thump(0.22, 76.0, 42.0, 0.062)
    i1 = int(0.06 * SR)
    i2 = int(0.34 * SR)
    buf[i1 : i1 + len(lub)] += lub * 1.0
    buf[i2 : i2 + len(dub)] += dub * 0.78
    return buf, 1, False


def sfx_trust_up(seed: int = 3018) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.65
    buf = np.zeros((2, int(dur * SR)), dtype=np.float64)
    place_event(buf, fm_rhodes_note(72, 0.48, rng, vel=0.65, pan=-0.15), 0.0, gain=0.72)
    place_event(buf, fm_rhodes_note(79, 0.55, rng, vel=0.72, pan=0.15), 0.11, gain=0.78)
    buf = apply_sox_fx(buf, ["reverb", "38", "55", "75", "100", "16", "-3"], "sfx_trust_up")
    return buf, 2, False


def sfx_trust_down(seed: int = 3019) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.65
    buf = np.zeros((2, int(dur * SR)), dtype=np.float64)
    place_event(buf, fm_piano_note(63, 0.50, rng, vel=0.68, pan=0.15, felt=True), 0.0, gain=0.75)
    place_event(buf, fm_piano_note(59, 0.56, rng, vel=0.64, pan=-0.15, felt=True), 0.14, gain=0.78)
    buf = apply_sox_fx(buf, ["reverb", "38", "48", "72", "100", "16", "-3"], "sfx_trust_down")
    return buf, 2, False


def sfx_clock_warning(seed: int = 3020) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.90
    buf = np.zeros((2, int(dur * SR)), dtype=np.float64)
    # Grandfather clock chime + urgent double mechanical tick
    place_event(buf, bronze_bell_note(64, 0.85, rng, vel=0.70, pan=0.0, distant=False), 0.0, gain=0.65)
    for st, pan in [(0.05, -0.25), (0.30, 0.25), (0.55, -0.25)]:
        place_event(buf, pan_stereo(_wood_tap(0.06, 860.0, rng, 2100.0), pan), st, gain=0.72)
    buf = apply_sox_fx(buf, ["reverb", "44", "50", "76", "100", "18", "-3"], "sfx_clock")
    return buf, 2, False


def sfx_game_over(seed: int = 3021) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.85
    n = int(dur * SR)
    buf = np.zeros((2, n), dtype=np.float64)
    place_event(buf, bronze_bell_note(47, 1.75, rng, vel=0.82, pan=0.0, distant=True), 0.0, gain=0.75)
    place_event(buf, fm_piano_note(47, 1.65, rng, vel=0.78, pan=-0.2, felt=True), 0.03, gain=0.65)
    place_event(buf, fm_piano_note(50, 1.60, rng, vel=0.68, pan=0.2, felt=True), 0.05, gain=0.55)
    place_event(buf, fm_piano_note(53, 1.55, rng, vel=0.60, pan=0.0, felt=True), 0.08, gain=0.50)
    sub = osc_sine(midi_to_hz(35), n) * adsr_env(n, 0.04, 0.5, 0.4, 0.8)
    place_event(buf, pan_stereo(sub, 0.0), 0.0, gain=0.60)
    buf = apply_sox_fx(buf, ["reverb", "65", "48", "88", "100", "24", "-2"], "sfx_game_over")
    return buf, 2, False


def sfx_toast(seed: int = 3022) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.36
    buf = np.zeros((2, int(dur * SR)), dtype=np.float64)
    place_event(buf, fm_rhodes_note(76, 0.32, rng, vel=0.62, pan=0.0), 0.0, gain=0.75)
    place_event(buf, glass_harmonic_note(83, 0.30, rng, vel=0.40, pan=0.1), 0.04, gain=0.42)
    buf = apply_sox_fx(buf, ["reverb", "35", "55", "72", "100", "16", "-3"], "sfx_toast")
    return buf, 2, True


def sfx_chapter_card(seed: int = 3023) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.65
    n = int(dur * SR)
    buf = np.zeros((2, n), dtype=np.float64)
    # Dramatic low swell + resonant bronze bell bloom
    pad = osc_saw(midi_to_hz(38), n) * 0.45 + osc_saw(midi_to_hz(45), n) * 0.35 + osc_tri(midi_to_hz(50), n) * 0.35
    pad = biquad_sweep(pad, "lowpass", np.concatenate([np.linspace(160.0, 950.0, n // 3), np.linspace(950.0, 260.0, n - n // 3)]), q=1.1)
    pad *= adsr_env(n, 0.28, 0.4, 0.45, 0.65)
    place_event(buf, pan_stereo(pad, 0.0), 0.0, gain=0.72)
    place_event(buf, bronze_bell_note(49, 1.55, rng, vel=0.75, pan=0.0, distant=True), 0.05, gain=0.68)
    place_event(buf, fm_piano_note(62, 1.35, rng, vel=0.60, pan=-0.15, felt=True), 0.14, gain=0.52)
    buf = stereo_widen(buf, 1.2)
    buf = apply_sox_fx(buf, ["reverb", "64", "52", "86", "100", "24", "-2"], "sfx_chapter")
    return buf, 2, False


def sfx_gunshot(seed: int = 3024) -> tuple[np.ndarray, int, bool]:
    """Crisp revolver shot: explosive transient crack + short frontier canyon tail."""
    rng = make_rng(seed)
    dur = 0.72
    n = int(round(dur * SR))
    t = np.arange(n) / SR

    # Instant supersonic crack + gunpowder low-mid punch
    crack_f = 95.0 + 780.0 * np.exp(-t / 0.0045)
    crack = osc_sine(crack_f, n) * np.exp(-t / 0.015)
    boom_f = 48.0 + 140.0 * np.exp(-t / 0.020)
    boom = osc_sine(boom_f, n) * np.exp(-t / 0.070)

    blast_hi = biquad_df2t(noise_white(n, rng), "highpass", 1300.0, q=0.7) * np.exp(-t / 0.016)
    blast_body = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(1900.0, 220.0, n), q=0.85) * np.exp(-t / 0.055)

    # Gentle analog tape saturation keeps crest factor controlled and thickens gunpowder punch
    dry = np.tanh(1.65 * (0.65 * crack + 0.80 * boom + 0.75 * blast_hi + 0.90 * blast_body))
    dry *= np.minimum(1.0, t / 0.0005)
    buf = pan_stereo(dry, 0.0)

    # Short frontier canyon slapback reflections
    slap1 = biquad_df2t(dry, "lowpass", 1450.0, q=0.75) * np.exp(-t / 0.14)
    slap2 = biquad_df2t(dry, "lowpass", 820.0, q=0.75) * np.exp(-t / 0.22)
    place_event(buf, pan_stereo(slap1, -0.32), 0.072, gain=0.45)
    place_event(buf, pan_stereo(slap2, 0.36), 0.155, gain=0.28)

    buf = apply_sox_fx(buf, ["reverb", "44", "34", "68", "100", "14", "-3"], "sfx_gunshot")
    return buf, 2, False


def _metal_click(dur_s: float, freqs: list[float], rng: np.random.Generator, decay_s: float = 0.014) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    sig = np.zeros(n, dtype=np.float64)
    for idx, f in enumerate(freqs):
        amp = 0.65 / (1.0 + 0.55 * idx)
        sig += amp * np.sin(2.0 * np.pi * f * t + float(rng.uniform(0, 6.28))) * np.exp(-t / (decay_s / (1.0 + 0.35 * idx)))
    snap = biquad_df2t(noise_white(n, rng), "bandpass", freqs[-1] * 0.85, q=2.6) * np.exp(-t / (decay_s * 0.35))
    return (sig + 0.55 * snap) * np.minimum(1.0, t / 0.0005)


def sfx_revolver_cock(seed: int = 3025) -> tuple[np.ndarray, int, bool]:
    """Crisp mechanical revolver hammer cock and cylinder ratchet lock."""
    rng = make_rng(seed)
    dur = 0.36
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    # 1: Pawl engage click
    place_event(buf, pan_stereo(_metal_click(0.05, [2250.0, 3980.0, 6100.0], rng, 0.009), -0.10), 0.010, gain=0.58)
    # 2: Cylinder ratchet teeth
    place_event(buf, pan_stereo(_metal_click(0.04, [2850.0, 4650.0], rng, 0.006), -0.05), 0.058, gain=0.40)
    place_event(buf, pan_stereo(_metal_click(0.04, [3100.0, 5050.0], rng, 0.006), 0.05), 0.098, gain=0.46)
    # 3: Decisive hammer sear lock + steel frame thud
    place_event(buf, pan_stereo(_metal_click(0.11, [1620.0, 3240.0, 5280.0], rng, 0.018), 0.08), 0.148, gain=0.95)
    place_event(buf, pan_stereo(_wood_tap(0.07, 340.0, rng, 1100.0), 0.0), 0.148, gain=0.45)
    buf = apply_sox_fx(buf, ["reverb", "14", "40", "42", "100", "6", "-4"], "sfx_revolver_cock")
    return buf, 2, True


def sfx_page_flip_big(seed: int = 3026) -> tuple[np.ndarray, int, bool]:
    """Heavy calfskin parchment page turn, deeper and calmer than page_turn."""
    rng = make_rng(seed)
    dur = 0.58
    n = int(round(dur * SR))
    t = np.arange(n) / SR

    lift = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(380.0, 1420.0, n), q=1.15)
    env_lift = np.exp(-((t - 0.14) / 0.075) ** 2)

    whoosh = biquad_sweep(noise_brown(n, rng), "bandpass", np.linspace(220.0, 540.0, n), q=1.0)
    env_whoosh = np.exp(-((t - 0.27) / 0.095) ** 2)

    settle = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(1180.0, 420.0, n), q=1.25)
    env_settle = np.exp(-((t - 0.39) / 0.085) ** 2)

    sig = 0.65 * lift * env_lift + 0.55 * whoosh * env_whoosh + 0.60 * settle * env_settle
    sig *= np.minimum(1.0, t / 0.015)

    buf = pan_stereo(sig, 0.0)
    thud = biquad_df2t(_wood_tap(0.10, 195.0, rng, 560.0), "lowpass", 620.0, q=0.75)
    place_event(buf, pan_stereo(thud, -0.08), 0.36, gain=0.42)
    buf = apply_sox_fx(buf, ["reverb", "26", "55", "58", "100", "12", "-3"], "sfx_page_flip_big")
    return buf, 2, False


def sfx_menu_open(seed: int = 3027) -> tuple[np.ndarray, int, bool]:
    """Composed aged-brass and parchment unfold for opening the pause menu."""
    rng = make_rng(seed)
    dur = 0.46
    n = int(round(dur * SR))
    buf = np.zeros((2, n), dtype=np.float64)

    parchment = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(420.0, 1360.0, n), q=1.3)
    parchment *= adsr_env(n, 0.018, 0.09, 0.28, 0.20)
    place_event(buf, pan_stereo(parchment, 0.0), 0.0, gain=0.52)

    # Subtle brass clasp latch
    place_event(buf, pan_stereo(_metal_click(0.06, [760.0, 1480.0, 2260.0], rng, 0.014), -0.14), 0.010, gain=0.38)
    # Composed brass harmonic fifth (D4 -> A4), warmly filtered
    chime = np.zeros((2, n), dtype=np.float64)
    place_event(chime, bronze_bell_note(62, 0.38, rng, vel=0.52, pan=-0.12, distant=False), 0.018, gain=0.48)
    place_event(chime, bronze_bell_note(69, 0.40, rng, vel=0.58, pan=0.14, distant=False), 0.082, gain=0.55)
    chime = biquad_df2t(chime, "lowpass", 2150.0, q=0.7)
    buf += chime

    buf = apply_sox_fx(buf, ["reverb", "34", "55", "68", "100", "14", "-3"], "sfx_menu_open")
    return buf, 2, False


def sfx_save_ok(seed: int = 3028) -> tuple[np.ndarray, int, bool]:
    """Gentle pocket-watch / bookmark confirmation two-tone."""
    rng = make_rng(seed)
    dur = 0.62
    n = int(round(dur * SR))
    buf = np.zeros((2, n), dtype=np.float64)

    # Delicate watch clasp / bookmark tap
    place_event(buf, pan_stereo(_metal_click(0.045, [1950.0, 3420.0], rng, 0.008), -0.08), 0.004, gain=0.28)
    # Warm rising fifth (A4 -> E5) in soft Rhodes + muted watch chime
    place_event(buf, fm_rhodes_note(69, 0.44, rng, vel=0.56, pan=-0.14), 0.016, gain=0.68)
    place_event(buf, fm_rhodes_note(76, 0.52, rng, vel=0.62, pan=0.14), 0.135, gain=0.74)
    watch_over = biquad_df2t(bronze_bell_note(88, 0.45, rng, vel=0.38, pan=0.12, distant=False), "lowpass", 3100.0, q=0.7)
    place_event(buf, watch_over, 0.135, gain=0.34)

    buf = apply_sox_fx(buf, ["reverb", "38", "60", "72", "100", "16", "-3"], "sfx_save_ok")
    return buf, 2, False


def sfx_investigated(seed: int = 3029) -> tuple[np.ndarray, int, bool]:
    """Restrained paper-and-pen checkmark light tap for investigated clues."""
    rng = make_rng(seed)
    dur = 0.22
    n = int(round(dur * SR))
    buf = np.zeros(n, dtype=np.float64)

    # First nib touch + short paper fiber stroke
    tap1 = _wood_tap(0.045, 620.0, rng, 1850.0)
    buf[int(0.006 * SR) : int(0.006 * SR) + len(tap1)] += tap1 * 0.65

    stroke_n = int(0.055 * SR)
    stroke_t = np.arange(stroke_n) / SR
    stroke = biquad_sweep(noise_pink(stroke_n, rng), "bandpass", np.linspace(1650.0, 2450.0, stroke_n), q=1.7)
    stroke *= adsr_env(stroke_n, 0.006, 0.015, 0.35, 0.025)
    buf[int(0.018 * SR) : int(0.018 * SR) + stroke_n] += stroke * 0.38

    # Second quick checkmark tick
    tap2 = _wood_tap(0.050, 760.0, rng, 2100.0)
    buf[int(0.072 * SR) : int(0.072 * SR) + len(tap2)] += tap2 * 0.52

    return buf, 1, True


SFX_LIST = [
    ("ui_hover", sfx_ui_hover, 3001),
    ("ui_click", sfx_ui_click, 3002),
    ("ui_open", sfx_ui_open, 3003),
    ("ui_close", sfx_ui_close, 3004),
    ("page_turn", sfx_page_turn, 3005),
    ("type_tick", sfx_type_tick, 3006),
    ("dice_rattle", sfx_dice_rattle, 3007),
    ("roll_success", sfx_roll_success, 3008),
    ("roll_critical", sfx_roll_critical, 3009),
    ("roll_fail", sfx_roll_fail, 3010),
    ("roll_fumble", sfx_roll_fumble, 3011),
    ("push_roll", sfx_push_roll, 3012),
    ("luck_spend", sfx_luck_spend, 3013),
    ("hurt", sfx_hurt, 3014),
    ("heal", sfx_heal, 3015),
    ("sanity_drop", sfx_sanity_drop, 3016),
    ("heartbeat", sfx_heartbeat, 3017),
    ("trust_up", sfx_trust_up, 3018),
    ("trust_down", sfx_trust_down, 3019),
    ("clock_warning", sfx_clock_warning, 3020),
    ("game_over", sfx_game_over, 3021),
    ("toast", sfx_toast, 3022),
    ("chapter_card", sfx_chapter_card, 3023),
    ("gunshot", sfx_gunshot, 3024),
    ("revolver_cock", sfx_revolver_cock, 3025),
    ("page_flip_big", sfx_page_flip_big, 3026),
    ("menu_open", sfx_menu_open, 3027),
    ("save_ok", sfx_save_ok, 3028),
    ("investigated", sfx_investigated, 3029),
]


def generate_all(only: list[str] | None = None) -> dict[str, dict[str, float]]:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    only_set = set(only) if only else None
    results: dict[str, dict[str, float]] = {}
    for name, fn, seed in SFX_LIST:
        if only_set is not None and name not in only_set:
            continue
        audio, ch, is_short = fn(seed)
        out_path = OUT_DIR / f"{name}.ogg"
        stats = encode_mastered_ogg(
            audio,
            out_path,
            target_lufs=-16.0,
            tag=f"sfx_{name}",
            channels=ch,
            peak_ceiling_db=-1.7,
            vorbis_q=4.0,
            is_short_sfx=is_short,
        )
        results[name] = stats
        print(
            f"[sfx] {out_path.name}: dur={stats['duration']:.2f}s size={stats['size_kb']:.1f}KB "
            f"LUFS={stats['lufs']:.2f} peak={stats['max_db']:.2f}dBFS"
        )
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Generate procedural SFX.")
    parser.add_argument("--only", nargs="*", help="Optional SFX names to synthesize.")
    args = parser.parse_args()
    generate_all(only=args.only)
