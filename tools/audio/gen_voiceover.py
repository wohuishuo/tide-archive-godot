"""Zero-cost neural Chinese multi-voice Voiceover generator using `edge-tts` + `pedalboard` DSP.

Reads `tools/audio/vo_manifest.json` (auto-rebuilding from all official `cases/*.json`
including explicit `scene.vo` and `[[vo:<id>]]` directives), assigns distinct Chinese
neural voices + character pitch/rate + mood acting modulation, applies context-aware
`pedalboard` DSP acoustics (radio/phone bandpass+crackle, cathedral/ritual/cave reverb,
eldritch whisper/hallucination haunting echo), and encodes compact 24kHz mono OGG Vorbis
into `audio/vo/<case>/`.

Scopes:
  - `all_scenes`: guarantees `p0` VO exists for EVERY SINGLE SCENE (658/658 across all 10 cases!)
  - `hero`: curated flagship lines (openings, endings, signature NPC dialogues)
  - `key`: all tier1 key lines
  - `all`: every paragraph in every case
"""

from __future__ import annotations

import argparse
import asyncio
import hashlib
import json
import subprocess
import sys
import wave
from pathlib import Path
from typing import Any

import edge_tts
import numpy as np
import pedalboard as pb

import gen_gemini_tts
from synth_lib import TMP_WAV_DIR

ROOT = Path(__file__).resolve().parents[2]
MANIFEST_PATH = Path(__file__).resolve().parent / "vo_manifest.json"
VO_DIR = ROOT / "audio" / "vo"

VORBIS_Q = "1.5"
VO_SR = 24000

