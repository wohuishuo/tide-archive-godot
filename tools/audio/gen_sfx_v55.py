"""v5.5 studio foley / combat / Mythos / dice / horror SFX generator (+30 OGGs -> 65 total)."""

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

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "audio" / "sfx"


def _wood_hit(dur_s: float, f0: float, rng: np.random.Generator, brightness: float = 1200.0) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    body = (
        0.72 * np.sin(2.0 * np.pi * f0 * t) * np.exp(-t / 0.015)
        + 0.28 * np.sin(2.0 * np.pi * (f0 * 2.38) * t) * np.exp(-t / 0.008)
    )
    snap = biquad_df2t(noise_pink(n, rng), "bandpass", brightness, q=1.9) * np.exp(-t / 0.006)
    return (body + 0.55 * snap) * np.minimum(1.0, t / 0.0008)


def _metal_ring(dur_s: float, freqs: list[float], rng: np.random.Generator, decay_s: float = 0.04) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    sig = np.zeros(n, dtype=np.float64)
    for i, f in enumerate(freqs):
        if f >= SR * 0.45:
            continue
        amp = 0.72 / (1.0 + 0.48 * i)
        sig += amp * np.sin(2.0 * np.pi * f * t + float(rng.uniform(0, 6.28))) * np.exp(-t / (decay_s / (1.0 + 0.28 * i)))
    snap = biquad_df2t(noise_white(n, rng), "bandpass", min(freqs[-1] * 0.7, 8500.0), q=2.8) * np.exp(-t / 0.004)
    return (sig + 0.42 * snap) * np.minimum(1.0, t / 0.0004)


# ---------------------------------------------------------------------------
# Firearms & Combat (11 new)
# ---------------------------------------------------------------------------

def sfx_gun_revolver(seed: int = 4001) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.85
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    crack = osc_sine(98.0 + 860.0 * np.exp(-t / 0.004), n) * np.exp(-t / 0.014)
    boom = osc_sine(46.0 + 165.0 * np.exp(-t / 0.022), n) * np.exp(-t / 0.082)
    blast_hi = biquad_df2t(noise_white(n, rng), "highpass", 1450.0, q=0.7) * np.exp(-t / 0.017)
    blast_mid = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(2100.0, 210.0, n), q=0.85) * np.exp(-t / 0.062)
    dry = np.tanh(1.75 * (0.68 * crack + 0.88 * boom + 0.75 * blast_hi + 0.92 * blast_mid)) * np.minimum(1.0, t / 0.0004)
    buf = pan_stereo(dry, 0.0)
    place_event(buf, pan_stereo(biquad_df2t(dry, "lowpass", 1350.0, q=0.75) * np.exp(-t / 0.16), -0.32), 0.082, 0.42)
    place_event(buf, pan_stereo(biquad_df2t(dry, "lowpass", 760.0, q=0.75) * np.exp(-t / 0.25), 0.36), 0.175, 0.26)
    buf = apply_sox_fx(buf, ["reverb", "46", "36", "72", "100", "16", "-3"], "sfx_gun_revolver")
    return buf, 2, False


def sfx_gun_shotgun(seed: int = 4002) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.15
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    sub = osc_sine(36.0 + 135.0 * np.exp(-t / 0.036), n) * np.exp(-t / 0.145)
    blast = biquad_sweep(noise_brown(n, rng), "lowpass", np.linspace(2800.0, 180.0, n), q=0.75) * np.exp(-t / 0.13)
    crack = biquad_df2t(noise_white(n, rng), "bandpass", 1600.0, q=0.9) * np.exp(-t / 0.025)
    dry = np.tanh(2.1 * (0.95 * sub + 1.05 * blast + 0.72 * crack)) * np.minimum(1.0, t / 0.0006)
    buf = pan_stereo(dry, 0.0)
    # Chunky pump-action rack near end of tail
    place_event(buf, pan_stereo(_metal_ring(0.11, [1180.0, 2240.0, 3820.0], rng, 0.015), -0.14), 0.56, 0.42)
    place_event(buf, pan_stereo(_wood_hit(0.08, 280.0, rng, 920.0), 0.12), 0.70, 0.48)
    buf = stereo_widen(buf, 1.2)
    buf = apply_sox_fx(buf, ["reverb", "56", "38", "80", "100", "20", "-2"], "sfx_gun_shotgun")
    return buf, 2, False


