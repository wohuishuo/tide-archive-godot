"""Procedural ambience loop generator for Tide Archive (5 OGG loops)."""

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
    encode_mastered_ogg,
    make_rng,
    make_seamless_loop,
    noise_brown,
    noise_pink,
    osc_sine,
    pan_stereo,
    place_event,
    stereo_widen,
)

ROOT = Path(r"C:\Users\艾莉\Documents\Codex\2026-11-28\tide-archive-godot-github-log-app")
OUT_DIR = ROOT / "audio"
AMB_SUBDIR = ROOT / "audio" / "ambience"


def build_bell_wind(seed: int = 2001) -> tuple[np.ndarray, float]:
    """Mountain town cold fog wind (36s, seamless loop)."""
    rng = make_rng(seed)
    loop_s = 36.0
    xfade_s = 3.0
    total_s = loop_s + xfade_s
    n = int(round(total_s * SR))
    t = np.arange(n) / SR

    # Layer 1: Deep cold mountain valley air rumble
    low_air = np.stack([noise_brown(n, rng), noise_brown(n, rng)], axis=0)
    low_air = biquad_sweep(low_air, "lowpass", 150.0 + 50.0 * np.sin(2.0 * np.pi * 0.08 * t), q=0.7) * 0.48

    # Layer 2: Eaves / ridge whistling wind gusts (swept resonant bandpass)
    gust_l = noise_pink(n, rng)
    gust_r = noise_pink(n, rng)
    fc_l = 290.0 + 210.0 * (0.5 + 0.5 * np.sin(2.0 * np.pi * 0.11 * t + 0.4)) + 75.0 * np.sin(2.0 * np.pi * 0.27 * t)
    fc_r = 310.0 + 230.0 * (0.5 + 0.5 * np.sin(2.0 * np.pi * 0.095 * t + 1.9)) + 70.0 * np.sin(2.0 * np.pi * 0.23 * t)
    whistle_l = biquad_sweep(gust_l, "bandpass", fc_l, q=4.2) * (0.35 + 0.35 * np.sin(2.0 * np.pi * 0.11 * t))
    whistle_r = biquad_sweep(gust_r, "bandpass", fc_r, q=4.0) * (0.35 + 0.35 * np.sin(2.0 * np.pi * 0.095 * t + 1.2))
    whistle = np.stack([whistle_l, whistle_r], axis=0)

    # Layer 3: High icy fog hiss
    mist = np.stack([noise_pink(n, rng), noise_pink(n, rng)], axis=0)
    mist = biquad_sweep(mist, "bandpass", 1650.0 + 450.0 * np.sin(2.0 * np.pi * 0.07 * t), q=0.9) * 0.16

    mix = low_air + 0.90 * whistle + mist
    mix = stereo_widen(mix, width=1.25)
    mix = apply_sox_fx(mix, ["reverb", "52", "45", "78", "100", "20", "-3", "gain", "-n", "-3"], "amb_bell_wind")
    return make_seamless_loop(mix, loop_s, xfade_s), loop_s


def _cicada_chirp(dur_s: float, base_hz: float, rng: np.random.Generator, pan: float) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    pulse_hz = rng.uniform(14.0, 22.0)
    am = 0.5 * (1.0 + np.sin(2.0 * np.pi * pulse_hz * t)) ** 1.5
    carrier = np.sin(2.0 * np.pi * base_hz * t + 0.4 * np.sin(2.0 * np.pi * (base_hz * 0.5) * t))
    env = adsr_env(n, attack_s=dur_s * 0.25, decay_s=0.05, sustain=0.85, release_s=dur_s * 0.3)
    sig = biquad_df2t(carrier * am * env, "bandpass", base_hz, q=3.0)
    return pan_stereo(sig, pan)


def _branch_creak(dur_s: float, rng: np.random.Generator, pan: float) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    # Stick-slip micro-impulses into resonant wood filter
    rate = rng.uniform(18.0, 36.0)
    trig = np.sin(2.0 * np.pi * rate * t * (1.0 - 0.35 * t / dur_s))
    imp = np.where(np.diff(np.sign(trig), prepend=0.0) > 0, 1.0, 0.0)
    # Add micro noise
    raw = imp * 0.7 + 0.15 * noise_pink(n, rng)
    fc = rng.uniform(260.0, 480.0)
    wood = biquad_df2t(raw, "bandpass", fc, q=7.5)
    env = adsr_env(n, attack_s=0.08, decay_s=0.1, sustain=0.65, release_s=0.25)
    return pan_stereo(wood * env, pan)


