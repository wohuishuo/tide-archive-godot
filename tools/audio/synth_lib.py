"""Shared DSP and encoding utilities for Tide Archive procedural audio."""

from __future__ import annotations

import json
import math
import os
import re
import subprocess
import wave
from pathlib import Path
from typing import Iterable, Sequence

import numpy as np

SR = 44100
TMP_WAV_DIR = Path(r"E:\tide-tmp\audio")


def ensure_dirs(paths: Iterable[Path]) -> None:
    for p in paths:
        p.mkdir(parents=True, exist_ok=True)


def make_rng(seed: int) -> np.random.Generator:
    return np.random.default_rng(seed)


def midi_to_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def db_to_lin(db: float) -> float:
    return 10.0 ** (db / 20.0)


def lin_to_db(lin: float) -> float:
    return 20.0 * math.log10(max(lin, 1e-12))


def to_stereo(x: np.ndarray) -> np.ndarray:
    arr = np.asarray(x, dtype=np.float64)
    if arr.ndim == 1:
        return np.stack([arr, arr], axis=0)
    if arr.shape[0] == 2:
        return arr
    if arr.shape[1] == 2:
        return arr.T
    raise ValueError(f"Unexpected audio shape: {arr.shape}")


def pan_stereo(mono: np.ndarray, pan: float = 0.0) -> np.ndarray:
    """Equal-power pan in [-1.0, 1.0]."""
    p = float(np.clip(pan, -1.0, 1.0))
    angle = (p + 1.0) * 0.25 * math.pi
    l_gain = math.cos(angle)
    r_gain = math.sin(angle)
    m = np.asarray(mono, dtype=np.float64)
    return np.stack([m * l_gain, m * r_gain], axis=0)


def stereo_widen(stereo: np.ndarray, width: float = 1.25, haas_ms: float = 0.0) -> np.ndarray:
    s = to_stereo(stereo).copy()
    if haas_ms > 0.0:
        d = int(round(haas_ms * 1e-3 * SR))
        if 0 < d < s.shape[1]:
            s[1] = np.concatenate([np.zeros(d), s[1, :-d]])
    mid = 0.5 * (s[0] + s[1])
    side = 0.5 * (s[0] - s[1]) * width
    return np.stack([mid + side, mid - side], axis=0)


def adsr_env(
    n_samples: int,
    attack_s: float = 0.01,
    decay_s: float = 0.1,
    sustain: float = 0.7,
    release_s: float = 0.2,
    sr: int = SR,
    curve: float = 1.6,
) -> np.ndarray:
    if n_samples <= 0:
        return np.zeros(0, dtype=np.float64)
    a = min(max(int(round(attack_s * sr)), 1), n_samples)
    r = min(max(int(round(release_s * sr)), 1), max(1, n_samples - a))
    d = min(max(int(round(decay_s * sr)), 0), max(0, n_samples - a - r))
    s = max(0, n_samples - a - d - r)

    parts = []
    # Attack
    atk = np.linspace(0.0, 1.0, a, endpoint=False)
    parts.append(atk ** 0.85)
    # Decay
    if d > 0:
        dec = np.linspace(0.0, 1.0, d, endpoint=False)
        parts.append(sustain + (1.0 - sustain) * ((1.0 - dec) ** curve))
    # Sustain
    if s > 0:
        parts.append(np.full(s, sustain, dtype=np.float64))
    # Release
    rel = np.linspace(0.0, 1.0, r, endpoint=True)
    start_val = sustain if (d > 0 or s > 0) else 1.0
    parts.append(start_val * ((1.0 - rel) ** curve))

    env = np.concatenate(parts)
    if len(env) > n_samples:
        env = env[:n_samples]
    elif len(env) < n_samples:
        env = np.pad(env, (0, n_samples - len(env)))
    return env