def sfx_gun_rifle(seed: int = 4003) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.05
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    whip = osc_sine(135.0 + 1120.0 * np.exp(-t / 0.003), n) * np.exp(-t / 0.011)
    punch = osc_sine(52.0 + 190.0 * np.exp(-t / 0.018), n) * np.exp(-t / 0.072)
    supersonic = biquad_df2t(noise_white(n, rng), "highpass", 1900.0, q=0.7) * np.exp(-t / 0.020)
    tail = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(1400.0, 260.0, n), q=0.8) * np.exp(-t / 0.24)
    dry = np.tanh(1.85 * (0.82 * whip + 0.85 * punch + 0.90 * supersonic + 0.48 * tail)) * np.minimum(1.0, t / 0.0003)
    buf = pan_stereo(dry, 0.0)
    place_event(buf, pan_stereo(biquad_df2t(tail, "lowpass", 920.0, q=0.7), -0.35), 0.11, 0.46)
    place_event(buf, pan_stereo(biquad_df2t(tail, "lowpass", 620.0, q=0.7), 0.40), 0.24, 0.30)
    buf = apply_sox_fx(buf, ["reverb", "64", "40", "85", "100", "22", "-2"], "sfx_gun_rifle")
    return buf, 2, False


def sfx_shell_casing(seed: int = 4004) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.62
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    bounces = [(0.02, 0.85, -0.22), (0.145, 0.56, -0.05), (0.245, 0.38, 0.12), (0.33, 0.26, 0.20), (0.395, 0.16, 0.24)]
    for st, g, pan in bounces:
        f0 = float(rng.uniform(4100.0, 4650.0))
        ev = _metal_ring(0.14, [f0, f0 * 1.49, f0 * 2.18], rng, 0.026)
        place_event(buf, pan_stereo(ev, pan), st, g)
    buf = apply_sox_fx(buf, ["reverb", "24", "55", "58", "100", "10", "-4"], "sfx_shell_casing")
    return buf, 2, False


def sfx_blade_draw(seed: int = 4005) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.66
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    scrape = biquad_sweep(noise_white(n, rng), "bandpass", np.linspace(1400.0, 5600.0, n), q=3.8)
    scrape *= adsr_env(n, 0.08, 0.14, 0.45, 0.28)
    shing = (
        0.55 * np.sin(2.0 * np.pi * np.linspace(2650.0, 4120.0, n) * t)
        + 0.35 * np.sin(2.0 * np.pi * np.linspace(4380.0, 6280.0, n) * t)
    ) * adsr_env(n, 0.12, 0.10, 0.35, 0.32)
    buf = pan_stereo(0.65 * scrape + 0.42 * shing, 0.0)
    place_event(buf, pan_stereo(_metal_ring(0.08, [2150.0, 4880.0], rng, 0.015), -0.18), 0.01, 0.35)
    buf = stereo_widen(buf, 1.2)
    buf = apply_sox_fx(buf, ["reverb", "34", "52", "72", "100", "14", "-3"], "sfx_blade_draw")
    return buf, 2, False


def sfx_blade_slash(seed: int = 4006) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.42
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    whoosh = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(4200.0, 460.0, n), q=1.8)
    whoosh *= np.exp(-((t - 0.11) / 0.068) ** 2)
    edge = biquad_sweep(noise_white(n, rng), "highpass", np.linspace(3800.0, 1200.0, n), q=0.9) * np.exp(-t / 0.075)
    zinger = np.sin(2.0 * np.pi * np.linspace(2400.0, 920.0, n) * t) * np.exp(-t / 0.085) * 0.24
    # Left-to-right slash pan
    pan = np.linspace(-0.75, 0.75, n)
    ang = (pan + 1.0) * 0.25 * np.pi
    sig = (0.9 * whoosh + 0.55 * edge + zinger) * np.minimum(1.0, t / 0.004)
    buf = np.stack([sig * np.cos(ang), sig * np.sin(ang)], axis=0)
    buf = apply_sox_fx(buf, ["reverb", "26", "48", "62", "100", "12", "-3"], "sfx_blade_slash")
    return buf, 2, False