def build_bell_forest(seed: int = 2002) -> tuple[np.ndarray, float]:
    """Night forest rustle + distant cicada/branch creaks (38s, seamless loop)."""
    rng = make_rng(seed)
    loop_s = 38.0
    xfade_s = 3.0
    total_s = loop_s + xfade_s
    n = int(round(total_s * SR))
    t = np.arange(n) / SR

    # Soft canopy rustle
    canopy = np.stack([noise_pink(n, rng), noise_pink(n, rng)], axis=0)
    swell = 0.45 + 0.55 * (0.5 + 0.5 * np.sin(2.0 * np.pi * 0.13 * t + 0.5))
    canopy = biquad_sweep(canopy, "bandpass", 1100.0 + 550.0 * np.sin(2.0 * np.pi * 0.09 * t), q=0.85) * swell[None, :] * 0.28

    # Night forest floor low air
    floor = np.stack([noise_brown(n, rng), noise_brown(n, rng)], axis=0)
    floor = biquad_sweep(floor, "lowpass", 180.0, q=0.7) * 0.32

    # Distant cicadas / night insects
    insects = np.zeros((2, n), dtype=np.float64)
    cur = 0.8
    while cur < total_s - 2.2:
        dur = float(rng.uniform(0.9, 1.8))
        hz = float(rng.uniform(3850.0, 4650.0))
        pan = float(rng.uniform(-0.8, 0.8))
        place_event(insects, _cicada_chirp(dur, hz, rng, pan), cur, gain=float(rng.uniform(0.14, 0.26)))
        cur += float(rng.uniform(1.4, 3.2))

    # Occasional distant wooden branch creaks
    creaks = np.zeros((2, n), dtype=np.float64)
    for st in [4.5, 13.2, 22.8, 31.4]:
        place_event(creaks, _branch_creak(float(rng.uniform(0.65, 1.1)), rng, float(rng.uniform(-0.7, 0.7))), st, gain=0.45)

    mix = floor + canopy + insects + creaks
    mix = stereo_widen(mix, width=1.25)
    mix = apply_sox_fx(mix, ["reverb", "56", "55", "82", "100", "22", "-3", "gain", "-n", "-3"], "amb_bell_forest")
    return make_seamless_loop(mix, loop_s, xfade_s), loop_s


def _water_drop(rng: np.random.Generator, pan: float) -> np.ndarray:
    dur_s = float(rng.uniform(0.032, 0.055))
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    f0 = float(rng.uniform(680.0, 1950.0))
    # Classic upward chirp of collapsing air bubble in water
    freq = f0 * (1.0 + 0.85 * (t / dur_s) ** 1.3)
    drop = osc_sine(freq, n) * np.exp(-t / (dur_s * 0.32)) * np.minimum(1.0, t / 0.0015)
    return pan_stereo(drop, pan)


def build_bell_cave(seed: int = 2003) -> tuple[np.ndarray, float]:
    """Subterranean dripping water + deep cavern resonance (36s, seamless loop)."""
    rng = make_rng(seed)
    loop_s = 36.0
    xfade_s = 3.0
    total_s = loop_s + xfade_s
    n = int(round(total_s * SR))
    t = np.arange(n) / SR

    # Deep cavern formant resonance
    cavern = np.stack([noise_brown(n, rng), noise_brown(n, rng)], axis=0)
    r1 = biquad_sweep(cavern, "bandpass", 92.0 + 18.0 * np.sin(2.0 * np.pi * 0.06 * t), q=3.2) * 0.55
    r2 = biquad_sweep(cavern, "bandpass", 215.0 + 35.0 * np.sin(2.0 * np.pi * 0.045 * t), q=2.6) * 0.26
    air = biquad_sweep(np.stack([noise_pink(n, rng), noise_pink(n, rng)], axis=0), "lowpass", 420.0, q=0.7) * 0.14

    # Subterranean drips
    drips = np.zeros((2, n), dtype=np.float64)
    cur = 0.6
    while cur < total_s - 2.0:
        pan = float(rng.uniform(-0.85, 0.85))
        gain = float(rng.uniform(0.32, 0.72))
        place_event(drips, _water_drop(rng, pan), cur, gain=gain)
        if rng.random() < 0.28:
            # Double bounce drip
            place_event(drips, _water_drop(rng, pan * 0.8), cur + float(rng.uniform(0.14, 0.28)), gain=gain * 0.55)
        cur += float(rng.uniform(0.75, 2.5))

    # Run drips through deep cavern reverb separately so cavern air stays clean & drips echo richly
    drips_wet = apply_sox_fx(drips, ["reverb", "86", "40", "96", "100", "28", "-1", "gain", "-n", "-3"], "amb_cave_drips")
    # Match length if sox adjusted slightly
    drips_wet = drips_wet[:, :n]
    if drips_wet.shape[1] < n:
        drips_wet = np.pad(drips_wet, ((0, 0), (0, n - drips_wet.shape[1])))

    mix = r1 + r2 + air + 0.85 * drips_wet
    mix = stereo_widen(mix, width=1.28)
    mix = apply_sox_fx(mix, ["gain", "-n", "-3"], "amb_bell_cave")
    return make_seamless_loop(mix, loop_s, xfade_s), loop_s


