"""Gemini TTS Deep Voiceover manifest builder & batch synthesizer for Tide Archive v5.0.

Scans ALL official `cases/*.json` to extract dialogue & narration lines, assigns distinct
Gemini TTS prebuilt voice profiles and dark-gothic Mandarin acting/emotion directions per
recurring character & Keeper narrator, writes `tools/audio/vo_manifest.json`, and
synthesizes compact high-clarity 24kHz mono OGG Vorbis (`-q:a 1`) files into:
    `audio/vo/<case>/<scene>_p<n>.ogg`

When `GEMINI_API_KEY` / `GOOGLE_API_KEY` or `google-genai` is unavailable, `--manifest-only`
and `--dry-run` run cleanly to generate/verify the manifest and size budgets without faking audio.
"""

from __future__ import annotations

import argparse
import hashlib
import importlib.util
import json
import os
import re
import subprocess
import sys
import wave
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from synth_lib import TMP_WAV_DIR

ROOT = Path(__file__).resolve().parents[2]
CASES_DIR = ROOT / "cases"
VO_OUT_DIR = ROOT / "audio" / "vo"
MANIFEST_PATH = Path(__file__).resolve().parent / "vo_manifest.json"

DEFAULT_TTS_MODEL = "gemini-3.8-flash-tts"
TTS_PCM_SR = 24000
VORBIS_Q = "1"
EST_KB_PER_SEC = 4.4  # 24kHz mono OGG Vorbis -q:a 1 (~35 kbps)
CHARS_PER_SEC_ZH = 4.2  # Measured dark-gothic deliberate Mandarin narration pace

# Non-official training / tutorial / practice cases skipped by default.
TRAINING_CASE_IDS = {
    "field_training",
    "keeper_practice",
    "keeper_practice_v1",
    "rain_drill",
}

TAG_RE = re.compile(r"\[\[([^\[\]]+)\]\]")
QUOTE_RE = re.compile(r"[「『“\"][^」』”\"\n]+[」』”\"]")
SPEAKER_COLON_RE = re.compile(r"^([^\n：:「『“\"\s]{1,12})[：:]\s*")

# Curated Gemini TTS prebuilt voice pool for deterministic fallback casting.
VOICE_POOL_MALE = [
    "Charon",
    "Orus",
    "Fenrir",
    "Algenib",
    "Umbriel",
    "Enceladus",
    "Schedar",
    "Rasalgethi",
    "Sadachbia",
]
VOICE_POOL_FEMALE = [
    "Kore",
    "Aoede",
    "Leda",
    "Zephyr",
    "Achernar",
    "Despina",
    "Sulafat",
    "Vindemiatrix",
    "Pulcherrima",
]