def sfx_heavy_blunt(seed: int = 4007) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.56
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    thud = osc_sine(38.0 + 165.0 * np.exp(-t / 0.026), n) * np.exp(-t / 0.145)
    crunch = biquad_sweep(noise_brown(n, rng), "lowpass", np.linspace(1350.0, 190.0, n), q=0.9) * np.exp(-t / 0.095)
    wood = _wood_hit(0.18, 175.0, rng, 680.0)
    sig = 0.95 * thud + 0.78 * crunch
    sig[: len(wood)] += 0.55 * wood
    buf = pan_stereo(np.tanh(1.5 * sig) * np.minimum(1.0, t / 0.001), 0.0)
    buf = apply_sox_fx(buf, ["reverb", "32", "42", "66", "100", "14", "-3"], "sfx_heavy_blunt")
    return buf, 2, False


def sfx_armor_ricochet(seed: int = 4008) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.68
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    f_zing = 3200.0 * np.exp(-t / 0.18) + 680.0 + 45.0 * np.sin(2.0 * np.pi * 22.0 * t)
    zing = osc_sine(f_zing, n) * np.exp(-t / 0.22)
    clang = _metal_ring(0.28, [1420.0, 2760.0, 4680.0], rng, 0.055)
    buf = pan_stereo(0.65 * zing, 0.18)
    place_event(buf, pan_stereo(clang, -0.14), 0.0, 0.85)
    buf = stereo_widen(buf, 1.25)
    buf = apply_sox_fx(buf, ["reverb", "38", "48", "72", "100", "16", "-3"], "sfx_armor_ricochet")
    return buf, 2, False


def sfx_hit_flesh(seed: int = 4009) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.36
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    thump = osc_sine(55.0 + 130.0 * np.exp(-t / 0.02), n) * np.exp(-t / 0.068)
    squelch = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(1850.0, 340.0, n), q=1.5) * np.exp(-t / 0.058)
    slap = biquad_df2t(noise_white(n, rng), "bandpass", 1100.0, q=1.2) * np.exp(-t / 0.018)
    sig = np.tanh(1.55 * (0.85 * thump + 0.72 * squelch + 0.52 * slap)) * np.minimum(1.0, t / 0.001)
    buf = pan_stereo(sig, 0.0)
    buf = apply_sox_fx(buf, ["reverb", "20", "45", "55", "100", "10", "-3"], "sfx_hit_flesh")
    return buf, 2, True


def sfx_crit_gong(seed: int = 4010) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.65
    n = int(round(dur * SR))
    buf = np.zeros((2, n), dtype=np.float64)
    place_event(buf, bronze_bell_note(45, 1.58, rng, vel=0.92, pan=0.0, distant=False), 0.0, 0.85)
    place_event(buf, bronze_bell_note(57, 1.45, rng, vel=0.78, pan=-0.25, distant=False), 0.03, 0.55)
    place_event(buf, bronze_bell_note(64, 1.35, rng, vel=0.68, pan=0.28, distant=False), 0.06, 0.45)
    sub = osc_sine(midi_to_hz(33), n) * adsr_env(n, 0.015, 0.35, 0.38, 0.75)
    place_event(buf, pan_stereo(sub, 0.0), 0.0, 0.65)
    buf = stereo_widen(buf, 1.28)
    buf = apply_sox_fx(buf, ["reverb", "66", "48", "88", "100", "24", "-2"], "sfx_crit_gong")
    return buf, 2, False


def sfx_fumble_shatter(seed: int = 4011) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.15
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    buf = np.zeros((2, n), dtype=np.float64)
    # Explosive glass/lens shatter + dissonant crack
    crash = biquad_df2t(noise_white(n, rng), "highpass", 2400.0, q=0.7) * np.exp(-t / 0.14)
    buf += pan_stereo(crash, 0.0) * 0.72
    for i in range(16):
        st = float(rng.uniform(0.01, 0.42))
        f0 = float(rng.uniform(2200.0, 6200.0))
        pan = float(rng.uniform(-0.75, 0.75))
        shard = _metal_ring(0.16, [f0, f0 * 1.63, f0 * 2.41], rng, float(rng.uniform(0.018, 0.05)))
        place_event(buf, pan_stereo(shard, pan), st, float(rng.uniform(0.28, 0.72)))
    drop = osc_sine(110.0 * np.exp(-t / 0.35) + 34.0, n) * np.exp(-t / 0.42)
    buf += pan_stereo(drop, 0.0) * 0.65
    buf = apply_sox_fx(buf, ["reverb", "52", "45", "82", "100", "20", "-2"], "sfx_fumble_shatter")
    return buf, 2, False