def _poly_blep(t: np.ndarray, dt: np.ndarray) -> np.ndarray:
    out = np.zeros_like(t)
    m1 = t < dt
    if np.any(m1):
        x = t[m1] / dt[m1]
        out[m1] = x + x - x * x - 1.0
    m2 = t > (1.0 - dt)
    if np.any(m2):
        x = (t[m2] - 1.0) / dt[m2]
        out[m2] = x * x + x + x + 1.0
    return out


def osc_saw(freq: np.ndarray | float, n_samples: int, phase0: float = 0.0, sr: int = SR) -> np.ndarray:
    f = np.broadcast_to(np.asarray(freq, dtype=np.float64), (n_samples,))
    dt = np.clip(f / sr, 1e-6, 0.45)
    phase = (phase0 + np.cumsum(dt)) % 1.0
    raw = 2.0 * phase - 1.0
    return raw - _poly_blep(phase, dt)


def osc_square(
    freq: np.ndarray | float, n_samples: int, duty: float = 0.5, phase0: float = 0.0, sr: int = SR
) -> np.ndarray:
    f = np.broadcast_to(np.asarray(freq, dtype=np.float64), (n_samples,))
    dt = np.clip(f / sr, 1e-6, 0.45)
    phase = (phase0 + np.cumsum(dt)) % 1.0
    raw = np.where(phase < duty, 1.0, -1.0)
    raw = raw + _poly_blep(phase, dt)
    raw = raw - _poly_blep((phase - duty) % 1.0, dt)
    return raw


def osc_tri(freq: np.ndarray | float, n_samples: int, phase0: float = 0.0, sr: int = SR) -> np.ndarray:
    f = np.broadcast_to(np.asarray(freq, dtype=np.float64), (n_samples,))
    dt = np.clip(f / sr, 1e-6, 0.45)
    phase = (phase0 + np.cumsum(dt)) % 1.0
    # 3-harmonic mellow triangle blended with pure sine-tri for clean pad tone without aliasing
    tri = 1.0 - 4.0 * np.abs(np.round(phase - 0.25) - (phase - 0.25))
    return 0.72 * tri + 0.28 * np.sin(2.0 * np.pi * phase)


def osc_sine(freq: np.ndarray | float, n_samples: int, phase0: float = 0.0, sr: int = SR) -> np.ndarray:
    f = np.broadcast_to(np.asarray(freq, dtype=np.float64), (n_samples,))
    phase = 2.0 * np.pi * (phase0 + np.cumsum(f / sr))
    return np.sin(phase)


def noise_white(n_samples: int, rng: np.random.Generator) -> np.ndarray:
    return rng.standard_normal(n_samples)


def noise_pink(n_samples: int, rng: np.random.Generator) -> np.ndarray:
    """1/f pink noise via spectral shaping in FFT domain."""
    w = rng.standard_normal(n_samples)
    spec = np.fft.rfft(w)
    freqs = np.fft.rfftfreq(n_samples, 1.0 / SR)
    scale = 1.0 / np.maximum(freqs, 18.0) ** 0.5
    scale[0] = 0.0
    y = np.fft.irfft(spec * scale, n=n_samples)
    std = np.std(y)
    return y / max(std, 1e-9)


def noise_brown(n_samples: int, rng: np.random.Generator) -> np.ndarray:
    """1/f^2 brown noise with highpass DC stabilization."""
    w = rng.standard_normal(n_samples)
    spec = np.fft.rfft(w)
    freqs = np.fft.rfftfreq(n_samples, 1.0 / SR)
    scale = 1.0 / np.maximum(freqs, 24.0)
    scale[0] = 0.0
    # gentle roll-off below 24 Hz to avoid subsonic drift
    scale *= np.minimum(freqs / 24.0, 1.0)
    y = np.fft.irfft(spec * scale, n=n_samples)
    std = np.std(y)
    return y / max(std, 1e-9)


