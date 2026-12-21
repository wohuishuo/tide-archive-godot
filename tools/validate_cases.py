#!/usr/bin/env python3
"""Validate Tide Archive case JSON files, slop lint, and structural preservation against git HEAD."""

from __future__ import annotations

import argparse
import copy
import json
import math
import re
import subprocess
import sys
from collections import deque
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WHITELIST_TOP = {
    "music", "ko_scene", "mad_scene", "clock_start", "default_minutes",
    "chapter_recaps", "briefing", "portraits", "loadout", "timeline", "timed_tasks",
    "objectives_checklist", "evacuation_options", "deductions",
    "evidence_docs", "map_nodes",
}
WHITELIST_SCENE = {
    "mood", "tone", "chapter", "speaker", "objective", "time_text", "cg",
    "psychology", "shop", "bribe", "required_tool_tag", "requires_tool_tag", "vo",
    "hotspots", "cinema_cue", "low_san_alt",
}
WHITELIST_CHOICE = {
    "pushable", "push_fail", "before", "after", "time_routes", "once",
    "repeatable", "combat", "start_task", "complete_task", "repeat_text", "clue",
    "shop", "bribe", "requires_tool_tag", "required_tool_tag",
}
WHITELIST_CHECK = {"pushable", "push_fail", "alternatives", "great"}
WHITELIST_CHAR = {
    "luck", "skills_ext", "attributes", "inventory", "cash",
    "backstory", "san", "mp", "occupation", "portrait",
    "credit_rating", "spells", "starting_spells",
}
WEAPON_SKILLS = {"brawl", "throw", "firearms"}
STAGE_COMMANDS = {
    "bgm", "sfx", "amb", "shake", "flash", "cg", "show", "hide", "wait", "fade", "title",
    "vo", "expr",
}
VALID_EXPRS = {"neutral", "tense", "shock", "smirk", "mad", "whisper"}
VALID_SHOP_TIERS = {"basic", "restricted", "black_market"}
VALID_DIFFICULTIES = {"regular", "hard", "extreme"}
VALID_COLOR_GELS = {"none", "crimson_ritual", "abyss_emerald", "carcosa_ochre", "noir_mono", "cold_fluorescent"}
DEFAULT_BESTIARY_IDS = {
    "deep_one", "deep_one_priest", "ghoul", "byakhee", "migo", "shoggoth",
    "colour_out_of_space", "hound_of_tindalos", "nightgaunt", "serpent_person",
    "formless_spawn", "star_spawn", "chthonian", "elder_thing", "fire_vampire",
    "hunting_horror", "dark_young", "king_in_yellow",
}
STAGE_RE = re.compile(r"\[\[([a-z_]+)(?::([^\]]*))?\]\]")
ANY_STAGE_BRACKET_RE = re.compile(r"\[\[[^\]]*\]\]")

BASE_SKILLS = {"observe", "reason", "resolve", "sanity", "fight", "agility"}
EXT_SKILLS = {
    "spot_hidden", "listen", "library_use", "occult", "cthulhu_mythos", "history",
    "psychology", "persuade", "fast_talk", "intimidate", "charm", "stealth", "dodge",
    "climb", "jump", "swim", "brawl", "throw", "firearms", "first_aid", "medicine",
    "locksmith", "mechanical_repair", "navigate", "track",
    "credit_rating", "archaeology", "anthropology", "natural_world", "science",
    "electrical_repair", "drive_auto", "pilot", "disguise", "sleight_of_hand",
    "appraisal", "law",
}
ATTR_SKILLS = {"str", "con", "siz", "dex", "app", "int", "pow", "edu", "luck"}
VALID_SKILLS = BASE_SKILLS | EXT_SKILLS | ATTR_SKILLS
VALID_SLOTS = {"weapon", "armor", "tool", "medical"}
HHMM_RE = re.compile(r"^(?:[01]\d|2[0-3]):[0-5]\d$")
DICE_RE = re.compile(r"^\d+d\d+(?:[+-]\d+)?$")
SLOP_RE = re.compile(
    r"仿佛|似乎|不由得|莫名|空气中弥漫|空气里飘着|一股[^，。；\n]{0,12}(?:气息|气味)|"
    r"脊背发凉|心头一紧|某种说不清|无法言喻|深邃|诡异的|令人不安|低语着|死一般的寂静|不禁"
)


def load_json(path: Path) -> dict:
    with path.open("r", encoding="utf-8") as fh:
        return json.load(fh)


def _valid_hhmm(val: object) -> bool:
    return isinstance(val, str) and bool(HHMM_RE.match(val))


def strip_stage(text: str) -> str:
    return STAGE_RE.sub("", text)


def _has_audio_file(kind: str, asset_id: str) -> bool:
    if kind == "bgm":
        return (ROOT / "audio" / "music" / f"{asset_id}.ogg").is_file()
    return (
        (ROOT / "audio" / "sfx" / f"{asset_id}.ogg").is_file()
        or (ROOT / "audio" / f"{asset_id}.ogg").is_file()
    )


def _has_art_file(asset_id: str) -> bool:
    return (ROOT / "art" / f"{asset_id}.jpg").is_file()


def _has_vo_file(vo_id: str) -> bool:
    return (
        (ROOT / "audio" / "vo" / f"{vo_id}.ogg").is_file()
        or (ROOT / "audio" / "voice" / f"{vo_id}.ogg").is_file()
    )


def _known_bestiary_ids() -> set[str]:
    ids = set(DEFAULT_BESTIARY_IDS)
    bestiary_path = ROOT / "scripts" / "bestiary.gd"
    if bestiary_path.is_file():
        try:
            text = bestiary_path.read_text(encoding="utf-8")
            for m in re.finditer(r'"id"\s*:\s*"([a-z0-9_]+)"', text):
                ids.add(m.group(1))
        except OSError:
            pass
    return ids


def _valid_tool_tag_spec(val: object) -> bool:
    if isinstance(val, str):
        return bool(val.strip())
    if isinstance(val, list) and val:
        return all(isinstance(x, str) and bool(x.strip()) for x in val)
    return False