# ---------------------------------------------------------------------------
# Mythos Monsters (5 new)
# ---------------------------------------------------------------------------

def sfx_monster_roar_deep(seed: int = 4012) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.75
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    f = 32.0 + 58.0 * np.exp(-t / 0.55) + 6.5 * np.sin(2.0 * np.pi * 13.0 * t)
    grit = 2.8 * np.sin(2.0 * np.pi * (f * 1.38) * t)
    core = np.tanh(2.4 * (0.65 * osc_saw(f, n) + 0.60 * np.sin(2.0 * np.pi * np.cumsum(f / SR) + grit)))
    f1 = biquad_sweep(core, "bandpass", np.linspace(310.0, 125.0, n), q=2.6)
    f2 = biquad_sweep(core, "bandpass", np.linspace(780.0, 310.0, n), q=3.0)
    rasp = biquad_sweep(noise_brown(n, rng), "bandpass", np.linspace(920.0, 210.0, n), q=1.4)
    env = adsr_env(n, 0.14, 0.30, 0.72, 0.62)
    buf = np.stack([(0.78 * f1 + 0.55 * f2 + 0.48 * rasp) * env, (0.72 * f1 + 0.60 * f2 + 0.45 * rasp) * env], axis=0)
    sub = osc_sine(28.0 + 38.0 * np.exp(-t / 0.32), n) * env
    buf += pan_stereo(sub, 0.0) * 0.75
    buf = stereo_widen(buf, 1.3)
    buf = apply_sox_fx(buf, ["reverb", "72", "38", "88", "100", "24", "-2"], "sfx_monster_roar_deep")
    return buf, 2, False


def sfx_monster_shriek(seed: int = 4013) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.25
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    f1_hz = np.linspace(1180.0, 640.0, n) + 65.0 * np.sin(2.0 * np.pi * 27.0 * t)
    f2_hz = f1_hz * 1.49 + 30.0 * np.cos(2.0 * np.pi * 31.0 * t)
    shriek = np.tanh(1.9 * (0.6 * osc_saw(f1_hz, n) + 0.5 * osc_saw(f2_hz, n)))
    shriek = biquad_sweep(shriek, "bandpass", np.linspace(2600.0, 1100.0, n), q=2.8)
    air = biquad_sweep(noise_white(n, rng), "bandpass", np.linspace(3800.0, 1600.0, n), q=2.2) * 0.45
    env = adsr_env(n, 0.06, 0.20, 0.65, 0.48)
    buf = stereo_widen(pan_stereo((shriek + air) * env, 0.0), 1.35, haas_ms=5.0)
    buf = apply_sox_fx(buf, ["reverb", "66", "48", "86", "100", "24", "-2"], "sfx_monster_shriek")
    return buf, 2, False


def sfx_monster_slither(seed: int = 4014) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.20
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    lfo = 0.5 + 0.5 * np.sin(2.0 * np.pi * 4.2 * t + 0.6 * np.sin(2.0 * np.pi * 1.3 * t))
    wet_l = biquad_sweep(noise_pink(n, rng), "bandpass", 360.0 + 1150.0 * lfo, q=3.6) * (0.35 + 0.65 * lfo)
    wet_r = biquad_sweep(noise_pink(n, rng), "bandpass", 410.0 + 1020.0 * (1.0 - lfo), q=3.4) * (0.35 + 0.65 * (1.0 - lfo))
    env = adsr_env(n, 0.14, 0.20, 0.72, 0.32)
    buf = np.stack([wet_l * env, wet_r * env], axis=0)
    # Wet bubble pops
    for st in [0.18, 0.46, 0.72, 0.94]:
        dn = int(0.05 * SR)
        dt = np.arange(dn) / SR
        f_b = float(rng.uniform(280.0, 560.0)) * (1.0 + 1.1 * (dt / 0.05))
        place_event(buf, pan_stereo(osc_sine(f_b, dn) * np.exp(-dt / 0.018), float(rng.uniform(-0.6, 0.6))), st, 0.45)
    buf = apply_sox_fx(buf, ["reverb", "44", "45", "72", "100", "16", "-3"], "sfx_monster_slither")
    return buf, 2, False


