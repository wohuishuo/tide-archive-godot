class_name Bestiary
extends RefCounted
## CoC 7e Lovecraftian Mythos Bestiary catalog (18 iconic entities).
## Portrait IDs align with art/mon_*.jpg assets generated for v5.0.

const MONSTERS := {
	"deep_one": {
		"id": "deep_one",
		"name": "深潜者",
		"hp": 14,
		"mp": 10,
		"armor": 1,
		"brawl": 45,
		"dodge": 25,
		"damage": "1d6+2",
		"san_loss": [1, 6],
		"san_loss_expr": "0/1d6",
		"weakness": ["fire", "elder_sign"],
		"resist_mundane": false,
		"abilities": ["两栖突袭：水域环境中闪避与潜行占据优势", "潮汐利爪：近战附带撕裂流血威胁"],
		"lore": "栖息于深海暗礁与古老海湾的鱼蛙形两栖眷族，膜状利爪与苍白鼓胀的复眼在雾夜中泛着腥绿微光，侍奉大衮与海德拉。",
		"portrait": "mon_deep_one",
		"category": "深海眷族",
		"threat": "中",
	},
	"deep_one_priest": {
		"id": "deep_one_priest",
		"name": "深潜者祭司",
		"hp": 18,
		"mp": 18,
		"armor": 2,
		"brawl": 50,
		"dodge": 30,
		"damage": "1d8+2",
		"san_loss": [1, 8],
		"san_loss_expr": "1/1d8",
		"weakness": ["fire", "elder_sign", "magic"],
		"resist_mundane": false,
		"abilities": ["深海咒咏：可施放潮涌压迫与心智震慑", "黄金祭冠：对常规精神干扰具备抗性"],
		"lore": "披挂海藻蚀金法袍的高阶深潜者司祭，额顶扭曲的珊瑚金冠刻满非人星象，能以沉闷嘶吼唤起暗潮与畸变仪式。",
		"portrait": "mon_deep_one_priest",
		"category": "深海眷族",
		"threat": "高",
	},
	"ghoul": {
		"id": "ghoul",
		"name": "食尸鬼",
		"hp": 13,
		"mp": 10,
		"armor": 0,
		"brawl": 50,
		"dodge": 40,
		"damage": "1d6+1",
		"san_loss": [1, 6],
		"san_loss_expr": "0/1d6",
		"weakness": ["fire", "sunlight"],
		"resist_mundane": false,
		"abilities": ["墓穴韧躯：对枪械穿刺具备部分适应性", "利爪啃咬：命中后常试图锁喉撕扯"],
		"lore": "潜行于百年墓窖与废弃地下管网的犬首类人食腐异种，皮肤如潮湿橡胶般灰白，常成群低语着被遗忘的墓志铭。",
		"portrait": "mon_ghoul",
		"category": "地底异种",
		"threat": "中",
	},
	"byakhee": {
		"id": "byakhee",
		"name": "拜亚基",
		"hp": 17,
		"mp": 12,
		"armor": 2,
		"brawl": 55,
		"dodge": 35,
		"damage": "1d8+2",
		"san_loss": [1, 6],
		"san_loss_expr": "1/1d6",
		"weakness": ["magic", "fire"],
		"resist_mundane": false,
		"abilities": ["星际俯冲：自高空急速攫取目标", "吸血噬咬：贴身咬合后持续抽离生命力"],
		"lore": "侍奉黄衣之王的星际飞兽，身躯兼具蝙蝠革翼、秃鹫钩爪与甲虫几丁质，仅靠奇异器官便可横渡冰冷真空。",
		"portrait": "mon_byakhee",
		"category": "星际眷族",
		"threat": "高",
	},
	"migo": {
		"id": "migo",
		"name": "米-戈",
		"hp": 15,
		"mp": 14,
		"armor": 1,
		"brawl": 45,
		"dodge": 35,
		"damage": "1d6+2",
		"san_loss": [1, 6],
		"san_loss_expr": "0/1d6",
		"weakness": ["fire", "magic"],
		"resist_mundane": false,
		"abilities": ["以太膜翼：擅长夜空滑翔与静默潜入", "奇异电枪：常携冷雾喷射器或活体摘脑装置"],
		"lore": "来自冥王星犹格斯的粉红真菌甲壳生物，头部是不断变色的椭球肉瘤，以嗡鸣谐波交谈，在孤峰密室中进行诡异外科实验。",
		"portrait": "mon_migo",
		"category": "星际异种",
		"threat": "高",
	},
	"shoggoth": {
		"id": "shoggoth",
		"name": "修格斯",
		"hp": 45,
		"mp": 15,
		"armor": 4,
		"brawl": 70,
		"dodge": 15,
		"damage": "3d6",
		"san_loss": [2, 12],
		"san_loss_expr": "1d6/1d20",
		"weakness": ["fire", "magic", "elder_sign"],
		"resist_mundane": true,
		"abilities": ["原生质再生：常规枪械仅能造成一半伤害，且每回合缓慢愈合", "千眼伪足：碾压狭窄通道内的一切生灵"],
		"lore": "古老者造出的失控原生质巨兽，如沸腾的虹彩黑沥青滚涌向前，体表瞬息鼓起无数绿金眼球与口器，回荡着“泰克利-利”的凄厉长鸣。",
		"portrait": "mon_shoggoth",
		"category": "神话灾厄",
		"threat": "灾厄",
	},
	"colour_out_of_space": {
		"id": "colour_out_of_space",
		"name": "星之彩",
		"hp": 26,
		"mp": 24,
		"armor": 0,
		"brawl": 60,
		"dodge": 50,
		"damage": "2d6",
		"san_loss": [2, 10],
		"san_loss_expr": "1/1d10",
		"weakness": ["magic", "elder_sign"],
		"resist_mundane": true,
		"abilities": ["虚无辐射体：物理攻击几乎无效，须靠法术与封印克制", "生机枯竭：令触及的生物与草木迅速灰败脆化"],
		"lore": "随陨石坠落的无法命名之色彩，既非光波也非实体，宛如活体幽雾渗入水井与血脉，悄然吸干周遭一切生机的色彩与理智。",
		"portrait": "mon_colour",
		"category": "星外异象",
		"threat": "极高",
	},
	"hound_of_tindalos": {
		"id": "hound_of_tindalos",
		"name": "廷达罗斯猎犬",
		"hp": 22,
		"mp": 20,
		"armor": 2,
		"brawl": 65,
		"dodge": 45,
		"damage": "2d6+1",
		"san_loss": [2, 10],
		"san_loss_expr": "1d3/1d20",
		"weakness": ["magic", "elder_sign"],
		"resist_mundane": true,
		"abilities": ["锐角跃迁：从小于一百二十度的尖锐墙角蓝烟中现身突袭", "时空免疫：普通武器难以重创其维度躯壳"],
		"lore": "栖身于时间曲线之外的瘦长猎手，全身滴落散发臭气的蓝紫色脓液，凡是窥探禁忌时空者皆会被它沿着尖角死死追猎。",
		"portrait": "mon_hound",
		"category": "次元猎手",
		"threat": "极高",
	},
	"nightgaunt": {
		"id": "nightgaunt",
		"name": "暗夜魇",
		"hp": 13,
		"mp": 10,
		"armor": 1,
		"brawl": 45,
		"dodge": 40,
		"damage": "1d6",
		"san_loss": [1, 6],
		"san_loss_expr": "0/1d6",
		"weakness": ["sunlight", "magic"],
		"resist_mundane": false,
		"abilities": ["无声抓取：双爪擒拿目标并试图拖向深渊高空", "挠痒麻痹：令人在惊悸中失去平衡"],
		"lore": "通体漆黑光滑、无面无声的角翼影兽，如湿冷黑油凝成的瘦削人形，盘旋于梦境险峰与阴暗钟楼穹顶之间。",
		"portrait": "mon_nightgaunt",
		"category": "幻梦眷族",
		"threat": "中",
	},
	"serpent_person": {
		"id": "serpent_person",
		"name": "蛇人",
		"hp": 14,
		"mp": 16,
		"armor": 1,
		"brawl": 45,
		"dodge": 35,
		"damage": "1d6+1",
		"san_loss": [1, 6],
		"san_loss_expr": "0/1d6",
		"weakness": ["fire", "illusion"],
		"resist_mundane": false,
		"abilities": ["幻形伪装：精通以秘术化作常人潜伏社会高层", "剧毒獠牙：近战啃咬附带神经毒素"],
		"lore": "自史前瓦鲁西亚纪元存续至今的冷血爬虫智族，竖瞳冰冷，擅长炼金、幻术与漫长而精密的地下阴谋。",
		"portrait": "mon_serpent",
		"category": "史前异族",
		"threat": "中",
	},
	"formless_spawn": {
		"id": "formless_spawn",
		"name": "无形之子",
		"hp": 28,
		"mp": 14,
		"armor": 2,
		"brawl": 60,
		"dodge": 30,
		"damage": "2d6+1",
		"san_loss": [2, 10],
		"san_loss_expr": "1/1d10",
		"weakness": ["fire", "magic"],
		"resist_mundane": true,
		"abilities": ["液态黑潮：免疫普通物理钝击与穿刺", "变形鞭击：可化作利爪、巨口或绞杀触手"],
		"lore": "撒托古亚神殿的忠实守卫，由漆黑油亮的弹性暗质构成，既能如烟渗过门缝，也能瞬间膨大吞噬整座祭坛。",
		"portrait": "mon_shoggoth",
		"category": "神话眷族",
		"threat": "极高",
	},
	"star_spawn": {
		"id": "star_spawn",
		"name": "星之眷族",
		"hp": 52,
		"mp": 26,
		"armor": 6,
		"brawl": 75,
		"dodge": 25,
		"damage": "3d6+4",
		"san_loss": [3, 15],
		"san_loss_expr": "1d6/1d20",
		"weakness": ["elder_sign", "magic"],
		"resist_mundane": true,
		"abilities": ["心灵低语：令目击者陷入强烈幻听与失智", "旧日巨躯：常规轻武器仅造成微弱损伤"],
		"lore": "随拉莱耶一同沉眠的章鱼首翼龙形巨人，形貌酷似其伟主克苏鲁的微缩倒影，苏醒时的潮声足以震裂理智。",
		"portrait": "mon_deep_one_priest",
		"category": "旧日眷族",
		"threat": "灾厄",
	},
	"chthonian": {
		"id": "chthonian",
		"name": "钻地魔虫",
		"hp": 36,
		"mp": 18,
		"armor": 5,
		"brawl": 60,
		"dodge": 15,
		"damage": "2d8+2",
		"san_loss": [2, 10],
		"san_loss_expr": "1d3/1d20",
		"weakness": ["water", "magic"],
		"resist_mundane": true,
		"abilities": ["地底震颤：引发局部坍塌与高频心灵尖啸", "畏水特性：大量清水或强效秘术可灼伤其厚甲"],
		"lore": "蛰伏地壳深处的巨型触须软体魔虫，体长数十尺，移动时伴随着低沉的吟唱与令人牙酸的岩层碎裂声。",
		"portrait": "mon_shoggoth",
		"category": "地底灾厄",
		"threat": "极高",
	},
	"elder_thing": {
		"id": "elder_thing",
		"name": "古老者",
		"hp": 22,
		"mp": 16,
		"armor": 4,
		"brawl": 55,
		"dodge": 25,
		"damage": "1d10+2",
		"san_loss": [1, 6],
		"san_loss_expr": "0/1d6",
		"weakness": ["fire", "magic"],
		"resist_mundane": false,
		"abilities": ["五辐射触腕：兼具精密器械操作与强劲近战缠绕", "冰原韧皮：革质桶状躯干可抵御寻常刀枪"],
		"lore": "曾在远古南极建立辉煌石城的五辐射桶状智慧生命，顶生海星状眼柄与羽状膜翼，如今仅余极少数从冻土苏醒。",
		"portrait": "mon_migo",
		"category": "史前异族",
		"threat": "高",
	},
	"fire_vampire": {
		"id": "fire_vampire",
		"name": "炎之精",
		"hp": 14,
		"mp": 18,
		"armor": 0,
		"brawl": 60,
		"dodge": 50,
		"damage": "2d6",
		"san_loss": [1, 6],
		"san_loss_expr": "0/1d6",
		"weakness": ["water", "magic"],
		"resist_mundane": true,
		"abilities": ["活体星火：物理刀枪无法伤其分毫，惧怕大量冷水与法术", "灼魂吸魔：扑咬同时点燃衣物并汲取魔力"],
		"lore": "侍奉克图格亚的跳跃赤金火点，宛如拥有恶意意志的彗星余烬，自夜空坠落时会将建筑与生灵焚成焦灰。",
		"portrait": "mon_colour",
		"category": "星外元素",
		"threat": "高",
	},
	"hunting_horror": {
		"id": "hunting_horror",
		"name": "恐怖猎手",
		"hp": 28,
		"mp": 18,
		"armor": 3,
		"brawl": 65,
		"dodge": 35,
		"damage": "2d8",
		"san_loss": [2, 10],
		"san_loss_expr": "0/1d10",
		"weakness": ["sunlight", "magic", "elder_sign"],
		"resist_mundane": true,
		"abilities": ["夜翼绞杀：漆黑蛇躯与破损巨翼在暗夜中疾驰捕猎", "惧怕烈光：强烈日光与光箭法术可迫使其退散"],
		"lore": "奈亚拉托提普驱使的暗夜飞蛇，形体在巨蟒与蝙蝠间扭曲变幻，声音如刮擦石板的尖啸，只在无月之夜现身追猎。",
		"portrait": "mon_byakhee",
		"category": "外神仆役",
		"threat": "极高",
	},
	"dark_young": {
		"id": "dark_young",
		"name": "黑山羊幼崽",
		"hp": 36,
		"mp": 20,
		"armor": 4,
		"brawl": 68,
		"dodge": 20,
		"damage": "2d8+3",
		"san_loss": [2, 12],
		"san_loss_expr": "1d3/1d10",
		"weakness": ["fire", "magic", "elder_sign"],
		"resist_mundane": true,
		"abilities": ["四触横扫：粗壮漆黑触须与偶蹄巨足同时碾压目标", "林木韧躯：对枪弹穿刺具备高额抗性，畏惧烈火与秘术"],
		"lore": "孕育千万子孙的森之黑山羊莎布·尼古拉丝之子嗣，宛如扭曲渗液的漆黑古树，树冠般的触须间张开滴落绿涎的巨口。",
		"portrait": "mon_dark_young",
		"category": "外神眷族",
		"threat": "灾厄",
	},
	"king_in_yellow": {
		"id": "king_in_yellow",
		"name": "黄衣使徒",
		"hp": 32,
		"mp": 30,
		"armor": 3,
		"brawl": 60,
		"dodge": 40,
		"damage": "2d6+2",
		"san_loss": [3, 12],
		"san_loss_expr": "1d4/1d20",
		"weakness": ["elder_sign", "magic", "psychic"],
		"resist_mundane": true,
		"abilities": ["苍白面具：直视其无面兜帽将引发剧烈理智侵蚀", "卡尔克萨低语：扭曲现实幻象并操控意志薄弱者"],
		"lore": "披覆褪色赭黄破败长袍的无面使者，衣褶间仿佛垂落着毕宿五与卡尔克萨双日下的雾霭，令凡人坠入不可逆的戏剧狂想。",
		"portrait": "mon_king_in_yellow",
		"category": "神话化身",
		"threat": "灾厄",
	},
}


