class_name ItemFXRegistry
extends RefCounted
## Unified per-item animation, VFX, SFX, aura, and character-appearance registry
## covering all 104 weapons + 52 armors + 32 specialized tools + 12 spells (200/200).
## Every sfx_id / secondary_sfx_id / equip_sfx_id is a valid key in AudioDirector.SFX_LIBRARY.
## Every icon_name matches an existing SVG under res://art/icons/<icon_name>.svg.

const Catalog = preload("res://scripts/item_catalog.gd")
const Spells = preload("res://scripts/spell_catalog.gd")

const VALID_VFX_KINDS: PackedStringArray = [
	"gun",
	"shotgun",
	"slash",
	"blunt",
	"explosive",
	"spell",
	"sacred",
	"heal",
	"light",
	"tool_scan",
	"tool_radio",
	"tool_lock",
	"armor_block",
	"bribe",
]

const VALID_AURA_TAGS: PackedStringArray = [
	"",
	"light",
	"occult",
	"armored",
	"armed",
	"wealthy",
]

# Signature accent colors (dark-gothic editorial palette)
const COL_GUN := Color("#c83e4d")         # crimson brass firearm flash
const COL_SHOTGUN := Color("#e05a3a")     # hot orange-crimson blast
const COL_RIFLE := Color("#d94b43")       # piercing crimson streak
const COL_SLASH := Color("#d63a4f")       # crimson-silver blade trail
const COL_BLUNT := Color("#b8955a")       # antique brass heavy impact
const COL_EXPLOSIVE := Color("#f07c2e")   # incendiary amber explosion
const COL_LIGHT := Color("#e8b95c")       # warm lantern / flare amber
const COL_MEDICAL := Color("#58b88a")     # restorative emerald
const COL_SCAN := Color("#6fc4d8")        # icy-cyan forensic / sensor
const COL_RADIO := Color("#7ea6d8")       # cold steel-blue signal wave
const COL_LOCK := Color("#c4a872")        # brushed brass pick / tool
const COL_ARMOR := Color("#9fb0c4")       # cold steel guard shimmer
const COL_OCCULT := Color("#9c6ade")      # eldritch violet
const COL_SACRED := Color("#e6c46e")      # antique gold Elder Sign
const COL_BRIBE := Color("#d9b45a")       # gold coin glint

