"""Wave 1 Cinematic Audio & Foley Expansion (+23 new + 2 upgraded = 25 crafted OGGs).

Tactical Firearms & Combat (8):
  revolver_reload, shotgun_pump, cover_duck, fire_ignite, burn_sizzle,
  stun_bell, monster_charge, critical_slash_boom
CoC Drama & Investigation (9):
  psych_catch_sting, push_roll_tension, luck_burn_chime, madness_onset,
  madness_glitch, trust_up (upgraded cello chime), trust_down (upgraded dissonant pluck),
  wax_stamp_thud, uv_lantern_hum
World & Props (8):
  map_unfold, compass_click, helicopter_distant, boat_horn_fog,
  glass_break, chain_rattle, book_slam, codex_unlock
"""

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
    unison_pad,
)

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "audio" / "sfx"


def _wood_tap(dur_s: float, f0: float, rng: np.random.Generator, brightness: float = 1200.0) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    body = (
        0.72 * np.sin(2.0 * np.pi * f0 * t) * np.exp(-t / 0.014)
        + 0.28 * np.sin(2.0 * np.pi * (f0 * 2.40) * t) * np.exp(-t / 0.007)
    )
    snap = biquad_df2t(noise_pink(n, rng), "bandpass", brightness, q=1.9) * np.exp(-t / 0.0055)
    return (body + 0.55 * snap) * np.minimum(1.0, t / 0.0007)


def _metal_clink(dur_s: float, freqs: list[float], rng: np.random.Generator, decay_s: float = 0.032) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    sig = np.zeros(n, dtype=np.float64)
    for i, f in enumerate(freqs):
        if f >= SR * 0.45:
            continue
        sig += (0.72 / (1.0 + 0.46 * i)) * np.sin(2.0 * np.pi * f * t + float(rng.uniform(0, 6.28))) * np.exp(
            -t / (decay_s / (1.0 + 0.28 * i))
        )
    snap = biquad_df2t(noise_white(n, rng), "bandpass", min(freqs[-1] * 0.72, 8200.0), q=2.8) * np.exp(-t / 0.0038)
    return (sig + 0.45 * snap) * np.minimum(1.0, t / 0.0004)


# ---------------------------------------------------------------------------
# Tactical Firearms & Combat (8)
# ---------------------------------------------------------------------------

def sfx_revolver_reload(seed: int = 5001) -> tuple[np.ndarray, int, bool]:
    """Crisp cylinder swing-out, 6 brass round clicks, and decisive snap-shut."""
    rng = make_rng(seed)
    dur = 1.48
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    # Latch release & cylinder swing-out
    place_event(buf, pan_stereo(_metal_clink(0.08, [1680.0, 3120.0, 5200.0], rng, 0.014), -0.18), 0.02, 0.75)
    place_event(buf, pan_stereo(_wood_tap(0.07, 360.0, rng, 1200.0), -0.12), 0.07, 0.45)
    # 6 brass cartridges dropping into steel chambers
    for i in range(6):
        st = 0.19 + i * 0.155 + float(rng.uniform(-0.01, 0.01))
        f0 = 3250.0 + i * 110.0 + float(rng.uniform(-80.0, 80.0))
        pan = -0.22 + i * 0.08
        place_event(buf, pan_stereo(_metal_clink(0.11, [f0 * 0.55, f0, f0 * 1.62], rng, 0.022), pan), st, 0.62)
        place_event(buf, pan_stereo(_wood_tap(0.04, 480.0, rng, 1650.0), pan), st + 0.018, 0.30)
    # Cylinder spin tick & crisp steel snap-shut lock
    place_event(buf, pan_stereo(_metal_clink(0.06, [2400.0, 4400.0], rng, 0.008), 0.06), 1.13, 0.48)
    place_event(buf, pan_stereo(_metal_clink(0.12, [1420.0, 2960.0, 4950.0], rng, 0.020), 0.10), 1.24, 0.96)
    place_event(buf, pan_stereo(_wood_tap(0.08, 290.0, rng, 980.0), 0.0), 1.24, 0.58)
    buf = apply_sox_fx(buf, ["reverb", "18", "46", "48", "100", "8", "-4"], "sfx_revolver_reload")
    return buf, 2, False


