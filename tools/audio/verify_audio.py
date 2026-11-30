"""Verify all generated OGG audio files, write report, and clean up temporary WAVs."""

from __future__ import annotations

import math
from pathlib import Path

from synth_lib import TMP_WAV_DIR, measure_audio

ROOT = Path(r"C:\Users\艾莉\Documents\Codex\2026-11-28\tide-archive-godot-github-log-app")
REPORT_PATH = Path(r"E:\tide-tmp\audio_report.txt")

EXPECTED_MUSIC = [
    "title.ogg",
    "investigation_calm.ogg",
    "investigation_tense.ogg",
    "danger.ogg",
    "eerie.ogg",
    "bell_theme.ogg",
    "ending_good.ogg",
    "ending_bad.ogg",
    "western_theme.ogg",
    "beneath_ground_theme.ogg",
    "task_timer.ogg",
]

SHORT_LOOP_MUSIC = {
    "western_theme.ogg",
    "beneath_ground_theme.ogg",
    "task_timer.ogg",
}

EXPECTED_AMBIENCE = [
    "bell_wind.ogg",
    "bell_forest.ogg",
    "bell_cave.ogg",
]

EXPECTED_SFX = [
    "ui_hover.ogg",
    "ui_click.ogg",
    "ui_open.ogg",
    "ui_close.ogg",
    "page_turn.ogg",
    "type_tick.ogg",
    "dice_rattle.ogg",
    "roll_success.ogg",
    "roll_critical.ogg",
    "roll_fail.ogg",
    "roll_fumble.ogg",
    "push_roll.ogg",
    "luck_spend.ogg",
    "hurt.ogg",
    "heal.ogg",
    "sanity_drop.ogg",
    "heartbeat.ogg",
    "trust_up.ogg",
    "trust_down.ogg",
    "clock_warning.ogg",
    "game_over.ogg",
    "toast.ogg",
    "chapter_card.ogg",
    "gunshot.ogg",
    "revolver_cock.ogg",
    "page_flip_big.ogg",
    "menu_open.ogg",
    "save_ok.ogg",
    "investigated.ogg",
]


def verify_and_report(cleanup_wavs: bool = True) -> bool:
    files: list[tuple[str, Path]] = []
    for name in EXPECTED_MUSIC:
        files.append(("music", ROOT / "audio" / "music" / name))
    for name in EXPECTED_AMBIENCE:
        files.append(("ambience", ROOT / "audio" / name))
    for name in EXPECTED_SFX:
        files.append(("sfx", ROOT / "audio" / "sfx" / name))

    rows: list[tuple[str, str, float, float, float, float]] = []
    failures: list[str] = []
    music_kb = 0.0
    amb_kb = 0.0
    sfx_kb = 0.0

    for cat, path in files:
        if not path.exists():
            failures.append(f"MISSING: {path}")
            continue
        st = measure_audio(path)
        rel = path.relative_to(ROOT).as_posix()
        peak_db = st["max_db"]
        lufs = st["lufs"]
        rows.append((cat, rel, st["duration"], st["size_kb"], peak_db, lufs))

        if cat == "music":
            music_kb += st["size_kb"]
            if "ending_" in path.name:
                if not (20.0 <= st["duration"] <= 30.0):
                    failures.append(f"DURATION {rel}: {st['duration']:.2f}s not in 20-30s")
            elif path.name in SHORT_LOOP_MUSIC:
                if not (30.0 <= st["duration"] <= 60.0):
                    failures.append(f"DURATION {rel}: {st['duration']:.2f}s not in 30-60s")
            else:
                if not (70.0 <= st["duration"] <= 100.0):
                    failures.append(f"DURATION {rel}: {st['duration']:.2f}s not in 70-100s")
        elif cat == "ambience":
            amb_kb += st["size_kb"]
            if not (30.0 <= st["duration"] <= 45.0):
                failures.append(f"DURATION {rel}: {st['duration']:.2f}s not in 30-45s")
        elif cat == "sfx":
            sfx_kb += st["size_kb"]
            if st["size_kb"] > 60.0:
                failures.append(f"SIZE {rel}: {st['size_kb']:.1f} KB > 60 KB")

        if peak_db > -1.0:
            failures.append(f"PEAK {rel}: {peak_db:.2f} dBFS > -1.0 dBFS")

    if music_kb > 9.0 * 1024.0:
        failures.append(f"MUSIC TOTAL SIZE: {music_kb / 1024.0:.2f} MB > 9.00 MB")

    if cleanup_wavs and TMP_WAV_DIR.exists():
        for wav in TMP_WAV_DIR.glob("*.wav"):
            wav.unlink(missing_ok=True)
        leftover_wavs = list(TMP_WAV_DIR.glob("*.wav"))
        if leftover_wavs:
            failures.append(f"LEFTOVER WAVS: {len(leftover_wavs)}")

    lines = [
        "Tide Archive Audio Verification Report",
        "=" * 88,
        f"{'Path':<40} {'Duration(s)':>11} {'Size(KB)':>10} {'Peak(dBFS)':>12} {'LUFS':>10}",
        "-" * 88,
    ]
    for _, rel, dur, kb, peak, lufs in rows:
        lufs_str = f"{lufs:.2f}" if math.isfinite(lufs) else "n/a(<0.4s)"
        lines.append(f"{rel:<40} {dur:>11.2f} {kb:>10.2f} {peak:>12.2f} {lufs_str:>10}")

    total_kb = music_kb + amb_kb + sfx_kb
    lines.extend(
        [
            "-" * 88,
            f"Counts: music={len(EXPECTED_MUSIC)}, ambience={len(EXPECTED_AMBIENCE)}, sfx={len(EXPECTED_SFX)}, total={len(rows)}",
            f"Music total:    {music_kb:8.2f} KB ({music_kb / 1024.0:.3f} MB) [limit <= 9.000 MB]",
            f"Ambience total: {amb_kb:8.2f} KB ({amb_kb / 1024.0:.3f} MB)",
            f"SFX total:      {sfx_kb:8.2f} KB ({sfx_kb / 1024.0:.3f} MB)",
            f"Grand total:    {total_kb:8.2f} KB ({total_kb / 1024.0:.3f} MB)",
            f"Status: {'PASS' if not failures else 'FAIL'}",
        ]
    )
    if failures:
        lines.append("Failures:")
        lines.extend(f"  - {f}" for f in failures)

    REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
    REPORT_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines))
    return not failures


if __name__ == "__main__":
    ok = verify_and_report(cleanup_wavs=True)
    raise SystemExit(0 if ok else 1)