# Bespoke per-item overrides for signature weapons, armors, and tools
const ITEM_OVERRIDES := {
	# --- Signature Weapons ---
	"燃烧的火把": {
		"vfx_kind": "light", "sfx_id": "lantern_click", "secondary_sfx_id": "heavy_blunt",
		"equip_sfx_id": "lantern_click", "accent_color": COL_LIGHT,
		"shake": 0.30, "hit_stop": 0.025, "light_boost": 0.78, "aura_tag": "light", "icon_name": "clue",
	},
	"信号枪(信号弹枪)": {
		"vfx_kind": "light", "sfx_id": "gun_revolver", "secondary_sfx_id": "shell_casing",
		"equip_sfx_id": "revolver_cock", "accent_color": Color("#ff6b4a"),
		"shake": 0.55, "hit_stop": 0.035, "light_boost": 0.95, "aura_tag": "light", "icon_name": "evac",
	},
	"火焰喷射器": {
		"vfx_kind": "explosive", "sfx_id": "gun_shotgun", "secondary_sfx_id": "spell_chant_surge",
		"equip_sfx_id": "lantern_click", "accent_color": Color("#ff6a2b"),
		"shake": 0.78, "hit_stop": 0.050, "light_boost": 0.92, "aura_tag": "light", "icon_name": "monster",
	},
	"电锯": {
		"vfx_kind": "slash", "sfx_id": "blade_slash", "secondary_sfx_id": "hit_flesh",
		"equip_sfx_id": "blade_draw", "accent_color": Color("#e03c4e"),
		"shake": 0.80, "hit_stop": 0.060, "light_boost": 0.0, "aura_tag": "armed", "icon_name": "monster",
	},
	"220v通电导线": {
		"vfx_kind": "tool_scan", "sfx_id": "fumble_shatter", "secondary_sfx_id": "hit_flesh",
		"equip_sfx_id": "lantern_click", "accent_color": Color("#7cd8f5"),
		"shake": 0.55, "hit_stop": 0.040, "light_boost": 0.35, "aura_tag": "armed", "icon_name": "spell",
	},
	"电棍、电击枪(接触)": {
		"vfx_kind": "tool_scan", "sfx_id": "psych_ping", "secondary_sfx_id": "hit_flesh",
		"equip_sfx_id": "lantern_click", "accent_color": Color("#7cd8f5"),
		"shake": 0.35, "hit_stop": 0.025, "light_boost": 0.18, "aura_tag": "armed", "icon_name": "gear",
	},
	"电击枪(远程)": {
		"vfx_kind": "tool_scan", "sfx_id": "gun_revolver", "secondary_sfx_id": "psych_ping",
		"equip_sfx_id": "revolver_cock", "accent_color": Color("#7cd8f5"),
		"shake": 0.38, "hit_stop": 0.030, "light_boost": 0.20, "aura_tag": "armed", "icon_name": "gear",
	},
	"催泪瓦斯": {
		"vfx_kind": "explosive", "sfx_id": "radio_static", "secondary_sfx_id": "door_creak",
		"equip_sfx_id": "ui_click", "accent_color": Color("#a8c28a"),
		"shake": 0.28, "hit_stop": 0.020, "light_boost": 0.0, "aura_tag": "armed", "icon_name": "gear",
	},
	"IMI 沙漠之鹰": {
		"vfx_kind": "gun", "sfx_id": "gun_revolver", "secondary_sfx_id": "shell_casing",
		"equip_sfx_id": "revolver_cock", "accent_color": Color("#e63946"),
		"shake": 0.72, "hit_stop": 0.055, "light_boost": 0.22, "aura_tag": "armed", "icon_name": "monster",
	},
	".44(11.2mm) 马格南左轮手枪": {
		"vfx_kind": "gun", "sfx_id": "gun_revolver", "secondary_sfx_id": "shell_casing",
		"equip_sfx_id": "revolver_cock", "accent_color": Color("#de434d"),
		"shake": 0.68, "hit_stop": 0.050, "light_boost": 0.18, "aura_tag": "armed", "icon_name": "monster",
	},
	".357 马格南左轮": {
		"vfx_kind": "gun", "sfx_id": "gun_revolver", "secondary_sfx_id": "shell_casing",
		"equip_sfx_id": "revolver_cock", "accent_color": Color("#d6404a"),
		"shake": 0.62, "hit_stop": 0.045, "light_boost": 0.16, "aura_tag": "armed", "icon_name": "monster",
	},
	"巴雷特M82": {
		"vfx_kind": "gun", "sfx_id": "gun_rifle", "secondary_sfx_id": "crit_gong",
		"equip_sfx_id": "revolver_cock", "accent_color": Color("#ff3b47"),
		"shake": 0.95, "hit_stop": 0.075, "light_boost": 0.26, "aura_tag": "armed", "icon_name": "monster",
	},
	"猎象枪(双管)": {
		"vfx_kind": "shotgun", "sfx_id": "gun_shotgun", "secondary_sfx_id": "shell_casing",
		"equip_sfx_id": "revolver_cock", "accent_color": Color("#e85038"),
		"shake": 0.88, "hit_stop": 0.070, "light_boost": 0.24, "aura_tag": "armed", "icon_name": "monster",
	},
	"汤普森冲锋枪": {
		"vfx_kind": "gun", "sfx_id": "gun_rifle", "secondary_sfx_id": "shell_casing",
		"equip_sfx_id": "revolver_cock", "accent_color": COL_GUN,
		"shake": 0.66, "hit_stop": 0.040, "light_boost": 0.18, "aura_tag": "armed", "icon_name": "monster",
	},
	"莫洛托夫燃烧瓶": {
		"vfx_kind": "explosive", "sfx_id": "fumble_shatter", "secondary_sfx_id": "thunder_crack",
		"equip_sfx_id": "lantern_click", "accent_color": Color("#ff7b29"),
		"shake": 0.72, "hit_stop": 0.045, "light_boost": 0.88, "aura_tag": "light", "icon_name": "monster",
	},
	"弓箭": {
		"vfx_kind": "slash", "sfx_id": "blade_slash", "secondary_sfx_id": "hit_flesh",
		"equip_sfx_id": "blade_draw", "accent_color": COL_LOCK,
		"shake": 0.28, "hit_stop": 0.025, "light_boost": 0.0, "aura_tag": "armed", "icon_name": "monster",
	},
	"弩": {
		"vfx_kind": "slash", "sfx_id": "blade_slash", "secondary_sfx_id": "hit_flesh",
		"equip_sfx_id": "revolver_cock", "accent_color": COL_LOCK,
		"shake": 0.36, "hit_stop": 0.030, "light_boost": 0.0, "aura_tag": "armed", "icon_name": "monster",
	},
	"轻型剑（花剑、剑杖）": {
		"vfx_kind": "slash", "sfx_id": "blade_slash", "secondary_sfx_id": "armor_ricochet",
		"equip_sfx_id": "blade_draw", "accent_color": Color("#e0e6f0"),
		"shake": 0.34, "hit_stop": 0.030, "light_boost": 0.0, "aura_tag": "wealthy", "icon_name": "monster",
	},
	# --- Signature Armors ---
	"金质镶钻王冠": {
		"vfx_kind": "sacred", "sfx_id": "coin_bribe", "secondary_sfx_id": "crit_gong",
		"equip_sfx_id": "coin_bribe", "accent_color": COL_BRIBE,
		"shake": 0.12, "hit_stop": 0.020, "light_boost": 0.25, "aura_tag": "wealthy", "icon_name": "bribe",
	},
	"防刺西服": {
		"vfx_kind": "armor_block", "sfx_id": "armor_ricochet", "secondary_sfx_id": "coin_bribe",
		"equip_sfx_id": "armor_ricochet", "accent_color": COL_ARMOR,
		"shake": 0.18, "hit_stop": 0.020, "light_boost": 0.0, "aura_tag": "wealthy", "icon_name": "gear",
	},
	# --- Signature Specialized Tools (all 32 have bespoke/tag-accurate profiles) ---
	"手电筒": {
		"vfx_kind": "light", "sfx_id": "lantern_click", "secondary_sfx_id": "",
		"equip_sfx_id": "lantern_click", "accent_color": COL_LIGHT,
		"shake": 0.0, "hit_stop": 0.0, "light_boost": 0.72, "aura_tag": "light", "icon_name": "clue",
	},
	"强光战术手电": {
		"vfx_kind": "light", "sfx_id": "lantern_click", "secondary_sfx_id": "psych_ping",
		"equip_sfx_id": "lantern_click", "accent_color": Color("#f5d784"),
		"shake": 0.08, "hit_stop": 0.0, "light_boost": 0.92, "aura_tag": "light", "icon_name": "clue",
	},
	"防风煤油提灯": {
		"vfx_kind": "light", "sfx_id": "lantern_click", "secondary_sfx_id": "page_flip",
		"equip_sfx_id": "lantern_click", "accent_color": Color("#e8a448"),
		"shake": 0.0, "hit_stop": 0.0, "light_boost": 0.85, "aura_tag": "light", "icon_name": "clue",
	},
	"高空求救信号弹": {
		"vfx_kind": "light", "sfx_id": "gun_revolver", "secondary_sfx_id": "evac_heli",
		"equip_sfx_id": "lantern_click", "accent_color": Color("#ff5b45"),
		"shake": 0.42, "hit_stop": 0.025, "light_boost": 1.0, "aura_tag": "light", "icon_name": "evac",
	},
	"防毒面具": {
		"vfx_kind": "armor_block", "sfx_id": "armor_ricochet", "secondary_sfx_id": "",
		"equip_sfx_id": "armor_ricochet", "accent_color": COL_ARMOR,
		"shake": 0.0, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "armored", "icon_name": "gear",
	},
	"水肺潜水套件": {
		"vfx_kind": "armor_block", "sfx_id": "door_creak", "secondary_sfx_id": "armor_ricochet",
		"equip_sfx_id": "armor_ricochet", "accent_color": Color("#4ea4b8"),
		"shake": 0.0, "hit_stop": 0.0, "light_boost": 0.12, "aura_tag": "armored", "icon_name": "evac",
	},
	"短波无线电台": {
		"vfx_kind": "tool_radio", "sfx_id": "radio_static", "secondary_sfx_id": "psych_ping",
		"equip_sfx_id": "lantern_click", "accent_color": COL_RADIO,
		"shake": 0.06, "hit_stop": 0.0, "light_boost": 0.10, "aura_tag": "", "icon_name": "evac",
	},
	"加密对讲机": {
		"vfx_kind": "tool_radio", "sfx_id": "radio_static", "secondary_sfx_id": "ui_click",
		"equip_sfx_id": "lantern_click", "accent_color": COL_RADIO,
		"shake": 0.04, "hit_stop": 0.0, "light_boost": 0.05, "aura_tag": "", "icon_name": "evac",
	},
	"全套攀岩装具": {
		"vfx_kind": "tool_lock", "sfx_id": "armor_ricochet", "secondary_sfx_id": "heavy_blunt",
		"equip_sfx_id": "armor_ricochet", "accent_color": COL_LOCK,
		"shake": 0.12, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "armored", "icon_name": "evac",
	},
	"尼龙攀岩绳索": {
		"vfx_kind": "tool_lock", "sfx_id": "door_creak", "secondary_sfx_id": "",
		"equip_sfx_id": "ui_click", "accent_color": COL_LOCK,
		"shake": 0.06, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "", "icon_name": "evac",
	},
	"精密开锁套装": {
		"vfx_kind": "tool_lock", "sfx_id": "door_creak", "secondary_sfx_id": "clue_stamp",
		"equip_sfx_id": "blade_draw", "accent_color": COL_LOCK,
		"shake": 0.08, "hit_stop": 0.015, "light_boost": 0.0, "aura_tag": "", "icon_name": "lock",
	},
	"重型破门撬棍": {
		"vfx_kind": "blunt", "sfx_id": "heavy_blunt", "secondary_sfx_id": "door_creak",
		"equip_sfx_id": "blade_draw", "accent_color": COL_BLUNT,
		"shake": 0.42, "hit_stop": 0.030, "light_boost": 0.0, "aura_tag": "armed", "icon_name": "lock",
	},
	"旧印银质护符": {
		"vfx_kind": "sacred", "sfx_id": "spell_chant_surge", "secondary_sfx_id": "crit_gong",
		"equip_sfx_id": "spell_cast", "accent_color": COL_SACRED,
		"shake": 0.25, "hit_stop": 0.035, "light_boost": 0.48, "aura_tag": "occult", "icon_name": "spell",
	},
	"驱邪圣水与粉笔": {
		"vfx_kind": "sacred", "sfx_id": "spell_cast", "secondary_sfx_id": "whisper_eldritch",
		"equip_sfx_id": "lantern_click", "accent_color": COL_SACRED,
		"shake": 0.16, "hit_stop": 0.020, "light_boost": 0.30, "aura_tag": "occult", "icon_name": "spell",
	},
	"定时引信爆破套件": {
		"vfx_kind": "explosive", "sfx_id": "thunder_crack", "secondary_sfx_id": "fumble_shatter",
		"equip_sfx_id": "clock_warning", "accent_color": COL_EXPLOSIVE,
		"shake": 0.90, "hit_stop": 0.065, "light_boost": 0.85, "aura_tag": "armed", "icon_name": "monster",
	},
	"法医勘验箱": {
		"vfx_kind": "tool_scan", "sfx_id": "psych_insight", "secondary_sfx_id": "clue_stamp",
		"equip_sfx_id": "ui_open", "accent_color": COL_SCAN,
		"shake": 0.06, "hit_stop": 0.0, "light_boost": 0.15, "aura_tag": "", "icon_name": "clue",
	},
	"化学试剂检验盒": {
		"vfx_kind": "tool_scan", "sfx_id": "psych_ping", "secondary_sfx_id": "clue_stamp",
		"equip_sfx_id": "ui_open", "accent_color": Color("#6cd4a8"),
		"shake": 0.05, "hit_stop": 0.0, "light_boost": 0.10, "aura_tag": "", "icon_name": "clue",
	},
	"红外热成像仪": {
		"vfx_kind": "tool_scan", "sfx_id": "psych_insight", "secondary_sfx_id": "radio_static",
		"equip_sfx_id": "lantern_click", "accent_color": Color("#ff7854"),
		"shake": 0.08, "hit_stop": 0.0, "light_boost": 0.45, "aura_tag": "", "icon_name": "monster",
	},
	"电磁异常探测仪": {
		"vfx_kind": "tool_scan", "sfx_id": "whisper_eldritch", "secondary_sfx_id": "radio_static",
		"equip_sfx_id": "psych_ping", "accent_color": Color("#9c82f0"),
		"shake": 0.14, "hit_stop": 0.015, "light_boost": 0.28, "aura_tag": "occult", "icon_name": "psych",
	},
	"暗房广角照相机": {
		"vfx_kind": "light", "sfx_id": "lantern_click", "secondary_sfx_id": "clue_stamp",
		"equip_sfx_id": "ui_click", "accent_color": Color("#e8edf5"),
		"shake": 0.10, "hit_stop": 0.015, "light_boost": 0.60, "aura_tag": "light", "icon_name": "gallery",
	},
	"定向窃听录音机": {
		"vfx_kind": "tool_radio", "sfx_id": "radio_static", "secondary_sfx_id": "psych_insight",
		"equip_sfx_id": "lantern_click", "accent_color": COL_RADIO,
		"shake": 0.04, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "", "icon_name": "backlog",
	},
	"高倍夜视双筒镜": {
		"vfx_kind": "tool_scan", "sfx_id": "psych_insight", "secondary_sfx_id": "lantern_click",
		"equip_sfx_id": "ui_click", "accent_color": Color("#6fd49a"),
		"shake": 0.0, "hit_stop": 0.0, "light_boost": 0.40, "aura_tag": "", "icon_name": "clue",
	},
	"军用指南针与海图": {
		"vfx_kind": "tool_scan", "sfx_id": "page_flip", "secondary_sfx_id": "clue_stamp",
		"equip_sfx_id": "page_flip", "accent_color": COL_LOCK,
		"shake": 0.0, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "", "icon_name": "timeline",
	},
	"化妆易容箱": {
		"vfx_kind": "bribe", "sfx_id": "page_flip", "secondary_sfx_id": "trust_up",
		"equip_sfx_id": "ui_open", "accent_color": Color("#c88ea8"),
		"shake": 0.0, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "wealthy", "icon_name": "person",
	},
	"伪造通行证套件": {
		"vfx_kind": "bribe", "sfx_id": "clue_stamp", "secondary_sfx_id": "coin_bribe",
		"equip_sfx_id": "page_flip", "accent_color": COL_BRIBE,
		"shake": 0.05, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "wealthy", "icon_name": "bribe",
	},
	"便携电工维修箱": {
		"vfx_kind": "tool_lock", "sfx_id": "door_creak", "secondary_sfx_id": "lantern_click",
		"equip_sfx_id": "ui_open", "accent_color": COL_LOCK,
		"shake": 0.08, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "", "icon_name": "gear",
	},
	"古文字考据词典": {
		"vfx_kind": "tool_scan", "sfx_id": "page_flip", "secondary_sfx_id": "whisper_eldritch",
		"equip_sfx_id": "page_flip", "accent_color": COL_OCCULT,
		"shake": 0.04, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "occult", "icon_name": "journal",
	},
	"强效镇静剂针筒": {
		"vfx_kind": "heal", "sfx_id": "heal", "secondary_sfx_id": "heartbeat_thump",
		"equip_sfx_id": "ui_click", "accent_color": Color("#7ac4d8"),
		"shake": 0.06, "hit_stop": 0.015, "light_boost": 0.0, "aura_tag": "", "icon_name": "san",
	},
}