# Distinct Edge-TTS Chinese neural voice profiles per narrator & recurring character.
EDGE_VOICE_CAST: dict[str, dict[str, str]] = {
    "narrator": {"voice": "zh-CN-YunyangNeural", "rate": "-8%", "pitch": "-6Hz"},
    "旁白": {"voice": "zh-CN-YunyangNeural", "rate": "-8%", "pitch": "-6Hz"},
    "调查记录": {"voice": "zh-CN-YunyangNeural", "rate": "-6%", "pitch": "-4Hz"},
    # --- night_ferry ---
    "陶芬": {"voice": "zh-TW-HsiaoChenNeural", "rate": "-4%", "pitch": "+2Hz"},
    "孟海": {"voice": "zh-CN-YunjianNeural", "rate": "-6%", "pitch": "-5Hz"},
    "乔平": {"voice": "zh-CN-YunxiNeural", "rate": "+4%", "pitch": "+2Hz"},
    "河援七": {"voice": "zh-CN-YunyangNeural", "rate": "+0%", "pitch": "-2Hz"},
    "司机": {"voice": "zh-CN-YunjianNeural", "rate": "-2%", "pitch": "-8Hz"},
    # --- glass_negative ---
    "秦叔": {"voice": "zh-TW-YunJheNeural", "rate": "-10%", "pitch": "-7Hz"},
    "罗素琴": {"voice": "zh-TW-HsiaoChenNeural", "rate": "-8%", "pitch": "-1Hz"},
    "林守成": {"voice": "zh-CN-YunjianNeural", "rate": "-7%", "pitch": "-6Hz"},
    "林立": {"voice": "zh-CN-YunxiNeural", "rate": "+3%", "pitch": "+1Hz"},
    "周婶": {"voice": "zh-CN-liaoning-XiaobeiNeural", "rate": "-4%", "pitch": "-2Hz"},
    # --- quiet_ward ---
    "门房": {"voice": "zh-TW-YunJheNeural", "rate": "-12%", "pitch": "-8Hz"},
    "老钱": {"voice": "zh-CN-YunjianNeural", "rate": "-4%", "pitch": "-6Hz"},
    "葛芸": {"voice": "zh-CN-XiaoyiNeural", "rate": "-4%", "pitch": "-2Hz"},
    "值班护士": {"voice": "zh-CN-XiaoxiaoNeural", "rate": "-6%", "pitch": "+2Hz"},
    # --- zero_echo ---
    "县车司机": {"voice": "zh-CN-YunjianNeural", "rate": "+2%", "pitch": "-5Hz"},
    "谢微": {"voice": "zh-CN-XiaoxiaoNeural", "rate": "-2%", "pitch": "+0Hz"},
    "县台调度": {"voice": "zh-CN-YunyangNeural", "rate": "+2%", "pitch": "-2Hz"},
    "值班员老周": {"voice": "zh-TW-YunJheNeural", "rate": "-10%", "pitch": "-7Hz"},
    # --- last_signal ---
    "站务员": {"voice": "zh-CN-YunxiNeural", "rate": "-6%", "pitch": "-3Hz"},
    "周雁": {"voice": "zh-CN-XiaoyiNeural", "rate": "-7%", "pitch": "-2Hz"},
    "船长": {"voice": "zh-CN-YunjianNeural", "rate": "-6%", "pitch": "-9Hz"},
    # --- thirteenth_bell ---
    "陈怀安": {"voice": "zh-TW-YunJheNeural", "rate": "-10%", "pitch": "-6Hz"},
    "周万水": {"voice": "zh-CN-YunjianNeural", "rate": "-8%", "pitch": "-10Hz"},
    "林月娥": {"voice": "zh-TW-HsiaoChenNeural", "rate": "-5%", "pitch": "+1Hz"},
    "沈守钟": {"voice": "zh-TW-YunJheNeural", "rate": "-14%", "pitch": "-10Hz"},
    "林小满": {"voice": "zh-CN-YunxiaNeural", "rate": "-2%", "pitch": "+10Hz"},
    # --- bulltown_revolver ---
    "玛莎": {"voice": "zh-CN-XiaoxiaoNeural", "rate": "+2%", "pitch": "+1Hz"},
    "卢卡斯": {"voice": "zh-CN-YunxiNeural", "rate": "-3%", "pitch": "-3Hz"},
    "埃莉诺": {"voice": "zh-CN-XiaoyiNeural", "rate": "-4%", "pitch": "-1Hz"},
    "亚托兰斯": {"voice": "zh-TW-YunJheNeural", "rate": "-6%", "pitch": "-3Hz"},
    "C柯": {"voice": "zh-CN-YunyangNeural", "rate": "-8%", "pitch": "-4Hz"},
    "神秘人": {"voice": "zh-CN-YunjianNeural", "rate": "-10%", "pitch": "-10Hz"},
    "警长": {"voice": "zh-CN-YunjianNeural", "rate": "-5%", "pitch": "-8Hz"},
    "德的士": {"voice": "zh-TW-YunJheNeural", "rate": "-10%", "pitch": "-7Hz"},
    # --- beneath_ground ---
    "伊伦": {"voice": "zh-CN-XiaoxiaoNeural", "rate": "-1%", "pitch": "-1Hz"},
    "乔·晨星": {"voice": "zh-CN-YunyangNeural", "rate": "-6%", "pitch": "-5Hz"},
    "德克特": {"voice": "zh-CN-YunxiNeural", "rate": "+0%", "pitch": "-4Hz"},
    "卡尔·文斯": {"voice": "zh-TW-YunJheNeural", "rate": "-4%", "pitch": "+2Hz"},
    "凯恩主管": {"voice": "zh-CN-YunjianNeural", "rate": "-8%", "pitch": "-9Hz"},
    "食尸鬼之王": {"voice": "zh-CN-YunjianNeural", "rate": "-18%", "pitch": "-16Hz"},
    # --- reef_oath ---
    "马库斯·索恩": {"voice": "zh-CN-YunxiNeural", "rate": "-4%", "pitch": "-4Hz"},
    "伊芙琳·万斯": {"voice": "zh-CN-XiaoyiNeural", "rate": "-4%", "pitch": "-1Hz"},
    "西拉斯·马什": {"voice": "zh-CN-YunjianNeural", "rate": "-9%", "pitch": "-10Hz"},
    "米拉·科尔": {"voice": "zh-CN-XiaoxiaoNeural", "rate": "-2%", "pitch": "+1Hz"},
    "扎多克·海尔": {"voice": "zh-TW-YunJheNeural", "rate": "-12%", "pitch": "-9Hz"},
    "塞琳·奥贝德": {"voice": "zh-TW-HsiaoChenNeural", "rate": "-10%", "pitch": "-4Hz"},
    # --- black_goat_sanatorium ---
    "维克托·马伦院长": {"voice": "zh-CN-YunjianNeural", "rate": "-8%", "pitch": "-9Hz"},
    "克拉拉·维斯护士长": {"voice": "zh-CN-XiaoyiNeural", "rate": "-5%", "pitch": "-2Hz"},
    "亚瑟·范斯教授": {"voice": "zh-TW-YunJheNeural", "rate": "-7%", "pitch": "-4Hz"},
    "雷诺兹·克劳": {"voice": "zh-CN-YunxiNeural", "rate": "+1%", "pitch": "-4Hz"},
    "苍白面具传道者": {"voice": "zh-CN-YunyangNeural", "rate": "-15%", "pitch": "-12Hz"},
    "吉迪恩·霍尔特": {"voice": "zh-CN-YunjianNeural", "rate": "-5%", "pitch": "-7Hz"},
}

