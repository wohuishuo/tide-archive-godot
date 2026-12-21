"""Studio-grade dark-gothic orchestral music generator for Tide Archive v5.0.

Composes multi-instrument MIDI scores via `mido`, renders authentic sampled acoustic
orchestra/chamber instruments via FluidSynth + GeneralUser-GS SoundFont (`.sf2`),
masters through tailored Spotify `pedalboard` cinema chains (EQ, compression, hall
reverb, subtle tape/chorus warmth), crossfades seamless loops, and encodes 44.1kHz
stereo OGG Vorbis (`-20.0 LUFS`, peak <= `-1.6 dBFS`) for all 13 tracks.
"""

from __future__ import annotations

import argparse
import math
import os
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Callable

import mido
import numpy as np
import pedalboard as pb

from synth_lib import (
    SR,
    TMP_WAV_DIR,
    encode_mastered_ogg,
    make_rng,
    make_seamless_loop,
    read_wav,
)

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "audio" / "music"

DEFAULT_SF2_CANDIDATES = [
    Path(r"E:\tide-tmp\audio-tools\GeneralUser-GS.sf2"),
    Path(r"E:\tide-tmp\audio-tools\FluidR3_GM.sf2"),
]

# General MIDI program numbers (0-indexed)
GM_PIANO = 0
GM_RHODES = 4
GM_HARPSICHORD = 6
GM_CELESTA = 8
GM_MUSIC_BOX = 10
GM_VIBRAPHONE = 11
GM_TUBULAR_BELLS = 14
GM_PIPE_ORGAN = 19
GM_HARMONICA = 22
GM_STEEL_GUITAR = 25
GM_ACOUSTIC_BASS = 32
GM_VIOLA = 41
GM_CELLO = 42
GM_CONTRABASS = 43
GM_TREMOLO_STRINGS = 44
GM_PIZZICATO = 45
GM_HARP = 46
GM_TIMPANI = 47
GM_STRINGS_1 = 48
GM_STRINGS_2 = 49
GM_CHOIR_AAHS = 52
GM_CHOIR_OOHS = 53
GM_TROMBONE = 57
GM_TUBA = 58
GM_FRENCH_HORN = 60
GM_BASS_CLARINET = 71
GM_VIOLIN = 40
GM_PAD_BOWED = 92
GM_WOODBLOCK = 115
GM_TAIKO = 116
GM_HELICOPTER = 125
GM_SYNTH_STRINGS_1 = 50
GM_MUTE_TRUMPET = 59
GM_TENOR_SAX = 66
GM_CHURCH_ORGAN = 19

VORBIS_Q = 2.8  # ~100 kbps VBR stereo — lush orchestral clarity while keeping all 13 tracks <= 9.0 MB


def find_fluidsynth() -> Path:
    env_p = os.environ.get("FLUIDSYNTH_EXE")
    if env_p and Path(env_p).exists():
        return Path(env_p)
    found = shutil.which("fluidsynth")
    if found:
        return Path(found)
    scoop_exe = Path.home() / "scoop" / "apps" / "fluidsynth" / "current" / "bin" / "fluidsynth.exe"
    if scoop_exe.exists():
        return scoop_exe
    raise FileNotFoundError("fluidsynth executable not found. Install via: scoop install extras/fluidsynth")


def find_soundfont() -> Path:
    env_sf = os.environ.get("SOUNDFONT_PATH")
    if env_sf and Path(env_sf).exists():
        return Path(env_sf)
    for cand in DEFAULT_SF2_CANDIDATES:
        if cand.exists():
            return cand
    raise FileNotFoundError(
        "Orchestral SoundFont (.sf2) not found in E:\\tide-tmp\\audio-tools\\GeneralUser-GS.sf2"
    )


class ScoreBuilder:
    """Beat-based multi-channel expressive MIDI score builder."""

    def __init__(self, bpm: float, seed: int = 1001, tpb: int = 480) -> None:
        self.bpm = float(bpm)
        self.tpb = tpb
        self.rng = make_rng(seed)
        self._events: list[tuple[int, int, mido.Message | mido.MetaMessage]] = []
        self._order = 0

    def _beats_to_ticks(self, beats: float) -> int:
        return max(0, int(round(beats * self.tpb)))

    def _push(self, tick: int, msg: mido.Message | mido.MetaMessage) -> None:
        self._order += 1
        self._events.append((max(0, tick), self._order, msg))

    def setup_channel(
        self,
        ch: int,
        program: int | None,
        volume: int = 100,
        pan: int = 64,
        reverb_send: int = 42,
        chorus_send: int = 12,
    ) -> None:
        if program is not None and ch != 9:
            self._push(0, mido.Message("program_change", channel=ch, program=program, time=0))
        self._push(0, mido.Message("control_change", channel=ch, control=7, value=max(0, min(127, volume)), time=0))
        self._push(0, mido.Message("control_change", channel=ch, control=10, value=max(0, min(127, pan)), time=0))
        self._push(0, mido.Message("control_change", channel=ch, control=11, value=115, time=0))
        self._push(0, mido.Message("control_change", channel=ch, control=91, value=max(0, min(127, reverb_send)), time=0))
        self._push(0, mido.Message("control_change", channel=ch, control=93, value=max(0, min(127, chorus_send)), time=0))

    def add_note(
        self,
        ch: int,
        pitch: int,
        start_beat: float,
        dur_beats: float,
        vel: int = 75,
        humanize_beats: float = 0.012,
        vel_jitter: int = 4,
    ) -> None:
        if pitch < 0 or pitch > 127 or dur_beats <= 0.01:
            return
        jt = float(self.rng.uniform(-humanize_beats, humanize_beats)) if humanize_beats > 0 else 0.0
        jv = int(self.rng.integers(-vel_jitter, vel_jitter + 1)) if vel_jitter > 0 else 0
        t0 = self._beats_to_ticks(max(0.0, start_beat + jt))
        t1 = self._beats_to_ticks(max(0.02, start_beat + jt + dur_beats))
        v = max(12, min(124, vel + jv))
        self._push(t0, mido.Message("note_on", channel=ch, note=pitch, velocity=v, time=0))
        self._push(t1, mido.Message("note_off", channel=ch, note=pitch, velocity=0, time=0))

    def add_chord(
        self,
        ch: int,
        notes: list[int],
        start_beat: float,
        dur_beats: float,
        vel: int = 68,
        strum: float = 0.025,
    ) -> None:
        for i, n in enumerate(notes):
            self.add_note(ch, n, start_beat + i * strum, max(0.05, dur_beats - i * strum), vel=vel)

    def add_swell(self, ch: int, start_beat: float, dur_beats: float, lo: int = 68, hi: int = 118, steps: int = 10) -> None:
        for i in range(steps + 1):
            frac = i / float(steps)
            val = int(round(lo + (hi - lo) * math.sin(math.pi * frac)))
            tk = self._beats_to_ticks(start_beat + frac * dur_beats)
            self._push(tk, mido.Message("control_change", channel=ch, control=11, value=max(10, min(127, val)), time=0))

    def add_pedal(self, ch: int, start_beat: float, dur_beats: float) -> None:
        t0 = self._beats_to_ticks(start_beat)
        t1 = self._beats_to_ticks(max(start_beat + 0.05, start_beat + dur_beats - 0.04))
        self._push(t0, mido.Message("control_change", channel=ch, control=64, value=127, time=0))
        self._push(t1, mido.Message("control_change", channel=ch, control=64, value=0, time=0))

    def to_midi(self, total_beats: float) -> mido.MidiFile:
        mid = mido.MidiFile(ticks_per_beat=self.tpb)
        tr = mido.MidiTrack()
        mid.tracks.append(tr)
        tr.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(self.bpm), time=0))

        # Ensure MIDI extends at least to total_beats
        end_tick = self._beats_to_ticks(total_beats + 2.0)
        self._events.sort(key=lambda e: (e[0], e[1]))
        prev_tick = 0
        for tick, _, msg in self._events:
            delta = max(0, tick - prev_tick)
            tr.append(msg.copy(time=delta))
            prev_tick = tick
        if end_tick > prev_tick:
            tr.append(mido.MetaMessage("end_of_track", time=end_tick - prev_tick))
        else:
            tr.append(mido.MetaMessage("end_of_track", time=0))
        return mid


def _render_midi(mid: mido.MidiFile, tag: str, gain: float = 0.65) -> np.ndarray:
    TMP_WAV_DIR.mkdir(parents=True, exist_ok=True)
    mid_path = TMP_WAV_DIR / f"orch_{tag}.mid"
    wav_path = TMP_WAV_DIR / f"orch_{tag}.wav"
    mid.save(str(mid_path))

    fs_exe = find_fluidsynth()
    sf2 = find_soundfont()
    cmd = [
        str(fs_exe),
        "-ni",
        "-F",
        str(wav_path),
        "-r",
        str(SR),
        "-g",
        f"{gain:.2f}",
        "-R",
        "1",
        "-C",
        "1",
        str(sf2),
        str(mid_path),
    ]
    subprocess.run(cmd, check=True, capture_output=True)
    audio, _ = read_wav(wav_path)
    mid_path.unlink(missing_ok=True)
    wav_path.unlink(missing_ok=True)
    return audio