# Bespoke per-spell profiles for all 12 SpellCatalog entries
const SPELL_OVERRIDES := {
	"elder_sign": {
		"vfx_kind": "sacred", "sfx_id": "spell_chant_surge", "secondary_sfx_id": "crit_gong",
		"equip_sfx_id": "spell_cast", "shake": 0.35, "hit_stop": 0.045, "light_boost": 0.72,
		"aura_tag": "occult", "icon_name": "spell",
	},
	"shrivelling": {
		"vfx_kind": "spell", "sfx_id": "spell_chant_surge", "secondary_sfx_id": "hit_flesh",
		"equip_sfx_id": "whisper_eldritch", "shake": 0.62, "hit_stop": 0.050, "light_boost": 0.18,
		"aura_tag": "occult", "icon_name": "spell",
	},
	"banish": {
		"vfx_kind": "sacred", "sfx_id": "spell_chant_surge", "secondary_sfx_id": "thunder_crack",
		"equip_sfx_id": "whisper_eldritch", "shake": 0.78, "hit_stop": 0.065, "light_boost": 0.60,
		"aura_tag": "occult", "icon_name": "spell",
	},
	"radiant_bolt": {
		"vfx_kind": "sacred", "sfx_id": "spell_cast", "secondary_sfx_id": "crit_gong",
		"equip_sfx_id": "lantern_click", "shake": 0.50, "hit_stop": 0.040, "light_boost": 0.85,
		"aura_tag": "light", "icon_name": "spell",
	},
	"mind_shield": {
		"vfx_kind": "armor_block", "sfx_id": "psych_insight", "secondary_sfx_id": "spell_cast",
		"equip_sfx_id": "psych_ping", "shake": 0.14, "hit_stop": 0.020, "light_boost": 0.25,
		"aura_tag": "occult", "icon_name": "san",
	},
	"reveal_illusion": {
		"vfx_kind": "tool_scan", "sfx_id": "psych_insight", "secondary_sfx_id": "whisper_eldritch",
		"equip_sfx_id": "psych_ping", "shake": 0.16, "hit_stop": 0.025, "light_boost": 0.45,
		"aura_tag": "occult", "icon_name": "psych",
	},
	"flesh_ward": {
		"vfx_kind": "armor_block", "sfx_id": "spell_cast", "secondary_sfx_id": "armor_ricochet",
		"equip_sfx_id": "spell_cast", "shake": 0.22, "hit_stop": 0.025, "light_boost": 0.15,
		"aura_tag": "armored", "icon_name": "spell",
	},
	"soul_shock": {
		"vfx_kind": "spell", "sfx_id": "whisper_eldritch", "secondary_sfx_id": "fumble_shatter",
		"equip_sfx_id": "psych_ping", "shake": 0.58, "hit_stop": 0.050, "light_boost": 0.20,
		"aura_tag": "occult", "icon_name": "psych",
	},
	"arcane_purge": {
		"vfx_kind": "sacred", "sfx_id": "spell_chant_surge", "secondary_sfx_id": "fumble_shatter",
		"equip_sfx_id": "spell_cast", "shake": 0.68, "hit_stop": 0.060, "light_boost": 0.78,
		"aura_tag": "occult", "icon_name": "spell",
	},
	"astral_sense": {
		"vfx_kind": "tool_scan", "sfx_id": "whisper_eldritch", "secondary_sfx_id": "psych_insight",
		"equip_sfx_id": "psych_ping", "shake": 0.10, "hit_stop": 0.015, "light_boost": 0.35,
		"aura_tag": "occult", "icon_name": "psych",
	},
	"fire_grip": {
		"vfx_kind": "explosive", "sfx_id": "spell_cast", "secondary_sfx_id": "gun_shotgun",
		"equip_sfx_id": "lantern_click", "shake": 0.60, "hit_stop": 0.045, "light_boost": 0.90,
		"aura_tag": "light", "icon_name": "spell",
	},
	"staunch_rite": {
		"vfx_kind": "heal", "sfx_id": "heal", "secondary_sfx_id": "spell_cast",
		"equip_sfx_id": "spell_cast", "shake": 0.08, "hit_stop": 0.015, "light_boost": 0.25,
		"aura_tag": "occult", "icon_name": "hp",
	},
}