static func has_monster(id: String) -> bool:
	return MONSTERS.has(id.strip_edges())


static func get_monster(id: String) -> Dictionary:
	var key := id.strip_edges()
	if not MONSTERS.has(key):
		return {}
	return (MONSTERS[key] as Dictionary).duplicate(true)


static func all_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for key: Variant in MONSTERS.keys():
		ids.append(str(key))
	return ids


static func list_monsters() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key: Variant in MONSTERS.keys():
		result.append((MONSTERS[key] as Dictionary).duplicate(true))
	return result


static func get_intent_profile(enemy_def: Dictionary) -> Array[Dictionary]:
	var mid := str(enemy_def.get("monster_id", enemy_def.get("id", ""))).strip_edges()
	var dmg := str(enemy_def.get("damage", "1d6"))
	match mid:
		"deep_one", "deep_one_priest":
			return [
				{"id": "claw_swipe", "label": "潮汐撕裂爪", "detail": "贴身快速劈砍，常规近战压迫。", "damage_hint": dmg, "san_threat": 0, "counter_hint": "建议反击或拉开距离", "severity": "normal", "is_heavy": false},
				{"id": "toxic_flurry", "label": "蓄力：深海毒爪连击", "detail": "鼓胀鳃裂蓄势扑击，附带高额撕裂伤害。", "damage_hint": "%s+2" % dmg, "san_threat": 0, "counter_hint": "建议闪避或旧印/法术打断", "severity": "heavy", "is_heavy": true},
				{"id": "abyss_chant", "label": "深海咒咏", "detail": "非人低频共振穿透耳膜，动摇理智。", "damage_hint": dmg, "san_threat": 2, "counter_hint": "建议掩体或法术压制打断", "severity": "san", "is_heavy": true},
			]
		"shoggoth", "formless_spawn", "dark_young":
			return [
				{"id": "pseudopod_slam", "label": "伪足重扫", "detail": "沉重肢体横扫狭小通道。", "damage_hint": dmg, "san_threat": 0, "counter_hint": "建议掩体防御或火焰灼烧", "severity": "normal", "is_heavy": false},
				{"id": "engulf_crush", "label": "蓄力：千眼绞杀压碾", "detail": "躯体骤然膨胀，即将碾压整片落脚点。", "damage_hint": "%s+2" % dmg, "san_threat": 2, "counter_hint": "强烈建议闪避或火焰/旧印打断", "severity": "heavy", "is_heavy": true},
				{"id": "tekeli_shriek", "label": "凄厉嘶鸣", "detail": "扭曲口器齐声震颤，直击精神防线。", "damage_hint": dmg, "san_threat": 3, "counter_hint": "建议旧印眩晕打断", "severity": "san", "is_heavy": true},
			]
		"king_in_yellow", "star_spawn", "colour_out_of_space", "hound_of_tindalos":
			return [
				{"id": "eldritch_touch", "label": "异界侵蚀", "detail": "非欧几里得力场擦过护甲边缘。", "damage_hint": dmg, "san_threat": 1, "counter_hint": "建议秘术护盾或旧印反制", "severity": "normal", "is_heavy": false},
				{"id": "mind_shriek", "label": "蓄力：精神尖啸", "detail": "凝视瞬间引发剧烈认知撕裂（SAN 威胁）。", "damage_hint": "%s+2" % dmg, "san_threat": 4, "counter_hint": "务必闪避或旧印/法术打断", "severity": "san", "is_heavy": true},
				{"id": "dimension_rend", "label": "蓄力：裂隙重击", "detail": "畸变轨迹即将撕开防御空隙。", "damage_hint": "%s+2" % dmg, "san_threat": 1, "counter_hint": "建议掩体防御获取惩罚骰", "severity": "heavy", "is_heavy": true},
			]
		_:
			return [
				{"id": "strike", "label": "猛扑袭扰", "detail": "寻常近战扑击，试探防线破绽。", "damage_hint": dmg, "san_threat": 0, "counter_hint": "可正面交锋或拉距离射击", "severity": "normal", "is_heavy": false},
				{"id": "heavy_lunge", "label": "蓄力：凶狠重击", "detail": "重心后沉蓄势，下击伤害显著提高。", "damage_hint": "%s+2" % dmg, "san_threat": 0, "counter_hint": "建议闪避、掩体或法术打断", "severity": "heavy", "is_heavy": true},
				{"id": "dread_howl", "label": "惊悸低吼", "detail": "嘶哑嚎叫令神经紧绷，伴随理智压力。", "damage_hint": dmg, "san_threat": 2, "counter_hint": "建议秘术眩晕打断", "severity": "san", "is_heavy": true},
			]


static func codex_list(career: Object = null) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m: Dictionary in list_monsters():
		var mid := str(m.get("id", ""))
		var unlocked := false
		var seen_count := 0
		var defeated_count := 0
		if career != null and career.has_method("monster_codex_entry"):
			var c_entry: Dictionary = career.call("monster_codex_entry", mid)
			unlocked = bool(c_entry.get("unlocked", false))
			seen_count = int(c_entry.get("seen_count", 0))
			defeated_count = int(c_entry.get("defeated_count", 0))
		var intents := get_intent_profile(m)
		m["unlocked"] = unlocked
		m["seen_count"] = seen_count
		m["defeated_count"] = defeated_count
		m["intent_preview"] = str(intents[1].get("label", "")) if intents.size() > 1 else ""
		result.append(m)
	return result
