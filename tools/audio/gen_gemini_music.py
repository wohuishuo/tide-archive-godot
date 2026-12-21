"""Gemini Lyria Music batch synthesizer for Tide Archive v5.0 (44.1kHz stereo OGG).

Uses the official `google-genai` SDK with Gemini Lyria (`lyria-4`)
to synthesize dark-gothic / Lovecraftian stereo soundtracks, applies seamless equal-power
loop crossfades, masters to -20 LUFS / <= -1.6 dBFS peak, and encodes 44.1kHz stereo
OGG Vorbis assets into `audio/music/`.

When `GEMINI_API_KEY` / `GOOGLE_API_KEY` or `google-genai` is unavailable, runs a
clean readiness check (`--dry-run` / status report) without faking or bypassing audio.
"""

from __future__ import annotations

import argparse
import asyncio
import importlib.util
import os
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import numpy as np

from synth_lib import (
    SR,
    encode_mastered_ogg,
    make_seamless_loop,
    to_stereo,
)

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "audio" / "music"

DEFAULT_MODEL = "lyria-4"
LYRIA_PCM_SR = 48000
LYRIA_CHANNELS = 2
TARGET_LUFS = -20.0
PEAK_CEILING_DB = -1.6
VORBIS_Q = 5.0


@dataclass(frozen=True)
class MusicTrackSpec:
    track_id: str
    title: str
    duration_s: float
    loopable: bool
    bpm: int
    scale: str
    density: float
    brightness: float
    prompt: str
    negative_prompt: str = "bright pop, upbeat EDM, cheerful brass, vocals, lyrics, clap"