const SCENE_TAG_DEFAULTS := {
	"light": {"vfx_kind": "light", "sfx_id": "lantern_click", "secondary_sfx_id": "", "equip_sfx_id": "lantern_click", "accent_color": COL_LIGHT, "shake": 0.0, "hit_stop": 0.0, "light_boost": 0.75, "aura_tag": "light", "icon_name": "clue"},
	"flare": {"vfx_kind": "light", "sfx_id": "gun_revolver", "secondary_sfx_id": "evac_heli", "equip_sfx_id": "lantern_click", "accent_color": Color("#ff5b45"), "shake": 0.35, "hit_stop": 0.02, "light_boost": 0.95, "aura_tag": "light", "icon_name": "evac"},
	"gas_mask": {"vfx_kind": "armor_block", "sfx_id": "armor_ricochet", "secondary_sfx_id": "", "equip_sfx_id": "armor_ricochet", "accent_color": COL_ARMOR, "shake": 0.0, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "armored", "icon_name": "gear"},
	"diving": {"vfx_kind": "armor_block", "sfx_id": "door_creak", "secondary_sfx_id": "armor_ricochet", "equip_sfx_id": "armor_ricochet", "accent_color": Color("#4ea4b8"), "shake": 0.0, "hit_stop": 0.0, "light_boost": 0.12, "aura_tag": "armored", "icon_name": "evac"},
	"radio": {"vfx_kind": "tool_radio", "sfx_id": "radio_static", "secondary_sfx_id": "psych_ping", "equip_sfx_id": "lantern_click", "accent_color": COL_RADIO, "shake": 0.05, "hit_stop": 0.0, "light_boost": 0.08, "aura_tag": "", "icon_name": "evac"},
	"climbing": {"vfx_kind": "tool_lock", "sfx_id": "armor_ricochet", "secondary_sfx_id": "", "equip_sfx_id": "armor_ricochet", "accent_color": COL_LOCK, "shake": 0.10, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "armored", "icon_name": "evac"},
	"rope": {"vfx_kind": "tool_lock", "sfx_id": "door_creak", "secondary_sfx_id": "", "equip_sfx_id": "ui_click", "accent_color": COL_LOCK, "shake": 0.05, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "", "icon_name": "evac"},
	"lockpick": {"vfx_kind": "tool_lock", "sfx_id": "door_creak", "secondary_sfx_id": "clue_stamp", "equip_sfx_id": "blade_draw", "accent_color": COL_LOCK, "shake": 0.06, "hit_stop": 0.01, "light_boost": 0.0, "aura_tag": "", "icon_name": "lock"},
	"occult_ward": {"vfx_kind": "sacred", "sfx_id": "spell_cast", "secondary_sfx_id": "whisper_eldritch", "equip_sfx_id": "spell_cast", "accent_color": COL_SACRED, "shake": 0.18, "hit_stop": 0.025, "light_boost": 0.38, "aura_tag": "occult", "icon_name": "spell"},
	"forensics": {"vfx_kind": "tool_scan", "sfx_id": "psych_insight", "secondary_sfx_id": "clue_stamp", "equip_sfx_id": "ui_open", "accent_color": COL_SCAN, "shake": 0.05, "hit_stop": 0.0, "light_boost": 0.12, "aura_tag": "", "icon_name": "clue"},
	"explosives": {"vfx_kind": "explosive", "sfx_id": "thunder_crack", "secondary_sfx_id": "fumble_shatter", "equip_sfx_id": "clock_warning", "accent_color": COL_EXPLOSIVE, "shake": 0.85, "hit_stop": 0.06, "light_boost": 0.82, "aura_tag": "armed", "icon_name": "monster"},
	"medical_pro": {"vfx_kind": "heal", "sfx_id": "heal", "secondary_sfx_id": "", "equip_sfx_id": "ui_open", "accent_color": COL_MEDICAL, "shake": 0.0, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "", "icon_name": "hp"},
	"sedative": {"vfx_kind": "heal", "sfx_id": "heal", "secondary_sfx_id": "heartbeat_thump", "equip_sfx_id": "ui_click", "accent_color": Color("#7ac4d8"), "shake": 0.04, "hit_stop": 0.01, "light_boost": 0.0, "aura_tag": "", "icon_name": "san"},
	"navigation": {"vfx_kind": "tool_scan", "sfx_id": "page_flip", "secondary_sfx_id": "clue_stamp", "equip_sfx_id": "page_flip", "accent_color": COL_LOCK, "shake": 0.0, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "", "icon_name": "timeline"},
	"disguise": {"vfx_kind": "bribe", "sfx_id": "page_flip", "secondary_sfx_id": "trust_up", "equip_sfx_id": "ui_open", "accent_color": COL_BRIBE, "shake": 0.0, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "wealthy", "icon_name": "person"},
	"camera": {"vfx_kind": "light", "sfx_id": "lantern_click", "secondary_sfx_id": "clue_stamp", "equip_sfx_id": "ui_click", "accent_color": Color("#e8edf5"), "shake": 0.08, "hit_stop": 0.015, "light_boost": 0.55, "aura_tag": "light", "icon_name": "gallery"},
	"thermal": {"vfx_kind": "tool_scan", "sfx_id": "psych_insight", "secondary_sfx_id": "radio_static", "equip_sfx_id": "lantern_click", "accent_color": Color("#ff7854"), "shake": 0.06, "hit_stop": 0.0, "light_boost": 0.42, "aura_tag": "", "icon_name": "monster"},
	"emf": {"vfx_kind": "tool_scan", "sfx_id": "whisper_eldritch", "secondary_sfx_id": "radio_static", "equip_sfx_id": "psych_ping", "accent_color": Color("#9c82f0"), "shake": 0.12, "hit_stop": 0.015, "light_boost": 0.24, "aura_tag": "occult", "icon_name": "psych"},
	"crowbar": {"vfx_kind": "blunt", "sfx_id": "heavy_blunt", "secondary_sfx_id": "door_creak", "equip_sfx_id": "blade_draw", "accent_color": COL_BLUNT, "shake": 0.40, "hit_stop": 0.025, "light_boost": 0.0, "aura_tag": "armed", "icon_name": "lock"},
	"audio_bug": {"vfx_kind": "tool_radio", "sfx_id": "radio_static", "secondary_sfx_id": "psych_insight", "equip_sfx_id": "lantern_click", "accent_color": COL_RADIO, "shake": 0.04, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "", "icon_name": "backlog"},
	"optics": {"vfx_kind": "tool_scan", "sfx_id": "psych_insight", "secondary_sfx_id": "lantern_click", "equip_sfx_id": "ui_click", "accent_color": Color("#6fd49a"), "shake": 0.0, "hit_stop": 0.0, "light_boost": 0.35, "aura_tag": "", "icon_name": "clue"},
	"repair": {"vfx_kind": "tool_lock", "sfx_id": "door_creak", "secondary_sfx_id": "lantern_click", "equip_sfx_id": "ui_open", "accent_color": COL_LOCK, "shake": 0.08, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "", "icon_name": "gear"},
	"archive": {"vfx_kind": "tool_scan", "sfx_id": "page_flip", "secondary_sfx_id": "clue_stamp", "equip_sfx_id": "page_flip", "accent_color": COL_BRIBE, "shake": 0.0, "hit_stop": 0.0, "light_boost": 0.0, "aura_tag": "", "icon_name": "journal"},
}