def sfx_monster_claw_rip(seed: int = 4015) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.62
    n = int(round(dur * SR))
    buf = np.zeros((2, n), dtype=np.float64)
    for idx, (st, pan_s, pan_e, f_hi) in enumerate([
        (0.00, -0.7, 0.3, 3600.0),
        (0.08, -0.2, 0.6, 3200.0),
        (0.16, 0.2, 0.85, 2900.0),
    ]):
        dn = int(0.28 * SR)
        dt = np.arange(dn) / SR
        rip = biquad_sweep(noise_white(dn, rng), "bandpass", np.linspace(f_hi, 340.0, dn), q=1.6) * np.exp(-dt / 0.085)
        thud = osc_sine(48.0 + 110.0 * np.exp(-dt / 0.025), dn) * np.exp(-dt / 0.075)
        pan_curve = np.linspace(pan_s, pan_e, dn)
        ang = (pan_curve + 1.0) * 0.25 * np.pi
        sig = np.tanh(1.6 * (0.85 * rip + 0.6 * thud)) * np.minimum(1.0, dt / 0.001)
        place_event(buf, np.stack([sig * np.cos(ang), sig * np.sin(ang)], axis=0), st, 0.85 - 0.1 * idx)
    buf = apply_sox_fx(buf, ["reverb", "34", "45", "68", "100", "14", "-3"], "sfx_monster_claw_rip")
    return buf, 2, False


def sfx_monster_death(seed: int = 4016) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.85
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    # Collapsing abyssal wail + heavy impact + dissolving ash hiss
    f_wail = 220.0 * np.exp(-t / 0.65) + 28.0 + 8.0 * np.sin(2.0 * np.pi * 11.0 * t)
    wail = biquad_sweep(osc_saw(f_wail, n), "bandpass", np.linspace(1100.0, 140.0, n), q=2.5)
    wail *= adsr_env(n, 0.08, 0.35, 0.55, 0.72)
    hiss = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(2200.0, 380.0, n), q=1.2) * np.exp(-t / 0.85)
    sub = osc_sine(30.0 + 48.0 * np.exp(-t / 0.4), n) * np.exp(-t / 0.75)
    buf = stereo_widen(pan_stereo(0.8 * wail + 0.45 * hiss + 0.7 * sub, 0.0), 1.32)
    place_event(buf, pan_stereo(_wood_hit(0.28, 86.0, rng, 340.0), 0.0), 0.42, 0.65)
    buf = apply_sox_fx(buf, ["reverb", "74", "42", "90", "100", "26", "-2"], "sfx_monster_death")
    return buf, 2, False


# ---------------------------------------------------------------------------
# CoC Dice & UI Juice (9 new)
# ---------------------------------------------------------------------------

def sfx_dice_cup_shake(seed: int = 4017) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.76
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    hits = [0.02, 0.09, 0.14, 0.22, 0.28, 0.35, 0.42, 0.49, 0.56, 0.63]
    for i, st in enumerate(hits):
        pan = -0.25 if i % 2 == 0 else 0.25
        cup = _wood_hit(0.06, float(rng.uniform(280.0, 410.0)), rng, 950.0)
        clack = _metal_ring(0.06, [float(rng.uniform(1180.0, 1680.0)), float(rng.uniform(2100.0, 2900.0))], rng, 0.008)
        place_event(buf, pan_stereo(0.55 * cup + 0.65 * clack, pan), st, 0.65 + 0.25 * (i % 2))
    buf = apply_sox_fx(buf, ["reverb", "20", "55", "55", "100", "10", "-3"], "sfx_dice_cup_shake")
    return buf, 2, False


def sfx_dice_roll_clack(seed: int = 4018) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.52
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    times = [0.01, 0.055, 0.105, 0.165, 0.235, 0.32, 0.40]
    for i, st in enumerate(times):
        f1 = float(rng.uniform(1250.0, 1950.0))
        ev = _wood_hit(0.055, f1 * 0.65, rng, f1 * 1.4)
        place_event(buf, pan_stereo(ev, float(rng.uniform(-0.45, 0.45))), st, 0.9 * (0.82 ** i))
    buf = apply_sox_fx(buf, ["reverb", "22", "55", "58", "100", "10", "-3"], "sfx_dice_roll_clack")
    return buf, 2, False


def sfx_dice_lock_tens(seed: int = 4019) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.32
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    place_event(buf, pan_stereo(_wood_hit(0.08, 340.0, rng, 1150.0), -0.15), 0.0, 0.72)
    place_event(buf, fm_rhodes_note(62, 0.26, rng, vel=0.72, pan=-0.12), 0.005, 0.75)
    buf = apply_sox_fx(buf, ["reverb", "28", "55", "65", "100", "12", "-3"], "sfx_dice_lock_tens")
    return buf, 2, True