TRACK_SPECS: list[MusicTrackSpec] = [
    MusicTrackSpec(
        track_id="title",
        title="Tide Archive Main Title (Coastal Dark-Gothic)",
        duration_s=74.0,
        loopable=True,
        bpm=66,
        scale="D_MINOR",
        density=0.42,
        brightness=0.35,
        prompt=(
            "Haunting coastal dark-gothic chamber score in D Dorian. Felt upright piano motif, "
            "deep bowed cello and contrabass drone, distant salt-fog resonance, melancholic "
            "1920s occult archive atmosphere, cinematic reverb, restrained and solemn."
        ),
    ),
    MusicTrackSpec(
        track_id="investigation_calm",
        title="Archive Investigation — Calm",
        duration_s=72.0,
        loopable=True,
        bpm=76,
        scale="A_MINOR",
        density=0.45,
        brightness=0.42,
        prompt=(
            "Moody noir detective investigation underscore in A minor. Warm muted electric Rhodes, "
            "subtle plucked upright bass pulse, delicate felt piano arpeggios, soft brushed rain "
            "room tone, mysterious late-night library study tension."
        ),
    ),
    MusicTrackSpec(
        track_id="investigation_tense",
        title="Archive Investigation — Tense",
        duration_s=74.0,
        loopable=True,
        bpm=88,
        scale="C_MINOR",
        density=0.58,
        brightness=0.38,
        prompt=(
            "Suspenseful occult investigation score in C minor. Crisp antique clockwork ticking "
            "percussion, bowed dark cello ostinato, muted low piano stabs, brooding chromatic "
            "strings building quiet dread."
        ),
    ),
    MusicTrackSpec(
        track_id="danger",
        title="Mythos Combat & Pursuit — Danger",
        duration_s=72.0,
        loopable=True,
        bpm=112,
        scale="E_MINOR",
        density=0.80,
        brightness=0.48,
        prompt=(
            "Urgent dark-gothic horror combat score in E Phrygian. Heavy war timpani and low "
            "taiko-like thumps, aggressive tremolando strings, dissonant muted low brass swells, "
            "relentless Lovecraftian pursuit momentum."
        ),
    ),
    MusicTrackSpec(
        track_id="eerie",
        title="Cosmic Horror — Eerie",
        duration_s=76.0,
        loopable=True,
        bpm=56,
        scale="F_SHARP_MINOR",
        density=0.32,
        brightness=0.30,
        prompt=(
            "Unsettling Lovecraftian cosmic horror ambient underscore in F# minor. Bowed glass "
            "harmonics, deep abyssal sub-bass binaural drone, ghostly col legno strings, "
            "distant hollow wind, sparse tritone tension."
        ),
    ),
    MusicTrackSpec(
        track_id="bell_theme",
        title="Thirteenth Bell — Fog Bell Tower",
        duration_s=76.0,
        loopable=True,
        bpm=62,
        scale="C_SHARP_MINOR",
        density=0.46,
        brightness=0.34,
        prompt=(
            "Solemn East Asian gothic coastal mountain town theme in C# minor. Distant massive "
            "bronze temple bell tolling slowly through thick fog, sorrowful muted piano counter-melody, "
            "cold mist string pads, deep eerie resonance."
        ),
    ),
    MusicTrackSpec(
        track_id="deep_sea_oath",
        title="Reef Oath — Innsmouth Abyssal Theme",
        duration_s=74.0,
        loopable=True,
        bpm=64,
        scale="D_MINOR",
        density=0.54,
        brightness=0.28,
        prompt=(
            "Lovecraftian deep-sea gothic score in D Phrygian. Sunken pipe organ chords, "
            "mournful foghorn-like low brass swells, wet cavern reverb, bowed contrabass tide "
            "ostinato, eerie distant liturgical wordless harmonics, brine-soaked dread."
        ),
    ),
    MusicTrackSpec(
        track_id="yellow_sanatorium",
        title="Black Goat Sanatorium — Carcosa Theme",
        duration_s=74.0,
        loopable=True,
        bpm=68,
        scale="G_MINOR",
        density=0.50,
        brightness=0.40,
        prompt=(
            "Decadent gothic psychological horror waltz in G minor inspired by Carcosa and a "
            "shadowy 1920s sanatorium. Slightly detuned antique music-box celesta, weeping solo "
            "viola melody, dark subterranean ritual cello drone, creeping surreal beauty."
        ),
    ),
    MusicTrackSpec(
        track_id="western_theme",
        title="Bulltown Revolver — 1926 Frontier Noir",
        duration_s=48.0,
        loopable=True,
        bpm=80,
        scale="D_MINOR",
        density=0.56,
        brightness=0.46,
        prompt=(
            "Dark gothic 1926 American frontier noir theme in D minor. Plucked baritone acoustic "
            "guitar arpeggios, lonely melancholic blues harmonica bend motif, dusty upright bass, "
            "subtle snare brush groove, ominous desert twilight atmosphere."
        ),
    ),
    MusicTrackSpec(
        track_id="beneath_ground_theme",
        title="Beneath Ground — Northern Blizzard & Cavern",
        duration_s=48.0,
        loopable=True,
        bpm=66,
        scale="B_MINOR",
        density=0.48,
        brightness=0.32,
        prompt=(
            "Sub-zero northern wilderness horror score in B minor. Icy steel-string plucks, "
            "howling blizzard wind resonance, glacial sustained cello harmonies, subterranean "
            "stone cavern bass pulse, bleak and claustrophobic."
        ),
    ),
    MusicTrackSpec(
        track_id="ending_good",
        title="Case Closed — Bittersweet Dawn",
        duration_s=24.0,
        loopable=True,
        bpm=68,
        scale="F_MAJOR",
        density=0.44,
        brightness=0.54,
        prompt=(
            "Bittersweet gothic noir dawn resolution in F major and D minor. Warm intimate felt "
            "piano melody, gentle glowing chamber strings, quiet relief after surviving a long night, "
            "noble and reflective."
        ),
    ),
    MusicTrackSpec(
        track_id="ending_bad",
        title="Case Lost — Tragic Abyss",
        duration_s=24.0,
        loopable=True,
        bpm=54,
        scale="B_MINOR",
        density=0.38,
        brightness=0.22,
        prompt=(
            "Bleak tragic Lovecraftian ending theme in B minor. Slow mournful low piano chords, "
            "distant tolling bronze bell, collapsing dark cello and contrabass harmonics, "
            "inevitable sorrow and creeping silence."
        ),
    ),
    MusicTrackSpec(
        track_id="task_timer",
        title="Deadline Countdown — Urgent Timer",
        duration_s=40.0,
        loopable=True,
        bpm=120,
        scale="A_MINOR",
        density=0.74,
        brightness=0.45,
        prompt=(
            "Tight urgent countdown tension cue in A minor at 120 BPM. Crisp mechanical stopwatch "
            "ostinato, pulsing muted low strings, heartbeat sub-bass accents, rising dark brass "
            "foreshadowing an imminent deadline."
        ),
    ),
]


def get_api_key() -> str:
    return (os.environ.get("GEMINI_API_KEY") or os.environ.get("GOOGLE_API_KEY") or "").strip()


def has_genai_sdk() -> bool:
    try:
        return importlib.util.find_spec("google.genai") is not None
    except ModuleNotFoundError:
        return False