static func spell_profile(spell_id: String) -> Dictionary:
	var key := spell_id.strip_edges()
	var spell := Spells.get_spell(key)
	if spell.is_empty():
		return _normalize_profile({
			"id": key,
			"name": key if not key.is_empty() else "秘仪法术",
			"slot": "spell",
			"category": "秘仪",
			"vfx_kind": "spell",
			"sfx_id": "spell_chant_surge",
			"secondary_sfx_id": "spell_cast",
			"equip_sfx_id": "whisper_eldritch",
			"accent_color": COL_OCCULT,
			"shake": 0.42,
			"hit_stop": 0.035,
			"light_boost": 0.30,
			"aura_tag": "occult",
			"icon_name": "spell",
		})
	var base: Dictionary = (SPELL_OVERRIDES.get(key, {}) as Dictionary).duplicate(true)
	var col_hex := str(spell.get("color", "#9c6ade"))
	var target := str(spell.get("target", "combat"))
	base["id"] = key
	base["name"] = str(spell.get("name", key))
	base["slot"] = "spell"
	base["category"] = target
	base["accent_color"] = Color(col_hex) if Color.html_is_valid(col_hex) else COL_OCCULT
	if not base.has("vfx_kind"):
		base["vfx_kind"] = "heal" if int(spell.get("heal", 0)) > 0 else ("armor_block" if target == "ward" else ("tool_scan" if target == "investigate" else "spell"))
	if not base.has("sfx_id"):
		base["sfx_id"] = "spell_chant_surge"
	if not base.has("equip_sfx_id"):
		base["equip_sfx_id"] = "spell_cast"
	if not base.has("icon_name"):
		base["icon_name"] = "spell"
	return _normalize_profile(base)