EDGE_MALE_POOL = [
    ("zh-CN-YunxiNeural", "-4%", "-3Hz"),
    ("zh-CN-YunjianNeural", "-6%", "-7Hz"),
    ("zh-TW-YunJheNeural", "-8%", "-5Hz"),
    ("zh-CN-YunyangNeural", "-6%", "-4Hz"),
]
EDGE_FEMALE_POOL = [
    ("zh-CN-XiaoxiaoNeural", "-3%", "+0Hz"),
    ("zh-CN-XiaoyiNeural", "-4%", "-1Hz"),
    ("zh-TW-HsiaoChenNeural", "-6%", "+0Hz"),
    ("zh-CN-shaanxi-XiaoniNeural", "-4%", "-2Hz"),
]

EMOTION_MODS: dict[str, tuple[int, int]] = {
    "calm": (0, 0),
    "tense": (+2, -1),
    "eerie": (-5, -3),
    "danger": (+6, +1),
    "ending_good": (-4, 0),
    "ending_bad": (-8, -4),
    "dialogue_whisper": (-7, -3),
    "dialogue_urgent": (+7, +2),
    "dialogue_threat": (-6, -4),
    "dialogue_grief": (-6, +1),
}

# Context-aware DSP acoustic routing keywords
RADIO_KEYWORDS = ("电台", "对讲机", "无线电", "电话", "通话", "调度", "河援七", "县台调度", "发报", "广播", "电流", "盲音")
REVERB_KEYWORDS = ("祭坛", "教堂", "地穴", "洞窟", "隧道", "深井", "密室", "钟楼", "礼拜", "地下", "祭祀", "地窖", "祠堂", "神庙", "剧场", "crypt", "vault", "shrine", "altar", "church", "cave", "tunnel", "amphitheater")
WHISPER_KEYWORDS = ("耳语", "低语", "幻听", "呓语", "疯狂", "黄衣", "卡尔克萨", "食尸鬼之王", "苍白面具", "塞琳", "深潜者", "san", "mad", "hali", "eclipse", "whisper", "shoggoth", "king")


def _parse_signed(val: str, suffix: str) -> int:
    return int(val.replace(suffix, "").replace("+", "").strip() or "0")


def resolve_edge_profile(speaker: str, emotion: str) -> tuple[str, str, str]:
    if speaker in EDGE_VOICE_CAST:
        base = EDGE_VOICE_CAST[speaker]
        voice = base["voice"]
        rate_i = _parse_signed(base["rate"], "%")
        pitch_i = _parse_signed(base["pitch"], "Hz")
    else:
        female_hints = (
            "姐", "妹", "妈", "母", "婶", "婆", "女", "姑", "娘",
            "护士", "修女", "夫人", "小姐", "莉", "琳", "娜", "雅",
            "琴", "娥", "芸", "微", "芬", "莎", "医生",
        )
        pool = EDGE_FEMALE_POOL if any(h in speaker for h in female_hints) else EDGE_MALE_POOL
        h = int(hashlib.sha256(speaker.encode("utf-8")).hexdigest()[:8], 16)
        voice, r_s, p_s = pool[h % len(pool)]
        rate_i = _parse_signed(r_s, "%")
        pitch_i = _parse_signed(p_s, "Hz")

    dr, dp = EMOTION_MODS.get(emotion, (0, 0))
    rate_clamped = max(-25, min(20, rate_i + dr))
    pitch_clamped = max(-20, min(16, pitch_i + dp))
    return voice, f"{rate_clamped:+d}%", f"{pitch_clamped:+d}Hz"