def check_environment() -> tuple[bool, list[str]]:
    issues: list[str] = []
    if not has_genai_sdk():
        issues.append("Missing Python package `google-genai` (install via: pip install google-genai)")
    if not get_api_key():
        issues.append(
            "Missing API key: set GEMINI_API_KEY (or GOOGLE_API_KEY), or connect the Gemini API plugin"
        )
    return (len(issues) == 0), issues


def _resample_linear(stereo: np.ndarray, src_sr: int, dst_sr: int) -> np.ndarray:
    if src_sr == dst_sr:
        return stereo
    s = to_stereo(stereo)
    n_in = s.shape[1]
    n_out = int(round(n_in * (dst_sr / float(src_sr))))
    if n_in == 0 or n_out == 0:
        return np.zeros((2, 0), dtype=np.float64)
    x_old = np.linspace(0.0, 1.0, n_in, endpoint=False)
    x_new = np.linspace(0.0, 1.0, n_out, endpoint=False)
    left = np.interp(x_new, x_old, s[0])
    right = np.interp(x_new, x_old, s[1])
    return np.stack([left, right], axis=0)


async def _synthesize_track_lyria(
    spec: MusicTrackSpec,
    api_key: str,
    model: str,
    seed: int | None = None,
) -> np.ndarray:
    """Stream raw 48kHz stereo PCM16 from Gemini Lyria Realtime and resample to 44.1kHz."""
    from google import genai
    from google.genai import types

    client = genai.Client(api_key=api_key, http_options={"api_version": "v1alpha"})
    xfade_s = 3.0 if spec.loopable else 0.0
    capture_s = spec.duration_s + xfade_s + 1.0
    target_bytes = int(capture_s * LYRIA_PCM_SR * LYRIA_CHANNELS * 2)

    chunks: list[bytes] = []
    received = 0

    async with client.aio.live.music.connect(model=model) as session:
        await session.set_weighted_prompts(
            prompts=[
                types.WeightedPrompt(text=spec.prompt, weight=1.0),
                types.WeightedPrompt(text=spec.negative_prompt, weight=-0.4),
            ]
        )
        cfg_kwargs: dict[str, Any] = {
            "bpm": spec.bpm,
            "density": spec.density,
            "brightness": spec.brightness,
            "temperature": 1.0,
        }
        if hasattr(types, "Scale") and hasattr(types.Scale, spec.scale):
            cfg_kwargs["scale"] = getattr(types.Scale, spec.scale)
        if seed is not None:
            cfg_kwargs["seed"] = seed
        await session.set_music_generation_config(
            config=types.LiveMusicGenerationConfig(**cfg_kwargs)
        )
        await session.play()

        async for message in session.receive():
            server_content = getattr(message, "server_content", None)
            if not server_content:
                continue
            audio_chunks = getattr(server_content, "audio_chunks", None) or []
            for chunk in audio_chunks:
                data = getattr(chunk, "data", None)
                if data:
                    chunks.append(data)
                    received += len(data)
            if received >= target_bytes:
                break

        await session.pause()

    raw = b"".join(chunks)[:target_bytes]
    pcm = np.frombuffer(raw, dtype=np.int16).astype(np.float64) / 32768.0
    frames = pcm.size // LYRIA_CHANNELS
    stereo_48k = pcm[: frames * LYRIA_CHANNELS].reshape(frames, LYRIA_CHANNELS).T
    stereo_44k = _resample_linear(stereo_48k, LYRIA_PCM_SR, SR)

    if spec.loopable:
        return make_seamless_loop(stereo_44k, spec.duration_s, xfade_s=xfade_s)
    n_exact = int(round(spec.duration_s * SR))
    out = stereo_44k[:, :n_exact]
    # Gentle 0.8s fade-out on non-looping ending if ever configured
    fade_n = min(out.shape[1], int(0.8 * SR))
    if fade_n > 1:
        out[:, -fade_n:] *= np.linspace(1.0, 0.0, fade_n)[None, :]
    return out