static func profile_for(item_or_id: Variant) -> Dictionary:
	var item_name := ""
	var meta: Dictionary = {}
	if item_or_id is String:
		var raw := str(item_or_id).strip_edges()
		if Spells.has_spell(raw):
			return spell_profile(raw)
		item_name = raw
		meta = Catalog.lookup(raw)
	elif item_or_id is Dictionary:
		var d: Dictionary = item_or_id
		if d.get("item") is Dictionary and not d.has("name"):
			d = d["item"] as Dictionary
		var spell_id := str(d.get("spell_id", d.get("id", ""))).strip_edges()
		if str(d.get("slot", "")) == "spell" or (not spell_id.is_empty() and Spells.has_spell(spell_id)):
			return spell_profile(spell_id)
		item_name = str(d.get("name", d.get("id", ""))).strip_edges()
		meta = Catalog.lookup(item_name) if not item_name.is_empty() else {}
		for k: Variant in d:
			var ks := str(k)
			if not meta.has(ks) or meta[ks] == null or (meta[ks] is String and str(meta[ks]).is_empty()):
				meta[ks] = d[k]
	else:
		return _default_tool_profile("")

	# 1. Exact bespoke override
	if ITEM_OVERRIDES.has(item_name):
		var ov: Dictionary = (ITEM_OVERRIDES[item_name] as Dictionary).duplicate(true)
		ov["id"] = item_name
		ov["name"] = item_name
		ov["slot"] = str(meta.get("slot", ov.get("slot", "tool")))
		ov["category"] = str(meta.get("category", ""))
		ov["scene_tag"] = str(meta.get("scene_tag", ""))
		return _normalize_profile(ov)

	var slot := str(meta.get("slot", "tool")).to_lower()
	var category := str(meta.get("category", "")).strip_edges()
	var scene_tag := str(meta.get("scene_tag", "")).strip_edges()

	# 2. Scene-tag specific default (handles tools, flares, explosives, lights, torches, etc.)
	if not scene_tag.is_empty() and SCENE_TAG_DEFAULTS.has(scene_tag) and slot != "weapon":
		var td: Dictionary = (SCENE_TAG_DEFAULTS[scene_tag] as Dictionary).duplicate(true)
		td["id"] = item_name
		td["name"] = item_name
		td["slot"] = slot
		td["category"] = category
		td["scene_tag"] = scene_tag
		if slot == "medical":
			td["vfx_kind"] = "heal"
			td["sfx_id"] = "heal"
			td["icon_name"] = "hp"
		elif slot == "armor" and str(td.get("aura_tag", "")).is_empty():
			td["aura_tag"] = "armored"
		return _normalize_profile(td)

	# 3. Deterministic slot + category classification (covers 100% of 104 weapons + 52 armors + 32 tools)
	var prof: Dictionary
	if slot == "weapon":
		prof = _classify_weapon(item_name, category, meta)
	elif slot == "armor":
		prof = _classify_armor(item_name, category, meta)
	elif slot == "medical":
		prof = {
			"vfx_kind": "heal",
			"sfx_id": "heal",
			"secondary_sfx_id": "",
			"equip_sfx_id": "ui_open",
			"accent_color": COL_MEDICAL,
			"shake": 0.0,
			"hit_stop": 0.0,
			"light_boost": 0.0,
			"aura_tag": "",
			"icon_name": "hp",
		}
	else:
		prof = _default_tool_profile(item_name)

	prof["id"] = item_name
	prof["name"] = item_name
	prof["slot"] = slot
	prof["category"] = category
	prof["scene_tag"] = scene_tag
	return _normalize_profile(prof)