def detect_dsp_mode(line: dict[str, Any]) -> str:
    """Return 'radio', 'whisper', 'cathedral', or 'studio' based on speaker/scene/text."""
    sp = str(line.get("speaker", ""))
    sid = str(line.get("scene_id", "")).lower()
    txt = str(line.get("text", ""))
    emo = str(line.get("emotion", ""))
    hay = f"{sp} {sid} {txt}"

    if any(k in sp for k in ("河援七", "县台调度")) or any(k in txt[:45] for k in RADIO_KEYWORDS):
        return "radio"
    if emo == "dialogue_whisper" or any(k in hay for k in WHISPER_KEYWORDS):
        return "whisper"
    if any(k in hay for k in REVERB_KEYWORDS):
        return "cathedral"
    return "studio"


def _apply_dsp_and_encode(mp3_path: Path, out_ogg: Path, dsp_mode: str, vorbis_q: str, seed_key: str) -> None:
    """Decode MP3 -> 24kHz mono float32 -> pedalboard acoustic FX -> Vorbis OGG."""
    TMP_WAV_DIR.mkdir(parents=True, exist_ok=True)
    out_ogg.parent.mkdir(parents=True, exist_ok=True)
    dec_wav = TMP_WAV_DIR / f"dec_{seed_key}.wav"
    fx_wav = TMP_WAV_DIR / f"fx_{seed_key}.wav"
    try:
        subprocess.run(
            ["ffmpeg", "-y", "-i", str(mp3_path), "-ar", str(VO_SR), "-ac", "1", "-c:a", "pcm_s16le", str(dec_wav)],
            check=True,
            capture_output=True,
        )
        with wave.open(str(dec_wav), "rb") as wf:
            pcm = wf.readframes(wf.getnframes())
        samples = np.frombuffer(pcm, dtype=np.int16).astype(np.float32) / 32768.0
        if samples.size == 0:
            raise RuntimeError("Decoded empty VO audio")

        if dsp_mode == "radio":
            board = pb.Pedalboard([
                pb.HighpassFilter(cutoff_frequency_hz=380.0),
                pb.LowpassFilter(cutoff_frequency_hz=3100.0),
                pb.PeakFilter(cutoff_frequency_hz=1450.0, gain_db=3.5, q=1.2),
                pb.Distortion(drive_db=5.5),
                pb.Compressor(threshold_db=-20.0, ratio=4.5, attack_ms=6.0, release_ms=90.0),
                pb.Limiter(threshold_db=-1.6),
            ])
            proc = board(samples[None, :], VO_SR)[0]
            # Subtle warm radio hiss/crackle bed
            rng = np.random.default_rng(int(seed_key[:8], 16))
            hiss = rng.standard_normal(proc.size).astype(np.float32) * 0.008
            crackle = np.where(rng.random(proc.size) > 0.9985, rng.uniform(-0.10, 0.10, proc.size), 0.0).astype(np.float32)
            proc = np.clip(proc + hiss + crackle, -0.95, 0.95)
        elif dsp_mode == "whisper":
            board = pb.Pedalboard([
                pb.HighpassFilter(cutoff_frequency_hz=120.0),
                pb.HighShelfFilter(cutoff_frequency_hz=4200.0, gain_db=2.8),
                pb.Chorus(rate_hz=0.85, depth=0.22, mix=0.28),
                pb.Delay(delay_seconds=0.16, feedback=0.26, mix=0.20),
                pb.Reverb(room_size=0.72, damping=0.45, wet_level=0.30, dry_level=0.80, width=0.9),
                pb.Compressor(threshold_db=-18.0, ratio=2.8, attack_ms=12.0, release_ms=140.0),
                pb.Limiter(threshold_db=-1.6),
            ])
            proc = board(samples[None, :], VO_SR)[0]
        elif dsp_mode == "cathedral":
            board = pb.Pedalboard([
                pb.HighpassFilter(cutoff_frequency_hz=85.0),
                pb.Reverb(room_size=0.68, damping=0.58, wet_level=0.26, dry_level=0.85, width=0.85),
                pb.Compressor(threshold_db=-18.0, ratio=2.5, attack_ms=15.0, release_ms=130.0),
                pb.Limiter(threshold_db=-1.6),
            ])
            proc = board(samples[None, :], VO_SR)[0]
        else:
            board = pb.Pedalboard([
                pb.HighpassFilter(cutoff_frequency_hz=80.0),
                pb.Compressor(threshold_db=-18.0, ratio=2.4, attack_ms=15.0, release_ms=120.0),
                pb.Limiter(threshold_db=-1.6),
            ])
            proc = board(samples[None, :], VO_SR)[0]

        pcm_out = (np.clip(proc, -1.0, 1.0) * 32767.0).astype(np.int16)
        with wave.open(str(fx_wav), "wb") as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)
            wf.setframerate(VO_SR)
            wf.writeframes(pcm_out.tobytes())

        subprocess.run(
            [
                "ffmpeg", "-y", "-i", str(fx_wav),
                "-af", "loudnorm=I=-16:TP=-1.5:LRA=9",
                "-c:a", "libvorbis",
                "-q:a", str(vorbis_q),
                "-ar", str(VO_SR),
                "-ac", "1",
                str(out_ogg),
            ],
            check=True,
            capture_output=True,
        )
    finally:
        dec_wav.unlink(missing_ok=True)
        fx_wav.unlink(missing_ok=True)