def _master_pedalboard(audio: np.ndarray, preset: str) -> np.ndarray:
    """Apply tailored dark-gothic Spotify pedalboard mastering chain."""
    stereo_f32 = np.asarray(audio, dtype=np.float32)
    if stereo_f32.ndim == 1:
        stereo_f32 = np.stack([stereo_f32, stereo_f32], axis=0)

    if preset == "cathedral":
        board = pb.Pedalboard(
            [
                pb.HighpassFilter(cutoff_frequency_hz=32.0),
                pb.LowShelfFilter(cutoff_frequency_hz=110.0, gain_db=2.2),
                pb.HighShelfFilter(cutoff_frequency_hz=6800.0, gain_db=-2.8),
                pb.Compressor(threshold_db=-16.0, ratio=2.2, attack_ms=22.0, release_ms=180.0),
                pb.Reverb(room_size=0.84, damping=0.58, wet_level=0.34, dry_level=0.78, width=0.95),
                pb.Limiter(threshold_db=-1.5, release_ms=80.0),
            ]
        )
    elif preset == "chamber":
        board = pb.Pedalboard(
            [
                pb.HighpassFilter(cutoff_frequency_hz=34.0),
                pb.LowShelfFilter(cutoff_frequency_hz=120.0, gain_db=1.8),
                pb.HighShelfFilter(cutoff_frequency_hz=7200.0, gain_db=-2.0),
                pb.Compressor(threshold_db=-17.0, ratio=2.0, attack_ms=18.0, release_ms=160.0),
                pb.Reverb(room_size=0.68, damping=0.52, wet_level=0.28, dry_level=0.82, width=0.90),
                pb.Limiter(threshold_db=-1.5, release_ms=70.0),
            ]
        )
    elif preset == "combat":
        board = pb.Pedalboard(
            [
                pb.HighpassFilter(cutoff_frequency_hz=36.0),
                pb.LowShelfFilter(cutoff_frequency_hz=95.0, gain_db=2.8),
                pb.PeakFilter(cutoff_frequency_hz=1600.0, gain_db=1.2, q=0.9),
                pb.Compressor(threshold_db=-14.0, ratio=3.0, attack_ms=10.0, release_ms=110.0),
                pb.Reverb(room_size=0.56, damping=0.45, wet_level=0.22, dry_level=0.86, width=0.88),
                pb.Limiter(threshold_db=-1.4, release_ms=55.0),
            ]
        )
    elif preset == "abyss":
        board = pb.Pedalboard(
            [
                pb.HighpassFilter(cutoff_frequency_hz=28.0),
                pb.LowShelfFilter(cutoff_frequency_hz=90.0, gain_db=3.0),
                pb.HighShelfFilter(cutoff_frequency_hz=5500.0, gain_db=-3.5),
                pb.Chorus(rate_hz=0.35, depth=0.18, mix=0.20),
                pb.Compressor(threshold_db=-16.0, ratio=2.4, attack_ms=25.0, release_ms=210.0),
                pb.Reverb(room_size=0.90, damping=0.65, wet_level=0.40, dry_level=0.72, width=1.0),
                pb.Limiter(threshold_db=-1.5, release_ms=90.0),
            ]
        )
    elif preset == "western":
        board = pb.Pedalboard(
            [
                pb.HighpassFilter(cutoff_frequency_hz=38.0),
                pb.LowShelfFilter(cutoff_frequency_hz=125.0, gain_db=1.6),
                pb.PeakFilter(cutoff_frequency_hz=1250.0, gain_db=1.4, q=1.1),
                pb.Delay(delay_seconds=0.19, feedback=0.18, mix=0.11),
                pb.Compressor(threshold_db=-16.0, ratio=2.3, attack_ms=14.0, release_ms=130.0),
                pb.Reverb(room_size=0.52, damping=0.48, wet_level=0.22, dry_level=0.86, width=0.85),
                pb.Limiter(threshold_db=-1.5, release_ms=65.0),
            ]
        )
    else:  # glacial / eerie
        board = pb.Pedalboard(
            [
                pb.HighpassFilter(cutoff_frequency_hz=30.0),
                pb.LowShelfFilter(cutoff_frequency_hz=100.0, gain_db=2.0),
                pb.HighShelfFilter(cutoff_frequency_hz=6400.0, gain_db=-1.5),
                pb.Chorus(rate_hz=0.28, depth=0.15, mix=0.16),
                pb.Reverb(room_size=0.86, damping=0.45, wet_level=0.38, dry_level=0.74, width=0.98),
                pb.Limiter(threshold_db=-1.5, release_ms=85.0),
            ]
        )

    processed = board(stereo_f32, SR)
    return processed.astype(np.float64)


# ---------------------------------------------------------------------------
# 13 Dark-Gothic Orchestral Compositions
# ---------------------------------------------------------------------------

def compose_title(seed: int = 2001) -> tuple[mido.MidiFile, float, str]:
    """Coastal Dark-Gothic Main Title: Felt Piano + Bowed Cello + Contrabass + Harp (74s, D Dorian)."""
    bpm = 66.0
    loop_s = 74.0
    total_beats = (loop_s + 4.5) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_PIANO, volume=102, pan=62, reverb_send=56)
    sb.setup_channel(1, GM_CELLO, volume=92, pan=48, reverb_send=62)
    sb.setup_channel(2, GM_CONTRABASS, volume=86, pan=64, reverb_send=40)
    sb.setup_channel(3, GM_STRINGS_2, volume=76, pan=74, reverb_send=72)
    sb.setup_channel(4, GM_HARP, volume=70, pan=82, reverb_send=64)

    # 22 bars of 4/4 (88 beats ~ 80s -> trimmed seamlessly to 74s loop)
    prog = [
        (38, [50, 57, 60, 64], [62, 65, 69, 76, 72, 69]),  # Dm9
        (36, [48, 55, 60, 62], [60, 67, 74, 72, 67, 64]),  # Csus2
        (34, [46, 53, 57, 60], [65, 69, 72, 69, 64, 62]),  # Bbmaj7
        (33, [45, 52, 57, 60], [64, 67, 69, 64, 62, 60]),  # Am7
        (38, [50, 57, 62, 65], [62, 69, 74, 72, 69, 65]),  # Dm
        (31, [43, 50, 55, 58], [67, 70, 74, 72, 67, 65]),  # Gm7
        (34, [46, 53, 58, 62], [70, 74, 77, 76, 72, 69]),  # Bbmaj9 (Section B climax)
        (33, [45, 52, 56, 61], [69, 72, 76, 74, 69, 64]),  # A7sus/E
        (38, [50, 57, 60, 64], [62, 65, 69, 74, 72, 69]),  # Dm9 return
        (36, [48, 55, 60, 64], [64, 67, 72, 69, 67, 64]),  # C
        (38, [50, 57, 60, 64], [62, 65, 69, 76, 72, 69]),  # Overhang matching bar 0
    ]
    for idx, (root, chord, melody) in enumerate(prog):
        b0 = idx * 8.0
        in_b = 5 <= idx <= 8
        sb.add_note(2, root, b0, 7.6, vel=76 if not in_b else 88)
        sb.add_swell(3, b0, 7.8, lo=60, hi=108 if in_b else 92)
        sb.add_chord(3, chord, b0, 7.7, vel=64 if not in_b else 76)
        # Expressive cello counterline
        sb.add_note(1, root + 12, b0 + 0.5, 3.4, vel=72 if not in_b else 86)
        sb.add_note(1, chord[-1] - 12, b0 + 4.0, 3.6, vel=78 if not in_b else 90)
        sb.add_swell(1, b0, 7.8, lo=72, hi=112)
        # Haunting piano motif with sustain pedal
        sb.add_pedal(0, b0, 4.0)
        sb.add_pedal(0, b0 + 4.0, 4.0)
        offsets = [0.0, 1.5, 2.5, 4.0, 5.5, 6.75]
        for off, m in zip(offsets, melody):
            sb.add_note(0, m, b0 + off, 2.2, vel=68 if not in_b else 78)
            if in_b and off in (0.0, 4.0):
                sb.add_note(0, m + 12, b0 + off + 0.04, 1.8, vel=46)
        # Delicate harp shimmer on bar entries
        for hi, n in enumerate(chord):
            sb.add_note(4, n + 12, b0 + 0.25 * hi, 2.4, vel=48 if not in_b else 60)

    return sb.to_midi(total_beats), loop_s, "chamber"


def compose_investigation_calm(seed: int = 2002) -> tuple[mido.MidiFile, float, str]:
    """Late-night Archive Investigation: Rhodes + Upright Bass + Pizzicato + Felt Piano (72s, A minor)."""
    bpm = 76.0
    loop_s = 72.0
    total_beats = (loop_s + 4.0) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_RHODES, volume=92, pan=54, reverb_send=48)
    sb.setup_channel(1, GM_ACOUSTIC_BASS, volume=90, pan=64, reverb_send=24)
    sb.setup_channel(2, GM_PIZZICATO, volume=78, pan=78, reverb_send=46)
    sb.setup_channel(3, GM_STRINGS_2, volume=64, pan=52, reverb_send=68)
    sb.setup_channel(4, GM_VIBRAPHONE, volume=62, pan=84, reverb_send=60)

    bars = [
        (45, [57, 60, 64, 67, 71]),  # Am9
        (41, [53, 57, 60, 64, 69]),  # Fmaj7
        (38, [50, 57, 60, 64, 65]),  # Dm9
        (40, [52, 56, 59, 64, 67]),  # E7
        (45, [57, 60, 64, 67, 71]),  # Am9
        (43, [55, 59, 62, 67, 69]),  # G6
        (41, [53, 57, 60, 64, 69]),  # Fmaj7
        (40, [52, 57, 59, 64, 68]),  # E7sus
        (47, [59, 62, 65, 69, 71]),  # Bm7b5 (B section)
        (40, [52, 56, 59, 62, 68]),  # E7b9
        (45, [57, 60, 64, 67, 72]),  # Am7
        (38, [50, 53, 57, 60, 64]),  # Dm7
    ]
    n_bars = int(math.ceil(total_beats / 4.0))
    for b in range(n_bars):
        b0 = b * 4.0
        root, chord = bars[b % len(bars)]
        in_b = 10 <= b < 20
        # Walking noir bass pulse
        sb.add_note(1, root, b0, 1.4, vel=76)
        sb.add_note(1, root + 7, b0 + 1.5, 0.9, vel=58)
        sb.add_note(1, root, b0 + 2.0, 1.3, vel=68)
        sb.add_note(1, root + 5, b0 + 3.5, 0.45, vel=52)
        # Rhodes lush noir chords
        sb.add_chord(0, chord[:4], b0, 3.6, vel=62 if not in_b else 70, strum=0.04)
        # Inquisitive pizzicato plucks
        for step in range(4):
            if (b + step) % 3 != 1:
                note = chord[(step * 2 + b) % len(chord)]
                sb.add_note(2, note, b0 + step + (0.5 if step % 2 else 0.0), 0.4, vel=64)
        # Warm muted strings + vibraphone mystery glints in B section
        if in_b:
            sb.add_chord(3, chord[:3], b0, 3.9, vel=54)
            sb.add_note(4, chord[-1] + 12, b0 + 2.5, 1.4, vel=52)
        elif b % 2 == 1:
            sb.add_note(4, chord[-1], b0 + 3.0, 1.2, vel=46)

    return sb.to_midi(total_beats), loop_s, "chamber"