# Explicit voice casting for the Keeper narrator and recurring NPCs across all official cases
# (including pre-cast archetypes for upcoming v5 cases reef_oath & black_goat_sanatorium).
VOICE_CAST_TABLE: dict[str, dict[str, str]] = {
    "narrator": {
        "voice_name": "Charon",
        "archetype": "守秘人 · 深沉暗黑哥特旁白",
        "base_style": "低沉克制、富有胶片颗粒感的悬疑旁白，语速略缓，句末保留克苏鲁式的冷峻余韵",
    },
    "旁白": {
        "voice_name": "Charon",
        "archetype": "守秘人 · 深沉暗黑哥特旁白",
        "base_style": "低沉克制、富有胶片颗粒感的悬疑旁白，语速略缓，句末保留克苏鲁式的冷峻余韵",
    },
    "调查记录": {
        "voice_name": "Charon",
        "archetype": "档案旁白 · 冷静记录者",
        "base_style": "沉稳克制、近乎档案宣读般的理性低音，在异常细节处微压语速",
    },
    # --- night_ferry (无人到站) ---
    "陶芬": {
        "voice_name": "Leda",
        "archetype": "渡口证人 · 焦虑克制中年女性",
        "base_style": "语声发紧，带着雨夜寒意与压抑的惊惧，吐字清晰但尾音微颤",
    },
    "孟海": {
        "voice_name": "Orus",
        "archetype": "渡务人员 · 沙哑老练中年男性",
        "base_style": "略带江风沙哑的稳重男声，防备心强，句间停顿沉稳",
    },
    "乔平": {
        "voice_name": "Puck",
        "archetype": "夜渡乘客 · 神经质年轻男性",
        "base_style": "语速偏快、神经紧绷，偶有掩饰慌乱的急促停顿",
    },
    "河援七": {
        "voice_name": "Algenib",
        "archetype": "江岸救援无线电 · 沉稳低沉男声",
        "base_style": "干练简短、带电台通话般冷静克制的低男声",
    },
    "司机": {
        "voice_name": "Schedar",
        "archetype": "午夜出租车司机 · 疲惫沧桑男声",
        "base_style": "低倦而带市井警觉的烟嗓男声，催促中透着忌讳",
    },
    # --- glass_negative (底片里的第四人) ---
    "秦叔": {
        "voice_name": "Enceladus",
        "archetype": "老照相馆掌柜 · 沧桑温和老年男性",
        "base_style": "年迈温厚却暗藏往事隐痛的缓慢男声，语调如泛黄旧影",
    },
    "罗素琴": {
        "voice_name": "Vindemiatrix",
        "archetype": "委托人 · 典雅哀婉女性",
        "base_style": "克制端庄、隐含深切忧伤与执念的柔和女声",
    },
    "林守成": {
        "voice_name": "Umbriel",
        "archetype": "家族长辈 · 阴沉戒备中年男性",
        "base_style": "低沉硬朗、言辞闪烁且颇具压迫感的中年男声",
    },
    "林立": {
        "voice_name": "Puck",
        "archetype": "家族后辈 · 冲动焦灼青年男性",
        "base_style": "年轻直率却带着压不住的焦虑与防御姿态",
    },
    "周婶": {
        "voice_name": "Sulafat",
        "archetype": "老街邻妇 · 神秘压低嗓音中年女性",
        "base_style": "压低声音耳语般的街坊口吻，既热心又讳莫如深",
    },
    # --- quiet_ward (病区熄灯以后) ---
    "门房": {
        "voice_name": "Algenib",
        "archetype": "疗养所夜班门房 · 迟缓低哑老年男性",
        "base_style": "夜深人静般沙哑倦怠的老男声，守规矩却欲言又止",
    },
    "老钱": {
        "voice_name": "Rasalgethi",
        "archetype": "车队老司机 · 粗粝直率中年男性",
        "base_style": "嗓音粗厚、带着长途夜车疲惫与心有余悸的回忆感",
    },
    "葛芸": {
        "voice_name": "Kore",
        "archetype": "病区医生/研究员 · 冷静清冽女性",
        "base_style": "理性冷静、专业克制的女声，字句精确而保持距离",
    },
    "值班护士": {
        "voice_name": "Despina",
        "archetype": "夜班护士 · 轻声紧绷年轻女性",
        "base_style": "怕惊醒病房般的轻柔低语，暗藏不安与迟疑",
    },
    # --- zero_echo (零点回声) ---
    "县车司机": {
        "voice_name": "Schedar",
        "archetype": "暴雨班车司机 · 急躁务实男声",
        "base_style": "顶着暴雨赶路般的粗声务实口吻，带明显不耐与担忧",
    },
    "谢微": {
        "voice_name": "Aoede",
        "archetype": "水库技术员 · 清亮沉着女性",
        "base_style": "清晰果决、带专业冷静又隐隐不安的年轻女声",
    },
    "县台调度": {
        "voice_name": "Orus",
        "archetype": "无线电调度员 · 冷静公事男声",
        "base_style": "克制干练、带无线电中继般的简明调度口吻",
    },
    "值班员老周": {
        "voice_name": "Enceladus",
        "archetype": "水库老值班员 · 笃定沉郁老年男性",
        "base_style": "低缓厚重、常年独守深山水库的孤寂老男声",
    },
    # --- last_signal (末班潮讯) ---
    "站务员": {
        "voice_name": "Sadachbia",
        "archetype": "海岸旧站站务 · 拘谨低声男性",
        "base_style": "守夜人般克制谨慎的平实男声，略带海雾冷意",
    },
    "周雁": {
        "voice_name": "Kore",
        "archetype": "灯塔守灯人 · 沉静疏离女性",
        "base_style": "如海风灯塔般清冷沉静的女声，语调平稳而暗含深意",
    },
    "船长": {
        "voice_name": "Fenrir",
        "archetype": "末班渡轮船长 · 洪亮沧桑男声",
        "base_style": "粗犷有力、久经风浪却敬畏深海的沉厚男声",
    },
    # --- thirteenth_bell (第十三声钟) ---
    "陈怀安": {
        "voice_name": "Enceladus",
        "archetype": "退休老教师 · 儒雅忧虑老年男性",
        "base_style": "温和斯文、字斟句酌却难掩急切与愧疚的年迈男声",
    },
    "周万水": {
        "voice_name": "Fenrir",
        "archetype": "盐帮头面人物 · 阴鸷威压中年男性",
        "base_style": "低沉浑厚、带笑里藏刀威压感与地方枭雄气场的男声",
    },
    "林月娥": {
        "voice_name": "Vindemiatrix",
        "archetype": "失踪孩童母亲 · 哽咽坚韧女性",
        "base_style": "强忍泪意却绝不退让的沙哑女声，悲痛与母性孤勇交织",
    },
    "沈守钟": {
        "voice_name": "Umbriel",
        "archetype": "老守钟人 · 苍凉诡秘老年男性",
        "base_style": "仿佛被铜钟震鸣浸染多年的干枯低声，缓慢而森冷",
    },
    "林小满": {
        "voice_name": "Zephyr",
        "archetype": "失踪小学生 · 怯懦清脆童声",
        "base_style": "稚嫩轻细、带着受惊哭腔与微弱求助感的孩童嗓音",
    },
    # --- bulltown_revolver (爱与左轮诗篇·公牛镇) ---
    "玛莎": {
        "voice_name": "Aoede",
        "archetype": "西部旅伴/酒馆女 · 泼辣机警女性",
        "base_style": "利落明快、带1920年代西部荒原韧劲与警觉的女声",
    },
    "卢卡斯": {
        "voice_name": "Orus",
        "archetype": "西部同行者 · 沉稳可靠男声",
        "base_style": "稳健干练、危急关头仍保持冷静判断的男声",
    },
    "埃莉诺": {
        "voice_name": "Kore",
        "archetype": "理性调查同伴 · 冷静犀利女性",
        "base_style": "清冽理智、带学者式洞察力与果决语气的女声",
    },
    "亚托兰斯": {
        "voice_name": "Rasalgethi",
        "archetype": "诡谲赏金旅人 · 优雅危险男声",
        "base_style": "从容戏谑却透着非人冷意的中低音，似笑非笑",
    },
    "C柯": {
        "voice_name": "Umbriel",
        "archetype": "紫眼斗篷异客 · 疏离空灵低声",
        "base_style": "非此世般冷静平滑的低沉嗓音，语调克制而神秘",
    },
    "神秘人": {
        "voice_name": "Umbriel",
        "archetype": "斗篷神秘人 · 低沉莫测男声",
        "base_style": "压低喉音、如暗巷回声般难以捉摸的冷峻低音",
    },
    "警长": {
        "voice_name": "Fenrir",
        "archetype": "公牛镇警长 · 官僚强硬男声",
        "base_style": "居高临下、烟草味十足且充满敷衍与压迫感的中年男声",
    },
    "德的士": {
        "voice_name": "Algenib",
        "archetype": "肺病老矿工 · 虚弱沙哑男声",
        "base_style": "带咳嗽气息感、饱受苦难却仍存良知的沧桑男声",
    },
    # --- beneath_ground (地面之下) ---
    "伊伦": {
        "voice_name": "Aoede",
        "archetype": "外勤女探员 · 坚毅冷峻女性",
        "base_style": "在极寒绝境中仍紧咬牙关的锐利女声，干脆果敢",
    },
    "乔·晨星": {
        "voice_name": "Orus",
        "archetype": "资深调查搭档 · 低沉沉稳男声",
        "base_style": "稳重可靠、极寒夜色中压低嗓音保持警戒的男声",
    },
    "德克特": {
        "voice_name": "Schedar",
        "archetype": "行动队员 · 硬派直率男声",
        "base_style": "干脆利落、带战术简报与雪原硬汉质感的男声",
    },
    "卡尔·文斯": {
        "voice_name": "Rasalgethi",
        "archetype": "古怪研究员/线人 · 阴郁神经质男声",
        "base_style": "语调忽轻忽重、藏着疯狂执念与寒意的怪异男声",
    },
    "凯恩主管": {
        "voice_name": "Fenrir",
        "archetype": "秘密机构主管 · 冰冷权威男声",
        "base_style": "冷静无情、绝对掌控局面般的高压低音",
    },
    "食尸鬼之王": {
        "voice_name": "Algenib",
        "archetype": "地底神话存在 · 腐朽威严非人低吼",
        "base_style": "极度低沉缓慢、带着地穴回声与古老非人压迫感的威严嗓音",
    },
    # --- reef_oath (暗礁之下·深潜者之誓) ---
    "马库斯·索恩": {
        "voice_name": "Orus",
        "archetype": "海港资深搭档 · 沉稳硬派男声",
        "base_style": "海风沧桑感十足的稳健低男声，警觉而果决",
    },
    "伊芙琳·万斯": {
        "voice_name": "Kore",
        "archetype": "古籍民俗学者 · 冷静清澈女声",
        "base_style": "理智清晰、带着学者敏锐与压抑不安的冷峻女声",
    },
    "西拉斯·马什": {
        "voice_name": "Fenrir",
        "archetype": "马什家族族长 · 阴鸷威严中老年男声",
        "base_style": "语速缓慢、带着盐潮沙哑与深海古老威压的阴冷男声",
    },
    "米拉·科尔": {
        "voice_name": "Aoede",
        "archetype": "海港守望者/证人 · 坚韧微颤女声",
        "base_style": "带着海雾寒意与求生急切感的清亮女声",
    },
    "扎多克·海尔": {
        "voice_name": "Enceladus",
        "archetype": "老水手先知 · 嘶哑疯癫老年男声",
        "base_style": "饱经酒意与恐惧折磨的沙哑老男声，忽急忽缓如吐露禁忌预言",
    },
    "塞琳·奥贝德": {
        "voice_name": "Vindemiatrix",
        "archetype": "深潜者圣女/女祭司 · 冰冷蛊惑女声",
        "base_style": "宛如深海潮汐吟唱般的空灵冷艳女声，克制却透着令人战栗的狂热",
    },
    # --- black_goat_sanatorium (黑山羊之院·黄衣残卷) ---
    "维克托·马伦院长": {
        "voice_name": "Fenrir",
        "archetype": "疗养院院长 · 斯文冷酷权威男声",
        "base_style": "语气温文尔雅却透着手术刀般的冰冷与狂热学术威压的中年男声",
    },
    "克拉拉·维斯护士长": {
        "voice_name": "Kore",
        "archetype": "疗养院护士长 · 肃杀克制女声",
        "base_style": "声线干净冷冽、纪律严明却暗藏隐忧的专业女声",
    },
    "亚瑟·范斯教授": {
        "voice_name": "Enceladus",
        "archetype": "失语症/疯癫教授 · 脆弱颤抖老年男声",
        "base_style": "博学儒雅却被黄衣幻象折磨得神经紧绷、时而急促低语的学者嗓音",
    },
    "雷诺兹·克劳": {
        "voice_name": "Schedar",
        "archetype": "山地直升机飞行员 · 粗犷果断男声",
        "base_style": "干练直爽、带无线电通话质感与老兵沉着感的中年男声",
    },
    "苍白面具传道者": {
        "voice_name": "Umbriel",
        "archetype": "卡尔克萨苍白面具使者 · 非人空灵低诵",
        "base_style": "宛如面具背后传出的平缓回声，不带凡人温度的舞台剧式诡谲宣诵",
    },
    "吉迪恩·霍尔特": {
        "voice_name": "Algenib",
        "archetype": "重装护工 · 低哑粗砺男声",
        "base_style": "压低声音、满怀戒心与江湖实用主义的沙哑男声",
    },
}

