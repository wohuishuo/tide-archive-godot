"""Verify all generated OGG audio files (21 BGM, 5 ambience, 65 SFX, VO), write report, clean temp WAVs."""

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
    "deep_sea_oath.ogg",
    "yellow_sanatorium.ogg",
    "ending_good.ogg",
    "ending_bad.ogg",
    "western_theme.ogg",
    "beneath_ground_theme.ogg",
    "task_timer.ogg",
    "boss_mythos.ogg",
    "reef_oath_abyss.ogg",
    "carcosa_snow.ogg",
    "evacuation_chase.ogg",
    "deduction_clockwork.ogg",
    "armory_noir.ogg",
    "madness_drone.ogg",
    "tragedy_requiem.ogg",
]

SHORT_LOOP_MUSIC = {
    "western_theme.ogg",
    "beneath_ground_theme.ogg",
    "task_timer.ogg",
    "evacuation_chase.ogg",
    "deduction_clockwork.ogg",
    "armory_noir.ogg",
    "madness_drone.ogg",
    "tragedy_requiem.ogg",
    "boss_mythos.ogg",
    "reef_oath_abyss.ogg",
    "carcosa_snow.ogg",
}

EXPECTED_AMBIENCE = [
    "audio/bell_wind.ogg",
    "audio/bell_forest.ogg",
    "audio/bell_cave.ogg",
    "audio/ambience/amb_blizzard.ogg",
    "audio/ambience/amb_abyss_depths.ogg",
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
    "coin_bribe.ogg",
    "spell_cast.ogg",
    "psych_ping.ogg",
    "evac_heli.ogg",
    "skill_up.ogg",
    "monster_roar.ogg",
    # v5.5 studio expansion (+30 -> 65)
    "gun_revolver.ogg",
    "gun_shotgun.ogg",
    "gun_rifle.ogg",
    "shell_casing.ogg",
    "blade_draw.ogg",
    "blade_slash.ogg",
    "heavy_blunt.ogg",
    "armor_ricochet.ogg",
    "hit_flesh.ogg",
    "crit_gong.ogg",
    "fumble_shatter.ogg",
    "monster_roar_deep.ogg",
    "monster_shriek.ogg",
    "monster_slither.ogg",
    "monster_claw_rip.ogg",
    "monster_death.ogg",
    "dice_cup_shake.ogg",
    "dice_roll_clack.ogg",
    "dice_lock_tens.ogg",
    "dice_lock_units.ogg",
    "psych_insight.ogg",
    "clue_stamp.ogg",
    "page_flip.ogg",
    "lantern_click.ogg",
    "door_creak.ogg",
    "thunder_crack.ogg",
    "heartbeat_thump.ogg",
    "whisper_eldritch.ogg",
    "radio_static.ogg",
    "spell_chant_surge.ogg",
    # Wave 1 cinematic Foley & dramatic stings (+23 new; trust_up & trust_down upgraded -> 88 unique)
    "revolver_reload.ogg",
    "shotgun_pump.ogg",
    "cover_duck.ogg",
    "fire_ignite.ogg",
    "burn_sizzle.ogg",
    "stun_bell.ogg",
    "monster_charge.ogg",
    "critical_slash_boom.ogg",
    "psych_catch_sting.ogg",
    "push_roll_tension.ogg",
    "luck_burn_chime.ogg",
    "madness_onset.ogg",
    "madness_glitch.ogg",
    "wax_stamp_thud.ogg",
    "uv_lantern_hum.ogg",
    "map_unfold.ogg",
    "compass_click.ogg",
    "helicopter_distant.ogg",
    "boat_horn_fog.ogg",
    "glass_break.ogg",
    "chain_rattle.ogg",
    "book_slam.ogg",
    "codex_unlock.ogg",
]


def verify_and_report(cleanup_wavs: bool = True) -> bool:
    files: list[tuple[str, Path]] = []
    for name in EXPECTED_MUSIC:
        files.append(("music", ROOT / "audio" / "music" / name))
    for rel_amb in EXPECTED_AMBIENCE:
        files.append(("ambience", ROOT / rel_amb))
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
                if not (20.0 <= st["duration"] <= 35.0):
                    failures.append(f"DURATION {rel}: {st['duration']:.2f}s not in 20-35s")
            elif path.name in SHORT_LOOP_MUSIC:
                if not (30.0 <= st["duration"] <= 72.0):
                    failures.append(f"DURATION {rel}: {st['duration']:.2f}s not in 30-72s")
            else:
                if not (70.0 <= st["duration"] <= 100.0):
                    failures.append(f"DURATION {rel}: {st['duration']:.2f}s not in 70-100s")
        elif cat == "ambience":
            amb_kb += st["size_kb"]
            if not (30.0 <= st["duration"] <= 48.0):
                failures.append(f"DURATION {rel}: {st['duration']:.2f}s not in 30-48s")
        elif cat == "sfx":
            sfx_kb += st["size_kb"]
            if st["size_kb"] > 60.0:
                failures.append(f"SIZE {rel}: {st['size_kb']:.1f} KB > 60 KB")

        if peak_db > -1.0:
            failures.append(f"PEAK {rel}: {peak_db:.2f} dBFS > -1.0 dBFS")

    if music_kb > 16.0 * 1024.0:
        failures.append(f"MUSIC TOTAL SIZE: {music_kb / 1024.0:.2f} MB > 16.00 MB")

    # Report VO directory summary without failing if partial during dev
    vo_dir = ROOT / "audio" / "vo"
    vo_files = list(vo_dir.rglob("*.ogg")) if vo_dir.exists() else []
    vo_kb = sum(p.stat().st_size for p in vo_files) / 1024.0

    if cleanup_wavs and TMP_WAV_DIR.exists():
        for wav in TMP_WAV_DIR.glob("*.wav"):
            wav.unlink(missing_ok=True)
        leftover_wavs = list(TMP_WAV_DIR.glob("*.wav"))
        if leftover_wavs:
            failures.append(f"LEFTOVER WAVS: {len(leftover_wavs)}")

    lines = [
        "Tide Archive v5.5 Audio Verification Report",
        "=" * 88,
        f"{'Path':<40} {'Duration(s)':>11} {'Size(KB)':>10} {'Peak(dBFS)':>12} {'LUFS':>10}",
        "-" * 88,
    ]
    for _, rel, dur, kb, peak, lufs in rows:
        lufs_str = f"{lufs:.2f}" if math.isfinite(lufs) else "n/a(<0.4s)"
        lines.append(f"{rel:<40} {dur:>11.2f} {kb:>10.2f} {peak:>12.2f} {lufs_str:>10}")

    total_kb = music_kb + amb_kb + sfx_kb + vo_kb
    lines.extend(
        [
            "-" * 88,
            f"Counts: music={len(EXPECTED_MUSIC)}, ambience={len(EXPECTED_AMBIENCE)}, sfx={len(EXPECTED_SFX)}, vo={len(vo_files)}, total={len(rows) + len(vo_files)}",
            f"Music total:    {music_kb:8.2f} KB ({music_kb / 1024.0:.3f} MB) [limit <= 16.000 MB]",
            f"Ambience total: {amb_kb:8.2f} KB ({amb_kb / 1024.0:.3f} MB)",
            f"SFX total:      {sfx_kb:8.2f} KB ({sfx_kb / 1024.0:.3f} MB)",
            f"VO total:       {vo_kb:8.2f} KB ({vo_kb / 1024.0:.3f} MB)",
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