def compose_investigation_tense(seed: int = 2003) -> tuple[mido.MidiFile, float, str]:
    """Clockwork Suspense: Woodblock Tick-Tock + Dark Cello Ostinato + Tremolo Strings + Piano Stabs (74s, C minor)."""
    bpm = 88.0
    loop_s = 74.0
    total_beats = (loop_s + 4.0) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_CELLO, volume=98, pan=50, reverb_send=52)
    sb.setup_channel(1, GM_TREMOLO_STRINGS, volume=78, pan=78, reverb_send=64)
    sb.setup_channel(2, GM_CONTRABASS, volume=92, pan=64, reverb_send=38)
    sb.setup_channel(3, GM_PIANO, volume=84, pan=44, reverb_send=58)
    sb.setup_channel(4, GM_WOODBLOCK, volume=68, pan=74, reverb_send=30)
    sb.setup_channel(5, GM_TIMPANI, volume=76, pan=60, reverb_send=48)

    prog = [
        (36, [48, 55, 63]),      # Cm
        (32, [44, 51, 60]),      # Ab/C
        (35, [47, 54, 62]),      # Bdim7
        (31, [43, 50, 59, 65]),  # G7b9
    ]
    n_bars = int(math.ceil(total_beats / 4.0))
    for b in range(n_bars):
        b0 = b * 4.0
        root, chord = prog[(b // 2) % len(prog)]
        in_b = 12 <= b < 24
        # Crisp clockwork escapement
        for e in range(8):
            pitch = 72 if e % 2 == 0 else 67
            vel = (64 if e % 2 == 0 else 46) + (8 if in_b else 0)
            sb.add_note(4, pitch, b0 + e * 0.5, 0.12, vel=vel, humanize_beats=0.004)
        # Brooding contrabass & dark cello ostinato
        sb.add_note(2, root, b0, 3.8, vel=82 if not in_b else 94)
        for step in range(4):
            c_note = chord[step % len(chord)]
            sb.add_note(0, c_note, b0 + step, 0.92, vel=72 if not in_b else 84)
        # Tremolo tension swell
        sb.add_swell(1, b0, 3.9, lo=54, hi=108 if in_b else 86)
        sb.add_chord(1, [n + 12 for n in chord], b0, 3.85, vel=58 if not in_b else 74)
        # Low piano suspense stabs + timpani pulse in B
        if b % 2 == 0:
            sb.add_note(3, root + 12, b0, 1.8, vel=78 if in_b else 62)
            sb.add_note(3, chord[-1], b0 + 2.5, 1.4, vel=68 if in_b else 52)
        if in_b and b % 2 == 1:
            sb.add_note(5, root, b0, 1.2, vel=74)
            sb.add_note(5, root, b0 + 3.0, 0.8, vel=60)

    return sb.to_midi(total_beats), loop_s, "chamber"


def compose_danger(seed: int = 2004) -> tuple[mido.MidiFile, float, str]:
    """Mythos Combat & Pursuit: War Timpani + Taiko + French Horns + Trombone + Tremolo Strings (72s, E Phrygian)."""
    bpm = 112.0
    loop_s = 72.0
    total_beats = (loop_s + 4.0) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_TIMPANI, volume=108, pan=56, reverb_send=48)
    sb.setup_channel(1, GM_TAIKO, volume=96, pan=70, reverb_send=44)
    sb.setup_channel(2, GM_FRENCH_HORN, volume=96, pan=44, reverb_send=58)
    sb.setup_channel(3, GM_TROMBONE, volume=88, pan=80, reverb_send=54)
    sb.setup_channel(4, GM_TREMOLO_STRINGS, volume=86, pan=64, reverb_send=62)
    sb.setup_channel(5, GM_CONTRABASS, volume=94, pan=64, reverb_send=36)

    # E Phrygian aggressive progression
    prog = [
        (40, [52, 53, 59]),  # Em + b2 cluster
        (41, [53, 58, 64]),  # F + tritone
        (40, [52, 58, 65]),  # E dim surge
        (43, [55, 61, 67]),  # G dim climax
    ]
    n_bars = int(math.ceil(total_beats / 4.0))
    for b in range(n_bars):
        b0 = b * 4.0
        root, chord = prog[(b // 4) % len(prog)]
        in_b = 14 <= b < 28
        # Urgent 3+3+2 war-drum ostinato
        for off, v in [(0.0, 108), (1.5, 92), (3.0, 102)]:
            sb.add_note(0, root, b0 + off, 0.55, vel=v if in_b else v - 10)
            sb.add_note(1, root - 4, b0 + off, 0.40, vel=v - 8)
        for off in [0.5, 1.0, 2.0, 2.5, 3.5]:
            sb.add_note(1, root + 2, b0 + off, 0.25, vel=68 if in_b else 54)
        # Driving contrabass & furious tremolo strings
        for s in range(8):
            sb.add_note(5, root, b0 + s * 0.5, 0.42, vel=84 if s % 2 == 0 else 66)
        sb.add_swell(4, b0, 3.9, lo=68, hi=120 if in_b else 102)
        sb.add_chord(4, [n + 12 for n in chord], b0, 3.85, vel=78 if in_b else 66)
        # Aggressive brass stabs & menacing horn motif
        if b % 2 == 0:
            sb.add_chord(2, chord, b0, 2.6, vel=92 if in_b else 78, strum=0.015)
            sb.add_note(3, root, b0, 2.8, vel=86 if in_b else 72)
        else:
            sb.add_note(2, chord[-1] + 5, b0 + 1.5, 1.8, vel=88 if in_b else 70)
            sb.add_note(2, chord[-1] + 4, b0 + 3.25, 0.7, vel=94)

    return sb.to_midi(total_beats), loop_s, "combat"


def compose_eerie(seed: int = 2005) -> tuple[mido.MidiFile, float, str]:
    """Cosmic Horror Eerie: Bowed Glass + Ghostly Choir + Sparse Celesta + Sub Contrabass (76s, F# minor)."""
    bpm = 56.0
    loop_s = 76.0
    total_beats = (loop_s + 4.5) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_PAD_BOWED, volume=86, pan=64, reverb_send=86)
    sb.setup_channel(1, GM_CHOIR_OOHS, volume=74, pan=44, reverb_send=90)
    sb.setup_channel(2, GM_CELESTA, volume=72, pan=82, reverb_send=82)
    sb.setup_channel(3, GM_CONTRABASS, volume=84, pan=64, reverb_send=52)
    sb.setup_channel(4, GM_TREMOLO_STRINGS, volume=64, pan=76, reverb_send=84)

    # Sparse cosmic tritone harmonies over F#1/F#2 abyss
    clusters = [
        (30, [54, 61, 66]),      # F#m
        (30, [54, 60, 67]),      # F# + C tritone
        (31, [55, 61, 68]),      # G/C# eerie shift
        (30, [54, 61, 65]),      # F#m(maj7)
        (33, [57, 63, 69]),      # A dim
        (30, [54, 61, 66]),      # Return F#m
    ]
    n_blocks = int(math.ceil(total_beats / 12.0))
    for i in range(n_blocks):
        b0 = i * 12.0
        root, cl = clusters[i % len(clusters)]
        in_b = 3 <= i <= 5
        sb.add_note(3, root, b0, 11.6, vel=76)
        sb.add_swell(0, b0, 11.8, lo=44, hi=104 if in_b else 84)
        sb.add_chord(0, cl, b0, 11.5, vel=66)
        sb.add_swell(1, b0 + 1.0, 10.0, lo=40, hi=92 if in_b else 72)
        sb.add_chord(1, [n + 12 for n in cl[:2]], b0 + 1.0, 9.8, vel=58)
        # Ghostly trembling upper cluster in B
        if in_b:
            sb.add_note(4, cl[-1] + 12, b0 + 2.0, 8.0, vel=52)
            sb.add_note(4, cl[-1] + 13, b0 + 3.0, 7.0, vel=46)
        # Sparse glassy celesta drops
        for off, n in [(1.5, cl[0] + 24), (5.0, cl[1] + 24), (8.5, cl[2] + 12)]:
            sb.add_note(2, n, b0 + off, 3.2, vel=54 if not in_b else 64)

    return sb.to_midi(total_beats), loop_s, "glacial"


def compose_bell_theme(seed: int = 2006) -> tuple[mido.MidiFile, float, str]:
    """Thirteenth Bell: Distant Bronze Tubular Bell Toll + Mountain Mist Strings + Sorrowful Piano (76s, C# minor)."""
    bpm = 62.0
    loop_s = 76.0
    total_beats = (loop_s + 4.5) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_TUBULAR_BELLS, volume=92, pan=56, reverb_send=88)
    sb.setup_channel(1, GM_PIANO, volume=88, pan=68, reverb_send=64)
    sb.setup_channel(2, GM_CELLO, volume=88, pan=46, reverb_send=68)
    sb.setup_channel(3, GM_STRINGS_2, volume=78, pan=74, reverb_send=76)
    sb.setup_channel(4, GM_CONTRABASS, volume=84, pan=64, reverb_send=48)
    sb.setup_channel(5, GM_CHOIR_OOHS, volume=62, pan=52, reverb_send=84)

    prog = [
        (37, 49, [49, 56, 61, 64]),  # C#m
        (32, 56, [44, 51, 56, 63]),  # G#m7
        (33, 57, [45, 52, 57, 61]),  # Amaj7
        (32, 56, [44, 51, 56, 61]),  # G#sus4
        (37, 49, [49, 56, 61, 64]),  # C#m
        (30, 54, [42, 49, 54, 60]),  # F#m(b5) (Section B)
        (33, 57, [45, 52, 57, 64]),  # A
        (32, 56, [44, 51, 56, 60]),  # G#7
        (37, 49, [49, 56, 61, 64]),  # Return C#m
        (37, 49, [49, 56, 61, 64]),  # Overhang
    ]
    for idx, (root, bell_n, chord) in enumerate(prog):
        b0 = idx * 8.0
        in_b = 5 <= idx <= 7
        sb.add_note(4, root, b0, 7.8, vel=78)
        sb.add_swell(3, b0, 7.8, lo=58, hi=108 if in_b else 88)
        sb.add_chord(3, chord, b0, 7.7, vel=64 if not in_b else 76)
        sb.add_note(2, root + 12, b0, 7.5, vel=74 if not in_b else 86)
        # Signature solemn distant temple bell toll
        sb.add_note(0, bell_n, b0 + 0.5, 6.8, vel=82 if not in_b else 92)
        if in_b:
            sb.add_note(0, bell_n + 12, b0 + 4.5, 4.0, vel=60)
            sb.add_chord(5, [n + 12 for n in chord[:3]], b0, 7.6, vel=54)
        # Sorrowful piano counter-melody
        sb.add_pedal(1, b0, 4.0)
        sb.add_pedal(1, b0 + 4.0, 4.0)
        p_line = [chord[3], chord[2] + 12, chord[1] + 12, chord[3]]
        for k, pm in enumerate(p_line):
            sb.add_note(1, pm, b0 + 1.0 + k * 1.75, 2.0, vel=60 if not in_b else 72)

    return sb.to_midi(total_beats), loop_s, "cathedral"


def compose_deep_sea_oath(seed: int = 2007) -> tuple[mido.MidiFile, float, str]:
    """Reef Oath (Innsmouth): Sunken Pipe Organ + Abyssal Tuba/Horn + Bowed Cello + Choir (74s, D Phrygian)."""
    bpm = 64.0
    loop_s = 74.0
    total_beats = (loop_s + 4.5) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_PIPE_ORGAN, volume=90, pan=64, reverb_send=84)
    sb.setup_channel(1, GM_TUBA, volume=86, pan=54, reverb_send=72)
    sb.setup_channel(2, GM_CELLO, volume=92, pan=44, reverb_send=74)
    sb.setup_channel(3, GM_CHOIR_AAHS, volume=78, pan=78, reverb_send=88)
    sb.setup_channel(4, GM_HARP, volume=68, pan=86, reverb_send=76)
    sb.setup_channel(5, GM_TIMPANI, volume=80, pan=60, reverb_send=68)

    # D Phrygian sunken liturgical chord cycle (D - Eb - C - Bb - A)
    prog = [
        (38, [50, 57, 62, 65]),  # Dm
        (39, [51, 58, 63, 67]),  # Ebmaj (Phrygian bII abyssal dread)
        (36, [48, 55, 60, 63]),  # Cm
        (38, [50, 57, 62, 65]),  # Dm
        (34, [46, 53, 58, 62]),  # Bb (Section B tide surge)
        (39, [51, 58, 62, 67]),  # Ebmaj7
        (33, [45, 52, 57, 61]),  # A7 (dominant liturgical climax)
        (39, [51, 57, 63, 69]),  # Eb dim over D
        (38, [50, 57, 62, 65]),  # Dm resolve
        (38, [50, 57, 62, 65]),  # Overhang
    ]
    for idx, (root, chord) in enumerate(prog):
        b0 = idx * 8.0
        in_b = 4 <= idx <= 7
        # Sunken cathedral pipe organ chords
        sb.add_swell(0, b0, 7.8, lo=64, hi=112 if in_b else 92)
        sb.add_chord(0, chord, b0, 7.7, vel=68 if not in_b else 80, strum=0.04)
        # Abyssal foghorn-like tuba swells
        sb.add_note(1, root, b0, 7.4, vel=76 if not in_b else 90)
        sb.add_swell(1, b0, 7.4, lo=52, hi=108)
        # Tide-surge rolling cello ostinato
        for step in range(8):
            c_n = chord[step % 3]
            sb.add_note(2, c_n, b0 + step, 0.95, vel=64 + (14 if step in (0, 4) else 0) + (8 if in_b else 0))
        # Distant underwater liturgical choir
        if idx >= 1:
            sb.add_swell(3, b0 + 0.5, 7.0, lo=42, hi=96 if in_b else 72)
            sb.add_chord(3, [n + 12 for n in chord[1:3]], b0 + 0.5, 7.0, vel=56 if not in_b else 68)
        # Brine-drop harp arpeggios
        for k in range(4):
            sb.add_note(4, chord[k % len(chord)] + 12, b0 + k * 2.0 + 0.5, 2.0, vel=52)
        # Deep ocean timpani toll on Phrygian shifts
        if idx in (1, 4, 5, 6, 7):
            sb.add_note(5, root, b0, 2.5, vel=82 if in_b else 68)
            sb.add_note(5, root, b0 + 4.0, 2.0, vel=72)

    return sb.to_midi(total_beats), loop_s, "abyss"