def sfx_dice_lock_units(seed: int = 4020) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.38
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    place_event(buf, pan_stereo(_wood_hit(0.08, 420.0, rng, 1450.0), 0.15), 0.0, 0.72)
    place_event(buf, fm_rhodes_note(69, 0.32, rng, vel=0.78, pan=0.14), 0.005, 0.78)
    place_event(buf, glass_harmonic_note(81, 0.30, rng, vel=0.45, pan=0.18), 0.015, 0.45)
    buf = apply_sox_fx(buf, ["reverb", "34", "55", "72", "100", "14", "-3"], "sfx_dice_lock_units")
    return buf, 2, True


def sfx_psych_insight(seed: int = 4021) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.92
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    place_event(buf, glass_harmonic_note(79, 0.78, rng, vel=0.70, pan=-0.22), 0.02, 0.65)
    place_event(buf, glass_harmonic_note(86, 0.80, rng, vel=0.72, pan=0.22), 0.09, 0.72)
    place_event(buf, fm_rhodes_note(74, 0.72, rng, vel=0.58, pan=0.0), 0.02, 0.55)
    buf = stereo_widen(buf, 1.25)
    buf = apply_sox_fx(buf, ["reverb", "56", "58", "84", "100", "22", "-2"], "sfx_psych_insight")
    return buf, 2, False


def sfx_clue_stamp(seed: int = 4022) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.46
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    # Wax/ink desk stamp thud + crisp parchment pop + subtle brass chime
    place_event(buf, pan_stereo(_wood_hit(0.14, 155.0, rng, 620.0), 0.0), 0.0, 0.95)
    place_event(buf, bronze_bell_note(74, 0.36, rng, vel=0.42, pan=0.10, distant=False), 0.03, 0.36)
    buf = apply_sox_fx(buf, ["reverb", "26", "50", "60", "100", "12", "-3"], "sfx_clue_stamp")
    return buf, 2, True


def sfx_page_flip(seed: int = 4023) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.32
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    p1 = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(1100.0, 3200.0, n), q=1.5) * np.exp(-((t - 0.09) / 0.042) ** 2)
    p2 = biquad_sweep(noise_white(n, rng), "bandpass", np.linspace(2600.0, 1200.0, n), q=1.6) * np.exp(-((t - 0.19) / 0.048) ** 2)
    sig = (0.72 * p1 + 0.48 * p2) * np.minimum(1.0, t / 0.006)
    return sig, 1, True


def sfx_lantern_click(seed: int = 4024) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.36
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    # Brass latch click + brief flame ignition whoosh
    place_event(buf, pan_stereo(_metal_ring(0.06, [1850.0, 3420.0], rng, 0.01), -0.10), 0.0, 0.72)
    fn = int(0.24 * SR)
    ft = np.arange(fn) / SR
    whoosh = biquad_sweep(noise_pink(fn, rng), "bandpass", np.linspace(550.0, 180.0, fn), q=1.0) * adsr_env(fn, 0.03, 0.06, 0.35, 0.12)
    place_event(buf, pan_stereo(whoosh, 0.05), 0.045, 0.65)
    buf = apply_sox_fx(buf, ["reverb", "24", "52", "58", "100", "12", "-3"], "sfx_lantern_click")
    return buf, 2, True


def sfx_door_creak(seed: int = 4025) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.15
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    # Slow stick-slip hinge groan
    rate = 24.0 + 18.0 * np.sin(2.0 * np.pi * 0.8 * t) - 10.0 * (t / dur)
    trig = np.sin(2.0 * np.pi * np.cumsum(rate / SR))
    raw = np.where(np.diff(np.sign(trig), prepend=0.0) > 0, 1.0, 0.0) * 0.75 + 0.15 * noise_pink(n, rng)
    creak = biquad_sweep(raw, "bandpass", 390.0 + 260.0 * np.sin(2.0 * np.pi * 0.6 * t), q=7.2)
    creak *= adsr_env(n, 0.12, 0.18, 0.72, 0.30)
    buf = pan_stereo(creak, -0.15)
    buf = apply_sox_fx(buf, ["reverb", "44", "48", "75", "100", "16", "-3"], "sfx_door_creak")
    return buf, 2, False