EMOTION_DIRECTIONS: dict[str, str] = {
    "calm": "语气克制沉静，保持暗黑哥特探案剧的从容悬疑感，语速平稳清晰",
    "tense": "压低呼吸、节奏略紧，字句间带着迫近的危机感与审慎戒备",
    "eerie": "声音略轻而冷，似在昏暗烛影与浓雾中低语，尾音留出诡异空隙",
    "danger": "急促而富有压迫感，在生死关头保持清晰的爆发力与紧迫感",
    "ending_good": "卸下重负后的克制沧桑，带着劫后余生的微光与深沉余韵",
    "ending_bad": "冰冷宿命感与无力坠落，语速放缓，字字沉重如墓碑落土",
    "dialogue_whisper": "刻意压低声音贴近耳畔低语，小心翼翼仿佛害怕被暗处听见",
    "dialogue_urgent": "急切果断，语速偏快但咬字清晰，带着不容耽搁的紧迫",
    "dialogue_threat": "低沉森冷、带着压迫与危险笑意，节奏故意放慢以施压",
    "dialogue_grief": "压抑悲痛与微颤气息，克制中渗出难以言喻的哀伤",
}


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


def discover_case_files(include_training: bool = False) -> list[Path]:
    files: list[Path] = []
    for p in sorted(CASES_DIR.glob("*.json")):
        stem = p.stem
        if not include_training and stem in TRAINING_CASE_IDS:
            continue
        files.append(p)
    return files