def sfx_shotgun_pump(seed: int = 5002) -> tuple[np.ndarray, int, bool]:
    """Heavy two-stroke mechanical pump-action rack (chk-chk!)."""
    rng = make_rng(seed)
    dur = 0.68
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    # Pull back stroke (scrape + ratchet)
    sn1 = int(0.14 * SR)
    slide1 = biquad_sweep(noise_pink(sn1, rng), "bandpass", np.linspace(1100.0, 2400.0, sn1), q=2.2) * adsr_env(sn1, 0.01, 0.03, 0.7, 0.05)
    place_event(buf, pan_stereo(slide1, -0.16), 0.02, 0.65)
    place_event(buf, pan_stereo(_metal_clink(0.08, [1280.0, 2540.0, 4120.0], rng, 0.014), -0.14), 0.03, 0.85)
    place_event(buf, pan_stereo(_metal_clink(0.06, [1880.0, 3420.0], rng, 0.010), -0.05), 0.12, 0.72)
    # Forward slam lock
    sn2 = int(0.13 * SR)
    slide2 = biquad_sweep(noise_pink(sn2, rng), "bandpass", np.linspace(2200.0, 950.0, sn2), q=2.1) * adsr_env(sn2, 0.01, 0.03, 0.7, 0.05)
    place_event(buf, pan_stereo(slide2, 0.14), 0.27, 0.72)
    place_event(buf, pan_stereo(_metal_clink(0.11, [1040.0, 2180.0, 3840.0], rng, 0.018), 0.12), 0.34, 0.98)
    place_event(buf, pan_stereo(_wood_tap(0.09, 240.0, rng, 820.0), 0.0), 0.34, 0.65)
    buf = apply_sox_fx(buf, ["reverb", "20", "45", "52", "100", "10", "-3"], "sfx_shotgun_pump")
    return buf, 2, False


def sfx_cover_duck(seed: int = 5003) -> tuple[np.ndarray, int, bool]:
    """Quick heavy-coat fabric whoosh + solid stone/concrete cover thud."""
    rng = make_rng(seed)
    dur = 0.48
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    cloth = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(1450.0, 420.0, n), q=1.2)
    cloth *= np.exp(-((t - 0.11) / 0.068) ** 2)
    thud = osc_sine(48.0 + 95.0 * np.exp(-t / 0.028), n) * np.exp(-t / 0.095)
    grit = biquad_df2t(noise_brown(n, rng), "lowpass", 650.0, q=0.9) * np.exp(-t / 0.065)
    buf = pan_stereo(0.85 * cloth, -0.10)
    place_event(buf, pan_stereo(0.85 * thud + 0.55 * grit, 0.05), 0.14, 0.90)
    buf = apply_sox_fx(buf, ["reverb", "22", "44", "55", "100", "10", "-3"], "sfx_cover_duck")
    return buf, 2, False


def sfx_fire_ignite(seed: int = 5004) -> tuple[np.ndarray, int, bool]:
    """Explosive fuel/molotov ignition whoosh followed by roaring flame crackle."""
    rng = make_rng(seed)
    dur = 1.18
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    boom = osc_sine(44.0 + 115.0 * np.exp(-t / 0.045), n) * adsr_env(n, 0.015, 0.16, 0.28, 0.45)
    whoosh = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(260.0, 1850.0, n) * np.exp(-t / 1.1) + 220.0, q=0.95)
    whoosh *= adsr_env(n, 0.04, 0.18, 0.55, 0.48)
    crackle = np.where(rng.random(n) > 0.992, rng.uniform(0.3, 1.0, n) * rng.choice([-1.0, 1.0], n), 0.0)
    crackle = biquad_df2t(crackle, "bandpass", 2800.0, q=1.0) * adsr_env(n, 0.12, 0.20, 0.65, 0.45)
    buf = stereo_widen(pan_stereo(0.75 * boom + 0.90 * whoosh + 0.62 * crackle, 0.0), 1.24)
    buf = apply_sox_fx(buf, ["reverb", "38", "46", "70", "100", "14", "-3"], "sfx_fire_ignite")
    return buf, 2, False


def sfx_burn_sizzle(seed: int = 5005) -> tuple[np.ndarray, int, bool]:
    """Continuous hot fire/acid burn sizzle with sharp organic pops."""
    rng = make_rng(seed)
    dur = 0.98
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    env = adsr_env(n, 0.06, 0.18, 0.72, 0.34)
    hiss_l = biquad_sweep(noise_white(n, rng), "highpass", 2200.0 + 700.0 * np.sin(2.0 * np.pi * 3.2 * t), q=0.8)
    hiss_r = biquad_sweep(noise_white(n, rng), "highpass", 2400.0 + 650.0 * np.cos(2.0 * np.pi * 2.9 * t), q=0.8)
    pops = np.where(rng.random(n) > 0.994, rng.uniform(-1.0, 1.0, n) * 2.2, 0.0)
    pops = biquad_df2t(pops, "bandpass", 3600.0, q=1.3)
    buf = np.stack([(0.68 * hiss_l + 0.55 * pops) * env, (0.68 * hiss_r + 0.55 * np.roll(pops, 120)) * env], axis=0)
    buf = apply_sox_fx(buf, ["reverb", "24", "48", "60", "100", "10", "-3"], "sfx_burn_sizzle")
    return buf, 2, False