def _validate_shop(shop: object, ctx: str, errors: list[str]) -> None:
    if not isinstance(shop, dict):
        errors.append(f"{ctx} shop must be dict")
        return
    if "title" in shop and shop["title"] is not None and not isinstance(shop["title"], str):
        errors.append(f"{ctx} shop.title must be str")
    if "max_tier" in shop and shop["max_tier"] is not None and shop["max_tier"] not in VALID_SHOP_TIERS:
        errors.append(f"{ctx} shop.max_tier invalid '{shop['max_tier']}'")
    if "price_mult" in shop and shop["price_mult"] is not None:
        pm = shop["price_mult"]
        if isinstance(pm, bool) or not isinstance(pm, (int, float)) or pm <= 0:
            errors.append(f"{ctx} shop.price_mult must be positive number")
    if "items" in shop and shop["items"] is not None:
        items = shop["items"]
        if not isinstance(items, list):
            errors.append(f"{ctx} shop.items must be list")
        else:
            for idx, it in enumerate(items):
                if isinstance(it, str):
                    if not it.strip():
                        errors.append(f"{ctx} shop.items[{idx}] empty name")
                elif isinstance(it, dict):
                    if not isinstance(it.get("name"), str) or not it["name"].strip():
                        errors.append(f"{ctx} shop.items[{idx}] missing name")
                    if "cost" in it and (isinstance(it["cost"], bool) or not isinstance(it["cost"], int) or it["cost"] < 0):
                        errors.append(f"{ctx} shop.items[{idx}] cost must be non-negative int")
                else:
                    errors.append(f"{ctx} shop.items[{idx}] must be str or dict")


def _validate_bribe(bribe: object, ctx: str, scenes: dict[str, dict], errors: list[str]) -> None:
    if not isinstance(bribe, dict):
        errors.append(f"{ctx} bribe must be dict")
        return
    if not isinstance(bribe.get("contact"), str) or not bribe["contact"].strip():
        errors.append(f"{ctx} bribe.contact must be non-empty str")
    cost = bribe.get("cost")
    if isinstance(cost, bool) or not isinstance(cost, int) or cost < 0:
        errors.append(f"{ctx} bribe.cost must be non-negative int")
    if "trust" in bribe and bribe["trust"] is not None:
        tr = bribe["trust"]
        if isinstance(tr, bool) or not isinstance(tr, int) or tr < -100 or tr > 100:
            errors.append(f"{ctx} bribe.trust must be int -100..100")
    if "clue" in bribe and bribe["clue"] is not None:
        if not isinstance(bribe["clue"], str) or not bribe["clue"].strip():
            errors.append(f"{ctx} bribe.clue must be non-empty str")
    if "to" in bribe and bribe["to"] is not None:
        if not isinstance(bribe["to"], str) or bribe["to"] not in scenes:
            errors.append(f"{ctx} bribe.to invalid '{bribe['to']}'")
    if "difficulty" in bribe and bribe["difficulty"] is not None and bribe["difficulty"] not in VALID_DIFFICULTIES:
        errors.append(f"{ctx} bribe.difficulty invalid '{bribe['difficulty']}'")


def check_stage_tokens(text: str, path_name: str, sid: str) -> tuple[list[str], list[str], int]:
    errors: list[str] = []
    warnings: list[str] = []
    count = 0
    matched_spans: set[tuple[int, int]] = set()
    for m in STAGE_RE.finditer(text):
        matched_spans.add(m.span())
        count += 1
        cmd = m.group(1)
        raw_arg = m.group(2)
        arg = raw_arg.strip() if raw_arg is not None else None
        if cmd not in STAGE_COMMANDS:
            errors.append(f"{path_name}: scene '{sid}' unknown stage cmd '[[{cmd}]]'")
            continue
        if cmd == "bgm":
            if not arg:
                errors.append(f"{path_name}: scene '{sid}' stage bgm requires track id")
            elif arg not in {"stop", "none", "clear"} and not _has_audio_file("bgm", arg):
                warnings.append(f"{path_name}: scene '{sid}' stage bgm 'audio/music/{arg}.ogg' missing")
        elif cmd in ("sfx", "amb"):
            if not arg:
                errors.append(f"{path_name}: scene '{sid}' stage {cmd} requires audio id")
            elif not (cmd == "amb" and arg in {"stop", "none", "clear"}) and not _has_audio_file(cmd, arg):
                warnings.append(f"{path_name}: scene '{sid}' stage {cmd} audio '{arg}.ogg' missing")
        elif cmd == "shake":
            if arg not in (None, "", "strong"):
                errors.append(f"{path_name}: scene '{sid}' stage shake invalid arg '{arg}'")
        elif cmd == "flash":
            if arg not in {"red", "white", "black"}:
                errors.append(f"{path_name}: scene '{sid}' stage flash invalid arg '{arg}'")
        elif cmd == "cg":
            if not arg:
                errors.append(f"{path_name}: scene '{sid}' stage cg requires art id")
            elif arg not in {"none", "clear", "hide"} and not _has_art_file(arg):
                warnings.append(f"{path_name}: scene '{sid}' stage cg 'art/{arg}.jpg' missing")
        elif cmd == "show":
            parts = arg.split(":") if arg else []
            if len(parts) != 2 or not parts[0].strip() or parts[1].strip() not in {"left", "center", "right"}:
                errors.append(f"{path_name}: scene '{sid}' stage show expects '<id>:left|center|right', got '{raw_arg}'")
            elif not _has_art_file(parts[0].strip()):
                warnings.append(f"{path_name}: scene '{sid}' stage show portrait 'art/{parts[0].strip()}.jpg' missing")
        elif cmd == "hide":
            if not arg:
                errors.append(f"{path_name}: scene '{sid}' stage hide requires '<id>|all'")
        elif cmd == "wait":
            try:
                sec = float(arg) if arg is not None else -1.0
            except ValueError:
                sec = -1.0
            if not math.isfinite(sec) or sec <= 0.0:
                errors.append(f"{path_name}: scene '{sid}' stage wait invalid seconds '{raw_arg}'")
        elif cmd == "fade":
            if arg != "black":
                errors.append(f"{path_name}: scene '{sid}' stage fade expects 'black', got '{raw_arg}'")
        elif cmd == "title":
            if not arg:
                errors.append(f"{path_name}: scene '{sid}' stage title requires non-empty text")
        elif cmd == "vo":
            if not arg:
                errors.append(f"{path_name}: scene '{sid}' stage vo requires voice id")
            elif not _has_vo_file(arg):
                warnings.append(f"{path_name}: scene '{sid}' stage vo 'audio/vo/{arg}.ogg' missing")
        elif cmd == "expr":
            parts = arg.split(":") if arg else []
            if len(parts) != 2 or not parts[0].strip() or parts[1].strip() not in VALID_EXPRS:
                errors.append(
                    f"{path_name}: scene '{sid}' stage expr expects '<char_id>:neutral|tense|shock|smirk|mad|whisper', got '{raw_arg}'"
                )

    for m in ANY_STAGE_BRACKET_RE.finditer(text):
        if m.span() not in matched_spans:
            errors.append(f"{path_name}: scene '{sid}' malformed stage token '{m.group()}'")
    return errors, warnings, count


