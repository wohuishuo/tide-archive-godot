"""Procedural ambience loop generator for Tide Archive (3 OGG loops)."""

from __future__ import annotations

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


AMBIENCES = [
    ("bell_wind", build_bell_wind, 2001),
    ("bell_forest", build_bell_forest, 2002),
    ("bell_cave", build_bell_cave, 2003),
]


def generate_all() -> dict[str, dict[str, float]]:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    results: dict[str, dict[str, float]] = {}
    for name, fn, seed in AMBIENCES:
        print(f"[ambience] synthesizing {name}...")
        audio, _ = fn(seed)
        out_path = OUT_DIR / f"{name}.ogg"
        stats = encode_mastered_ogg(
            audio,
            out_path,
            target_lufs=-21.0,
            tag=f"amb_{name}",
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