def sfx_stun_bell(seed: int = 5006) -> tuple[np.ndarray, int, bool]:
    """Sacred Elder Sign resonant bronze stun chime with crystalline shock halo."""
    rng = make_rng(seed)
    dur = 1.55
    n = int(round(dur * SR))
    buf = np.zeros((2, n), dtype=np.float64)
    place_event(buf, bronze_bell_note(62, 1.48, rng, vel=0.88, pan=0.0, distant=False), 0.0, 0.82)
    place_event(buf, bronze_bell_note(74, 1.32, rng, vel=0.72, pan=-0.28, distant=False), 0.025, 0.55)
    place_event(buf, glass_harmonic_note(86, 1.25, rng, vel=0.68, pan=0.30), 0.04, 0.52)
    sub = osc_sine(midi_to_hz(38), n) * adsr_env(n, 0.012, 0.30, 0.35, 0.72)
    place_event(buf, pan_stereo(sub, 0.0), 0.0, 0.58)
    buf = stereo_widen(buf, 1.30)
    buf = apply_sox_fx(buf, ["reverb", "70", "56", "90", "100", "26", "-2"], "sfx_stun_bell")
    return buf, 2, False


def sfx_monster_charge(seed: int = 5007) -> tuple[np.ndarray, int, bool]:
    """Deep sub-bass rising telegraph growl warning of incoming monster heavy attack."""
    rng = make_rng(seed)
    dur = 1.42
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    f = 34.0 + 48.0 * (t / dur) ** 1.4 + 6.0 * np.sin(2.0 * np.pi * 16.0 * t)
    growl = np.tanh(2.2 * (0.65 * osc_saw(f, n) + 0.55 * osc_sine(f * 1.49, n)))
    growl = biquad_sweep(growl, "bandpass", np.linspace(150.0, 520.0, n), q=2.6)
    inhale = biquad_sweep(noise_brown(n, rng), "bandpass", np.linspace(220.0, 880.0, n), q=1.5) * (t / dur)
    env = adsr_env(n, 0.55, 0.25, 0.75, 0.30)
    sub = osc_sine(30.0 + 36.0 * (t / dur), n) * env
    buf = stereo_widen(pan_stereo((0.82 * growl + 0.55 * inhale + 0.75 * sub) * env, 0.0), 1.30)
    buf = apply_sox_fx(buf, ["reverb", "62", "42", "84", "100", "22", "-2"], "sfx_monster_charge")
    return buf, 2, False


def sfx_critical_slash_boom(seed: int = 5008) -> tuple[np.ndarray, int, bool]:
    """Devastating critical slash whip followed by bass shockwave & metallic ring."""
    rng = make_rng(seed)
    dur = 1.25
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    # Sharp diagonal blade whip
    whip = biquad_sweep(noise_white(n, rng), "bandpass", np.linspace(5200.0, 540.0, n), q=1.9) * np.exp(-((t - 0.08) / 0.055) ** 2)
    # Explosive sub impact boom at 0.09s
    bt = np.maximum(t - 0.085, 0.0)
    boom = np.where(t >= 0.085, osc_sine(38.0 + 175.0 * np.exp(-bt / 0.045), n) * np.exp(-bt / 0.28), 0.0)
    buf = pan_stereo(0.92 * whip + 0.98 * boom, 0.0)
    place_event(buf, bronze_bell_note(69, 1.05, rng, vel=0.72, pan=0.18, distant=False), 0.085, 0.42)
    place_event(buf, pan_stereo(_metal_clink(0.32, [2150.0, 4120.0, 6280.0], rng, 0.08), -0.22), 0.085, 0.55)
    buf = stereo_widen(buf, 1.28)
    buf = apply_sox_fx(buf, ["reverb", "56", "46", "84", "100", "22", "-2"], "sfx_crit_slash_boom")
    return buf, 2, False


# ---------------------------------------------------------------------------
# CoC Drama & Investigation (9: 7 new + 2 upgraded trust_up/trust_down)
# ---------------------------------------------------------------------------