static func compute_character_appearance_state(session_or_dict: Variant) -> Dictionary:
	var hp := 10
	var max_hp := 10
	var san := 65
	var max_san := 99
	var mp := 10
	var max_mp := 10
	var cr := 20
	var armor_rating := 0
	var light_boost := 0.0
	var occult_score := 0.0
	var armed := false
	var ward_active := false
	var items: Array = []
	var spell_ids: Array = []

	if session_or_dict is Object and session_or_dict != null:
		var s: Object = session_or_dict
		if "hp" in s:
			hp = int(s.get("hp"))
		if "max_hp" in s:
			max_hp = maxi(1, int(s.get("max_hp")))
		if "sanity" in s:
			san = int(s.get("sanity"))
		if s.has_method("max_sanity"):
			max_san = maxi(1, int(s.call("max_sanity")))
		if "mp" in s:
			mp = int(s.get("mp"))
		if "max_mp" in s:
			max_mp = maxi(1, int(s.get("max_mp")))
		if s.has_method("credit_rating"):
			cr = clampi(int(s.call("credit_rating")), 0, 99)
		if s.has_method("total_guard"):
			armor_rating = maxi(0, int(s.call("total_guard")))
		elif s.has_method("armor_guard"):
			armor_rating = maxi(0, int(s.call("armor_guard")))
		if s.has_method("active_ward_armor") and int(s.call("active_ward_armor")) > 0:
			ward_active = true
			occult_score += 0.45
		if s.has_method("active_weapon"):
			var aw: Variant = s.call("active_weapon")
			if aw is Dictionary and not (aw as Dictionary).is_empty():
				items.append(aw)
		if s.has_method("active_armor"):
			var aa: Variant = s.call("active_armor")
			if aa is Dictionary and not (aa as Dictionary).is_empty():
				items.append(aa)
		if s.has_method("personal_inventory"):
			var pinv: Variant = s.call("personal_inventory")
			if pinv is Array:
				for p_entry: Variant in pinv:
					if p_entry is Dictionary and (p_entry as Dictionary).get("item") is Dictionary:
						items.append((p_entry as Dictionary)["item"])
					else:
						items.append(p_entry)
		if s.has_method("inventory_summary"):
			var cinv: Variant = s.call("inventory_summary")
			if cinv is Array:
				items.append_array(cinv)
		if s.has_method("known_spells"):
			var ks: Variant = s.call("known_spells")
			if ks is Array:
				for sp_entry: Variant in ks:
					if sp_entry is Dictionary:
						spell_ids.append(str((sp_entry as Dictionary).get("id", "")))
					else:
						spell_ids.append(str(sp_entry))
	elif session_or_dict is Dictionary:
		var d: Dictionary = session_or_dict
		hp = int(d.get("hp", 10))
		max_hp = maxi(1, int(d.get("max_hp", maxi(hp, 10))))
		san = int(d.get("sanity", d.get("san", 65)))
		var mythos := 0
		var ext: Variant = d.get("skills_ext", {})
		if ext is Dictionary:
			mythos = int((ext as Dictionary).get("cthulhu_mythos", 0))
			if d.has("credit_rating"):
				cr = int(d.get("credit_rating", 0))
			elif (ext as Dictionary).has("credit_rating"):
				cr = int((ext as Dictionary).get("credit_rating", 0))
		elif d.has("credit_rating"):
			cr = int(d.get("credit_rating", 0))
		if cr == 0 and d.get("cash") is Dictionary:
			var raw_cr := str((d["cash"] as Dictionary).get("credit_rating", "")).strip_edges()
			if raw_cr.is_valid_int():
				cr = raw_cr.to_int()
		cr = clampi(cr, 0, 99)
		max_san = maxi(1, int(d.get("max_san", d.get("max_sanity", maxi(1, 99 - mythos)))))
		mp = int(d.get("mp", 10))
		max_mp = maxi(1, int(d.get("max_mp", maxi(mp, 10))))
		armor_rating = maxi(0, int(d.get("armor_rating", d.get("guard", 0))))
		if d.get("weapon") is Dictionary and not (d["weapon"] as Dictionary).is_empty():
			items.append(d["weapon"])
		if d.get("armor") is Dictionary and not (d["armor"] as Dictionary).is_empty():
			items.append(d["armor"])
		if d.get("inventory") is Array:
			items.append_array(d["inventory"])
		var raw_spells: Variant = d.get("spells", d.get("starting_spells", []))
		if raw_spells is Array:
			for sp_entry: Variant in raw_spells:
				if sp_entry is Dictionary:
					spell_ids.append(str((sp_entry as Dictionary).get("id", "")))
				else:
					spell_ids.append(str(sp_entry))

	var inv_armor_sum := 0
	var tag_set := {}
	for raw_item: Variant in items:
		if raw_item == null:
			continue
		var p := profile_for(raw_item)
		var lb := float(p.get("light_boost", 0.0))
		if lb > light_boost:
			light_boost = lb
		var at := str(p.get("aura_tag", ""))
		if not at.is_empty():
			tag_set[at] = true
		if at == "occult":
			occult_score += 0.35
		if at == "armed" or str(p.get("slot", "")) == "weapon":
			armed = true
			tag_set["armed"] = true
		if raw_item is Dictionary:
			var item_d: Dictionary = raw_item
			if str(item_d.get("slot", "")) == "armor":
				inv_armor_sum = maxi(inv_armor_sum, int(item_d.get("guard", 0)))
				if int(item_d.get("guard", 0)) > 0:
					tag_set["armored"] = true
		elif raw_item is String:
			var lk := Catalog.lookup(str(raw_item))
			if str(lk.get("slot", "")) == "armor":
				inv_armor_sum = maxi(inv_armor_sum, int(lk.get("guard", 0)))
				if int(lk.get("guard", 0)) > 0:
					tag_set["armored"] = true

	if armor_rating <= 0:
		armor_rating = inv_armor_sum
	if armor_rating >= 4:
		tag_set["armored"] = true
	if not spell_ids.is_empty():
		occult_score = maxf(occult_score, 0.35 + minf(0.45, spell_ids.size() * 0.12))
		tag_set["occult"] = true

	var hp_ratio := clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	var san_ratio := clampf(float(san) / float(maxi(1, max_san)), 0.0, 1.0)
	var mp_ratio := clampf(float(mp) / float(maxi(1, max_mp)), 0.0, 1.0)

	# Wound ramp: 0 at full HP, gently rises below 75%, acute below 35%, 1.0 at 0 HP
	var wound_level := 0.0
	if hp_ratio < 0.75:
		wound_level = clampf((0.75 - hp_ratio) / 0.75, 0.0, 1.0)
	if hp_ratio <= 0.35:
		wound_level = maxf(wound_level, lerpf(0.65, 1.0, (0.35 - hp_ratio) / 0.35))

	# Madness ramp: 0 at >= 0.75 SAN, dread ramps below 0.65, acute below 0.35
	var madness_level := 0.0
	if san_ratio < 0.75:
		madness_level = clampf((0.75 - san_ratio) / 0.75, 0.0, 1.0)
	if san_ratio <= 0.35:
		madness_level = maxf(madness_level, lerpf(0.68, 1.0, (0.35 - san_ratio) / 0.35))

	var wealth_tier := 0
	if cr >= 70:
		wealth_tier = 3
		tag_set["wealthy"] = true
	elif cr >= 50:
		wealth_tier = 2
		tag_set["wealthy"] = true
	elif cr >= 10:
		wealth_tier = 1

	var occult_aura := clampf(occult_score, 0.0, 1.0)
	var aura_tags: Array[String] = []
	for key: String in ["light", "occult", "armored", "armed", "wealthy"]:
		if tag_set.has(key):
			aura_tags.append(key)

	# Subtle cohesive UI mood tint (never muddies typography)
	var mood := Color("#e8e4dc") # clean parchment baseline
	if light_boost >= 0.50:
		mood = mood.lerp(Color("#f0d399"), clampf(light_boost * 0.28, 0.0, 0.28))
	if occult_aura >= 0.35:
		mood = mood.lerp(Color("#c4a8e8"), clampf(occult_aura * 0.26, 0.0, 0.26))
	if wealth_tier >= 3:
		mood = mood.lerp(Color("#e8c87a"), 0.16)
	if madness_level > 0.20:
		mood = mood.lerp(Color("#a8649e"), clampf(madness_level * 0.42, 0.0, 0.42))
	if wound_level > 0.25:
		mood = mood.lerp(Color("#d94c5a"), clampf(wound_level * 0.48, 0.0, 0.48))

	return {
		"wound_level": wound_level,
		"madness_level": madness_level,
		"wealth_tier": wealth_tier,
		"light_boost": clampf(light_boost, 0.0, 1.0),
		"occult_aura": occult_aura,
		"armor_rating": armor_rating,
		"hp_ratio": hp_ratio,
		"san_ratio": san_ratio,
		"mp_ratio": mp_ratio,
		"credit_rating": cr,
		"armed": armed,
		"ward_active": ward_active,
		"aura_tags": aura_tags,
		"ui_mood_tint": mood,
	}


static func all_registered_profiles() -> Dictionary:
	## Returns profiles for all 104 weapons + 52 armors + 32 tools + 12 spells (200 entries).
	var out := {}
	for w_name: Variant in Catalog.WEAPONS.keys():
		out["weapon:" + str(w_name)] = profile_for(str(w_name))
	for a_name: Variant in Catalog.ARMOR.keys():
		out["armor:" + str(a_name)] = profile_for(str(a_name))
	for t_name: Variant in Catalog.TOOLS.keys():
		out["tool:" + str(t_name)] = profile_for(str(t_name))
	for s_id: String in Spells.all_ids():
		out["spell:" + s_id] = spell_profile(s_id)
	return out