def rbj_biquad_coeffs(
    ftype: str, fc: np.ndarray | float, q: np.ndarray | float = 0.707, sr: int = SR, gain_db: float = 0.0
) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    """Robert Bristow-Johnson Audio EQ Cookbook biquad coefficients."""
    fc_c = np.clip(np.asarray(fc, dtype=np.float64), 12.0, sr * 0.47)
    q_c = np.maximum(np.asarray(q, dtype=np.float64), 0.1)
    w0 = 2.0 * np.pi * fc_c / sr
    cw0 = np.cos(w0)
    sw0 = np.sin(w0)
    alpha = sw0 / (2.0 * q_c)

    if ftype == "lowpass":
        b0 = (1.0 - cw0) * 0.5
        b1 = 1.0 - cw0
        b2 = (1.0 - cw0) * 0.5
        a0 = 1.0 + alpha
        a1 = -2.0 * cw0
        a2 = 1.0 - alpha
    elif ftype == "highpass":
        b0 = (1.0 + cw0) * 0.5
        b1 = -(1.0 + cw0)
        b2 = (1.0 + cw0) * 0.5
        a0 = 1.0 + alpha
        a1 = -2.0 * cw0
        a2 = 1.0 - alpha
    elif ftype == "bandpass":
        b0 = alpha
        b1 = np.zeros_like(alpha)
        b2 = -alpha
        a0 = 1.0 + alpha
        a1 = -2.0 * cw0
        a2 = 1.0 - alpha
    elif ftype == "notch":
        b0 = np.ones_like(alpha)
        b1 = -2.0 * cw0
        b2 = np.ones_like(alpha)
        a0 = 1.0 + alpha
        a1 = -2.0 * cw0
        a2 = 1.0 - alpha
    elif ftype == "peaking":
        A = 10.0 ** (gain_db / 40.0)
        b0 = 1.0 + alpha * A
        b1 = -2.0 * cw0
        b2 = 1.0 - alpha * A
        a0 = 1.0 + alpha / A
        a1 = -2.0 * cw0
        a2 = 1.0 - alpha / A
    else:
        raise ValueError(f"Unknown biquad type: {ftype}")

    return b0 / a0, b1 / a0, b2 / a0, np.ones_like(a0), a1 / a0, a2 / a0


def biquad_df2t(x: np.ndarray, ftype: str, fc: float, q: float = 0.707, sr: int = SR, gain_db: float = 0.0) -> np.ndarray:
    """Exact time-domain Direct Form II Transposed RBJ biquad for short signals / SFX."""
    b0, b1, b2, _, a1, a2 = rbj_biquad_coeffs(ftype, fc, q, sr, gain_db)
    b0, b1, b2, a1, a2 = float(b0), float(b1), float(b2), float(a1), float(a2)

    def _run_1d(sig: np.ndarray) -> np.ndarray:
        y = np.empty_like(sig, dtype=np.float64)
        z1 = 0.0
        z2 = 0.0
        for i, xi in enumerate(sig):
            yi = b0 * xi + z1
            z1 = b1 * xi - a1 * yi + z2
            z2 = b2 * xi - a2 * yi
            y[i] = yi
        return y

    arr = np.asarray(x, dtype=np.float64)
    if arr.ndim == 1:
        return _run_1d(arr)
    return np.stack([_run_1d(arr[0]), _run_1d(arr[1])], axis=0)