def sfx_psych_catch_sting(seed: int = 5009) -> tuple[np.ndarray, int, bool]:
    """Sharp dramatic anime confrontation chord — '识破谎言！'."""
    rng = make_rng(seed)
    dur = 1.38
    n = int(round(dur * SR))
    buf = np.zeros((2, n), dtype=np.float64)
    # Crisp whip-hit attack + dramatic minor-9th piano/bell/brass confrontation chord
    whip = biquad_sweep(noise_white(int(0.18 * SR), rng), "bandpass", np.linspace(4400.0, 920.0, int(0.18 * SR)), q=2.1)
    whip *= np.exp(-np.arange(int(0.18 * SR)) / (0.045 * SR))
    place_event(buf, pan_stereo(whip, 0.0), 0.0, 0.72)
    chord = [(50, -0.35), (57, 0.25), (65, -0.18), (69, 0.30), (76, 0.0)]
    for m, pan in chord:
        place_event(buf, fm_piano_note(m, 1.25, rng, vel=0.88, pan=pan, felt=False), 0.03, 0.58)
    place_event(buf, glass_harmonic_note(81, 1.15, rng, vel=0.72, pan=0.22), 0.04, 0.52)
    place_event(buf, bronze_bell_note(62, 1.22, rng, vel=0.68, pan=-0.18, distant=False), 0.035, 0.48)
    sub = osc_sine(midi_to_hz(38), n) * adsr_env(n, 0.01, 0.25, 0.35, 0.65)
    place_event(buf, pan_stereo(sub, 0.0), 0.03, 0.60)
    buf = stereo_widen(buf, 1.30)
    buf = apply_sox_fx(buf, ["reverb", "54", "50", "82", "100", "22", "-2"], "sfx_psych_catch_sting")
    return buf, 2, False


def sfx_push_roll_tension(seed: int = 5010) -> tuple[np.ndarray, int, bool]:
    """Rising bowed-string dread swell for CoC Push Roll (孤注一掷)."""
    rng = make_rng(seed)
    dur = 1.45
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    p1 = unison_pad(50, dur, rng, n_voices=4, detune_cents=14.0, wave="saw", attack_s=0.95, release_s=0.35)
    p2 = unison_pad(56, dur, rng, n_voices=4, detune_cents=16.0, wave="saw", attack_s=1.05, release_s=0.35)  # tritone dread
    fc = 260.0 + 2200.0 * (t / dur) ** 1.8
    bow = biquad_sweep(0.62 * p1 + 0.58 * p2, "lowpass", fc, q=1.5)
    bow *= adsr_env(n, 0.92, 0.12, 0.85, 0.32)[None, :]
    breath = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(450.0, 2400.0, n), q=2.8) * (t / dur) ** 1.4 * 0.38
    buf = bow + pan_stereo(breath, 0.0)
    buf = stereo_widen(buf, 1.28)
    buf = apply_sox_fx(buf, ["reverb", "60", "50", "84", "100", "24", "-2"], "sfx_push_roll_tension")
    return buf, 2, False


def sfx_luck_burn_chime(seed: int = 5011) -> tuple[np.ndarray, int, bool]:
    """Shimmering gold fortune-twist ascending arpeggio for Spend Luck (燃运改命)."""
    rng = make_rng(seed)
    dur = 1.32
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    notes = [(0.00, 69, -0.35), (0.06, 73, 0.30), (0.12, 76, -0.20), (0.18, 81, 0.22), (0.24, 85, -0.10), (0.30, 88, 0.12)]
    for st, m, pan in notes:
        place_event(buf, glass_harmonic_note(m, 0.92, rng, vel=0.72, pan=pan), st, 0.52)
        place_event(buf, fm_rhodes_note(m - 12, 0.78, rng, vel=0.60, pan=-pan), st, 0.48)
    buf = stereo_widen(buf, 1.32)
    buf = apply_sox_fx(buf, ["reverb", "62", "58", "88", "100", "24", "-2"], "sfx_luck_burn_chime")
    return buf, 2, False