# ---------------------------------------------------------------------------
# Horror / Atmosphere (5 new)
# ---------------------------------------------------------------------------

def sfx_thunder_crack(seed: int = 4026) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 2.15
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    crack = biquad_df2t(noise_white(n, rng), "highpass", 1200.0, q=0.7) * np.exp(-t / 0.085)
    boom = osc_sine(34.0 + 62.0 * np.exp(-t / 0.22), n) * np.exp(-t / 0.68)
    rumble = biquad_sweep(noise_brown(n, rng), "lowpass", np.linspace(480.0, 95.0, n), q=0.8) * (
        0.55 + 0.45 * np.sin(2.0 * np.pi * 3.1 * t)
    ) * adsr_env(n, 0.02, 0.45, 0.55, 0.95)
    buf = stereo_widen(pan_stereo(0.75 * crack + 0.85 * boom + 0.95 * rumble, 0.0), 1.32)
    buf = apply_sox_fx(buf, ["reverb", "78", "42", "92", "100", "28", "-2"], "sfx_thunder_crack")
    return buf, 2, False


def sfx_heartbeat_thump(seed: int = 4027) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.72
    n = int(round(dur * SR))
    buf = np.zeros(n, dtype=np.float64)

    def _beat(t_len: float, f_hi: float, f_lo: float, tau: float) -> np.ndarray:
        m = int(round(t_len * SR))
        t = np.arange(m) / SR
        f = f_lo + (f_hi - f_lo) * np.exp(-t / 0.03)
        body = osc_sine(f, m) * np.exp(-t / tau)
        chest = biquad_df2t(noise_brown(m, rng), "lowpass", 145.0, q=0.9) * np.exp(-t / (tau * 0.7))
        return biquad_df2t((0.88 * body + 0.32 * chest) * np.minimum(1.0, t / 0.01), "lowpass", 180.0, q=0.8)

    lub = _beat(0.24, 72.0, 38.0, 0.072)
    dub = _beat(0.22, 82.0, 44.0, 0.060)
    buf[int(0.02 * SR) : int(0.02 * SR) + len(lub)] += lub
    buf[int(0.28 * SR) : int(0.28 * SR) + len(dub)] += dub * 0.80
    return buf, 1, False


def sfx_whisper_eldritch(seed: int = 4028) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.65
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    lfo = 0.5 + 0.5 * np.sin(2.0 * np.pi * 2.6 * t)
    w_l = biquad_sweep(noise_pink(n, rng), "bandpass", 680.0 + 1850.0 * lfo, q=5.2)
    w_r = biquad_sweep(noise_pink(n, rng), "bandpass", 740.0 + 1650.0 * (1.0 - lfo), q=5.0)
    env = adsr_env(n, 0.25, 0.35, 0.55, 0.55)
    buf = np.stack([w_l * env, w_r * env], axis=0)
    place_event(buf, glass_harmonic_note(73, 1.35, rng, vel=0.36, pan=-0.55), 0.12, 0.42)
    place_event(buf, glass_harmonic_note(74, 1.30, rng, vel=0.34, pan=0.55), 0.18, 0.40)
    buf = stereo_widen(buf, 1.4, haas_ms=6.0)
    buf = apply_sox_fx(buf, ["reverb", "78", "52", "92", "100", "28", "-2"], "sfx_whisper_eldritch")
    return buf, 2, False


def sfx_radio_static(seed: int = 4029) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 0.96
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    hiss = biquad_df2t(noise_white(n, rng), "bandpass", 1850.0, q=1.1)
    # Intermittent squelch / carrier chirp
    gate = np.where(np.sin(2.0 * np.pi * 5.2 * t) > -0.35, 1.0, 0.25)
    crackle = np.where(rng.random(n) > 0.996, rng.uniform(-1.0, 1.0, n) * 2.4, 0.0)
    carrier = osc_sine(1180.0 + 12.0 * np.sin(2.0 * np.pi * 8.0 * t), n) * adsr_env(n, 0.02, 0.15, 0.25, 0.45) * 0.28
    sig = (0.62 * hiss * gate + crackle + carrier) * adsr_env(n, 0.015, 0.08, 0.78, 0.18)
    buf = pan_stereo(biquad_df2t(sig, "bandpass", 1650.0, q=0.75), 0.0)
    return buf, 2, False