static func _classify_weapon(item_name: String, category: String, meta: Dictionary) -> Dictionary:
	var dmg := str(meta.get("damage", "1d6"))
	var impale := bool(meta.get("impale", false))
	var lower := item_name.to_lower()

	if category == "爆破":
		return {
			"vfx_kind": "explosive",
			"sfx_id": "thunder_crack",
			"secondary_sfx_id": "fumble_shatter",
			"equip_sfx_id": "clock_warning",
			"accent_color": COL_EXPLOSIVE,
			"shake": 0.85,
			"hit_stop": 0.060,
			"light_boost": 0.72,
			"aura_tag": "armed",
			"icon_name": "monster",
		}
	if category == "霰弹枪":
		return {
			"vfx_kind": "shotgun",
			"sfx_id": "gun_shotgun",
			"secondary_sfx_id": "shell_casing",
			"equip_sfx_id": "revolver_cock",
			"accent_color": COL_SHOTGUN,
			"shake": 0.76,
			"hit_stop": 0.055,
			"light_boost": 0.22,
			"aura_tag": "armed",
			"icon_name": "monster",
		}
	if category == "重武器":
		var heavy_explosive := lower.contains("炮") or lower.contains("榴弹") or lower.contains("迫击")
		return {
			"vfx_kind": "explosive" if heavy_explosive else "gun",
			"sfx_id": "thunder_crack" if heavy_explosive else "gun_rifle",
			"secondary_sfx_id": "fumble_shatter" if heavy_explosive else "shell_casing",
			"equip_sfx_id": "revolver_cock",
			"accent_color": COL_EXPLOSIVE if heavy_explosive else COL_RIFLE,
			"shake": 0.92 if heavy_explosive else 0.78,
			"hit_stop": 0.070 if heavy_explosive else 0.050,
			"light_boost": 0.55 if heavy_explosive else 0.22,
			"aura_tag": "armed",
			"icon_name": "monster",
		}
	if category == "步枪":
		return {
			"vfx_kind": "gun",
			"sfx_id": "gun_rifle",
			"secondary_sfx_id": "shell_casing",
			"equip_sfx_id": "revolver_cock",
			"accent_color": COL_RIFLE,
			"shake": 0.60,
			"hit_stop": 0.045,
			"light_boost": 0.16,
			"aura_tag": "armed",
			"icon_name": "monster",
		}
	if category == "冲锋枪":
		return {
			"vfx_kind": "gun",
			"sfx_id": "gun_rifle",
			"secondary_sfx_id": "shell_casing",
			"equip_sfx_id": "revolver_cock",
			"accent_color": COL_GUN,
			"shake": 0.56,
			"hit_stop": 0.035,
			"light_boost": 0.14,
			"aura_tag": "armed",
			"icon_name": "monster",
		}
	if category == "手枪":
		return {
			"vfx_kind": "gun",
			"sfx_id": "gun_revolver",
			"secondary_sfx_id": "shell_casing",
			"equip_sfx_id": "revolver_cock",
			"accent_color": COL_GUN,
			"shake": 0.48,
			"hit_stop": 0.040,
			"light_boost": 0.14,
			"aura_tag": "armed",
			"icon_name": "monster",
		}
	if category == "投掷":
		var is_blade := impale or lower.contains("镖") or lower.contains("矛") or lower.contains("手里剑")
		return {
			"vfx_kind": "slash" if is_blade else "blunt",
			"sfx_id": "blade_slash" if is_blade else "heavy_blunt",
			"secondary_sfx_id": "hit_flesh",
			"equip_sfx_id": "blade_draw" if is_blade else "ui_click",
			"accent_color": COL_SLASH if is_blade else COL_BLUNT,
			"shake": 0.30,
			"hit_stop": 0.025,
			"light_boost": 0.0,
			"aura_tag": "armed",
			"icon_name": "monster",
		}
	# 近战 (melee blades vs blunt clubs/whips/knuckles)
	var is_sharp := impale or lower.contains("刀") or lower.contains("剑") or lower.contains("斧") or lower.contains("矛") or lower.contains("匕") or lower.contains("锯") or lower.contains("镰")
	if is_sharp:
		var heavy := dmg.contains("d8") or lower.contains("大") or lower.contains("斧")
		return {
			"vfx_kind": "slash",
			"sfx_id": "blade_slash",
			"secondary_sfx_id": "hit_flesh",
			"equip_sfx_id": "blade_draw",
			"accent_color": COL_SLASH,
			"shake": 0.50 if heavy else 0.36,
			"hit_stop": 0.045 if heavy else 0.030,
			"light_boost": 0.0,
			"aura_tag": "armed",
			"icon_name": "monster",
		}
	return {
		"vfx_kind": "blunt",
		"sfx_id": "heavy_blunt",
		"secondary_sfx_id": "hit_flesh",
		"equip_sfx_id": "ui_click",
		"accent_color": COL_BLUNT,
		"shake": 0.42 if dmg.contains("d8") else 0.30,
		"hit_stop": 0.035 if dmg.contains("d8") else 0.025,
		"light_boost": 0.0,
		"aura_tag": "armed",
		"icon_name": "monster",
	}


static func _classify_armor(_item_name: String, category: String, meta: Dictionary) -> Dictionary:
	var guard := int(meta.get("guard", 1))
	var aura := "wealthy" if category == "古董护甲" and int(meta.get("cost", 0)) >= 300 else "armored"
	var heavy := guard >= 8 or category == "盾牌"
	return {
		"vfx_kind": "armor_block",
		"sfx_id": "armor_ricochet",
		"secondary_sfx_id": "heavy_blunt" if heavy else "",
		"equip_sfx_id": "armor_ricochet",
		"accent_color": Color("#d8c084") if aura == "wealthy" else COL_ARMOR,
		"shake": 0.20 if heavy else 0.10,
		"hit_stop": 0.025 if heavy else 0.015,
		"light_boost": 0.0,
		"aura_tag": aura,
		"icon_name": "gear",
	}


static func _default_tool_profile(item_name: String) -> Dictionary:
	var lower := item_name.to_lower()
	if lower.contains("灯") or lower.contains("电筒") or lower.contains("火把") or lower.contains("信号弹"):
		return SCENE_TAG_DEFAULTS["light"].duplicate(true)
	if lower.contains("护符") or lower.contains("圣水") or lower.contains("十字") or lower.contains("符"):
		return SCENE_TAG_DEFAULTS["occult_ward"].duplicate(true)
	if lower.contains("电台") or lower.contains("对讲") or lower.contains("录音"):
		return SCENE_TAG_DEFAULTS["radio"].duplicate(true)
	if lower.contains("开锁") or lower.contains("撬锁") or lower.contains("钥匙"):
		return SCENE_TAG_DEFAULTS["lockpick"].duplicate(true)
	return {
		"vfx_kind": "tool_scan",
		"sfx_id": "page_flip",
		"secondary_sfx_id": "clue_stamp",
		"equip_sfx_id": "ui_click",
		"accent_color": COL_SCAN,
		"shake": 0.0,
		"hit_stop": 0.0,
		"light_boost": 0.0,
		"aura_tag": "",
		"icon_name": "gear",
	}


static func _normalize_profile(raw: Dictionary) -> Dictionary:
	var p := raw.duplicate(true)
	var vfx := str(p.get("vfx_kind", "tool_scan"))
	if not VALID_VFX_KINDS.has(vfx):
		vfx = "tool_scan"
	var aura := str(p.get("aura_tag", ""))
	if not VALID_AURA_TAGS.has(aura):
		aura = ""
	var col: Variant = p.get("accent_color", COL_SCAN)
	var accent: Color = col if col is Color else (Color(str(col)) if Color.html_is_valid(str(col)) else COL_SCAN)
	p["vfx_kind"] = vfx
	p["sfx_id"] = str(p.get("sfx_id", "ui_click"))
	p["secondary_sfx_id"] = str(p.get("secondary_sfx_id", ""))
	p["equip_sfx_id"] = str(p.get("equip_sfx_id", "ui_click"))
	p["accent_color"] = accent
	p["shake"] = clampf(float(p.get("shake", 0.0)), 0.0, 1.0)
	p["hit_stop"] = clampf(float(p.get("hit_stop", 0.0)), 0.0, 0.08)
	p["light_boost"] = clampf(float(p.get("light_boost", 0.0)), 0.0, 1.0)
	p["aura_tag"] = aura
	p["icon_name"] = str(p.get("icon_name", "gear"))
	return p