def sfx_madness_onset(seed: int = 5012) -> tuple[np.ndarray, int, bool]:
    """Distorted metallic screech + heavy heartbeat plunge for Bout of Madness."""
    rng = make_rng(seed)
    dur = 1.85
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    screech = np.tanh(2.5 * (osc_saw(np.linspace(980.0, 410.0, n), n) + osc_saw(np.linspace(1042.0, 444.0, n), n)))
    screech = biquad_sweep(screech, "bandpass", np.linspace(3200.0, 720.0, n), q=2.8) * adsr_env(n, 0.04, 0.45, 0.45, 0.72)
    sub = osc_sine(30.0 + 78.0 * np.exp(-t / 0.28), n) * np.exp(-t / 0.72)
    buf = stereo_widen(pan_stereo(0.75 * screech + 0.92 * sub, 0.0), 1.38, haas_ms=6.0)
    # Double panic heartbeat hit
    hb = osc_sine(42.0 + 48.0 * np.exp(-np.arange(int(0.24 * SR)) / (0.04 * SR)), int(0.24 * SR)) * np.exp(
        -np.arange(int(0.24 * SR)) / (0.08 * SR)
    )
    place_event(buf, pan_stereo(hb, 0.0), 0.12, 0.90)
    place_event(buf, pan_stereo(hb * 0.78, 0.0), 0.42, 0.80)
    buf = apply_sox_fx(buf, ["reverb", "74", "45", "92", "100", "28", "-2"], "sfx_madness_onset")
    return buf, 2, False


def sfx_madness_glitch(seed: int = 5013) -> tuple[np.ndarray, int, bool]:
    """Eerie whisper flutter + pitched static stutter on fake hallucination choice."""
    rng = make_rng(seed)
    dur = 0.78
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    stutter = np.where(np.sin(2.0 * np.pi * 17.0 * t + 1.5 * np.sin(2.0 * np.pi * 4.5 * t)) > -0.1, 1.0, 0.12)
    noise_g = biquad_sweep(noise_pink(n, rng), "bandpass", 1200.0 + 1800.0 * np.sin(2.0 * np.pi * 9.0 * t), q=4.0) * stutter
    det = (osc_sine(420.0 + 40.0 * stutter, n) + osc_sine(447.0 - 25.0 * stutter, n)) * 0.25 * stutter
    env = adsr_env(n, 0.03, 0.15, 0.65, 0.28)
    buf = stereo_widen(pan_stereo((0.82 * noise_g + det) * env, 0.0), 1.38, haas_ms=5.0)
    buf = apply_sox_fx(buf, ["reverb", "58", "48", "84", "100", "22", "-2"], "sfx_madness_glitch")
    return buf, 2, False


def sfx_trust_up_cello(seed: int = 5014) -> tuple[np.ndarray, int, bool]:
    """Warm subtle cello/chamber fifth chime when NPC trust rises."""
    rng = make_rng(seed)
    dur = 0.92
    n = int(round(dur * SR))
    buf = np.zeros((2, n), dtype=np.float64)
    c1 = biquad_df2t(unison_pad(55, 0.78, rng, n_voices=3, detune_cents=7.0, wave="saw", attack_s=0.14, release_s=0.38), "lowpass", 1150.0, q=0.7)
    c2 = biquad_df2t(unison_pad(62, 0.84, rng, n_voices=3, detune_cents=7.0, wave="saw", attack_s=0.16, release_s=0.42), "lowpass", 1350.0, q=0.7)
    place_event(buf, c1, 0.0, 0.72)
    place_event(buf, c2, 0.09, 0.78)
    place_event(buf, fm_rhodes_note(74, 0.65, rng, vel=0.55, pan=0.12), 0.12, 0.45)
    buf = apply_sox_fx(buf, ["reverb", "46", "55", "78", "100", "18", "-3"], "sfx_trust_up_cello")
    return buf, 2, False


def sfx_trust_down_pluck(seed: int = 5015) -> tuple[np.ndarray, int, bool]:
    """Cold low dissonant pizzicato pluck when NPC suspicion rises."""
    rng = make_rng(seed)
    dur = 0.82
    n = int(round(dur * SR))
    buf = np.zeros((2, n), dtype=np.float64)
    place_event(buf, fm_piano_note(48, 0.62, rng, vel=0.78, pan=-0.18, felt=True), 0.0, 0.78)
    place_event(buf, fm_piano_note(47, 0.68, rng, vel=0.72, pan=0.18, felt=True), 0.11, 0.80)
    place_event(buf, glass_harmonic_note(61, 0.58, rng, vel=0.36, pan=0.0), 0.08, 0.32)
    buf = apply_sox_fx(buf, ["reverb", "44", "44", "74", "100", "18", "-3"], "sfx_trust_down_pluck")
    return buf, 2, False