def sfx_spell_chant_surge(seed: int = 4030) -> tuple[np.ndarray, int, bool]:
    rng = make_rng(seed)
    dur = 1.65
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    buf = np.zeros((2, n), dtype=np.float64)
    # Rising formant choir-like arcane surge + chime burst
    f_low = np.linspace(110.0, 165.0, n)
    chord = (
        0.5 * osc_saw(f_low, n)
        + 0.4 * osc_saw(f_low * 1.498, n)
        + 0.35 * osc_saw(f_low * 1.189, n)
    )
    chant = biquad_sweep(chord, "bandpass", np.linspace(380.0, 1450.0, n), q=2.6) * adsr_env(n, 0.42, 0.25, 0.55, 0.58)
    buf += pan_stereo(chant, 0.0) * 0.72
    sub = osc_sine(np.linspace(48.0, 72.0, n), n) * adsr_env(n, 0.38, 0.25, 0.5, 0.55)
    buf += pan_stereo(sub, 0.0) * 0.62
    for st, m, pan in [(0.35, 69, -0.35), (0.50, 74, 0.35), (0.65, 81, 0.0)]:
        place_event(buf, glass_harmonic_note(m, 0.95, rng, vel=0.68, pan=pan), st, 0.55)
    buf = stereo_widen(buf, 1.32)
    buf = apply_sox_fx(buf, ["reverb", "72", "55", "90", "100", "26", "-2"], "sfx_spell_chant_surge")
    return buf, 2, False


SFX_V55_LIST = [
    ("gun_revolver", sfx_gun_revolver, 4001),
    ("gun_shotgun", sfx_gun_shotgun, 4002),
    ("gun_rifle", sfx_gun_rifle, 4003),
    ("shell_casing", sfx_shell_casing, 4004),
    ("blade_draw", sfx_blade_draw, 4005),
    ("blade_slash", sfx_blade_slash, 4006),
    ("heavy_blunt", sfx_heavy_blunt, 4007),
    ("armor_ricochet", sfx_armor_ricochet, 4008),
    ("hit_flesh", sfx_hit_flesh, 4009),
    ("crit_gong", sfx_crit_gong, 4010),
    ("fumble_shatter", sfx_fumble_shatter, 4011),
    ("monster_roar_deep", sfx_monster_roar_deep, 4012),
    ("monster_shriek", sfx_monster_shriek, 4013),
    ("monster_slither", sfx_monster_slither, 4014),
    ("monster_claw_rip", sfx_monster_claw_rip, 4015),
    ("monster_death", sfx_monster_death, 4016),
    ("dice_cup_shake", sfx_dice_cup_shake, 4017),
    ("dice_roll_clack", sfx_dice_roll_clack, 4018),
    ("dice_lock_tens", sfx_dice_lock_tens, 4019),
    ("dice_lock_units", sfx_dice_lock_units, 4020),
    ("psych_insight", sfx_psych_insight, 4021),
    ("clue_stamp", sfx_clue_stamp, 4022),
    ("page_flip", sfx_page_flip, 4023),
    ("lantern_click", sfx_lantern_click, 4024),
    ("door_creak", sfx_door_creak, 4025),
    ("thunder_crack", sfx_thunder_crack, 4026),
    ("heartbeat_thump", sfx_heartbeat_thump, 4027),
    ("whisper_eldritch", sfx_whisper_eldritch, 4028),
    ("radio_static", sfx_radio_static, 4029),
    ("spell_chant_surge", sfx_spell_chant_surge, 4030),
]


def generate_all(only: list[str] | None = None) -> dict[str, dict[str, float]]:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    only_set = set(only) if only else None
    results: dict[str, dict[str, float]] = {}
    for name, fn, seed in SFX_V55_LIST:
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
            vorbis_q=3.5,
            is_short_sfx=is_short,
        )
        results[name] = stats
        print(
            f"[sfx+] {out_path.name:<24} dur={stats['duration']:.2f}s size={stats['size_kb']:5.1f}KB "
            f"LUFS={stats['lufs']:6.2f} peak={stats['max_db']:6.2f}dBFS",
            flush=True,
        )
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Generate +30 v5.5 studio foley/combat/horror SFX.")
    parser.add_argument("--only", nargs="*", help="Optional subset of SFX names.")
    args = parser.parse_args()
    generate_all(only=args.only)