def build_amb_blizzard(seed: int = 2004) -> tuple[np.ndarray, float]:
    """Howling alpine snowstorm blizzard with sweeping icy gusts & creaking eaves (40s, seamless loop)."""
    rng = make_rng(seed)
    loop_s = 40.0
    xfade_s = 3.0
    total_s = loop_s + xfade_s
    n = int(round(total_s * SR))
    t = np.arange(n) / SR

    # Deep sub-zero snow wall roar
    roar = np.stack([noise_brown(n, rng), noise_brown(n, rng)], axis=0)
    roar = biquad_sweep(roar, "lowpass", 190.0 + 95.0 * np.sin(2.0 * np.pi * 0.08 * t), q=0.8) * 0.65

    # Howling storm ridge whistles (dual out-of-phase sweeping formants)
    howl_l = biquad_sweep(
        noise_pink(n, rng),
        "bandpass",
        420.0 + 290.0 * (0.5 + 0.5 * np.sin(2.0 * np.pi * 0.125 * t)) + 110.0 * np.sin(2.0 * np.pi * 0.31 * t),
        q=4.6,
    ) * (0.45 + 0.45 * np.sin(2.0 * np.pi * 0.125 * t + 0.2))
    howl_r = biquad_sweep(
        noise_pink(n, rng),
        "bandpass",
        450.0 + 310.0 * (0.5 + 0.5 * np.sin(2.0 * np.pi * 0.11 * t + 1.6)) + 95.0 * np.sin(2.0 * np.pi * 0.29 * t),
        q=4.4,
    ) * (0.45 + 0.45 * np.sin(2.0 * np.pi * 0.11 * t + 1.3))
    howl = np.stack([howl_l, howl_r], axis=0)

    # Sleet / frozen ice-crystal spray against glass
    sleet = np.stack([noise_pink(n, rng), noise_pink(n, rng)], axis=0)
    sleet_env = 0.35 + 0.65 * (0.5 + 0.5 * np.sin(2.0 * np.pi * 0.19 * t + 0.8)) ** 2
    sleet = biquad_sweep(sleet, "bandpass", 2400.0 + 900.0 * np.sin(2.0 * np.pi * 0.09 * t), q=1.1) * sleet_env[None, :] * 0.24

    mix = roar + 0.95 * howl + sleet
    mix = stereo_widen(mix, width=1.32)
    mix = apply_sox_fx(mix, ["reverb", "58", "46", "82", "100", "20", "-3", "gain", "-n", "-3"], "amb_blizzard")
    return make_seamless_loop(mix, loop_s, xfade_s), loop_s