def sfx_wax_stamp_thud(seed: int = 5016) -> tuple[np.ndarray, int, bool]:
    """Heavy tactile brass wax-seal stamp pressing firmly into parchment."""
    rng = make_rng(seed)
    dur = 0.52
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    sub = osc_sine(46.0 + 115.0 * np.exp(-t / 0.024), n) * np.exp(-t / 0.095)
    wood = _wood_tap(0.14, 165.0, rng, 580.0)
    wax = biquad_df2t(noise_pink(n, rng), "bandpass", 720.0, q=1.5) * np.exp(-t / 0.032)
    sig = 0.85 * sub + 0.55 * wax
    sig[: len(wood)] += 0.80 * wood
    buf = pan_stereo(np.tanh(1.4 * sig) * np.minimum(1.0, t / 0.0008), 0.0)
    place_event(buf, pan_stereo(_metal_clink(0.08, [1280.0, 2650.0], rng, 0.015), 0.06), 0.0, 0.28)
    buf = apply_sox_fx(buf, ["reverb", "24", "48", "56", "100", "10", "-3"], "sfx_wax_stamp_thud")
    return buf, 2, False


def sfx_uv_lantern_hum(seed: int = 5017) -> tuple[np.ndarray, int, bool]:
    """Subtle electric/oil UV lantern ignition & crystalline hidden-ink reveal shimmer."""
    rng = make_rng(seed)
    dur = 1.05
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    hum = (0.55 * osc_sine(120.0, n) + 0.28 * osc_sine(240.0, n) + 0.14 * osc_tri(360.0, n)) * (
        0.85 + 0.15 * np.sin(2.0 * np.pi * 6.5 * t)
    )
    shimmer = glass_harmonic_note(83, 0.92, rng, vel=0.52, pan=-0.2) + glass_harmonic_note(90, 0.92, rng, vel=0.45, pan=0.2)
    env = adsr_env(n, 0.12, 0.20, 0.70, 0.36)
    buf = pan_stereo(hum * env * 0.42, 0.0)
    place_event(buf, shimmer, 0.04, 0.58)
    place_event(buf, pan_stereo(_metal_clink(0.05, [2200.0, 4100.0], rng, 0.008), -0.10), 0.0, 0.42)
    buf = apply_sox_fx(buf, ["reverb", "46", "56", "78", "100", "18", "-3"], "sfx_uv_lantern_hum")
    return buf, 2, False


# ---------------------------------------------------------------------------
# World & Props (8)
# ---------------------------------------------------------------------------

def sfx_map_unfold(seed: int = 5018) -> tuple[np.ndarray, int, bool]:
    """Crisp heavy antique parchment map unfolding with soft creases."""
    rng = make_rng(seed)
    dur = 0.86
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    f1 = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(550.0, 2150.0, n), q=1.2) * np.exp(-((t - 0.14) / 0.085) ** 2)
    f2 = biquad_sweep(noise_white(n, rng), "bandpass", np.linspace(2600.0, 1050.0, n), q=1.3) * np.exp(-((t - 0.38) / 0.11) ** 2)
    f3 = biquad_sweep(noise_pink(n, rng), "bandpass", np.linspace(1400.0, 620.0, n), q=1.4) * np.exp(-((t - 0.62) / 0.095) ** 2)
    buf = pan_stereo((0.72 * f1 + 0.60 * f2 + 0.52 * f3) * np.minimum(1.0, t / 0.01), 0.0)
    place_event(buf, pan_stereo(_wood_tap(0.09, 210.0, rng, 680.0), 0.05), 0.60, 0.35)
    buf = apply_sox_fx(buf, ["reverb", "24", "52", "58", "100", "10", "-3"], "sfx_map_unfold")
    return buf, 2, False


def sfx_compass_click(seed: int = 5019) -> tuple[np.ndarray, int, bool]:
    """Delicate brass pocket-compass lid click and tiny needle settle."""
    rng = make_rng(seed)
    dur = 0.30
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    place_event(buf, pan_stereo(_metal_clink(0.08, [2380.0, 4120.0, 6450.0], rng, 0.014), 0.0), 0.01, 0.85)
    place_event(buf, pan_stereo(_metal_clink(0.05, [3950.0, 6800.0], rng, 0.009), 0.08), 0.095, 0.38)
    buf = apply_sox_fx(buf, ["reverb", "18", "52", "50", "100", "8", "-4"], "sfx_compass_click")
    return buf, 2, True