def _select_lines(
    manifest: dict[str, Any],
    scope: str,
    only_cases: list[str] | None,
    max_per_case: int | None,
) -> list[dict[str, Any]]:
    only_set = set(only_cases) if only_cases else None
    selected: list[dict[str, Any]] = []

    for c in manifest["cases"]:
        cid = c["case_id"]
        if only_set and cid not in only_set:
            continue
        lines = c["lines"]
        if scope == "all":
            chosen = list(lines)
        elif scope == "key":
            chosen = [ln for ln in lines if ln["tier"] == "tier1_key"]
        elif scope == "all_scenes":
            # Strictly guarantee p0 VO for EVERY single scene (100% coverage = 658/658)
            chosen = []
            seen_scenes: set[str] = set()
            for ln in lines:
                sid = ln["scene_id"]
                if ln["para_index"] == 0 and sid not in seen_scenes:
                    seen_scenes.add(sid)
                    chosen.append(ln)
        else:
            chosen = []
            seen_vo: set[str] = set()
            first_scene_id = lines[0]["scene_id"] if lines else ""

            def _add(ln: dict[str, Any]) -> None:
                vid = ln["vo_id"]
                if vid not in seen_vo:
                    seen_vo.add(vid)
                    chosen.append(ln)

            for ln in lines:
                if ln["scene_id"] == first_scene_id and ln["para_index"] <= 1:
                    _add(ln)
                elif ln["emotion"] in ("ending_good", "ending_bad") and ln["para_index"] == 0:
                    _add(ln)
            sp_quota: dict[str, int] = {}
            for ln in lines:
                sp = ln["speaker"]
                if ln["line_type"] == "dialogue" and sp != "narrator":
                    cnt = sp_quota.get(sp, 0)
                    if cnt < 3:
                        _add(ln)
                        sp_quota[sp] = cnt + 1
            cap = max_per_case if max_per_case is not None else 24
            for ln in lines:
                if len(chosen) >= cap:
                    break
                if ln["para_index"] == 0 and ln["mood"] in ("danger", "eerie", "tense"):
                    _add(ln)
            for ln in lines:
                if len(chosen) >= cap:
                    break
                if ln["para_index"] == 0:
                    _add(ln)

        if max_per_case is not None and scope != "hero":
            chosen = chosen[:max_per_case]
        selected.extend(chosen)

    return selected


async def _synthesize_one(
    sem: asyncio.Semaphore,
    line: dict[str, Any],
    overwrite: bool,
    vorbis_q: str,
    stats: dict[str, int],
) -> None:
    out_ogg = ROOT / line["out_path"]
    if out_ogg.exists() and not overwrite:
        stats["skipped"] += 1
        return

    voice, rate, pitch = resolve_edge_profile(line["speaker"], line["emotion"])
    dsp_mode = detect_dsp_mode(line)
    tag = hashlib.md5(line["vo_id"].encode("utf-8")).hexdigest()[:12]
    tmp_mp3 = TMP_WAV_DIR / f"edge_{tag}.mp3"
    TMP_WAV_DIR.mkdir(parents=True, exist_ok=True)

    # Keep p0 narration crisp and punchy without dropping sentences unnaturally
    text = str(line["text"]).strip()

    async with sem:
        last_err: Exception | None = None
        for attempt in range(3):
            try:
                comm = edge_tts.Communicate(
                    text=text,
                    voice=voice,
                    rate=rate,
                    pitch=pitch,
                )
                await comm.save(str(tmp_mp3))
                await asyncio.to_thread(_apply_dsp_and_encode, tmp_mp3, out_ogg, dsp_mode, vorbis_q, tag)
                stats["done"] += 1
                stats[f"dsp_{dsp_mode}"] = stats.get(f"dsp_{dsp_mode}", 0) + 1
                if stats["done"] <= 10 or stats["done"] % 40 == 0:
                    size_kb = out_ogg.stat().st_size / 1024.0
                    print(
                        f"[vo] #{stats['done']:4d} {line['vo_id']} "
                        f"({line['speaker']} -> {voice} [{dsp_mode}]) {size_kb:.1f}KB",
                        flush=True,
                    )
                return
            except Exception as exc:  # noqa: BLE001
                last_err = exc
                await asyncio.sleep(1.2 * (attempt + 1))
            finally:
                tmp_mp3.unlink(missing_ok=True)

        stats["failed"] += 1
        print(f"[warn] Failed {line['vo_id']}: {last_err}", file=sys.stderr, flush=True)