def compose_yellow_sanatorium(seed: int = 2008) -> tuple[mido.MidiFile, float, str]:
    """Black Goat Sanatorium (Carcosa): Gilded Decay 3/4 Waltz — Music Box + Celesta + Weeping Viola + Harpsichord (74s, G minor)."""
    bpm = 68.0  # Slow haunting 3/4 waltz (~2.65s per bar; 28 bars = 74.1s)
    loop_s = 74.0
    total_beats = (loop_s + 4.5) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_MUSIC_BOX, volume=86, pan=74, reverb_send=78)
    sb.setup_channel(1, GM_CELESTA, volume=78, pan=54, reverb_send=76)
    sb.setup_channel(2, GM_VIOLA, volume=92, pan=44, reverb_send=70)
    sb.setup_channel(3, GM_CELLO, volume=86, pan=68, reverb_send=62)
    sb.setup_channel(4, GM_HARPSICHORD, volume=68, pan=82, reverb_send=54)
    sb.setup_channel(5, GM_CONTRABASS, volume=82, pan=64, reverb_send=44)

    # Decadent Carcosa 3/4 gothic waltz cycle (G minor harmonic)
    waltz_bars = [
        (43, [55, 58, 62], [74, 70, 67]),  # Gm
        (39, [51, 55, 58], [75, 74, 70]),  # Eb
        (36, [48, 51, 55], [72, 70, 67]),  # Cm
        (38, [50, 54, 57], [69, 66, 62]),  # D7
        (43, [55, 58, 62], [74, 77, 75]),  # Gm
        (41, [53, 57, 60], [74, 72, 69]),  # F
        (39, [51, 55, 58], [70, 67, 63]),  # Eb
        (38, [50, 54, 60], [66, 69, 72]),  # D7(b9)
    ]
    n_bars = int(math.ceil(total_beats / 3.0))
    for b in range(n_bars):
        b0 = b * 3.0
        root, chord, mel = waltz_bars[b % len(waltz_bars)]
        in_b = 12 <= b < 24
        # Waltz bass on beat 1 + cello/harpsichord accompaniment on beats 2 & 3
        sb.add_note(5, root, b0, 2.7, vel=76 if not in_b else 86)
        sb.add_note(3, chord[0], b0 + 1.0, 0.9, vel=64)
        sb.add_note(3, chord[1], b0 + 2.0, 0.9, vel=60)
        if in_b or b % 2 == 1:
            sb.add_chord(4, chord, b0 + 1.0, 0.7, vel=54 if not in_b else 66, strum=0.02)
            sb.add_chord(4, chord, b0 + 2.0, 0.7, vel=48 if not in_b else 60, strum=0.02)
        # Antique music-box / celesta waltz melody
        for step, m in enumerate(mel):
            sb.add_note(0, m, b0 + step, 1.4, vel=64 if not in_b else 74)
            if step == 0:
                sb.add_note(1, m + 12 if in_b else m, b0 + 0.03, 2.2, vel=52)
        # Weeping solo viola sustained line (enters bar 4+, soars in B)
        if b >= 4:
            sb.add_swell(2, b0, 2.9, lo=60, hi=110 if in_b else 92)
            sb.add_note(2, mel[0] - 12, b0, 2.0, vel=74 if not in_b else 88)
            sb.add_note(2, mel[2] - 12, b0 + 2.0, 0.95, vel=68 if not in_b else 80)

    return sb.to_midi(total_beats), loop_s, "cathedral"