def sfx_helicopter_distant(seed: int = 5020) -> tuple[np.ndarray, int, bool]:
    """Distant muffled evacuation helicopter rotor thump across foggy night sky."""
    rng = make_rng(seed)
    dur = 2.00
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    phase = 2.0 * np.pi * np.cumsum(np.linspace(11.5, 13.4, n) / SR)
    chop = (0.5 + 0.5 * np.sin(phase)) ** 2.4
    air = biquad_sweep(noise_brown(n, rng), "lowpass", np.linspace(190.0, 320.0, n), q=0.9) * chop
    sub = osc_sine(np.linspace(46.0, 56.0, n), n) * chop * 0.65
    env = adsr_env(n, 0.45, 0.25, 0.85, 0.55)
    pan_l = np.sqrt(np.clip(0.5 - 0.35 * np.linspace(-0.8, 0.7, n), 0.05, 0.95))
    pan_r = np.sqrt(1.0 - pan_l ** 2)
    sig = (0.95 * air + 0.65 * sub) * env
    buf = np.stack([sig * pan_l, sig * pan_r], axis=0)
    buf = apply_sox_fx(buf, ["reverb", "66", "40", "84", "100", "24", "-3"], "sfx_helicopter_distant")
    return buf, 2, False


def sfx_boat_horn_fog(seed: int = 5021) -> tuple[np.ndarray, int, bool]:
    """Deep mournful harbor ship foghorn echoing through coastal mist."""
    rng = make_rng(seed)
    dur = 2.15
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    f0 = 65.4 + 0.8 * np.sin(2.0 * np.pi * 0.6 * t)  # C2 deep harbor horn
    horn = (
        0.72 * osc_saw(f0, n)
        + 0.48 * osc_saw(f0 * 1.498, n)
        + 0.28 * osc_tri(f0 * 2.0, n)
    )
    horn = biquad_sweep(horn, "lowpass", np.linspace(260.0, 420.0, n) * np.exp(-t / 3.2), q=1.1)
    env = adsr_env(n, 0.28, 0.35, 0.78, 0.78)
    buf = stereo_widen(pan_stereo(horn * env, -0.15), 1.32)
    buf = apply_sox_fx(buf, ["reverb", "86", "38", "94", "100", "32", "-2"], "sfx_boat_horn_fog")
    return buf, 2, False


def sfx_glass_break(seed: int = 5022) -> tuple[np.ndarray, int, bool]:
    """Sharp window pane smash with cascading crystalline shards."""
    rng = make_rng(seed)
    dur = 1.05
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    buf = np.zeros((2, n), dtype=np.float64)
    smash = biquad_df2t(noise_white(n, rng), "highpass", 2100.0, q=0.7) * np.exp(-t / 0.09)
    buf += pan_stereo(smash, 0.0) * 0.80
    for _ in range(14):
        st = float(rng.uniform(0.01, 0.55))
        f0 = float(rng.uniform(2500.0, 6600.0))
        shard = _metal_clink(0.14, [f0, f0 * 1.57, f0 * 2.33], rng, float(rng.uniform(0.016, 0.045)))
        place_event(buf, pan_stereo(shard, float(rng.uniform(-0.75, 0.75))), st, float(rng.uniform(0.26, 0.68)))
    buf = apply_sox_fx(buf, ["reverb", "44", "48", "76", "100", "16", "-2"], "sfx_glass_break")
    return buf, 2, False


def sfx_chain_rattle(seed: int = 5023) -> tuple[np.ndarray, int, bool]:
    """Heavy rusted iron dungeon chains clinking and dragging."""
    rng = make_rng(seed)
    dur = 1.10
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    for i in range(13):
        st = 0.02 + i * 0.072 + float(rng.uniform(-0.018, 0.018))
        f0 = float(rng.uniform(1180.0, 2680.0))
        link = _metal_clink(0.14, [f0, f0 * 1.46, f0 * 2.19], rng, 0.026)
        place_event(buf, pan_stereo(link, float(rng.uniform(-0.55, 0.55))), max(0.0, st), float(rng.uniform(0.45, 0.90)))
    buf = apply_sox_fx(buf, ["reverb", "52", "44", "80", "100", "20", "-3"], "sfx_chain_rattle")
    return buf, 2, False


def sfx_book_slam(seed: int = 5024) -> tuple[np.ndarray, int, bool]:
    """Heavy leather-bound occult grimoire slamming shut onto oak desk."""
    rng = make_rng(seed)
    dur = 0.62
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    pages = biquad_sweep(noise_pink(int(0.18 * SR), rng), "bandpass", np.linspace(1800.0, 650.0, int(0.18 * SR)), q=1.2)
    pages *= np.exp(-np.arange(int(0.18 * SR)) / (0.045 * SR))
    thump = osc_sine(42.0 + 130.0 * np.exp(-t / 0.025), n) * np.exp(-t / 0.11)
    wood = _wood_tap(0.16, 150.0, rng, 560.0)
    buf = np.zeros((2, n), dtype=np.float64)
    place_event(buf, pan_stereo(pages, -0.10), 0.0, 0.62)
    place_event(buf, pan_stereo(0.92 * thump, 0.0), 0.055, 0.92)
    place_event(buf, pan_stereo(wood, 0.05), 0.055, 0.85)
    buf = apply_sox_fx(buf, ["reverb", "34", "48", "66", "100", "14", "-3"], "sfx_book_slam")
    return buf, 2, False