def build_amb_abyss_depths(seed: int = 2005) -> tuple[np.ndarray, float]:
    """Deep-sea abyssal pressure drone, submerged tidal surge, distant whale-like leviathan groans (40s)."""
    rng = make_rng(seed)
    loop_s = 40.0
    xfade_s = 3.0
    total_s = loop_s + xfade_s
    n = int(round(total_s * SR))
    t = np.arange(n) / SR

    # Crushing ocean depth sub-pressure bed
    depth = np.stack([noise_brown(n, rng), noise_brown(n, rng)], axis=0)
    depth = biquad_sweep(depth, "lowpass", 115.0 + 42.0 * np.sin(2.0 * np.pi * 0.06 * t), q=1.2) * 0.78

    # Slow muffled tidal wash
    surge = np.stack([noise_pink(n, rng), noise_pink(n, rng)], axis=0)
    surge_env = 0.40 + 0.60 * (0.5 + 0.5 * np.sin(2.0 * np.pi * 0.075 * t)) ** 1.6
    surge = biquad_sweep(surge, "bandpass", 220.0 + 130.0 * np.sin(2.0 * np.pi * 0.05 * t), q=1.0) * surge_env[None, :] * 0.45

    # Distant abyssal pressure hum / harmonic groans
    groans = np.zeros((2, n), dtype=np.float64)
    for st, dur, f_hi, f_lo, pan in [
        (3.5, 6.5, 86.0, 52.0, -0.45),
        (16.0, 8.0, 74.0, 44.0, 0.42),
        (30.0, 6.0, 92.0, 58.0, -0.18),
    ]:
        gn = int(round(dur * SR))
        gt = np.arange(gn) / SR
        gf = f_lo + (f_hi - f_lo) * (1.0 - gt / dur) ** 1.4 + 1.8 * np.sin(2.0 * np.pi * 0.45 * gt)
        gsig = 0.65 * osc_sine(gf, gn) + 0.35 * osc_sine(gf * 1.5, gn)
        gsig = biquad_df2t(gsig, "lowpass", 260.0, q=0.9) * adsr_env(gn, 1.4, 0.8, 0.7, 2.0)
        place_event(groans, pan_stereo(gsig, pan), st, gain=0.45)

    # Occasional deep-water bubbles
    bubbles = np.zeros((2, n), dtype=np.float64)
    cur = 1.4
    while cur < total_s - 2.0:
        pan = float(rng.uniform(-0.8, 0.8))
        place_event(bubbles, _water_drop(rng, pan), cur, gain=float(rng.uniform(0.18, 0.38)))
        cur += float(rng.uniform(1.8, 4.2))
    bubbles = biquad_df2t(bubbles, "lowpass", 950.0, q=0.7)

    mix = depth + surge + groans + bubbles
    mix = stereo_widen(mix, width=1.35)
    mix = apply_sox_fx(mix, ["reverb", "84", "42", "92", "100", "26", "-2", "gain", "-n", "-3"], "amb_abyss_depths")
    return make_seamless_loop(mix, loop_s, xfade_s), loop_s


AMBIENCES = [
    ("bell_wind", build_bell_wind, 2001, OUT_DIR),
    ("bell_forest", build_bell_forest, 2002, OUT_DIR),
    ("bell_cave", build_bell_cave, 2003, OUT_DIR),
    ("amb_blizzard", build_amb_blizzard, 2004, AMB_SUBDIR),
    ("amb_abyss_depths", build_amb_abyss_depths, 2005, AMB_SUBDIR),
]


def generate_all(only: list[str] | None = None) -> dict[str, dict[str, float]]:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    AMB_SUBDIR.mkdir(parents=True, exist_ok=True)
    only_set = set(only) if only else None
    results: dict[str, dict[str, float]] = {}
    for name, fn, seed, target_dir in AMBIENCES:
        if only_set is not None and name not in only_set:
            continue
        print(f"[ambience] synthesizing {name}...", flush=True)
        audio, _ = fn(seed)
        out_path = target_dir / f"{name}.ogg"
        stats = encode_mastered_ogg(
            audio,
            out_path,
            target_lufs=-21.0,
            tag=f"amb_{name}",
            channels=2,
            peak_ceiling_db=-1.6,
            vorbis_q=3.5,
            is_short_sfx=False,
        )
        results[name] = stats
        print(
            f"  -> {out_path.relative_to(ROOT).as_posix()}: dur={stats['duration']:.2f}s size={stats['size_kb']:.1f}KB "
            f"LUFS={stats['lufs']:.2f} peak={stats['max_db']:.2f}dBFS",
            flush=True,
        )
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Generate procedural ambience loops.")
    parser.add_argument("--only", nargs="*", help="Optional ambience names to synthesize.")
    args = parser.parse_args()
    generate_all(only=args.only)