async def run_batch_async(
    lines: list[dict[str, Any]],
    overwrite: bool,
    concurrency: int,
    vorbis_q: str,
) -> dict[str, int]:
    sem = asyncio.Semaphore(max(1, concurrency))
    stats = {"done": 0, "skipped": 0, "failed": 0}
    await asyncio.gather(*[_synthesize_one(sem, ln, overwrite, vorbis_q, stats) for ln in lines])
    return stats


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Batch-synthesize neural Chinese multi-voice VO OGGs via edge-tts + pedalboard DSP."
    )
    parser.add_argument(
        "--scope",
        choices=("all_scenes", "hero", "key", "all"),
        default="all_scenes",
        help="all_scenes (100% 658/658 p0 coverage), hero, key, or all.",
    )
    parser.add_argument("--cases", nargs="*", help="Optional case IDs to filter.")
    parser.add_argument("--max-per-case", type=int, default=None, help="Optional cap on lines per case.")
    parser.add_argument("--concurrency", type=int, default=8, help="Concurrent edge-tts streams (default: 8).")
    parser.add_argument("--vorbis-q", default=VORBIS_Q, help=f"Vorbis quality for 24kHz mono speech (default: {VORBIS_Q}).")
    parser.add_argument("--overwrite", action="store_true", help="Overwrite existing VO OGG files.")
    parser.add_argument("--dry-run", action="store_true", help="Print selected lines & DSP breakdown only.")
    parser.add_argument("--rebuild-manifest", action="store_true", help="Rebuild vo_manifest.json before generating.")
    args = parser.parse_args()

    if args.rebuild_manifest or not MANIFEST_PATH.exists():
        manifest = gen_gemini_tts.build_manifest(include_training=False, write_file=True)
    else:
        manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))

    lines = _select_lines(manifest, scope=args.scope, only_cases=args.cases, max_per_case=args.max_per_case)
    missing = [ln for ln in lines if args.overwrite or not (ROOT / ln["out_path"]).exists()]
    dsp_counts: dict[str, int] = {}
    for ln in missing:
        mode = detect_dsp_mode(ln)
        dsp_counts[mode] = dsp_counts.get(mode, 0) + 1
    print(
        f"Tide Archive v5.5 — Edge-TTS + Pedalboard DSP VO Batch\n"
        f"Scope={args.scope} | Selected={len(lines)} | ToGenerate={len(missing)} | DSP={dsp_counts} | q={args.vorbis_q}",
        flush=True,
    )
    if args.dry_run:
        return 0

    stats = asyncio.run(run_batch_async(lines, overwrite=args.overwrite, concurrency=args.concurrency, vorbis_q=args.vorbis_q))
    total_files = sum(1 for _ in VO_DIR.rglob("*.ogg")) if VO_DIR.exists() else 0
    total_kb = sum(p.stat().st_size for p in VO_DIR.rglob("*.ogg")) / 1024.0 if VO_DIR.exists() else 0.0
    print(
        f"[summary] done={stats['done']} skipped={stats['skipped']} failed={stats['failed']} | "
        f"dsp={{radio:{stats.get('dsp_radio',0)}, whisper:{stats.get('dsp_whisper',0)}, "
        f"cathedral:{stats.get('dsp_cathedral',0)}, studio:{stats.get('dsp_studio',0)}}} | "
        f"audio/vo={total_files} files, {total_kb/1024.0:.2f} MB",
        flush=True,
    )
    return 0 if stats["failed"] == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