def compose_western_theme(seed: int = 2009) -> tuple[mido.MidiFile, float, str]:
    """Bulltown Revolver: 1926 Frontier Guitar + Blues Harmonica + Upright Bass + Brush Groove (48s, D minor)."""
    bpm = 80.0
    loop_s = 48.0  # 16 bars at 80 BPM
    total_beats = (loop_s + 4.0) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_STEEL_GUITAR, volume=96, pan=48, reverb_send=44)
    sb.setup_channel(1, GM_HARMONICA, volume=92, pan=74, reverb_send=58)
    sb.setup_channel(2, GM_ACOUSTIC_BASS, volume=94, pan=64, reverb_send=24)
    sb.setup_channel(3, GM_STRINGS_2, volume=62, pan=64, reverb_send=62)
    sb.setup_channel(9, None, volume=70, pan=68, reverb_send=32)  # GM Drums: brush snare (38/40), kick (36)

    bar_chords = [
        (38, [50, 57, 62, 65]),  # Dm
        (36, [48, 55, 60, 64]),  # C
        (34, [46, 53, 58, 62]),  # Bb
        (33, [45, 52, 57, 61]),  # A7
        (38, [50, 57, 62, 65]),  # Dm
        (36, [48, 55, 60, 64]),  # C
        (34, [46, 53, 58, 62]),  # Bb
        (33, [45, 52, 57, 61]),  # A7
        (34, [46, 53, 57, 62]),  # Bbmaj7 (Section B)
        (31, [43, 50, 55, 58]),  # Gm7
        (36, [48, 55, 60, 64]),  # C
        (38, [50, 57, 62, 65]),  # Dm
        (34, [46, 53, 58, 62]),  # Bb
        (31, [43, 50, 55, 58]),  # Gm
        (33, [45, 52, 57, 61]),  # A7
        (38, [50, 57, 62, 65]),  # Dm
    ]
    arp = [0, 1, 2, 3, 2, 1, 3, 1]
    n_bars = int(math.ceil(total_beats / 4.0))
    for b in range(n_bars):
        b0 = b * 4.0
        root, chord = bar_chords[b % len(bar_chords)]
        # Upright bass
        sb.add_note(2, root, b0, 1.4, vel=84)
        sb.add_note(2, root + 7, b0 + 1.5, 0.8, vel=64)
        sb.add_note(2, root, b0 + 2.0, 1.4, vel=76)
        sb.add_note(2, root + 5, b0 + 3.5, 0.45, vel=56)
        # Western fingerpicked acoustic guitar
        for i, idx in enumerate(arp):
            sb.add_note(0, chord[idx], b0 + i * 0.5, 1.1, vel=78 if i in (0, 4) else 62)
        # Dusty frontier boot-thump + snare brush
        if 2 <= (b % 16) <= 15:
            sb.add_note(9, 36, b0, 0.25, vel=62)
            sb.add_note(9, 40, b0 + 1.0, 0.25, vel=50)
            sb.add_note(9, 36, b0 + 2.0, 0.25, vel=54)
            sb.add_note(9, 40, b0 + 3.0, 0.25, vel=56)
        if 8 <= (b % 16) <= 14:
            sb.add_chord(3, chord[:3], b0, 3.8, vel=50)

    # Lonely frontier harmonica lead (bars 4..14)
    harm = [
        (16.2, 1.6, 69), (18.0, 1.2, 72), (19.5, 2.2, 69), (22.2, 1.4, 67), (24.0, 2.6, 65), (27.5, 2.8, 64),
        (32.3, 1.5, 70), (34.0, 1.3, 74), (35.5, 2.4, 72), (38.4, 1.4, 69), (40.2, 1.8, 72), (42.5, 3.0, 74),
        (48.3, 1.6, 70), (50.2, 1.4, 69), (52.0, 2.0, 67), (54.8, 1.8, 64), (57.0, 3.2, 62),
    ]
    for st, dur, m in harm:
        sb.add_swell(1, st, dur, lo=68, hi=112, steps=6)
        sb.add_note(1, m, st, dur, vel=78)

    return sb.to_midi(total_beats), loop_s, "western"


def compose_beneath_ground_theme(seed: int = 2010) -> tuple[mido.MidiFile, float, str]:
    """Beneath Ground: Sub-Zero Blizzard + Icy Steel Plucks + Frozen Cello + Cavern Timpani (48s, B minor)."""
    bpm = 66.0
    loop_s = 48.0
    total_beats = (loop_s + 4.0) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_CELLO, volume=96, pan=48, reverb_send=74)
    sb.setup_channel(1, GM_CONTRABASS, volume=90, pan=64, reverb_send=52)
    sb.setup_channel(2, GM_STEEL_GUITAR, volume=80, pan=78, reverb_send=68)
    sb.setup_channel(3, GM_TREMOLO_STRINGS, volume=74, pan=56, reverb_send=78)
    sb.setup_channel(4, GM_CELESTA, volume=68, pan=84, reverb_send=80)
    sb.setup_channel(5, GM_TIMPANI, volume=82, pan=60, reverb_send=64)

    prog = [
        (35, [47, 54, 59, 62]),  # Bm
        (31, [43, 50, 55, 59]),  # G
        (33, [45, 52, 57, 60]),  # Am / A
        (30, [42, 49, 54, 58]),  # F#7
    ]
    n_bars = int(math.ceil(total_beats / 4.0))
    for b in range(n_bars):
        b0 = b * 4.0
        root, chord = prog[(b // 2) % len(prog)]
        in_b = 6 <= b < 12
        sb.add_note(1, root, b0, 3.85, vel=82)
        sb.add_swell(0, b0, 3.8, lo=62, hi=112 if in_b else 92)
        sb.add_note(0, chord[0], b0, 2.0, vel=76 if not in_b else 88)
        sb.add_note(0, chord[2], b0 + 2.0, 1.9, vel=72 if not in_b else 84)
        sb.add_chord(3, [n + 12 for n in chord[:3]], b0, 3.85, vel=54 if not in_b else 68)
        # Icy steel-string frost arpeggio
        for s in range(4):
            sb.add_note(2, chord[(s + b) % len(chord)] + 12, b0 + s, 1.4, vel=64)
        if b % 2 == 1:
            sb.add_note(4, chord[-1] + 24, b0 + 1.5, 2.0, vel=54)
        if in_b and b % 2 == 0:
            sb.add_note(5, root, b0, 1.8, vel=78)

    return sb.to_midi(total_beats), loop_s, "glacial"


def compose_ending_good(seed: int = 2011) -> tuple[mido.MidiFile, float, str]:
    """Bittersweet Dawn Resolution: Intimate Piano + Warm Chamber Strings + French Horn + Harp (24s, F major)."""
    bpm = 68.0
    loop_s = 24.0
    total_beats = (loop_s + 3.5) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_PIANO, volume=96, pan=60, reverb_send=60)
    sb.setup_channel(1, GM_STRINGS_2, volume=84, pan=68, reverb_send=72)
    sb.setup_channel(2, GM_CELLO, volume=84, pan=48, reverb_send=64)
    sb.setup_channel(3, GM_FRENCH_HORN, volume=76, pan=54, reverb_send=68)
    sb.setup_channel(4, GM_HARP, volume=68, pan=80, reverb_send=66)

    prog = [
        (41, [53, 60, 64, 69], [65, 69, 72, 76]),  # Fmaj7
        (38, [50, 57, 60, 64], [74, 72, 69, 65]),  # Dm9
        (34, [46, 53, 58, 62], [70, 74, 77, 74]),  # Bbmaj7
        (36, [48, 55, 60, 64], [76, 72, 69, 67]),  # C6
        (41, [53, 60, 64, 69], [65, 69, 72, 76]),  # Overhang
    ]
    for i, (root, chord, mel) in enumerate(prog):
        b0 = i * 6.8
        sb.add_note(2, root, b0, 6.5, vel=74)
        sb.add_swell(1, b0, 6.6, lo=60, hi=104)
        sb.add_chord(1, chord, b0, 6.5, vel=66)
        sb.add_pedal(0, b0, 6.6)
        for k, m in enumerate(mel):
            sb.add_note(0, m, b0 + 0.4 + k * 1.55, 2.2, vel=72)
        sb.add_note(3, chord[2], b0 + 0.5, 5.5, vel=64)
        for hi, n in enumerate(chord):
            sb.add_note(4, n + 12, b0 + hi * 0.3, 2.4, vel=52)

    return sb.to_midi(total_beats), loop_s, "chamber"


def compose_ending_bad(seed: int = 2012) -> tuple[mido.MidiFile, float, str]:
    """Bleak Tragic Abyss: Low Piano + Distant Bell + Collapsing Dark Strings + Choir (24s, B minor)."""
    bpm = 54.0
    loop_s = 24.0
    total_beats = (loop_s + 3.5) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_PIANO, volume=92, pan=58, reverb_send=74)
    sb.setup_channel(1, GM_CELLO, volume=90, pan=48, reverb_send=72)
    sb.setup_channel(2, GM_STRINGS_2, volume=80, pan=72, reverb_send=80)
    sb.setup_channel(3, GM_TUBULAR_BELLS, volume=76, pan=64, reverb_send=88)
    sb.setup_channel(4, GM_CONTRABASS, volume=86, pan=64, reverb_send=52)

    prog = [
        (35, [47, 54, 59, 62], 59),  # Bm
        (31, [43, 50, 55, 62], 55),  # G/B
        (28, [40, 47, 52, 59], 52),  # Em
        (30, [42, 47, 54, 58], 54),  # F#7/Bm
        (35, [47, 54, 59, 62], 59),  # Overhang
    ]
    for i, (root, chord, bell) in enumerate(prog):
        b0 = i * 5.4
        sb.add_note(4, root, b0, 5.2, vel=80)
        sb.add_note(1, root + 12, b0, 5.1, vel=76)
        sb.add_swell(2, b0, 5.2, lo=52, hi=96)
        sb.add_chord(2, chord, b0, 5.1, vel=64)
        sb.add_pedal(0, b0, 5.2)
        sb.add_note(0, chord[0], b0 + 0.3, 4.5, vel=72)
        sb.add_note(0, chord[3], b0 + 2.4, 2.6, vel=60)
        if i in (0, 2):
            sb.add_note(3, bell, b0 + 0.4, 4.8, vel=72)

    return sb.to_midi(total_beats), loop_s, "cathedral"