def _clean_text_for_vo(raw: str) -> str:
    text = TAG_RE.sub("", raw)
    text = text.replace("{{name}}", "调查员").replace("{{role}}", "调查员")
    text = re.sub(r"\{\{[^}]+\}\}", "", text)
    text = re.sub(r"[ \t]+", " ", text).strip()
    return text


def _extract_tags(chunk: str) -> list[tuple[str, str]]:
    out: list[tuple[str, str]] = []
    for m in TAG_RE.finditer(chunk):
        inner = m.group(1).strip()
        if not inner:
            continue
        if ":" in inner:
            cmd, arg = inner.split(":", 1)
            out.append((cmd.strip().lower(), arg.strip()))
        else:
            out.append((inner.lower(), ""))
    return out


def _detect_speaker(
    para_clean: str,
    tags: list[tuple[str, str]],
    active_portrait_speaker: str,
    scene_speaker: str,
    portraits: dict[str, str],
    contact_names: list[str],
) -> tuple[str, str, str]:
    """Return (speaker, line_type, updated_active_portrait_speaker)."""
    rev_portraits = {v: k for k, v in portraits.items()}
    known_names = sorted(set(list(portraits.keys()) + contact_names), key=len, reverse=True)

    # Track character sprite shown in this paragraph
    cur_active = active_portrait_speaker
    for cmd, arg in tags:
        if cmd in ("show", "expr") and arg:
            sprite_id = arg.split(":", 1)[0].strip()
            if sprite_id in rev_portraits:
                cur_active = rev_portraits[sprite_id]
        elif cmd == "hide":
            cur_active = ""

    has_quote = bool(QUOTE_RE.search(para_clean))

    # 1. Explicit "Name: ..." prefix
    m_colon = SPEAKER_COLON_RE.match(para_clean)
    if m_colon:
        cand = m_colon.group(1).strip()
        if cand in known_names or cand in VOICE_CAST_TABLE:
            return cand, "dialogue", cur_active

    # 2. Named speaker right before opening quote in this paragraph
    if has_quote:
        first_quote_idx = min(
            [idx for ch in ("「", "『", "“", '"') if (idx := para_clean.find(ch)) != -1],
            default=-1,
        )
        prefix = para_clean[:first_quote_idx] if first_quote_idx > 0 else para_clean[:24]
        for name in known_names:
            if name and name in prefix:
                return name, "dialogue", cur_active
        # Fallback to active shown character or explicit scene speaker
        if cur_active:
            return cur_active, "dialogue", cur_active
        if scene_speaker and scene_speaker != "调查记录":
            return scene_speaker, "dialogue", cur_active
        return "narrator", "dialogue", cur_active

    return "narrator", "narration", cur_active


