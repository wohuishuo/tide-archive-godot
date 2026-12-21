"""Build all Tide Archive v5.5 music (21), ambience (5), and SFX (65) OGG assets and verify."""

from __future__ import annotations

import gen_ambience
import gen_music
import gen_orchestral_music
import gen_sfx
import gen_sfx_v55
import gen_sfx_wave1
import verify_audio


def main() -> int:
    try:
        gen_orchestral_music.find_fluidsynth()
        gen_orchestral_music.find_soundfont()
        gen_orchestral_music.generate_all()
    except FileNotFoundError as exc:
        print(f"[warn] Orchestral FluidSynth unavailable ({exc}); falling back to procedural gen_music.")
        gen_music.generate_all()
    gen_ambience.generate_all()
    gen_sfx.generate_all()
    gen_sfx_v55.generate_all()
    gen_sfx_wave1.generate_all()
    ok = verify_audio.verify_and_report(cleanup_wavs=True)
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