def sfx_codex_unlock(seed: int = 5025) -> tuple[np.ndarray, int, bool]:
    """Mystic arcane chime when unlocking a new Bestiary / Codex entry."""
    rng = make_rng(seed)
    dur = 1.55
    buf = np.zeros((2, int(round(dur * SR))), dtype=np.float64)
    # Velvet shimmer + rising D Dorian mystic bell triad
    notes = [(0.00, 62, -0.32), (0.11, 69, 0.28), (0.22, 74, -0.16), (0.34, 79, 0.20), (0.46, 86, 0.0)]
    for st, m, pan in notes:
        place_event(buf, glass_harmonic_note(m, 1.05, rng, vel=0.66, pan=pan), st, 0.56)
        place_event(buf, bronze_bell_note(m - 12, 0.98, rng, vel=0.45, pan=-pan, distant=False), st + 0.01, 0.34)
    sub = osc_sine(midi_to_hz(38), int(1.25 * SR)) * adsr_env(int(1.25 * SR), 0.04, 0.30, 0.35, 0.65)
    place_event(buf, pan_stereo(sub, 0.0), 0.0, 0.45)
    buf = stereo_widen(buf, 1.32)
    buf = apply_sox_fx(buf, ["reverb", "66", "56", "88", "100", "26", "-2"], "sfx_codex_unlock")
    return buf, 2, False


SFX_WAVE1_LIST = [
    ("revolver_reload", sfx_revolver_reload, 5001),
    ("shotgun_pump", sfx_shotgun_pump, 5002),
    ("cover_duck", sfx_cover_duck, 5003),
    ("fire_ignite", sfx_fire_ignite, 5004),
    ("burn_sizzle", sfx_burn_sizzle, 5005),
    ("stun_bell", sfx_stun_bell, 5006),
    ("monster_charge", sfx_monster_charge, 5007),
    ("critical_slash_boom", sfx_critical_slash_boom, 5008),
    ("psych_catch_sting", sfx_psych_catch_sting, 5009),
    ("push_roll_tension", sfx_push_roll_tension, 5010),
    ("luck_burn_chime", sfx_luck_burn_chime, 5011),
    ("madness_onset", sfx_madness_onset, 5012),
    ("madness_glitch", sfx_madness_glitch, 5013),
    ("trust_up", sfx_trust_up_cello, 5014),
    ("trust_down", sfx_trust_down_pluck, 5015),
    ("wax_stamp_thud", sfx_wax_stamp_thud, 5016),
    ("uv_lantern_hum", sfx_uv_lantern_hum, 5017),
    ("map_unfold", sfx_map_unfold, 5018),
    ("compass_click", sfx_compass_click, 5019),
    ("helicopter_distant", sfx_helicopter_distant, 5020),
    ("boat_horn_fog", sfx_boat_horn_fog, 5021),
    ("glass_break", sfx_glass_break, 5022),
    ("chain_rattle", sfx_chain_rattle, 5023),
    ("book_slam", sfx_book_slam, 5024),
    ("codex_unlock", sfx_codex_unlock, 5025),
]


def generate_all(only: list[str] | None = None) -> dict[str, dict[str, float]]:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    only_set = set(only) if only else None
    results: dict[str, dict[str, float]] = {}
    for name, fn, seed in SFX_WAVE1_LIST:
        if only_set is not None and name not in only_set:
            continue
        audio, ch, is_short = fn(seed)
        out_path = OUT_DIR / f"{name}.ogg"
        stats = encode_mastered_ogg(
            audio,
            out_path,
            target_lufs=-16.0,
            tag=f"sfx_w1_{name}",
            channels=ch,
            peak_ceiling_db=-1.7,
            vorbis_q=3.5,
            is_short_sfx=is_short,
        )
        results[name] = stats
        print(
            f"[w1] {out_path.name:<26} dur={stats['duration']:.2f}s size={stats['size_kb']:5.1f}KB "
            f"LUFS={stats['lufs']:6.2f} peak={stats['max_db']:6.2f}dBFS",
            flush=True,
        )
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Generate Wave 1 25 cinematic Foley/sting SFX.")
    parser.add_argument("--only", nargs="*", help="Optional subset of SFX names.")
    args = parser.parse_args()
    generate_all(only=args.only)