def _infer_emotion(mood: str, line_type: str, text: str, is_ending: bool, ending_tone: str) -> str:
    if is_ending:
        if ending_tone in ("bad", "tragic", "lost") or any(k in text for k in ("沉入", "失踪", "死", "疯", "终结", "黑潮")):
            return "ending_bad"
        return "ending_good"
    if line_type == "dialogue":
        if any(k in text for k in ("低声", "轻声", "耳语", "小声", "压低", "嘘")):
            return "dialogue_whisper"
        if any(k in text for k in ("快跑", "快走", "来不及", "小心", "住手", "救命", "！")):
            return "dialogue_urgent"
        if any(k in text for k in ("冷笑", "威胁", "敢", "别怪我", "滚", "找死")):
            return "dialogue_threat"
        if any(k in text for k in ("哭", "哽咽", "眼泪", "求你", "孩子", "对不起")):
            return "dialogue_grief"
    return mood if mood in EMOTION_DIRECTIONS else "calm"


def _assign_voice_profile(speaker: str) -> dict[str, str]:
    if speaker in VOICE_CAST_TABLE:
        return dict(VOICE_CAST_TABLE[speaker])
    # Deterministic cast fallback for future cases (e.g. reef_oath & black_goat_sanatorium)
    female_hints = ("姐", "妹", "妈", "母", "婶", "婆", "女", "姑", "娘", "护士", "修女", "夫人", "小姐", "莉", "琳", "娜", "雅", "琴", "娥", "芸", "微", "芬", "莎")
    is_female = any(h in speaker for h in female_hints)
    pool = VOICE_POOL_FEMALE if is_female else VOICE_POOL_MALE
    digest = int(hashlib.sha256(speaker.encode("utf-8")).hexdigest()[:8], 16)
    voice_name = pool[digest % len(pool)]
    return {
        "voice_name": voice_name,
        "archetype": f"案件角色（{'女性' if is_female else '男性'} · 自动分配）",
        "base_style": "暗黑哥特克苏鲁探案剧角色演绎，吐字清晰，情绪贴合当前场景氛围",
    }


