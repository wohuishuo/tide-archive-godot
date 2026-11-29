"""Build all Tide Archive music, ambience, and SFX OGG assets and verify."""

from __future__ import annotations

import gen_ambience
import gen_music
import gen_sfx
import verify_audio


def main() -> int:
    gen_music.generate_all()
    gen_ambience.generate_all()
    gen_sfx.generate_all()
    ok = verify_audio.verify_and_report(cleanup_wavs=True)
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