def compose_task_timer(seed: int = 2013) -> tuple[mido.MidiFile, float, str]:
    """Deadline Countdown: Tight Stopwatch Ostinato + Pizzicato + Tremolo Strings + Timpani (40s, A minor, 120 BPM)."""
    bpm = 120.0
    loop_s = 40.0  # 20 bars at 120 BPM
    total_beats = (loop_s + 3.5) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_WOODBLOCK, volume=82, pan=72, reverb_send=28)
    sb.setup_channel(1, GM_PIZZICATO, volume=92, pan=50, reverb_send=42)
    sb.setup_channel(2, GM_CELLO, volume=94, pan=60, reverb_send=48)
    sb.setup_channel(3, GM_TREMOLO_STRINGS, volume=80, pan=74, reverb_send=58)
    sb.setup_channel(4, GM_TIMPANI, volume=92, pan=64, reverb_send=46)
    sb.setup_channel(5, GM_FRENCH_HORN, volume=84, pan=44, reverb_send=54)

    prog = [
        (45, [57, 60, 64]),  # Am
        (41, [53, 57, 60]),  # F
        (38, [50, 53, 57]),  # Dm
        (40, [52, 56, 59]),  # E
    ]
    n_bars = int(math.ceil(total_beats / 4.0))
    for b in range(n_bars):
        b0 = b * 4.0
        root, chord = prog[(b // 2) % len(prog)]
        in_b = 10 <= b < 18
        # Relentless 8th-note stopwatch tick
        for e in range(8):
            sb.add_note(0, 74 if e % 2 == 0 else 69, b0 + e * 0.5, 0.10, vel=72 if e % 2 == 0 else 50, humanize_beats=0.002)
        # Driving pizzicato 8ths
        for e in range(8):
            sb.add_note(1, chord[e % 3], b0 + e * 0.5, 0.35, vel=78 if e in (0, 3, 6) else 60)
        # Heartbeat timpani + cello low pulse
        sb.add_note(4, root, b0, 0.45, vel=94 if in_b else 82)
        sb.add_note(4, root, b0 + 0.75, 0.35, vel=74)
        sb.add_note(2, root, b0, 3.8, vel=82 if not in_b else 92)
        sb.add_chord(3, [n + 12 for n in chord], b0, 3.85, vel=60 if not in_b else 76)
        if in_b and b % 2 == 0:
            sb.add_note(5, chord[2], b0, 2.4, vel=84)

    return sb.to_midi(total_beats), loop_s, "combat"


def compose_boss_mythos(seed: int = 2014) -> tuple[mido.MidiFile, float, str]:
    """Relentless Mythos Boss Combat: Dark Brass + Timpani + Taiko + Dissonant Choir + Cello Ostinato (64s, D Phrygian)."""
    bpm = 128.0
    loop_s = 64.0
    total_beats = (loop_s + 4.0) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_TROMBONE, volume=102, pan=44, reverb_send=58)
    sb.setup_channel(1, GM_TUBA, volume=96, pan=64, reverb_send=52)
    sb.setup_channel(2, GM_CHOIR_AAHS, volume=92, pan=74, reverb_send=78)
    sb.setup_channel(3, GM_CELLO, volume=98, pan=50, reverb_send=50)
    sb.setup_channel(4, GM_TIMPANI, volume=110, pan=58, reverb_send=48)
    sb.setup_channel(5, GM_TAIKO, volume=104, pan=72, reverb_send=44)
    sb.setup_channel(6, GM_TREMOLO_STRINGS, volume=86, pan=64, reverb_send=64)

    # Brutal D Phrygian / diminished boss cycle
    prog = [
        (38, [50, 51, 57]),  # Dm + Eb crunch
        (39, [51, 56, 62]),  # Eb + A tritone
        (37, [49, 55, 61]),  # C# dim assault
        (38, [50, 56, 62]),  # D dim roar
    ]
    n_bars = int(math.ceil(total_beats / 4.0))
    for b in range(n_bars):
        b0 = b * 4.0
        root, chord = prog[(b // 4) % len(prog)]
        climax = 12 <= b < 28
        # Furious 8th-note cello ostinato
        for e in range(8):
            pitch = root + (12 if e in (3, 7) else 0) + (1 if (e == 6 and b % 2 == 1) else 0)
            sb.add_note(3, pitch, b0 + e * 0.5, 0.42, vel=94 if e % 2 == 0 else 72)
        # War drums driving 3+3+2 + double kicks in climax
        for off, v in [(0.0, 114), (1.5, 102), (3.0, 110)]:
            sb.add_note(4, root, b0 + off, 0.48, vel=v if climax else v - 8)
            sb.add_note(5, root - 2, b0 + off, 0.36, vel=v - 4)
        for off in ([0.5, 1.0, 2.0, 2.5, 3.5] if climax else [1.0, 2.0, 3.5]):
            sb.add_note(5, root + 3, b0 + off, 0.24, vel=76 if climax else 62)
        # Colossal tuba pedal + aggressive brass stabs
        sb.add_note(1, root - 12 if root >= 36 else root, b0, 3.85, vel=92 if climax else 80)
        if b % 2 == 0:
            sb.add_chord(0, chord, b0, 2.4, vel=100 if climax else 86, strum=0.012)
        else:
            sb.add_note(0, chord[-1], b0 + 0.5, 1.4, vel=94)
            sb.add_note(0, chord[1], b0 + 2.5, 1.3, vel=98)
        # Dissonant liturgical choir chants & tremolo shriek
        sb.add_swell(2, b0, 3.9, lo=56, hi=118 if climax else 96)
        sb.add_chord(2, [n + 12 for n in chord[:2]] + [chord[2]], b0, 3.85, vel=82 if climax else 66)
        sb.add_chord(6, [n + 12 for n in chord], b0, 3.9, vel=76 if climax else 58)

    return sb.to_midi(total_beats), loop_s, "combat"


def compose_reef_oath_abyss(seed: int = 2015) -> tuple[mido.MidiFile, float, str]:
    """Innsmouth Abyssal Hymn: Wet Cavernous Harp + Low Contrabass + Sea-Organ + Choir (68s, C# Phrygian)."""
    bpm = 58.0
    loop_s = 68.0
    total_beats = (loop_s + 4.5) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_HARP, volume=92, pan=78, reverb_send=92)
    sb.setup_channel(1, GM_CONTRABASS, volume=96, pan=64, reverb_send=64)
    sb.setup_channel(2, GM_CHURCH_ORGAN, volume=86, pan=54, reverb_send=88)
    sb.setup_channel(3, GM_CHOIR_OOHS, volume=74, pan=44, reverb_send=94)
    sb.setup_channel(4, GM_CELLO, volume=86, pan=68, reverb_send=78)

    prog = [
        (37, [49, 56, 61, 64]),  # C#m
        (38, [50, 57, 62, 65]),  # Dmaj (Phrygian bII abyss)
        (35, [47, 54, 59, 62]),  # Bm
        (37, [49, 56, 61, 64]),  # C#m
        (33, [45, 52, 57, 61]),  # Amaj7
        (38, [50, 56, 62, 68]),  # D dim sunken bell
        (32, [44, 51, 56, 60]),  # G#
        (37, [49, 56, 61, 64]),  # C#m
    ]
    n_blocks = int(math.ceil(total_beats / 8.0))
    for i in range(n_blocks):
        b0 = i * 8.0
        root, chord = prog[i % len(prog)]
        deep = 3 <= i <= 6
        # Deep abyssal contrabass drone + organ hymn
        sb.add_note(1, root, b0, 7.8, vel=84 if not deep else 94)
        sb.add_swell(2, b0, 7.8, lo=50, hi=108 if deep else 84)
        sb.add_chord(2, chord, b0, 7.7, vel=64 if not deep else 78, strum=0.06)
        # Wet cavernous harp tide ripples
        arp = [0, 1, 2, 3, 2, 1, 3, 2]
        for k, idx in enumerate(arp):
            sb.add_note(0, chord[idx] + (12 if k in (3, 6) else 0), b0 + k * 1.0, 2.8, vel=66 if k % 2 == 0 else 52)
        # Mournful cello & ghostly choir response
        sb.add_swell(4, b0 + 0.5, 7.0, lo=58, hi=104)
        sb.add_note(4, chord[2], b0 + 0.5, 3.6, vel=72 if not deep else 84)
        sb.add_note(4, chord[1], b0 + 4.2, 3.5, vel=68)
        if deep or i % 2 == 1:
            sb.add_swell(3, b0 + 1.0, 6.4, lo=38, hi=92 if deep else 70)
            sb.add_chord(3, [n + 12 for n in chord[1:3]], b0 + 1.0, 6.4, vel=54 if not deep else 66)

    return sb.to_midi(total_beats), loop_s, "abyss"


def compose_carcosa_snow(seed: int = 2016) -> tuple[mido.MidiFile, float, str]:
    """Black Goat Sanatorium Snowstorm: Glassy Celesta + Eerie Pipe Organ + Howling Bowed Pad (68s, F# minor)."""
    bpm = 62.0
    loop_s = 68.0
    total_beats = (loop_s + 4.5) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_CELESTA, volume=90, pan=74, reverb_send=86)
    sb.setup_channel(1, GM_CHURCH_ORGAN, volume=78, pan=50, reverb_send=90)
    sb.setup_channel(2, GM_PAD_BOWED, volume=86, pan=64, reverb_send=88)
    sb.setup_channel(3, GM_VIOLA, volume=84, pan=44, reverb_send=78)
    sb.setup_channel(4, GM_CONTRABASS, volume=80, pan=64, reverb_send=58)

    prog = [
        (30, [54, 57, 61], [78, 76, 73, 69]),  # F#m
        (35, [47, 54, 59], [74, 73, 71, 66]),  # Bm
        (33, [45, 52, 57], [76, 73, 69, 64]),  # A
        (37, [49, 55, 61], [73, 70, 67, 66]),  # C#dim/7 eerie Carcosa turn
    ]
    n_blocks = int(math.ceil(total_beats / 8.0))
    for i in range(n_blocks):
        b0 = i * 8.0
        root, chord, mel = prog[i % len(prog)]
        storm = 3 <= i <= 6
        sb.add_note(4, root, b0, 7.8, vel=76)
        # Howling wind-pad swell
        sb.add_swell(2, b0, 7.8, lo=46, hi=110 if storm else 84)
        sb.add_chord(2, chord + [chord[0] + 12], b0, 7.7, vel=64 if not storm else 76)
        # Eerie pipe organ shadows
        sb.add_swell(1, b0 + 0.5, 7.0, lo=42, hi=88 if storm else 68)
        sb.add_chord(1, chord, b0 + 0.5, 6.8, vel=56 if not storm else 68)
        # Glassy crystalline celesta snowfall
        for k, m in enumerate(mel):
            sb.add_note(0, m, b0 + k * 2.0, 2.8, vel=66 if not storm else 76)
            if storm:
                sb.add_note(0, m + 12, b0 + k * 2.0 + 1.0, 1.8, vel=48)
        if i >= 1:
            sb.add_swell(3, b0 + 1.0, 6.4, lo=52, hi=98 if storm else 78)
            sb.add_note(3, mel[0] - 12, b0 + 1.0, 3.0, vel=68)
            sb.add_note(3, mel[2] - 12, b0 + 4.4, 3.2, vel=64)

    return sb.to_midi(total_beats), loop_s, "glacial"


def compose_evacuation_chase(seed: int = 2017) -> tuple[mido.MidiFile, float, str]:
    """Final Escape Rush: Urgent Ticking Strings + Escape Percussion + Distant Rotor/Brass (52s, E minor, 136 BPM)."""
    bpm = 136.0
    loop_s = 52.0
    total_beats = (loop_s + 3.5) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_PIZZICATO, volume=96, pan=48, reverb_send=40)
    sb.setup_channel(1, GM_TREMOLO_STRINGS, volume=88, pan=74, reverb_send=52)
    sb.setup_channel(2, GM_FRENCH_HORN, volume=94, pan=56, reverb_send=54)
    sb.setup_channel(3, GM_CELLO, volume=96, pan=64, reverb_send=44)
    sb.setup_channel(4, GM_TIMPANI, volume=106, pan=60, reverb_send=42)
    sb.setup_channel(5, GM_WOODBLOCK, volume=80, pan=80, reverb_send=24)
    sb.setup_channel(9, None, volume=92, pan=64, reverb_send=30)

    prog = [
        (40, [52, 55, 59]),  # Em
        (36, [48, 52, 55]),  # C
        (38, [50, 54, 57]),  # D
        (35, [47, 51, 54]),  # B7
    ]
    n_bars = int(math.ceil(total_beats / 4.0))
    for b in range(n_bars):
        b0 = b * 4.0
        root, chord = prog[(b // 2) % len(prog)]
        surge = 10 <= b < 24
        # Relentless 8th-note ticking strings + clockwork pulse
        for e in range(8):
            sb.add_note(0, chord[e % 3] + (12 if e in (3, 7) else 0), b0 + e * 0.5, 0.34, vel=84 if e in (0, 3, 6) else 64)
            sb.add_note(5, 76 if e % 2 == 0 else 71, b0 + e * 0.5, 0.08, vel=68 if e % 2 == 0 else 44, humanize_beats=0.002)
            # Tight escape snare/kick percussion
            if e in (0, 3, 6):
                sb.add_note(9, 36, b0 + e * 0.5, 0.18, vel=94 if surge else 82)
            if e in (2, 4, 7):
                sb.add_note(9, 38, b0 + e * 0.5, 0.15, vel=72 if surge else 56)
            sb.add_note(9, 42, b0 + e * 0.5, 0.10, vel=62 if e % 2 == 0 else 46)
        sb.add_note(3, root, b0, 3.8, vel=88 if surge else 78)
        sb.add_chord(1, [n + 12 for n in chord], b0, 3.85, vel=72 if surge else 58)
        sb.add_note(4, root, b0, 0.45, vel=96)
        if b % 2 == 0:
            sb.add_note(2, chord[2], b0, 2.2, vel=90 if surge else 74)
        else:
            sb.add_note(2, chord[0] + 12, b0 + 1.0, 1.8, vel=86 if surge else 70)

    return sb.to_midi(total_beats), loop_s, "combat"


def compose_deduction_clockwork(seed: int = 2018) -> tuple[mido.MidiFile, float, str]:
    """Noir Clue Deduction: Ticking Felt Piano + Pizzicato Strings + Bass Clarinet + Woodblock (60s, G minor)."""
    bpm = 84.0
    loop_s = 60.0
    total_beats = (loop_s + 4.0) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_PIANO, volume=92, pan=56, reverb_send=52)
    sb.setup_channel(1, GM_PIZZICATO, volume=86, pan=76, reverb_send=44)
    sb.setup_channel(2, GM_BASS_CLARINET, volume=90, pan=44, reverb_send=58)
    sb.setup_channel(3, GM_WOODBLOCK, volume=62, pan=82, reverb_send=26)
    sb.setup_channel(4, GM_ACOUSTIC_BASS, volume=82, pan=64, reverb_send=28)

    prog = [
        (43, [55, 58, 62, 65]),  # Gm7
        (39, [51, 55, 58, 62]),  # Ebmaj7
        (36, [48, 55, 58, 63]),  # Cm9
        (38, [50, 54, 57, 60]),  # D7
    ]
    n_bars = int(math.ceil(total_beats / 4.0))
    for b in range(n_bars):
        b0 = b * 4.0
        root, chord = prog[(b // 2) % len(prog)]
        # Delicate clockwork tick
        for e in range(4):
            sb.add_note(3, 72 if e % 2 == 0 else 67, b0 + e, 0.10, vel=54 if e % 2 == 0 else 40, humanize_beats=0.003)
        sb.add_note(4, root, b0, 1.8, vel=72)
        sb.add_note(4, root + 7, b0 + 2.0, 1.8, vel=64)
        # Inquisitive piano ticking figure
        for e in range(8):
            if e in (0, 2, 3, 5, 6):
                sb.add_note(0, chord[e % len(chord)] + (12 if e == 6 else 0), b0 + e * 0.5, 0.75, vel=66 if e in (0, 3) else 52)
        # Pizzicato counterpoint
        sb.add_note(1, chord[1], b0 + 0.5, 0.35, vel=68)
        sb.add_note(1, chord[3], b0 + 1.5, 0.35, vel=62)
        sb.add_note(1, chord[2], b0 + 2.5, 0.35, vel=70)
        sb.add_note(1, chord[0], b0 + 3.5, 0.35, vel=58)
        # Smoky bass clarinet detective theme
        if b % 2 == 0:
            sb.add_swell(2, b0 + 0.25, 3.4, lo=56, hi=104, steps=6)
            sb.add_note(2, chord[2] - 12, b0 + 0.25, 1.9, vel=76)
            sb.add_note(2, chord[3] - 12, b0 + 2.25, 1.5, vel=70)
        else:
            sb.add_note(2, chord[0] - 12, b0 + 1.0, 2.4, vel=72)

    return sb.to_midi(total_beats), loop_s, "chamber"


def compose_armory_noir(seed: int = 2019) -> tuple[mido.MidiFile, float, str]:
    """Smoky Black-Market Armory: Muted Trumpet/Sax + Rhodes + Upright Bass + Dark Cello (56s, C minor)."""
    bpm = 72.0
    loop_s = 56.0
    total_beats = (loop_s + 4.0) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_RHODES, volume=88, pan=56, reverb_send=54)
    sb.setup_channel(1, GM_ACOUSTIC_BASS, volume=92, pan=64, reverb_send=24)
    sb.setup_channel(2, GM_CELLO, volume=82, pan=44, reverb_send=62)
    sb.setup_channel(3, GM_MUTE_TRUMPET, volume=76, pan=74, reverb_send=66)
    sb.setup_channel(9, None, volume=56, pan=68, reverb_send=38)

    prog = [
        (36, [55, 58, 62, 63]),  # Cm9
        (41, [53, 56, 60, 63]),  # Fm7
        (38, [53, 56, 60, 62]),  # Dm7b5
        (43, [53, 55, 59, 63]),  # G7alt
    ]
    n_bars = int(math.ceil(total_beats / 4.0))
    for b in range(n_bars):
        b0 = b * 4.0
        root, chord = prog[b % len(prog)]
        # Laid-back noir walking bass
        sb.add_note(1, root, b0, 1.3, vel=78)
        sb.add_note(1, root + 3, b0 + 1.5, 0.9, vel=64)
        sb.add_note(1, root + 7, b0 + 2.25, 0.9, vel=68)
        sb.add_note(1, root + 5, b0 + 3.25, 0.65, vel=58)
        # Warm smoky Rhodes minor-9 voicings
        sb.add_chord(0, chord, b0, 2.2, vel=60, strum=0.045)
        sb.add_chord(0, chord, b0 + 2.65, 1.1, vel=48, strum=0.04)
        # Subtle jazz ride/brush feel
        sb.add_note(9, 51, b0, 0.2, vel=42)
        sb.add_note(9, 51, b0 + 1.0, 0.2, vel=38)
        sb.add_note(9, 51, b0 + 1.66, 0.2, vel=32)
        sb.add_note(9, 51, b0 + 2.0, 0.2, vel=44)
        sb.add_note(9, 40, b0 + 3.0, 0.2, vel=36)
        # Dark velvet cello pedal + occasional muted trumpet noir sigh
        sb.add_note(2, root + 12, b0, 3.8, vel=62)
        if b % 4 == 1:
            sb.add_swell(3, b0 + 0.5, 3.0, lo=44, hi=96, steps=6)
            sb.add_note(3, chord[3], b0 + 0.5, 2.2, vel=66)
            sb.add_note(3, chord[1], b0 + 2.8, 1.4, vel=58)
        elif b % 4 == 3:
            sb.add_note(3, chord[2], b0 + 1.25, 2.0, vel=60)

    return sb.to_midi(total_beats), loop_s, "chamber"


def compose_madness_drone(seed: int = 2020) -> tuple[mido.MidiFile, float, str]:
    """Low-SAN Madness Layer: Sub-Bass Heartbeat + Bowed Metallic Harmonics + Dissonant Choir (48s, F# Locrian)."""
    bpm = 60.0
    loop_s = 48.0
    total_beats = (loop_s + 4.0) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_CONTRABASS, volume=98, pan=64, reverb_send=78)
    sb.setup_channel(1, GM_PAD_BOWED, volume=92, pan=54, reverb_send=94)
    sb.setup_channel(2, GM_CHOIR_AAHS, volume=78, pan=74, reverb_send=96)
    sb.setup_channel(3, GM_TIMPANI, volume=96, pan=64, reverb_send=62)
    sb.setup_channel(4, GM_TREMOLO_STRINGS, volume=68, pan=44, reverb_send=90)

    clusters = [
        (30, [54, 55, 60]),  # F# + G + C (tritone + m2 madness)
        (29, [53, 54, 59]),  # F + F# + B
        (31, [55, 61, 62]),  # G + C# + D
        (30, [54, 60, 61]),  # F# + C + C#
    ]
    n_blocks = int(math.ceil(total_beats / 12.0))
    for i in range(n_blocks):
        b0 = i * 12.0
        root, cl = clusters[i % len(clusters)]
        sb.add_note(0, root, b0, 11.8, vel=88)
        sb.add_swell(1, b0, 11.8, lo=44, hi=108)
        sb.add_chord(1, cl, b0, 11.6, vel=72)
        sb.add_swell(2, b0 + 1.5, 9.5, lo=32, hi=90)
        sb.add_chord(2, [n + 12 for n in cl[:2]], b0 + 1.5, 9.5, vel=58)
        sb.add_chord(4, [cl[1] + 12, cl[2] + 12], b0 + 3.0, 7.5, vel=50)
        # Slow lub-dub sub-bass heartbeat pulse every 2 beats
        for k in range(6):
            hb = b0 + k * 2.0
            sb.add_note(3, root, hb, 0.35, vel=90)
            sb.add_note(3, root, hb + 0.38, 0.28, vel=68)

    return sb.to_midi(total_beats), loop_s, "abyss"


def compose_tragedy_requiem(seed: int = 2021) -> tuple[mido.MidiFile, float, str]:
    """Tragic / Bittersweet Ending Requiem: Solo Melancholic Violin + Dark Felt Piano + Cello (44s, D minor)."""
    bpm = 56.0
    loop_s = 44.0
    total_beats = (loop_s + 4.0) * bpm / 60.0
    sb = ScoreBuilder(bpm, seed)
    sb.setup_channel(0, GM_VIOLIN, volume=96, pan=58, reverb_send=78)
    sb.setup_channel(1, GM_PIANO, volume=86, pan=68, reverb_send=68)
    sb.setup_channel(2, GM_CELLO, volume=86, pan=44, reverb_send=72)
    sb.setup_channel(3, GM_STRINGS_2, volume=72, pan=74, reverb_send=82)

    prog = [
        (38, [50, 57, 62, 65], [74, 72, 69, 65]),  # Dm
        (34, [46, 53, 58, 62], [67, 69, 70, 69]),  # Bbmaj7
        (31, [43, 50, 55, 58], [70, 69, 67, 62]),  # Gm7
        (33, [45, 52, 57, 61], [64, 65, 64, 61]),  # A7
        (38, [50, 57, 62, 65], [74, 76, 77, 74]),  # Dm soaring reprise
        (36, [48, 55, 60, 64], [72, 69, 67, 64]),  # C/E
        (34, [46, 53, 57, 62], [69, 67, 65, 62]),  # Bb
        (33, [45, 52, 57, 60], [64, 62, 61, 62]),  # A -> Dm sigh
    ]
    for i, (root, chord, mel) in enumerate(prog):
        b0 = i * 5.2
        sb.add_note(2, root, b0, 5.0, vel=76)
        sb.add_swell(3, b0, 5.1, lo=48, hi=96)
        sb.add_chord(3, chord[:3], b0, 5.0, vel=58)
        sb.add_pedal(1, b0, 5.0)
        for k, n in enumerate(chord):
            sb.add_note(1, n, b0 + k * 1.25, 2.2, vel=62 if k == 0 else 50)
        # Weeping solo violin aria
        sb.add_swell(0, b0, 5.1, lo=60, hi=112)
        for k, m in enumerate(mel):
            sb.add_note(0, m, b0 + k * 1.25, 1.35 if k < 3 else 1.6, vel=76 if i < 4 else 86)

    return sb.to_midi(total_beats), loop_s, "cathedral"


TRACK_BUILDERS: list[tuple[str, Callable[[int], tuple[mido.MidiFile, float, str]], int]] = [
    ("title", compose_title, 2001),
    ("investigation_calm", compose_investigation_calm, 2002),
    ("investigation_tense", compose_investigation_tense, 2003),
    ("danger", compose_danger, 2004),
    ("eerie", compose_eerie, 2005),
    ("bell_theme", compose_bell_theme, 2006),
    ("deep_sea_oath", compose_deep_sea_oath, 2007),
    ("yellow_sanatorium", compose_yellow_sanatorium, 2008),
    ("western_theme", compose_western_theme, 2009),
    ("beneath_ground_theme", compose_beneath_ground_theme, 2010),
    ("ending_good", compose_ending_good, 2011),
    ("ending_bad", compose_ending_bad, 2012),
    ("task_timer", compose_task_timer, 2013),
    ("boss_mythos", compose_boss_mythos, 2014),
    ("reef_oath_abyss", compose_reef_oath_abyss, 2015),
    ("carcosa_snow", compose_carcosa_snow, 2016),
    ("evacuation_chase", compose_evacuation_chase, 2017),
    ("deduction_clockwork", compose_deduction_clockwork, 2018),
    ("armory_noir", compose_armory_noir, 2019),
    ("madness_drone", compose_madness_drone, 2020),
    ("tragedy_requiem", compose_tragedy_requiem, 2021),
]


def generate_all(only: list[str] | None = None, vorbis_q: float = VORBIS_Q) -> dict[str, dict[str, float]]:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    only_set = set(only) if only else None
    results: dict[str, dict[str, float]] = {}

    for name, fn, seed in TRACK_BUILDERS:
        if only_set is not None and name not in only_set:
            continue
        mid, loop_s, preset = fn(seed)
        raw_audio = _render_midi(mid, tag=name, gain=0.68)
        mastered = _master_pedalboard(raw_audio, preset=preset)
        xfade = 2.5 if "ending_" in name else 3.0
        looped = make_seamless_loop(mastered, loop_s, xfade_s=xfade)
        out_path = OUT_DIR / f"{name}.ogg"
        stats = encode_mastered_ogg(
            looped,
            out_path,
            target_lufs=-20.0,
            tag=f"orch_{name}",
            channels=2,
            peak_ceiling_db=-1.6,
            vorbis_q=vorbis_q,
            is_short_sfx=False,
        )
        results[name] = stats
        print(
            f"[orch] {out_path.name:<26} dur={stats['duration']:5.2f}s size={stats['size_kb']:6.1f}KB "
            f"LUFS={stats['lufs']:6.2f} peak={stats['max_db']:6.2f}dBFS preset={preset}",
            flush=True,
        )
    return results


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Render all 13 Tide Archive v5.0 orchestral BGM tracks via FluidSynth + pedalboard."
    )
    parser.add_argument("--only", nargs="*", help="Optional subset of track IDs to render.")
    parser.add_argument("--vorbis-q", type=float, default=VORBIS_Q, help=f"Vorbis quality (default: {VORBIS_Q}).")
    args = parser.parse_args()
    generate_all(only=args.only, vorbis_q=args.vorbis_q)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