def build_manifest(include_training: bool = False, write_file: bool = True) -> dict[str, Any]:
    case_files = discover_case_files(include_training=include_training)
    cases_out: list[dict[str, Any]] = []
    speaker_counts: Counter[str] = Counter()
    speaker_cases: dict[str, set[str]] = {}
    emotion_counts: Counter[str] = Counter()
    total_scenes = 0
    total_lines = 0
    total_dialogue = 0
    total_narration = 0
    tier1_lines = 0
    tier1_dur = 0.0
    total_dur = 0.0
    total_chars = 0

    for cf in case_files:
        data = json.loads(cf.read_text(encoding="utf-8"))
        case_id = str(data.get("id") or cf.stem)
        case_title = str(data.get("title") or case_id)
        portraits = data.get("portraits") if isinstance(data.get("portraits"), dict) else {}
        contacts = data.get("contacts") if isinstance(data.get("contacts"), list) else []
        contact_names = [str(c.get("name", "")).strip() for c in contacts if isinstance(c, dict) and c.get("name")]
        scenes = data.get("scenes") if isinstance(data.get("scenes"), list) else []

        case_lines: list[dict[str, Any]] = []
        case_dur = 0.0
        case_tier1 = 0
        case_tier1_dur = 0.0
        total_scenes += len(scenes)

        for sc in scenes:
            if not isinstance(sc, dict):
                continue
            scene_id = str(sc.get("id") or "")
            if not scene_id:
                continue
            mood = str(sc.get("mood") or "calm").strip().lower()
            scene_speaker = str(sc.get("speaker") or "").strip()
            is_ending = bool(str(sc.get("ending") or "").strip())
            ending_tone = str(sc.get("tone") or "").strip().lower()
            raw_text = str(sc.get("text") or "").replace("\r\n", "\n").strip()
            if not raw_text:
                continue

            chunks = [c for c in raw_text.split("\n\n") if c.strip()]
            active_portrait = ""
            para_idx = 0
            for chunk in chunks:
                tags = _extract_tags(chunk)
                clean = _clean_text_for_vo(chunk)
                if not clean:
                    # Keep tracking sprite state from tag-only chunks
                    _, _, active_portrait = _detect_speaker(
                        "", tags, active_portrait, scene_speaker, portraits, contact_names
                    )
                    continue

                # Check if explicit [[vo:...]] tag or scene-level `vo` field was authored
                explicit_vo = ""
                for cmd, arg in tags:
                    if cmd == "vo" and arg:
                        explicit_vo = arg
                if not explicit_vo and para_idx == 0 and str(sc.get("vo") or "").strip():
                    explicit_vo = str(sc.get("vo")).strip()

                speaker, line_type, active_portrait = _detect_speaker(
                    clean, tags, active_portrait, scene_speaker, portraits, contact_names
                )
                profile = _assign_voice_profile(speaker)
                emotion = _infer_emotion(mood, line_type, clean, is_ending, ending_tone)
                direction = f"{profile['base_style']}；{EMOTION_DIRECTIONS.get(emotion, EMOTION_DIRECTIONS['calm'])}"

                vo_id = explicit_vo if explicit_vo else f"{case_id}/{scene_id}_p{para_idx}"
                rel_out = f"audio/vo/{vo_id}.ogg"
                char_count = len(re.sub(r"\s+", "", clean))
                est_dur = round(max(1.2, char_count / CHARS_PER_SEC_ZH), 2)

                is_key = (
                    line_type == "dialogue"
                    or para_idx == 0
                    or is_ending
                    or mood == "danger"
                    or bool(explicit_vo)
                )
                tier = "tier1_key" if is_key else "tier2_full"

                case_lines.append(
                    {
                        "vo_id": vo_id,
                        "out_path": rel_out,
                        "case_id": case_id,
                        "scene_id": scene_id,
                        "para_index": para_idx,
                        "speaker": speaker,
                        "voice_name": profile["voice_name"],
                        "line_type": line_type,
                        "tier": tier,
                        "mood": mood,
                        "emotion": emotion,
                        "direction": direction,
                        "text": clean,
                        "char_count": char_count,
                        "est_duration_s": est_dur,
                    }
                )

                speaker_counts[speaker] += 1
                speaker_cases.setdefault(speaker, set()).add(case_id)
                emotion_counts[emotion] += 1
                total_lines += 1
                total_chars += char_count
                total_dur += est_dur
                case_dur += est_dur
                if line_type == "dialogue":
                    total_dialogue += 1
                else:
                    total_narration += 1
                if is_key:
                    tier1_lines += 1
                    tier1_dur += est_dur
                    case_tier1 += 1
                    case_tier1_dur += est_dur

                para_idx += 1

        cases_out.append(
            {
                "case_id": case_id,
                "title": case_title,
                "source_json": cf.relative_to(ROOT).as_posix(),
                "music": data.get("music") or "investigation_calm",
                "scene_count": len(scenes),
                "line_count": len(case_lines),
                "tier1_key_lines": case_tier1,
                "est_duration_s": round(case_dur, 1),
                "est_full_size_mb": round((case_dur * EST_KB_PER_SEC) / 1024.0, 2),
                "est_tier1_size_mb": round((case_tier1_dur * EST_KB_PER_SEC) / 1024.0, 2),
                "lines": case_lines,
            }
        )

    voice_casting: dict[str, dict[str, Any]] = {}
    for sp, count in speaker_counts.most_common():
        prof = _assign_voice_profile(sp)
        voice_casting[sp] = {
            "voice_name": prof["voice_name"],
            "archetype": prof["archetype"],
            "base_style": prof["base_style"],
            "cases": sorted(speaker_cases.get(sp, set())),
            "line_count": count,
        }

    present_case_ids = [c["case_id"] for c in cases_out]
    pending_v5 = [cid for cid in ("reef_oath", "black_goat_sanatorium") if cid not in present_case_ids]

    manifest: dict[str, Any] = {
        "schema_version": "5.0",
        "generated_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "tts_model_default": DEFAULT_TTS_MODEL,
        "encoding": {
            "codec": "libvorbis",
            "sample_rate_hz": TTS_PCM_SR,
            "channels": 1,
            "vorbis_q": VORBIS_Q,
            "target_lufs": -16.0,
            "peak_ceiling_db": -1.5,
            "est_kb_per_sec": EST_KB_PER_SEC,
        },
        "pending_cases_note": (
            f"Currently scanned {len(present_case_ids)} official cases. Ready to re-scan once "
            f"{', '.join(pending_v5)} land from @case-innsmouth / @case-carcosa."
            if pending_v5
            else f"All {len(present_case_ids)} official cases (including v5 flagship cases) scanned."
        ),
        "summary": {
            "case_count": len(cases_out),
            "scene_count": total_scenes,
            "total_lines": total_lines,
            "dialogue_lines": total_dialogue,
            "narration_lines": total_narration,
            "tier1_key_lines": tier1_lines,
            "tier2_only_lines": total_lines - tier1_lines,
            "unique_speakers": len(voice_casting),
            "total_chars": total_chars,
            "est_full_duration_s": round(total_dur, 1),
            "est_full_duration_min": round(total_dur / 60.0, 1),
            "est_full_size_mb": round((total_dur * EST_KB_PER_SEC) / 1024.0, 2),
            "est_tier1_duration_min": round(tier1_dur / 60.0, 1),
            "est_tier1_size_mb": round((tier1_dur * EST_KB_PER_SEC) / 1024.0, 2),
            "emotion_breakdown": dict(emotion_counts),
        },
        "emotion_directions": EMOTION_DIRECTIONS,
        "voice_casting": voice_casting,
        "cases": cases_out,
    }

    if write_file:
        MANIFEST_PATH.parent.mkdir(parents=True, exist_ok=True)
        MANIFEST_PATH.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    return manifest