def _is_consumable(ch: dict) -> bool:
    if ch.get("repeatable") is True:
        return False
    for k in ("check", "deduce", "take", "trust", "treat", "once", "clue", "bribe"):
        val = ch.get(k)
        if k in ("once", "treat"):
            if val is True:
                return True
        elif val:
            return True
    return False


def _git_head_data(path: Path) -> dict | None:
    rel = path.resolve().relative_to(ROOT).as_posix()
    proc = subprocess.run(
        ["git", "show", f"HEAD:{rel}"],
        cwd=str(ROOT),
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    if proc.returncode != 0:
        return None
    return json.loads(proc.stdout)


def validate_case(path: Path, head_data: dict | None = None) -> tuple[list[str], list[str], dict]:
    errors: list[str] = []
    warnings: list[str] = []
    data = load_json(path)
    scenes_raw = data.get("scenes", [])
    if not isinstance(scenes_raw, list) or not scenes_raw:
        return [f"{path.name}: missing or empty scenes list"], [], {}

    old_texts: dict[str, str] = {}
    if head_data:
        for osc in head_data.get("scenes", []):
            if isinstance(osc, dict) and osc.get("id"):
                old_texts[osc["id"]] = osc.get("text", "")

    scenes: dict[str, dict] = {}
    in_degree: dict[str, int] = {}
    for idx, sc in enumerate(scenes_raw):
        sid = sc.get("id")
        if not sid or not isinstance(sid, str):
            errors.append(f"{path.name}: scene[{idx}] missing id")
            continue
        if sid in scenes:
            errors.append(f"{path.name}: duplicate scene id '{sid}'")
        scenes[sid] = sc
        in_degree[sid] = 0

    entry = data.get("entry", "")
    if entry not in scenes:
        errors.append(f"{path.name}: entry '{entry}' not in scenes")

    for key in ("ko_scene", "mad_scene"):
        val = data.get(key)
        if val and val not in scenes:
            errors.append(f"{path.name}: {key} '{val}' not in scenes")

    if "clock_start" in data and not _valid_hhmm(data["clock_start"]):
        errors.append(f"{path.name}: invalid clock_start '{data['clock_start']}' (expect HH:MM)")

    for t_idx, tev in enumerate(data.get("timeline", [])):
        if not isinstance(tev, dict) or not _valid_hhmm(tev.get("at")) or not tev.get("title") or not tev.get("text"):
            errors.append(f"{path.name}: timeline[{t_idx}] requires valid at (HH:MM), title, text")

    task_ids: set[str] = set()
    task_expire_targets: list[str] = []
    timed_tasks = data.get("timed_tasks", [])
    if not isinstance(timed_tasks, list):
        errors.append(f"{path.name}: timed_tasks must be a list")
        timed_tasks = []
    for t_idx, task in enumerate(timed_tasks):
        if not isinstance(task, dict):
            errors.append(f"{path.name}: timed_tasks[{t_idx}] must be a dict")
            continue
        tid = task.get("id", "")
        if not isinstance(tid, str) or not tid.strip():
            errors.append(f"{path.name}: timed_tasks[{t_idx}] missing id")
        elif tid in task_ids:
            errors.append(f"{path.name}: duplicate timed_task id '{tid}'")
        else:
            task_ids.add(tid)
        if not isinstance(task.get("title"), str) or not task["title"].strip():
            errors.append(f"{path.name}: timed_tasks[{t_idx}] missing title")
        exp = task.get("expire_scene", "")
        if not isinstance(exp, str) or exp not in scenes:
            errors.append(f"{path.name}: timed_tasks[{t_idx}] invalid expire_scene '{exp}'")
        else:
            task_expire_targets.append(exp)
        start_sc = task.get("start_scene")
        if start_sc is not None and (not isinstance(start_sc, str) or start_sc not in scenes):
            errors.append(f"{path.name}: timed_tasks[{t_idx}] invalid start_scene '{start_sc}'")
        has_minutes = "minutes" in task and task["minutes"] is not None
        has_deadline = "deadline" in task and task["deadline"] is not None
        if not has_minutes and not has_deadline:
            errors.append(f"{path.name}: timed_tasks[{t_idx}] requires minutes or deadline")
        if has_minutes and (isinstance(task["minutes"], bool) or not isinstance(task["minutes"], int) or task["minutes"] <= 0):
            errors.append(f"{path.name}: timed_tasks[{t_idx}] minutes must be positive int")
        if has_deadline and not _valid_hhmm(task["deadline"]):
            errors.append(f"{path.name}: timed_tasks[{t_idx}] invalid deadline '{task['deadline']}' (expect HH:MM)")
        if "warn_minutes" in task and task["warn_minutes"] is not None:
            wm = task["warn_minutes"]
            if isinstance(wm, bool) or not isinstance(wm, int) or wm < 0:
                errors.append(f"{path.name}: timed_tasks[{t_idx}] warn_minutes must be non-negative int")

    for eq_idx, eq in enumerate(data.get("equipment", [])):
        if isinstance(eq, dict):
            if "slot" in eq and eq["slot"] not in VALID_SLOTS:
                errors.append(f"{path.name}: equipment[{eq_idx}] invalid slot '{eq['slot']}'")
            if eq.get("damage") and not DICE_RE.match(str(eq["damage"])):
                errors.append(f"{path.name}: equipment[{eq_idx}] invalid damage '{eq['damage']}'")
            if eq.get("skill") and eq["skill"] not in WEAPON_SKILLS:
                errors.append(f"{path.name}: equipment[{eq_idx}] invalid weapon skill '{eq['skill']}'")
            for st in eq.get("skill_tags", []):
                if st not in VALID_SKILLS:
                    errors.append(f"{path.name}: equipment[{eq_idx}] invalid skill_tag '{st}'")

    portraits = data.get("portraits", {})
    if isinstance(portraits, dict):
        for spk, pid in portraits.items():
            if not pid or not (ROOT / "art" / f"{pid}.jpg").is_file():
                warnings.append(f"{path.name}: portrait '{spk}' -> 'art/{pid}.jpg' missing")

    briefing = data.get("briefing", "")
    if isinstance(briefing, str) and briefing:
        for m in SLOP_RE.finditer(briefing):
            errors.append(f"{path.name}: briefing slop hit '{m.group()}'")

    recaps = data.get("chapter_recaps", {})
    if isinstance(recaps, dict):
        for cname, ctext in recaps.items():
            if isinstance(ctext, str):
                for m in SLOP_RE.finditer(ctext):
                    errors.append(f"{path.name}: chapter_recaps['{cname}'] slop hit '{m.group()}'")

    bestiary_ids = _known_bestiary_ids()

    obj_ids: set[str] = set()
    objectives_checklist = data.get("objectives_checklist")
    if objectives_checklist is not None:
        if not isinstance(objectives_checklist, list):
            errors.append(f"{path.name}: objectives_checklist must be a list")
        else:
            for o_idx, obj in enumerate(objectives_checklist):
                if not isinstance(obj, dict):
                    errors.append(f"{path.name}: objectives_checklist[{o_idx}] must be dict")
                    continue
                oid = obj.get("id", "")
                if not isinstance(oid, str) or not oid.strip():
                    errors.append(f"{path.name}: objectives_checklist[{o_idx}] missing id")
                elif oid in obj_ids:
                    errors.append(f"{path.name}: duplicate objective id '{oid}'")
                else:
                    obj_ids.add(oid)
                if not isinstance(obj.get("title"), str) or not obj["title"].strip():
                    errors.append(f"{path.name}: objectives_checklist[{o_idx}] missing title")
                if "required_clues" in obj and obj["required_clues"] is not None:
                    rc = obj["required_clues"]
                    if not isinstance(rc, list) or not all(isinstance(c, str) and c.strip() for c in rc):
                        errors.append(f"{path.name}: objectives_checklist[{o_idx}] required_clues must be list of non-empty str")
                if "required_scene" in obj and obj["required_scene"] is not None:
                    if not isinstance(obj["required_scene"], str) or obj["required_scene"] not in scenes:
                        errors.append(f"{path.name}: objectives_checklist[{o_idx}] invalid required_scene '{obj['required_scene']}'")
                if "optional" in obj and not isinstance(obj["optional"], bool):
                    errors.append(f"{path.name}: objectives_checklist[{o_idx}] optional must be bool")

    evac_ids: set[str] = set()
    evac_targets: list[str] = []
    evacuation_options = data.get("evacuation_options")
    if evacuation_options is not None:
        if not isinstance(evacuation_options, list):
            errors.append(f"{path.name}: evacuation_options must be a list")
        else:
            for e_idx, ev in enumerate(evacuation_options):
                if not isinstance(ev, dict):
                    errors.append(f"{path.name}: evacuation_options[{e_idx}] must be dict")
                    continue
                eid = ev.get("id", "")
                if not isinstance(eid, str) or not eid.strip():
                    errors.append(f"{path.name}: evacuation_options[{e_idx}] missing id")
                elif eid in evac_ids:
                    errors.append(f"{path.name}: duplicate evacuation id '{eid}'")
                else:
                    evac_ids.add(eid)
                if not isinstance(ev.get("title"), str) or not ev["title"].strip():
                    errors.append(f"{path.name}: evacuation_options[{e_idx}] missing title")
                if not isinstance(ev.get("method"), str) or not ev["method"].strip():
                    errors.append(f"{path.name}: evacuation_options[{e_idx}] missing method")
                es = ev.get("scene_id", "")
                if not isinstance(es, str) or es not in scenes:
                    errors.append(f"{path.name}: evacuation_options[{e_idx}] invalid scene_id '{es}'")
                else:
                    evac_targets.append(es)
                if "requires_tool_tag" in ev and ev["requires_tool_tag"] is not None and not _valid_tool_tag_spec(ev["requires_tool_tag"]):
                    errors.append(f"{path.name}: evacuation_options[{e_idx}] invalid requires_tool_tag")
                if "min_credit" in ev and ev["min_credit"] is not None:
                    mc = ev["min_credit"]
                    if isinstance(mc, bool) or not isinstance(mc, int) or mc < 0 or mc > 99:
                        errors.append(f"{path.name}: evacuation_options[{e_idx}] min_credit must be int 0..99")
                if "requires_clue" in ev and ev["requires_clue"] is not None and not _valid_tool_tag_spec(ev["requires_clue"]):
                    errors.append(f"{path.name}: evacuation_options[{e_idx}] invalid requires_clue")
                if "description" in ev and ev["description"] is not None and not isinstance(ev["description"], str):
                    errors.append(f"{path.name}: evacuation_options[{e_idx}] description must be str")

    ded_ids: set[str] = set()
    deductions = data.get("deductions")
    if deductions is not None:
        if not isinstance(deductions, list):
            errors.append(f"{path.name}: deductions must be a list")
        else:
            for d_idx, ded in enumerate(deductions):
                if not isinstance(ded, dict):
                    errors.append(f"{path.name}: deductions[{d_idx}] must be dict")
                    continue
                did = ded.get("id", "")
                if not isinstance(did, str) or not did.strip():
                    errors.append(f"{path.name}: deductions[{d_idx}] missing id")
                elif did in ded_ids:
                    errors.append(f"{path.name}: duplicate deduction id '{did}'")
                else:
                    ded_ids.add(did)
                if not isinstance(ded.get("title"), str) or not ded["title"].strip():
                    errors.append(f"{path.name}: deductions[{d_idx}] missing title")
                # Accept legacy (requires_all/clue/text), Phase 3 (clue_a/clue_b/insight/reward_clue), or superset of both.
                has_legacy_req = (
                    isinstance(ded.get("requires_all"), list)
                    and len(ded["requires_all"]) >= 2
                    and all(isinstance(c, str) and c.strip() for c in ded["requires_all"])
                )
                has_pair = (
                    isinstance(ded.get("clue_a"), str) and bool(ded["clue_a"].strip())
                    and isinstance(ded.get("clue_b"), str) and bool(ded["clue_b"].strip())
                )
                if "requires_all" in ded and not has_legacy_req:
                    errors.append(f"{path.name}: deductions[{d_idx}] requires_all must be list of >= 2 non-empty str")
                if ("clue_a" in ded or "clue_b" in ded) and not has_pair:
                    errors.append(f"{path.name}: deductions[{d_idx}] clue_a and clue_b must both be non-empty str")
                if not has_legacy_req and not has_pair:
                    errors.append(f"{path.name}: deductions[{d_idx}] requires requires_all (>=2) or clue_a + clue_b")
                if has_pair and ded["clue_a"].strip() == ded["clue_b"].strip():
                    errors.append(f"{path.name}: deductions[{d_idx}] clue_a and clue_b must be distinct")
                has_text = isinstance(ded.get("text"), str) and bool(ded["text"].strip())
                has_insight = isinstance(ded.get("insight"), str) and bool(ded["insight"].strip())
                if not has_text and not has_insight:
                    errors.append(f"{path.name}: deductions[{d_idx}] requires insight or text")
                for bkey in ("clue", "reward_clue"):
                    if bkey in ded and ded[bkey] is not None and (not isinstance(ded[bkey], str) or not ded[bkey].strip()):
                        errors.append(f"{path.name}: deductions[{d_idx}] {bkey} must be non-empty str")
                for skey in ("insight", "text", "title"):
                    sval = ded.get(skey)
                    if isinstance(sval, str) and sval:
                        for m in SLOP_RE.finditer(sval):
                            errors.append(f"{path.name}: deductions[{d_idx}] {skey} slop hit '{m.group()}'")

    evidence_docs = data.get("evidence_docs")
    if evidence_docs is not None:
        if not isinstance(evidence_docs, list):
            errors.append(f"{path.name}: evidence_docs must be a list")
        else:
            ev_ids: set[str] = set()
            for e_idx, doc in enumerate(evidence_docs):
                if not isinstance(doc, dict):
                    errors.append(f"{path.name}: evidence_docs[{e_idx}] must be dict")
                    continue
                did = doc.get("id", "")
                if not isinstance(did, str) or not did.strip():
                    errors.append(f"{path.name}: evidence_docs[{e_idx}] missing id")
                elif did in ev_ids:
                    errors.append(f"{path.name}: duplicate evidence_doc id '{did}'")
                else:
                    ev_ids.add(did)
                for req_k in ("title", "body"):
                    if not isinstance(doc.get(req_k), str) or not doc[req_k].strip():
                        errors.append(f"{path.name}: evidence_docs[{e_idx}] missing {req_k}")

    map_nodes = data.get("map_nodes")
    if map_nodes is not None:
        if not isinstance(map_nodes, list):
            errors.append(f"{path.name}: map_nodes must be a list")
        else:
            mn_ids: set[str] = set()
            for m_idx, mn in enumerate(map_nodes):
                if not isinstance(mn, dict):
                    errors.append(f"{path.name}: map_nodes[{m_idx}] must be dict")
                    continue
                mid = mn.get("id", "")
                if not isinstance(mid, str) or not mid.strip():
                    errors.append(f"{path.name}: map_nodes[{m_idx}] missing id")
                elif mid in mn_ids:
                    errors.append(f"{path.name}: duplicate map_node id '{mid}'")
                else:
                    mn_ids.add(mid)
                msid = mn.get("scene_id", "")
                if not isinstance(msid, str) or msid not in scenes:
                    errors.append(f"{path.name}: map_nodes[{m_idx}] invalid scene_id '{msid}'")
                if not isinstance(mn.get("label"), str) or not mn["label"].strip():
                    errors.append(f"{path.name}: map_nodes[{m_idx}] missing label")
                for coord_key in ("x", "y"):
                    cv = mn.get(coord_key)
                    if isinstance(cv, bool) or not isinstance(cv, (int, float)) or not math.isfinite(cv) or cv < 0.0 or cv > 1.0:
                        errors.append(f"{path.name}: map_nodes[{m_idx}] {coord_key} must be number in [0, 1]")

    # Graph reachability + targets
    reachable: set[str] = set()
    if entry in scenes:
        q = deque([entry])
        reachable.add(entry)
        for extra_target in list(task_expire_targets) + list(evac_targets):
            if extra_target in scenes:
                in_degree[extra_target] = in_degree.get(extra_target, 0) + 1
                if extra_target not in reachable:
                    reachable.add(extra_target)
                    q.append(extra_target)
        for special_key in ("ko_scene", "mad_scene"):
            s_val = data.get(special_key)
            if isinstance(s_val, str) and s_val in scenes and s_val not in reachable:
                in_degree[s_val] = in_degree.get(s_val, 0) + 1
                reachable.add(s_val)
                q.append(s_val)
        while q:
            cur = q.popleft()
            sc = scenes[cur]
            sc_bribe = sc.get("bribe")
            if isinstance(sc_bribe, dict) and sc_bribe.get("to") in scenes:
                bt = sc_bribe["to"]
                in_degree[bt] = in_degree.get(bt, 0) + 1
                if bt not in reachable:
                    reachable.add(bt)
                    q.append(bt)
            for ch in sc.get("choices", []):
                targets = []
                if ch.get("to"):
                    targets.append(ch["to"])
                ch_bribe = ch.get("bribe")
                if isinstance(ch_bribe, dict) and ch_bribe.get("to"):
                    targets.append(ch_bribe["to"])
                for tr in ch.get("time_routes", []):
                    if isinstance(tr, dict) and tr.get("to"):
                        targets.append(tr["to"])
                chk = ch.get("check") or {}
                for fkey in ("fail", "push_fail"):
                    if chk.get(fkey):
                        targets.append(chk[fkey])
                for alt in chk.get("alternatives", []):
                    if isinstance(alt, dict):
                        for akey in ("to", "fail"):
                            if alt.get(akey):
                                targets.append(alt[akey])
                grt = chk.get("great") or {}
                if isinstance(grt, dict) and grt.get("to"):
                    targets.append(grt["to"])
                cmb = ch.get("combat") or {}
                if isinstance(cmb, dict):
                    for ckey in ("win", "lose", "flee"):
                        if cmb.get(ckey):
                            targets.append(cmb[ckey])
                for nxt in targets:
                    if nxt in scenes:
                        in_degree[nxt] = in_degree.get(nxt, 0) + 1
                        if nxt not in reachable:
                            reachable.add(nxt)
                            q.append(nxt)

    non_ending_chars = 0
    non_ending_count = 0
    total_chars = 0
    endings = 0
    checks = 0
    push_fails = 0
    sanity_scenes = 0
    stage_tokens = 0

    for sid, sc in scenes.items():
        if sid not in reachable:
            errors.append(f"{path.name}: scene '{sid}' unreachable from '{entry}'")
        art = sc.get("art", "")
        if not art or not (ROOT / "art" / f"{art}.jpg").is_file():
            errors.append(f"{path.name}: scene '{sid}' missing art 'art/{art}.jpg'")
        if "cg" in sc and sc["cg"] is not None:
            cg_id = sc["cg"]
            if not isinstance(cg_id, str) or not cg_id.strip():
                errors.append(f"{path.name}: scene '{sid}' invalid cg '{cg_id}'")
            elif not _has_art_file(cg_id):
                warnings.append(f"{path.name}: scene '{sid}' missing cg 'art/{cg_id}.jpg'")
        if "vo" in sc and sc["vo"] is not None:
            vo_id = sc["vo"]
            if not isinstance(vo_id, str) or not vo_id.strip():
                errors.append(f"{path.name}: scene '{sid}' invalid vo '{vo_id}'")
            elif not _has_vo_file(vo_id):
                warnings.append(f"{path.name}: scene '{sid}' missing vo 'audio/vo/{vo_id}.ogg'")
        for tag_key in ("required_tool_tag", "requires_tool_tag"):
            if tag_key in sc and sc[tag_key] is not None and not _valid_tool_tag_spec(sc[tag_key]):
                errors.append(f"{path.name}: scene '{sid}' invalid {tag_key}")
        if "shop" in sc and sc["shop"] is not None:
            _validate_shop(sc["shop"], f"{path.name}: scene '{sid}'", errors)
        if "bribe" in sc and sc["bribe"] is not None:
            _validate_bribe(sc["bribe"], f"{path.name}: scene '{sid}'", scenes, errors)
        if "psychology" in sc and sc["psychology"] is not None:
            psy = sc["psychology"]
            if not isinstance(psy, dict):
                errors.append(f"{path.name}: scene '{sid}' psychology must be dict")
            else:
                if "speaker" in psy and (not isinstance(psy["speaker"], str) or not psy["speaker"].strip()):
                    errors.append(f"{path.name}: scene '{sid}' psychology.speaker must be non-empty str")
                has_truth = isinstance(psy.get("truth"), str) and bool(psy["truth"].strip())
                has_tell = isinstance(psy.get("lie_tell"), str) and bool(psy["lie_tell"].strip())
                if not has_truth and not has_tell:
                    errors.append(f"{path.name}: scene '{sid}' psychology requires truth or lie_tell")
                if "difficulty" in psy and psy["difficulty"] is not None and psy["difficulty"] not in VALID_DIFFICULTIES:
                    errors.append(f"{path.name}: scene '{sid}' psychology.difficulty invalid '{psy['difficulty']}'")
                if "clue" in psy and psy["clue"] is not None and (not isinstance(psy["clue"], str) or not psy["clue"].strip()):
                    errors.append(f"{path.name}: scene '{sid}' psychology.clue must be non-empty str")
        if "hotspots" in sc and sc["hotspots"] is not None:
            hs_list = sc["hotspots"]
            if not isinstance(hs_list, list):
                errors.append(f"{path.name}: scene '{sid}' hotspots must be list")
            else:
                hs_ids: set[str] = set()
                for h_idx, hs in enumerate(hs_list):
                    if not isinstance(hs, dict):
                        errors.append(f"{path.name}: scene '{sid}' hotspots[{h_idx}] must be dict")
                        continue
                    hid = hs.get("id", "")
                    if not isinstance(hid, str) or not hid.strip():
                        errors.append(f"{path.name}: scene '{sid}' hotspots[{h_idx}] missing id")
                    elif hid in hs_ids:
                        errors.append(f"{path.name}: scene '{sid}' duplicate hotspot id '{hid}'")
                    else:
                        hs_ids.add(hid)
                    for coord_key in ("x", "y"):
                        cv = hs.get(coord_key)
                        if isinstance(cv, bool) or not isinstance(cv, (int, float)) or not math.isfinite(cv) or cv < 0.0 or cv > 1.0:
                            errors.append(f"{path.name}: scene '{sid}' hotspots[{h_idx}] {coord_key} must be number in [0, 1]")
                    for req_key in ("label", "desc"):
                        rv = hs.get(req_key)
                        if not isinstance(rv, str) or not rv.strip():
                            errors.append(f"{path.name}: scene '{sid}' hotspots[{h_idx}] missing {req_key}")
                        else:
                            for m in SLOP_RE.finditer(rv):
                                errors.append(f"{path.name}: scene '{sid}' hotspots[{h_idx}] {req_key} slop hit '{m.group()}'")
                    for opt_key in ("clue", "requires_tool_tag", "san_hint"):
                        if opt_key in hs and hs[opt_key] is not None and not isinstance(hs[opt_key], str):
                            errors.append(f"{path.name}: scene '{sid}' hotspots[{h_idx}] {opt_key} must be str")
        if "cinema_cue" in sc and sc["cinema_cue"] is not None:
            cc = sc["cinema_cue"]
            if not isinstance(cc, dict):
                errors.append(f"{path.name}: scene '{sid}' cinema_cue must be dict")
            else:
                if "intertitle" in cc and cc["intertitle"] is not None and not isinstance(cc["intertitle"], str):
                    errors.append(f"{path.name}: scene '{sid}' cinema_cue.intertitle must be str")
                gel = cc.get("color_gel")
                if gel is not None and gel not in VALID_COLOR_GELS:
                    errors.append(f"{path.name}: scene '{sid}' cinema_cue.color_gel invalid '{gel}'")
                if "match_cut" in cc and not isinstance(cc["match_cut"], bool):
                    errors.append(f"{path.name}: scene '{sid}' cinema_cue.match_cut must be bool")
        if "low_san_alt" in sc and sc["low_san_alt"] is not None and not isinstance(sc["low_san_alt"], str):
            errors.append(f"{path.name}: scene '{sid}' low_san_alt must be str")
        for tt_idx, tt in enumerate(sc.get("time_text", [])):
            if not isinstance(tt, dict) or not tt.get("text"):
                errors.append(f"{path.name}: '{sid}' time_text[{tt_idx}] missing text")
            else:
                st_errs, st_warns, st_cnt = check_stage_tokens(str(tt["text"]), path.name, sid)
                errors.extend(st_errs)
                warnings.extend(st_warns)
                stage_tokens += st_cnt
            for bkey in ("before", "after"):
                if bkey in tt and not _valid_hhmm(tt[bkey]):
                    errors.append(f"{path.name}: '{sid}' time_text[{tt_idx}] invalid {bkey}")

        text = sc.get("text", "")
        st_errs, st_warns, st_cnt = check_stage_tokens(text, path.name, sid)
        errors.extend(st_errs)
        warnings.extend(st_warns)
        stage_tokens += st_cnt
        added_text = text.replace(old_texts[sid], "", 1) if sid in old_texts and old_texts[sid] in text else text
        for m in SLOP_RE.finditer(strip_stage(added_text)):
            errors.append(f"{path.name}: scene '{sid}' slop hit '{m.group()}'")
        obj = sc.get("objective", "")
        if isinstance(obj, str) and obj:
            for m in SLOP_RE.finditer(obj):
                errors.append(f"{path.name}: scene '{sid}' objective slop hit '{m.group()}'")
        for p_idx, para in enumerate(text.split("\n\n")):
            clean_para = strip_stage(para).strip()
            if len(clean_para) > 140:
                warnings.append(f"{path.name}: scene '{sid}' para[{p_idx}] len={len(clean_para)} > 140")

        tlen = len(strip_stage(text).strip())
        total_chars += tlen
        if sc.get("sanity_loss"):
            sanity_scenes += 1

        is_ending = bool(sc.get("ending"))
        choices = sc.get("choices", [])
        if is_ending:
            endings += 1
        else:
            non_ending_count += 1
            non_ending_chars += tlen
            if not choices:
                errors.append(f"{path.name}: non-ending scene '{sid}' has no choices")
            elif all(_is_consumable(ch) for ch in choices) and (in_degree.get(sid, 0) > 1 or any(ch.get("to") == sid for ch in choices)):
                warnings.append(f"{path.name}: re-enterable scene '{sid}' has only consumable choices")

        for cidx, ch in enumerate(choices):
            to_id = ch.get("to", "")
            if ch.get("combat") is not None:
                if "to" in ch and to_id not in scenes:
                    errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid to '{to_id}'")
            elif to_id not in scenes:
                errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid to '{to_id}'")
            if "clue" in ch and ch["clue"] is not None and (not isinstance(ch["clue"], str) or not ch["clue"].strip()):
                errors.append(f"{path.name}: '{sid}' choice[{cidx}] clue must be non-empty str")
            for tag_key in ("requires_tool_tag", "required_tool_tag"):
                if tag_key in ch and ch[tag_key] is not None and not _valid_tool_tag_spec(ch[tag_key]):
                    errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid {tag_key}")
            if "shop" in ch and ch["shop"] is not None:
                _validate_shop(ch["shop"], f"{path.name}: '{sid}' choice[{cidx}]", errors)
            if "bribe" in ch and ch["bribe"] is not None:
                _validate_bribe(ch["bribe"], f"{path.name}: '{sid}' choice[{cidx}]", scenes, errors)
            for bkey in ("before", "after"):
                if bkey in ch and not _valid_hhmm(ch[bkey]):
                    errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid {bkey}")
            for tr_idx, tr in enumerate(ch.get("time_routes", [])):
                if not isinstance(tr, dict) or tr.get("to") not in scenes:
                    errors.append(f"{path.name}: '{sid}' choice[{cidx}] time_routes[{tr_idx}] invalid to")
                for bkey in ("before", "after"):
                    if bkey in tr and not _valid_hhmm(tr[bkey]):
                        errors.append(f"{path.name}: '{sid}' choice[{cidx}] time_routes[{tr_idx}] invalid {bkey}")
            chk = ch.get("check") or {}
            if chk:
                checks += 1
                sk = chk.get("skill", "")
                if sk not in VALID_SKILLS:
                    errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid skill '{sk}'")
                fail_id = chk.get("fail", "")
                if fail_id not in scenes:
                    errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid check.fail '{fail_id}'")
                pfail = chk.get("push_fail", "")
                if pfail:
                    push_fails += 1
                    if pfail not in scenes:
                        errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid check.push_fail '{pfail}'")
                for a_idx, alt in enumerate(chk.get("alternatives", [])):
                    if not isinstance(alt, dict) or alt.get("skill") not in VALID_SKILLS:
                        errors.append(f"{path.name}: '{sid}' choice[{cidx}] alt[{a_idx}] invalid skill")
                    else:
                        if alt.get("to") and alt["to"] not in scenes:
                            errors.append(f"{path.name}: '{sid}' choice[{cidx}] alt[{a_idx}] invalid to")
                        if alt.get("fail") and alt["fail"] not in scenes:
                            errors.append(f"{path.name}: '{sid}' choice[{cidx}] alt[{a_idx}] invalid fail")
                grt = chk.get("great")
                if isinstance(grt, dict) and grt.get("to") and grt["to"] not in scenes:
                    errors.append(f"{path.name}: '{sid}' choice[{cidx}] great.to invalid '{grt['to']}'")
            cmb = ch.get("combat")
            if cmb is not None:
                if not isinstance(cmb, dict):
                    errors.append(f"{path.name}: '{sid}' choice[{cidx}] combat must be dict")
                else:
                    en = cmb.get("enemy")
                    if not isinstance(en, dict):
                        errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid combat.enemy")
                    else:
                        mid = en.get("monster_id")
                        if mid is not None:
                            if not isinstance(mid, str) or mid not in bestiary_ids:
                                errors.append(f"{path.name}: '{sid}' choice[{cidx}] unknown combat.enemy.monster_id '{mid}'")
                            if "hp" in en and (isinstance(en["hp"], bool) or not isinstance(en["hp"], int) or en["hp"] < 1):
                                errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid combat.enemy.hp")
                            if "brawl" in en and (isinstance(en["brawl"], bool) or not isinstance(en["brawl"], int)):
                                errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid combat.enemy.brawl")
                            if "dodge" in en and (isinstance(en["dodge"], bool) or not isinstance(en["dodge"], int)):
                                errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid combat.enemy.dodge")
                            if "damage" in en and not DICE_RE.match(str(en["damage"])):
                                errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid combat.enemy.damage")
                        elif not en.get("name") or not isinstance(en.get("hp"), int) or not isinstance(en.get("brawl"), int) or not isinstance(en.get("dodge"), int) or not DICE_RE.match(str(en.get("damage", ""))):
                            errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid combat.enemy")
                    for ckey in ("win", "lose", "flee"):
                        if cmb.get(ckey) not in scenes:
                            errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid combat.{ckey}")
            for tkey in ("start_task", "complete_task"):
                if tkey in ch and ch[tkey] is not None:
                    tval = ch[tkey]
                    if not isinstance(tval, str) or tval not in task_ids:
                        errors.append(f"{path.name}: '{sid}' choice[{cidx}] invalid {tkey} '{tval}'")
            if "repeat_text" in ch and ch["repeat_text"] is not None:
                rt = ch["repeat_text"]
                if not isinstance(rt, str):
                    errors.append(f"{path.name}: '{sid}' choice[{cidx}] repeat_text must be str")
                else:
                    st_errs, st_warns, st_cnt = check_stage_tokens(rt, path.name, sid)
                    errors.extend(st_errs)
                    warnings.extend(st_warns)
                    stage_tokens += st_cnt
                    for m in SLOP_RE.finditer(strip_stage(rt)):
                        errors.append(f"{path.name}: '{sid}' choice[{cidx}] repeat_text slop hit '{m.group()}'")

    for ch_idx, char in enumerate(data.get("characters", [])):
        if not isinstance(char, dict):
            errors.append(f"{path.name}: character[{ch_idx}] must be dict")
            continue
        pid = char.get("portrait", "")
        if pid and not (ROOT / "art" / f"{pid}.jpg").is_file():
            errors.append(f"{path.name}: character[{ch_idx}] missing portrait 'art/{pid}.jpg'")
        if "credit_rating" in char and char["credit_rating"] is not None:
            cr = char["credit_rating"]
            if isinstance(cr, bool) or not isinstance(cr, int) or cr < 0 or cr > 99:
                errors.append(f"{path.name}: character[{ch_idx}] invalid credit_rating '{cr}'")
        for sp_key in ("spells", "starting_spells"):
            if sp_key in char and char[sp_key] is not None:
                sp_list = char[sp_key]
                if not isinstance(sp_list, list) or not all(isinstance(s, str) and s.strip() for s in sp_list):
                    errors.append(f"{path.name}: character[{ch_idx}] {sp_key} must be list of non-empty str")
        if "skills_ext" in char and char["skills_ext"] is not None:
            if not isinstance(char["skills_ext"], dict):
                errors.append(f"{path.name}: character[{ch_idx}] skills_ext must be dict")
            else:
                for sk, sv in char["skills_ext"].items():
                    if sk not in EXT_SKILLS or isinstance(sv, bool) or not isinstance(sv, int) or sv < 0 or sv > 99:
                        errors.append(f"{path.name}: character[{ch_idx}] invalid skills_ext['{sk}']={sv}")
        inv = char.get("inventory")
        if inv is not None:
            if not isinstance(inv, list):
                errors.append(f"{path.name}: character[{ch_idx}] inventory must be list")
            else:
                for i_idx, item in enumerate(inv):
                    if not isinstance(item, dict) or not isinstance(item.get("name"), str) or not item["name"].strip():
                        errors.append(f"{path.name}: character[{ch_idx}] inventory[{i_idx}] requires name")
                        continue
                    if "slot" in item and item["slot"] is not None and item["slot"] not in VALID_SLOTS:
                        errors.append(f"{path.name}: character[{ch_idx}] inventory[{i_idx}] invalid slot '{item['slot']}'")
                    if item.get("damage") and not DICE_RE.match(str(item["damage"])):
                        errors.append(f"{path.name}: character[{ch_idx}] inventory[{i_idx}] invalid damage '{item['damage']}'")
                    if item.get("skill") and item["skill"] not in WEAPON_SKILLS:
                        errors.append(f"{path.name}: character[{ch_idx}] inventory[{i_idx}] invalid skill '{item['skill']}'")
                    stags = item.get("skill_tags", [])
                    if not isinstance(stags, list):
                        errors.append(f"{path.name}: character[{ch_idx}] inventory[{i_idx}] skill_tags must be list")
                    else:
                        for st in stags:
                            if st not in VALID_SKILLS:
                                errors.append(f"{path.name}: character[{ch_idx}] inventory[{i_idx}] invalid skill_tag '{st}'")
                    if "qty" in item and (isinstance(item["qty"], bool) or not isinstance(item["qty"], int) or item["qty"] < 1):
                        errors.append(f"{path.name}: character[{ch_idx}] inventory[{i_idx}] invalid qty '{item['qty']}'")

    stats = {
        "file": path.name,
        "scenes": len(scenes),
        "total_chars": total_chars,
        "avg_chars": round(total_chars / len(scenes), 1),
        "avg_non_ending": round(non_ending_chars / max(1, non_ending_count), 1),
        "endings": endings,
        "events": len(data.get("events", [])),
        "checks": checks,
        "push_fails": push_fails,
        "sanity_scenes": sanity_scenes,
        "stage_tokens": stage_tokens,
    }
    return errors, warnings, stats


def strip_for_diff(data: dict) -> tuple[dict, dict[str, str]]:
    cleaned = copy.deepcopy(data)
    for k in WHITELIST_TOP:
        cleaned.pop(k, None)
    texts: dict[str, str] = {}
    for sc in cleaned.get("scenes", []):
        sid = sc.get("id", "")
        texts[sid] = sc.pop("text", "")
        for k in WHITELIST_SCENE:
            sc.pop(k, None)
        for ch in sc.get("choices", []):
            for k in WHITELIST_CHOICE:
                ch.pop(k, None)
            if isinstance(ch.get("check"), dict):
                for k in WHITELIST_CHECK:
                    ch["check"].pop(k, None)
    for ch in cleaned.get("characters", []):
        if isinstance(ch, dict):
            for k in WHITELIST_CHAR:
                ch.pop(k, None)
    return cleaned, texts


def check_diff_head(path: Path, head_data: dict | None) -> list[str]:
    if head_data is None:
        return [f"{path.name}: git show HEAD failed"]
    new_data = load_json(path)
    old_clean, old_texts = strip_for_diff(head_data)
    new_clean, new_texts = strip_for_diff(new_data)

    errors: list[str] = []
    if old_clean != new_clean:
        errors.append(f"{path.name}: structure differs from HEAD outside text and whitelisted fields")
        for sid in old_texts:
            old_sc = next((s for s in old_clean.get("scenes", []) if s.get("id") == sid), None)
            new_sc = next((s for s in new_clean.get("scenes", []) if s.get("id") == sid), None)
            if old_sc != new_sc:
                errors.append(f"  scene '{sid}' structural mismatch")
                break

    for sid, old_t in old_texts.items():
        new_t = new_texts.get(sid, "")
        if old_t not in new_t:
            errors.append(f"{path.name}: scene '{sid}' lost original text substring")
    return errors


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description="Validate Tide Archive cases.")
    parser.add_argument("files", nargs="*", help="Case JSON files (default: cases/*.json)")
    parser.add_argument("--diff-head", action="store_true", help="Verify structural & text preservation vs git HEAD")
    args = parser.parse_args()

    targets = [Path(f) if Path(f).is_absolute() else (ROOT / f) for f in args.files]
    if not targets:
        targets = sorted((ROOT / "cases").glob("*.json"))

    all_errors: list[str] = []
    all_warnings: list[str] = []
    for p in targets:
        head_data = _git_head_data(p)
        errs, warns, stats = validate_case(p, head_data)
        all_errors.extend(errs)
        all_warnings.extend(warns)
        if args.diff_head:
            all_errors.extend(check_diff_head(p, head_data))
        if stats:
            print(
                f"{stats['file']}: scenes={stats['scenes']} chars={stats['total_chars']} "
                f"avg={stats['avg_chars']} (non-end={stats['avg_non_ending']}) "
                f"endings={stats['endings']} events={stats['events']} "
                f"checks={stats['checks']} push_fail={stats['push_fails']} san={stats['sanity_scenes']} "
                f"stage={stats['stage_tokens']}"
            )

    if all_warnings:
        print("\nWARNINGS:", file=sys.stderr)
        for w in all_warnings:
            print(f"  - {w}", file=sys.stderr)
    if all_errors:
        print("\nERRORS:", file=sys.stderr)
        for e in all_errors:
            print(f"  - {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
