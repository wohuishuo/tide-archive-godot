"""Procedural SFX generator for Tide Archive (23 OGG effects in audio/sfx/)."""

from __future__ import annotations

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
]


def generate_all() -> dict[str, dict[str, float]]:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    results: dict[str, dict[str, float]] = {}
    for name, fn, seed in SFX_LIST:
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
    generate_all()