def _encode_vo_ogg(pcm_bytes: bytes, out_ogg: Path, tag: str) -> None:
    """Write 24kHz mono PCM16 WAV, normalize to -16 LUFS, and encode 24kHz mono Vorbis -q:a 1."""
    TMP_WAV_DIR.mkdir(parents=True, exist_ok=True)
    out_ogg.parent.mkdir(parents=True, exist_ok=True)
    tmp_wav = TMP_WAV_DIR / f"vo_{tag}.wav"
    with wave.open(str(tmp_wav), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(TTS_PCM_SR)
        wf.writeframes(pcm_bytes)
    try:
        subprocess.run(
            [
                "ffmpeg",
                "-y",
                "-i",
                str(tmp_wav),
                "-af",
                "highpass=f=75,loudnorm=I=-16:TP=-1.5:LRA=9",
                "-c:a",
                "libvorbis",
                "-q:a",
                VORBIS_Q,
                "-ar",
                str(TTS_PCM_SR),
                "-ac",
                "1",
                str(out_ogg),
            ],
            check=True,
            capture_output=True,
        )
    finally:
        tmp_wav.unlink(missing_ok=True)


def _synthesize_line_gemini(client: Any, model: str, line: dict[str, Any]) -> bytes:
    from google.genai import types

    prompt = (
        f"请以中文演播以下《潮汐档案》台词或旁白。\n"
        f"角色：{line['speaker']}\n"
        f"表演指导：{line['direction']}\n"
        f"仅朗读正文，不要添加任何解释或额外字词：\n\n"
        f"{line['text']}"
    )
    resp = client.models.generate_content(
        model=model,
        contents=prompt,
        config=types.GenerateContentConfig(
            response_modalities=["AUDIO"],
            speech_config=types.SpeechConfig(
                voice_config=types.VoiceConfig(
                    prebuilt_voice_config=types.PrebuiltVoiceConfig(
                        voice_name=line["voice_name"]
                    )
                )
            ),
        ),
    )
    candidates = getattr(resp, "candidates", None) or []
    for cand in candidates:
        parts = getattr(getattr(cand, "content", None), "parts", None) or []
        for part in parts:
            inline = getattr(part, "inline_data", None)
            if inline and getattr(inline, "data", None):
                return inline.data
    raise RuntimeError(f"Gemini TTS returned no inline audio for {line['vo_id']}")


def print_manifest_summary(manifest: dict[str, Any]) -> None:
    s = manifest["summary"]
    ready, issues = check_environment()
    print(f"Tide Archive v5.0 — Gemini TTS Deep Voiceover Manifest ({MANIFEST_PATH.name})")
    print("=" * 96)
    print(f"Cases scanned:   {s['case_count']} ({s['scene_count']} scenes)")
    print(
        f"Lines extracted: {s['total_lines']} total "
        f"(dialogue={s['dialogue_lines']}, narration={s['narration_lines']})"
    )
    print(
        f"Tier1 Key pack:  {s['tier1_key_lines']} lines | "
        f"~{s['est_tier1_duration_min']:.1f} min | ~{s['est_tier1_size_mb']:.2f} MB (24kHz mono Vorbis -q:a 1)"
    )
    print(
        f"Full VO pack:    {s['total_lines']} lines | "
        f"~{s['est_full_duration_min']:.1f} min | ~{s['est_full_size_mb']:.2f} MB (24kHz mono Vorbis -q:a 1)"
    )
    print(f"Unique speakers: {s['unique_speakers']}")
    print(f"Pending note:    {manifest['pending_cases_note']}")
    print("-" * 96)
    print(f"{'Case ID':<24} {'Scenes':>6} {'Lines':>6} {'Tier1':>6} {'EstMin':>8} {'FullMB':>8} {'KeyMB':>8}")
    print("-" * 96)
    for c in manifest["cases"]:
        print(
            f"{c['case_id']:<24} {c['scene_count']:>6d} {c['line_count']:>6d} "
            f"{c['tier1_key_lines']:>6d} {c['est_duration_s']/60.0:>8.1f} "
            f"{c['est_full_size_mb']:>8.2f} {c['est_tier1_size_mb']:>8.2f}"
        )
    print("-" * 96)
    if ready:
        print("Environment status: READY (google-genai installed + API key detected)")
    else:
        print("Environment status: NOT READY (manifest built; live synthesis awaits Gemini API key/plugin)")
        for issue in issues:
            print(f"  - {issue}")


def run_synthesis(
    manifest: dict[str, Any],
    only_cases: list[str] | None,
    tier: str,
    model: str,
    overwrite: bool,
    limit: int | None,
) -> int:
    ready, _ = check_environment()
    if not ready:
        print_manifest_summary(manifest)
        print(
            "\n[blocked] Cannot run live Gemini TTS synthesis without Gemini API credentials & SDK. "
            "Use --manifest-only or --dry-run until Gemini API plugin/key is connected.",
            file=sys.stderr,
        )
        return 1

    from google import genai

    client = genai.Client(api_key=get_api_key())
    only_set = set(only_cases) if only_cases else None
    done = 0
    skipped = 0

    for c in manifest["cases"]:
        if only_set and c["case_id"] not in only_set:
            continue
        for line in c["lines"]:
            if tier == "key" and line["tier"] != "tier1_key":
                continue
            out_path = ROOT / line["out_path"]
            if out_path.exists() and not overwrite:
                skipped += 1
                continue
            tag = hashlib.md5(line["vo_id"].encode("utf-8")).hexdigest()[:12]
            pcm = _synthesize_line_gemini(client, model=model, line=line)
            _encode_vo_ogg(pcm, out_path, tag=tag)
            done += 1
            print(f"[vo] {done:4d} {line['vo_id']} ({line['speaker']} -> {line['voice_name']}) -> {out_path.stat().st_size/1024.0:.1f}KB")
            if limit is not None and done >= limit:
                print(f"[limit] Reached --limit={limit} (synthesized={done}, skipped={skipped})")
                return 0

    print(f"[done] Gemini TTS synthesis finished (synthesized={done}, skipped={skipped})")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Build Tide Archive VO manifest and batch-synthesize Gemini TTS OGG voiceovers."
    )
    parser.add_argument("--manifest-only", action="store_true", help="Scan cases and write tools/audio/vo_manifest.json only.")
    parser.add_argument("--dry-run", action="store_true", help="Rebuild manifest & print summary/readiness without calling API.")
    parser.add_argument("--cases", nargs="*", help="Optional list of case IDs to synthesize.")
    parser.add_argument("--tier", choices=("key", "all"), default="key", help="Synthesize tier1 key lines or all lines (default: key).")
    parser.add_argument("--model", default=DEFAULT_TTS_MODEL, help=f"Gemini TTS model (default: {DEFAULT_TTS_MODEL}).")
    parser.add_argument("--include-training", action="store_true", help="Include training/practice cases in manifest.")
    parser.add_argument("--overwrite", action="store_true", help="Overwrite existing VO OGG files.")
    parser.add_argument("--limit", type=int, default=None, help="Optional cap on lines synthesized in one run.")
    args = parser.parse_args()

    manifest = build_manifest(include_training=args.include_training, write_file=True)
    if args.manifest_only or args.dry_run:
        print_manifest_summary(manifest)
        return 0

    return run_synthesis(
        manifest=manifest,
        only_cases=args.cases,
        tier=args.tier,
        model=args.model,
        overwrite=args.overwrite,
        limit=args.limit,
    )


if __name__ == "__main__":
    raise SystemExit(main())