def biquad_sweep(
    x: np.ndarray,
    ftype: str,
    fc: np.ndarray | float,
    q: np.ndarray | float = 0.85,
    sr: int = SR,
    gain_db: float = 0.0,
    n_fft: int = 4096,
    hop: int = 1024,
) -> np.ndarray:
    """Fast time-varying RBJ biquad sweep via WOLA spectral transfer evaluation."""
    arr = np.asarray(x, dtype=np.float64)
    is_1d = arr.ndim == 1
    if is_1d:
        arr = arr[None, :]
    ch, n_orig = arr.shape
    if n_orig == 0:
        return arr[0] if is_1d else arr

    pad = n_fft
    xp = np.pad(arr, ((0, 0), (pad, pad)))
    # Ensure exact divisibility by hop
    rem = (xp.shape[1] - n_fft) % hop
    extra = (hop - rem) % hop
    if extra > 0:
        xp = np.pad(xp, ((0, 0), (0, extra)))

    frames = np.lib.stride_tricks.sliding_window_view(xp, n_fft, axis=1)[:, ::hop, :]
    n_frames = frames.shape[1]

    # Sample fc and q at frame centers
    centers = np.clip(np.arange(n_frames) * hop + n_fft // 2 - pad, 0, max(0, n_orig - 1))
    if np.ndim(fc) == 0:
        fc_f = np.full(n_frames, float(fc), dtype=np.float64)
    else:
        fc_arr = np.asarray(fc, dtype=np.float64)
        fc_f = fc_arr[centers] if len(fc_arr) == n_orig else np.interp(
            np.linspace(0, 1, n_frames), np.linspace(0, 1, len(fc_arr)), fc_arr
        )
    if np.ndim(q) == 0:
        q_f = np.full(n_frames, float(q), dtype=np.float64)
    else:
        q_arr = np.asarray(q, dtype=np.float64)
        q_f = q_arr[centers] if len(q_arr) == n_orig else np.interp(
            np.linspace(0, 1, n_frames), np.linspace(0, 1, len(q_arr)), q_arr
        )

    b0, b1, b2, _, a1, a2 = rbj_biquad_coeffs(ftype, fc_f[:, None], q_f[:, None], sr, gain_db)

    freqs = np.fft.rfftfreq(n_fft, 1.0 / sr)
    w = 2.0 * np.pi * freqs / sr
    z1 = np.exp(-1j * w)[None, :]
    z2 = np.exp(-2j * w)[None, :]
    H = ((b0 + b1 * z1 + b2 * z2) / (1.0 + a1 * z1 + a2 * z2))[None, :, :]

    # Periodic Hann window -> exact COLA for 75% overlap (n_fft / hop = 4 -> sum(win^2) = 1.5)
    win = 0.5 * (1.0 - np.cos(2.0 * np.pi * np.arange(n_fft) / n_fft))
    spec = np.fft.rfft(frames * win[None, None, :], axis=2) * H
    out_frames = np.fft.irfft(spec, n=n_fft, axis=2) * win[None, None, :]

    out = np.zeros_like(xp)
    for i in range(n_frames):
        s = i * hop
        out[:, s : s + n_fft] += out_frames[:, i, :]
    out /= (0.375 * (n_fft / hop))

    res = out[:, pad : pad + n_orig]
    return res[0] if is_1d else res


def unison_pad(
    midi: float,
    dur_s: float,
    rng: np.random.Generator,
    n_voices: int = 5,
    detune_cents: float = 11.0,
    wave: str = "saw",
    attack_s: float = 0.8,
    release_s: float = 1.2,
    lfo_hz: float = 0.14,
) -> np.ndarray:
    n = int(round(dur_s * SR))
    f0 = midi_to_hz(midi)
    offsets = np.linspace(-detune_cents, detune_cents, n_voices)
    pans = np.linspace(-0.75, 0.75, n_voices)
    t = np.arange(n) / SR
    stereo = np.zeros((2, n), dtype=np.float64)
    for idx, (cents, pan) in enumerate(zip(offsets, pans)):
        drift = 1.0 + 0.0012 * np.sin(2.0 * np.pi * (lfo_hz * (0.8 + 0.15 * idx)) * t + rng.uniform(0, 6.28))
        fv = f0 * (2.0 ** (cents / 1200.0)) * drift
        ph = float(rng.uniform(0.0, 1.0))
        if wave == "saw":
            v = osc_saw(fv, n, phase0=ph)
        elif wave == "tri":
            v = osc_tri(fv, n, phase0=ph)
        else:
            v = osc_sine(fv, n, phase0=ph)
        stereo += pan_stereo(v, pan) / n_voices
    env = adsr_env(n, attack_s=attack_s, decay_s=0.4, sustain=0.85, release_s=release_s)
    return stereo * env[None, :]


def fm_piano_note(
    midi: float,
    dur_s: float,
    rng: np.random.Generator,
    vel: float = 0.75,
    pan: float = 0.0,
    felt: bool = True,
) -> np.ndarray:
    """Warm acoustic/felt piano using multi-partial FM + hammer transient."""
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    f0 = midi_to_hz(midi)
    # Decay scales naturally with register
    decay_tau = max(0.7, 3.8 * (60.0 / max(midi, 28.0)) ** 0.85)

    # Slight stretched string inharmonicity
    B = 0.00018 * (2.0 ** ((midi - 60.0) / 18.0))
    f_m = f0 * 2.0 * math.sqrt(1.0 + 4.0 * B)

    mod_idx = (1.6 if felt else 2.8) * vel * np.exp(-t / (0.18 if felt else 0.28))
    mod = mod_idx * np.sin(2.0 * np.pi * f_m * t + float(rng.uniform(0, 6.28)))
    body = np.sin(2.0 * np.pi * f0 * t + mod) * np.exp(-t / decay_tau)

    # Detuned unison string pair for realistic warmth
    body2 = np.sin(2.0 * np.pi * (f0 * 1.0009) * t + 0.65 * mod + 0.4) * np.exp(-t / (decay_tau * 0.95))
    # Subtle 3rd harmonic wooden shimmer
    h3 = 0.16 * vel * np.sin(2.0 * np.pi * (f0 * 3.0 * math.sqrt(1.0 + 9.0 * B)) * t) * np.exp(-t / (decay_tau * 0.38))

    # Soft felt hammer thump
    thump_n = min(n, int(0.035 * SR))
    thump = np.zeros(n, dtype=np.float64)
    if thump_n > 16:
        hn = noise_pink(thump_n, rng)
        hn = biquad_df2t(hn, "bandpass", min(f0 * 2.5, 1600.0), q=1.1)
        thump[:thump_n] = 0.12 * vel * hn * np.exp(-np.arange(thump_n) / (0.008 * SR))

    atk = np.minimum(1.0, t / 0.004)
    rel_n = min(n, int(0.08 * SR))
    rel = np.ones(n, dtype=np.float64)
    rel[-rel_n:] = np.linspace(1.0, 0.0, rel_n) ** 1.5

    sig = (0.55 * body + 0.35 * body2 + h3 + thump) * atk * rel * (0.35 + 0.65 * vel)
    if felt:
        sig = biquad_df2t(sig, "lowpass", min(3200.0, max(950.0, f0 * 5.2)), q=0.65)
    return pan_stereo(sig, pan)


def fm_rhodes_note(
    midi: float, dur_s: float, rng: np.random.Generator, vel: float = 0.7, pan: float = 0.0
) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    f0 = midi_to_hz(midi)
    tau = max(0.8, 2.8 * (60.0 / max(midi, 32.0)) ** 0.5)
    tine = 0.45 * vel * np.sin(2.0 * np.pi * (f0 * 7.0) * t) * np.exp(-t / 0.045)
    mod = (0.9 * vel * np.exp(-t / 0.35)) * np.sin(2.0 * np.pi * (f0 * 1.0) * t)
    warm = np.sin(2.0 * np.pi * f0 * t + mod) * np.exp(-t / tau)
    trem = 0.9 + 0.1 * np.sin(2.0 * np.pi * 3.8 * t)
    atk = np.minimum(1.0, t / 0.003)
    rel_n = min(n, int(0.06 * SR))
    rel = np.ones(n, dtype=np.float64)
    rel[-rel_n:] = np.linspace(1.0, 0.0, rel_n)
    sig = (warm + tine) * trem * atk * rel * vel
    return pan_stereo(sig, pan)


def bronze_bell_note(
    midi: float, dur_s: float, rng: np.random.Generator, vel: float = 0.85, pan: float = 0.0, distant: bool = True
) -> np.ndarray:
    """Inharmonic bronze bell synthesis (hum, prime, tierce, quint, nominal, upper partials)."""
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    f0 = midi_to_hz(midi)
    # Standard church/temple bell modal ratios + slight organic mistuning
    partials = [
        (0.50, 0.55, 1.35),   # Hum
        (1.00, 0.90, 1.00),   # Prime
        (1.19, 0.52, 0.78),   # Minor tierce
        (1.50, 0.38, 0.62),   # Quint
        (2.00, 0.62, 0.48),   # Nominal
        (2.41, 0.24, 0.32),   # Deciem
        (3.01, 0.18, 0.22),   # Twelfth
        (4.06, 0.11, 0.14),   # Double octave
    ]
    base_tau = max(1.4, dur_s * 0.42)
    sig = np.zeros(n, dtype=np.float64)
    for ratio, amp, decay_mul in partials:
        fp = f0 * ratio * (1.0 + rng.uniform(-0.0015, 0.0015))
        if fp >= SR * 0.44:
            continue
        # Subtle FM warble from asymmetric bell wall thickness
        beat = 0.0018 * fp * np.sin(2.0 * np.pi * rng.uniform(0.4, 1.6) * t)
        tau = base_tau * decay_mul
        sig += amp * np.sin(2.0 * np.pi * fp * t + beat + rng.uniform(0, 6.28)) * np.exp(-t / tau)

    # Clapper impact transient
    imp_n = min(n, int(0.06 * SR))
    if imp_n > 16:
        clack = noise_white(imp_n, rng)
        clack = biquad_df2t(clack, "bandpass", min(f0 * 3.2, 2400.0), q=2.2)
        sig[:imp_n] += 0.35 * vel * clack * np.exp(-np.arange(imp_n) / (0.007 * SR))

    atk = np.minimum(1.0, t / (0.012 if distant else 0.003))
    rel_n = min(n, int(0.25 * SR))
    rel = np.ones(n, dtype=np.float64)
    rel[-rel_n:] = np.linspace(1.0, 0.0, rel_n) ** 1.4
    out = sig * atk * rel * vel
    if distant:
        out = biquad_df2t(out, "lowpass", 2400.0, q=0.6)
    return pan_stereo(out, pan)


def glass_harmonic_note(
    midi: float, dur_s: float, rng: np.random.Generator, vel: float = 0.65, pan: float = 0.0
) -> np.ndarray:
    n = int(round(dur_s * SR))
    t = np.arange(n) / SR
    f0 = midi_to_hz(midi)
    env = adsr_env(n, attack_s=min(0.9, dur_s * 0.35), decay_s=0.2, sustain=0.8, release_s=min(1.4, dur_s * 0.45))
    shimmer = 1.0 + 0.003 * np.sin(2.0 * np.pi * rng.uniform(2.5, 4.8) * t)
    s = (
        0.75 * np.sin(2.0 * np.pi * f0 * shimmer * t)
        + 0.22 * np.sin(2.0 * np.pi * (f0 * 2.001) * t + 0.7)
        + 0.08 * np.sin(2.0 * np.pi * (f0 * 3.004) * t + 1.4)
    )
    return pan_stereo(s * env * vel, pan)


def place_event(buf: np.ndarray, event: np.ndarray, start_s: float, gain: float = 1.0) -> None:
    ev = to_stereo(event) * gain
    i0 = int(round(start_s * SR))
    if i0 >= buf.shape[1]:
        return
    if i0 < 0:
        ev = ev[:, -i0:]
        i0 = 0
    n = min(ev.shape[1], buf.shape[1] - i0)
    if n > 0:
        buf[:, i0 : i0 + n] += ev[:, :n]


def make_seamless_loop(stereo_with_overhang: np.ndarray, loop_dur_s: float, xfade_s: float = 3.0) -> np.ndarray:
    """Crossfade overhang tail into loop start using equal-power sin/cos curve."""
    s = to_stereo(stereo_with_overhang)
    loop_n = int(round(loop_dur_s * SR))
    xf_n = int(round(xfade_s * SR))
    if s.shape[1] < loop_n + xf_n:
        # Fallback: crossfade last xf_n into first xf_n
        xf_n = min(xf_n, s.shape[1] // 4)
        core = s[:, : s.shape[1] - xf_n].copy()
        tail = s[:, -xf_n:]
    else:
        core = s[:, :loop_n].copy()
        tail = s[:, loop_n : loop_n + xf_n]

    theta = np.linspace(0.0, 0.5 * np.pi, xf_n, endpoint=True)
    fade_in = np.sin(theta)
    fade_out = np.cos(theta)
    core[:, :xf_n] = core[:, :xf_n] * fade_in[None, :] + tail * fade_out[None, :]
    return core


def soft_limit(audio: np.ndarray, ceiling_db: float = -1.6) -> np.ndarray:
    ceil = db_to_lin(ceiling_db)
    peak = float(np.max(np.abs(audio)))
    if peak <= ceil or peak < 1e-12:
        return audio
    # Smooth tanh soft-clip only above 85% of ceiling, preserving dynamics
    thresh = ceil * 0.82
    mag = np.abs(audio)
    over = np.maximum(mag - thresh, 0.0)
    headroom = ceil - thresh
    limited_mag = np.where(mag > thresh, thresh + headroom * np.tanh(over / headroom), mag)
    return np.sign(audio) * limited_mag


def write_wav(path: Path, audio: np.ndarray, sr: int = SR, channels: int = 2) -> None:
    ensure_dirs([path.parent])
    if channels == 1:
        arr = np.asarray(audio, dtype=np.float64)
        if arr.ndim == 2:
            arr = 0.5 * (arr[0] + arr[1])
        pcm = (np.clip(arr, -1.0, 1.0) * 32767.0).astype(np.int16)
    else:
        st = to_stereo(audio)
        pcm = (np.clip(st.T, -1.0, 1.0) * 32767.0).astype(np.int16)

    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(channels)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())


def read_wav(path: Path) -> tuple[np.ndarray, int]:
    with wave.open(str(path), "rb") as wf:
        ch = wf.getnchannels()
        sr = wf.getframerate()
        raw = wf.readframes(wf.getnframes())
    data = np.frombuffer(raw, dtype=np.int16).astype(np.float64) / 32767.0
    if ch == 2:
        return data.reshape(-1, 2).T, sr
    return data, sr


def apply_sox_fx(audio: np.ndarray, effects: Sequence[str], tag: str, channels: int = 2) -> np.ndarray:
    ensure_dirs([TMP_WAV_DIR])
    in_wav = TMP_WAV_DIR / f"{tag}_in.wav"
    out_wav = TMP_WAV_DIR / f"{tag}_fx.wav"
    write_wav(in_wav, audio, sr=SR, channels=channels)
    cmd = ["sox", str(in_wav), str(out_wav), *effects]
    subprocess.run(cmd, check=True, capture_output=True)
    processed, _ = read_wav(out_wav)
    return processed


def measure_audio(path: Path) -> dict[str, float]:
    """Measure duration, size_kb, integrated LUFS (loudnorm) and peak/mean dBFS (volumedetect)."""
    p_info = subprocess.run(
        ["ffprobe", "-v", "quiet", "-print_format", "json", "-show_format", str(path)],
        check=True,
        capture_output=True,
        text=True,
    )
    dur = float(json.loads(p_info.stdout)["format"]["duration"])

    vd = subprocess.run(
        ["ffmpeg", "-i", str(path), "-af", "volumedetect", "-f", "null", "-"],
        check=True,
        capture_output=True,
        text=True,
    ).stderr
    max_m = re.search(r"max_volume:\s*([-\d.]+)\s*dB", vd)
    mean_m = re.search(r"mean_volume:\s*([-\d.]+)\s*dB", vd)
    max_db = float(max_m.group(1)) if max_m else -99.0
    mean_db = float(mean_m.group(1)) if mean_m else -99.0

    ln = subprocess.run(
        ["ffmpeg", "-i", str(path), "-af", "loudnorm=I=-20:TP=-1.0:LRA=11:print_format=json", "-f", "null", "-"],
        check=True,
        capture_output=True,
        text=True,
    ).stderr
    j_start = ln.rfind("{")
    j_end = ln.rfind("}")
    lufs = float("-inf")
    tp = max_db
    if j_start != -1 and j_end > j_start:
        stats = json.loads(ln[j_start : j_end + 1])
        try:
            lufs = float(stats["input_i"])
            tp = float(stats["input_tp"])
        except (ValueError, KeyError):
            pass

    return {
        "duration": dur,
        "size_kb": path.stat().st_size / 1024.0,
        "lufs": lufs,
        "true_peak_db": tp,
        "max_db": max_db,
        "mean_db": mean_db,
    }


def encode_mastered_ogg(
    audio: np.ndarray,
    out_ogg: Path,
    target_lufs: float,
    tag: str,
    channels: int = 2,
    peak_ceiling_db: float = -1.6,
    vorbis_q: float = 4.0,
    is_short_sfx: bool = False,
) -> dict[str, float]:
    """Normalize loudness linearly (preserving seamless loops), cap peaks, and encode OGG Vorbis."""
    ensure_dirs([TMP_WAV_DIR, out_ogg.parent])
    raw_wav = TMP_WAV_DIR / f"{tag}_raw.wav"
    mast_wav = TMP_WAV_DIR / f"{tag}_mast.wav"

    arr = audio if channels == 1 else to_stereo(audio)
    # Pre-scale away from clipping before measuring
    peak0 = float(np.max(np.abs(arr)))
    if peak0 > 1e-12:
        arr = arr * (0.7 / peak0)
    write_wav(raw_wav, arr, sr=SR, channels=channels)

    stats = measure_audio(raw_wav)
    measured_lvl = stats["lufs"]
    if is_short_sfx or not math.isfinite(measured_lvl) or measured_lvl < -60.0:
        # Short transients (<500ms) bypass 400ms EBU R128 gating reliably via RMS/mean_volume proxy
        measured_lvl = stats["mean_db"] - 1.5

    delta_db = float(np.clip(target_lufs - measured_lvl, -24.0, 24.0))
    scaled = arr * db_to_lin(delta_db)
    scaled = soft_limit(scaled, ceiling_db=peak_ceiling_db)
    write_wav(mast_wav, scaled, sr=SR, channels=channels)

    subprocess.run(
        [
            "ffmpeg",
            "-y",
            "-i",
            str(mast_wav),
            "-c:a",
            "libvorbis",
            "-q:a",
            str(vorbis_q),
            "-ar",
            str(SR),
            str(out_ogg),
        ],
        check=True,
        capture_output=True,
    )
    final_stats = measure_audio(out_ogg)
    # Second-pass trim if Vorbis peak or LUFS drifted slightly off target
    if final_stats["max_db"] > -1.05 or (
        not is_short_sfx and math.isfinite(final_stats["lufs"]) and abs(final_stats["lufs"] - target_lufs) > 1.8
    ):
        fix_db = 0.0
        if not is_short_sfx and math.isfinite(final_stats["lufs"]):
            fix_db = float(np.clip(target_lufs - final_stats["lufs"], -6.0, 6.0))
        if final_stats["max_db"] > -1.05:
            # Cap strictly below -1.0 dBFS accounting for Vorbis transient overshoot
            fix_db = min(fix_db, -1.6 - final_stats["max_db"])
        scaled2 = soft_limit(scaled * db_to_lin(fix_db), ceiling_db=-2.2)
        write_wav(mast_wav, scaled2, sr=SR, channels=channels)
        subprocess.run(
            [
                "ffmpeg",
                "-y",
                "-i",
                str(mast_wav),
                "-c:a",
                "libvorbis",
                "-q:a",
                str(vorbis_q),
                "-ar",
                str(SR),
                str(out_ogg),
            ],
            check=True,
            capture_output=True,
        )
        final_stats = measure_audio(out_ogg)

    return final_stats