def print_plan(specs: list[MusicTrackSpec], out_dir: Path, model: str) -> None:
    ready, issues = check_environment()
    print(f"Tide Archive v5.0 — Gemini Lyria Music Batch Plan ({len(specs)} tracks)")
    print(f"Model:   {model}")
    print(f"Out dir: {out_dir}")
    print(f"Format:  44.1kHz stereo OGG Vorbis (-q:a {VORBIS_Q}, target {TARGET_LUFS:.1f} LUFS, peak <= {PEAK_CEILING_DB:.1f} dBFS)")
    print("-" * 100)
    print(f"{'Track ID':<24} {'Dur(s)':>7} {'BPM':>5} {'Loop':>6} {'Exists':>7}  Prompt")
    print("-" * 100)
    for sp in specs:
        exists = "yes" if (out_dir / f"{sp.track_id}.ogg").exists() else "no"
        short_p = sp.prompt if len(sp.prompt) <= 46 else sp.prompt[:43] + "..."
        print(f"{sp.track_id:<24} {sp.duration_s:>7.1f} {sp.bpm:>5d} {str(sp.loopable):>6} {exists:>7}  {short_p}")
    print("-" * 100)
    if ready:
        print("Environment status: READY (google-genai installed + API key detected)")
    else:
        print("Environment status: NOT READY (dry-run only; no audio synthesized)")
        for issue in issues:
            print(f"  - {issue}")


def run_batch(
    only: list[str] | None = None,
    out_dir: Path = OUT_DIR,
    model: str = DEFAULT_MODEL,
    dry_run: bool = False,
    overwrite: bool = False,
    seed: int | None = None,
) -> int:
    specs = TRACK_SPECS
    if only:
        only_set = set(only)
        specs = [s for s in TRACK_SPECS if s.track_id in only_set]
        missing = sorted(only_set - {s.track_id for s in specs})
        if missing:
            print(f"[error] Unknown track id(s): {', '.join(missing)}", file=sys.stderr)
            return 2

    if dry_run:
        print_plan(specs, out_dir, model)
        return 0

    ready, issues = check_environment()
    if not ready:
        print_plan(specs, out_dir, model)
        print(
            "\n[blocked] Cannot run live Lyria synthesis without Gemini API credentials & SDK. "
            "Pass --dry-run to inspect the batch plan.",
            file=sys.stderr,
        )
        return 1

    api_key = get_api_key()
    out_dir.mkdir(parents=True, exist_ok=True)
    for idx, spec in enumerate(specs):
        out_path = out_dir / f"{spec.track_id}.ogg"
        if out_path.exists() and not overwrite:
            print(f"[skip] {out_path.name} already exists (use --overwrite to regenerate)")
            continue
        print(f"[lyria] Synthesizing {spec.track_id} ({spec.duration_s:.0f}s, {spec.bpm} BPM)...")
        track_seed = (seed + idx) if seed is not None else None
        stereo = asyncio.run(_synthesize_track_lyria(spec, api_key=api_key, model=model, seed=track_seed))
        stats = encode_mastered_ogg(
            stereo,
            out_path,
            target_lufs=TARGET_LUFS,
            tag=f"lyria_{spec.track_id}",
            channels=2,
            peak_ceiling_db=PEAK_CEILING_DB,
            vorbis_q=VORBIS_Q,
            is_short_sfx=False,
        )
        print(
            f"[ok] {out_path.name}: dur={stats['duration']:.2f}s size={stats['size_kb']:.1f}KB "
            f"LUFS={stats['lufs']:.2f} peak={stats['max_db']:.2f}dBFS"
        )
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Batch-generate Tide Archive v5.0 dark-gothic soundtracks via Gemini Lyria."
    )
    parser.add_argument("--only", nargs="*", help="Optional track IDs to synthesize.")
    parser.add_argument("--dry-run", action="store_true", help="Inspect track specs & API readiness without calling API.")
    parser.add_argument("--list", action="store_true", help="List all configured track IDs and exit.")
    parser.add_argument("--model", default=DEFAULT_MODEL, help=f"Lyria model name (default: {DEFAULT_MODEL}).")
    parser.add_argument("--out-dir", type=Path, default=OUT_DIR, help="Output directory for OGG tracks.")
    parser.add_argument("--overwrite", action="store_true", help="Overwrite existing OGG files.")
    parser.add_argument("--seed", type=int, default=None, help="Optional base RNG seed for reproducibility.")
    args = parser.parse_args()

    if args.list:
        for sp in TRACK_SPECS:
            print(f"{sp.track_id}\t{sp.duration_s:.0f}s\t{sp.bpm}bpm\t{sp.title}")
        return 0

    return run_batch(
        only=args.only,
        out_dir=args.out_dir,
        model=args.model,
        dry_run=args.dry_run,
        overwrite=args.overwrite,
        seed=args.seed,
    )


if __name__ == "__main__":
    raise SystemExit(main())
