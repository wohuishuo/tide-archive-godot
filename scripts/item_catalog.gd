class_name ItemCatalog
extends RefCounted
## CoC 7e weapon, armor, and specialized investigation tool catalog with pricing, tiers, and purchasing power.

const TIER_ORDER := {
	"basic": 0,
	"restricted": 1,
	"black_market": 2,
}

const TIER_LABELS := {
	"basic": "常规",
	"restricted": "管制",
	"black_market": "黑市",
}

const SLOT_ORDER := {
	"weapon": 0,
	"armor": 1,
	"tool": 2,
	"medical": 3,
}

const WEAPONS := {
	"弓箭": {"slot": "weapon", "skill": "firearms", "damage": "1d6", "impale": false, "db": true, "cost": 35, "tier": "basic", "category": "投掷"},
	"黄铜指虎": {"slot": "weapon", "skill": "brawl", "damage": "1d3+1", "impale": false, "db": true, "cost": 12, "tier": "basic", "category": "近战"},
	"长鞭": {"slot": "weapon", "skill": "brawl", "damage": "1d3", "impale": false, "db": true, "cost": 18, "tier": "basic", "category": "近战"},
	"燃烧的火把": {"slot": "weapon", "skill": "brawl", "damage": "1d6", "impale": false, "db": false, "cost": 5, "tier": "basic", "category": "近战", "scene_tag": "light"},
	"电锯": {"slot": "weapon", "skill": "brawl", "damage": "2d8", "impale": true, "db": false, "cost": 180, "tier": "restricted", "category": "近战"},
	"包皮金属棍(甩棍、大头棍、护身棒)": {"slot": "weapon", "skill": "brawl", "damage": "1d8", "impale": false, "db": true, "cost": 22, "tier": "basic", "category": "近战"},
	"大型棍状物(棒球棍、板球棒、拨火棍等)": {"slot": "weapon", "skill": "brawl", "damage": "1d8", "impale": false, "db": true, "cost": 15, "tier": "basic", "category": "近战"},
	"小型棍状物(警棍等)": {"slot": "weapon", "skill": "brawl", "damage": "1d6", "impale": false, "db": true, "cost": 18, "tier": "basic", "category": "近战"},
	"弩": {"slot": "weapon", "skill": "firearms", "damage": "1d8+2", "impale": true, "db": false, "cost": 110, "tier": "restricted", "category": "投掷"},
	"绞具": {"slot": "weapon", "skill": "brawl", "damage": "1d6", "impale": true, "db": true, "cost": 20, "tier": "restricted", "category": "近战"},
	"手斧/镰刀": {"slot": "weapon", "skill": "brawl", "damage": "1d6+1", "impale": true, "db": true, "cost": 20, "tier": "basic", "category": "近战"},
	"大型刀具(甘蔗刀等)": {"slot": "weapon", "skill": "brawl", "damage": "1d8", "impale": true, "db": true, "cost": 28, "tier": "basic", "category": "近战"},
	"中型刀具(切肉菜刀等)": {"slot": "weapon", "skill": "brawl", "damage": "1d4+2", "impale": true, "db": true, "cost": 16, "tier": "basic", "category": "近战"},
	"小型刀具(弹簧折叠刀等)": {"slot": "weapon", "skill": "brawl", "damage": "1d4", "impale": true, "db": true, "cost": 12, "tier": "basic", "category": "近战"},
	"220v通电导线": {"slot": "weapon", "skill": "brawl", "damage": "2d8", "impale": false, "db": false, "cost": 30, "tier": "restricted", "category": "近战"},
	"催泪瓦斯": {"slot": "weapon", "skill": "brawl", "damage": "1d2", "impale": false, "db": false, "cost": 28, "tier": "basic", "category": "近战"},
	"双节棍": {"slot": "weapon", "skill": "brawl", "damage": "1d8", "impale": false, "db": true, "cost": 24, "tier": "basic", "category": "近战"},
	"投石": {"slot": "weapon", "skill": "throw", "damage": "1d4", "impale": false, "db": true, "cost": 2, "tier": "basic", "category": "投掷"},
	"手里剑": {"slot": "weapon", "skill": "throw", "damage": "1d3", "impale": true, "db": true, "cost": 18, "tier": "restricted", "category": "投掷"},
	"矛、骑士长枪": {"slot": "weapon", "skill": "brawl", "damage": "1d8+1", "impale": true, "db": false, "cost": 75, "tier": "restricted", "category": "近战"},
	"投矛": {"slot": "weapon", "skill": "throw", "damage": "1d8", "impale": true, "db": true, "cost": 32, "tier": "basic", "category": "投掷"},
	"大型剑（马刀）": {"slot": "weapon", "skill": "brawl", "damage": "1d8+1", "impale": true, "db": true, "cost": 95, "tier": "restricted", "category": "近战"},
	"中型剑（佩剑、重剑）": {"slot": "weapon", "skill": "brawl", "damage": "1d6+1", "impale": true, "db": true, "cost": 80, "tier": "restricted", "category": "近战"},
	"轻型剑（花剑、剑杖）": {"slot": "weapon", "skill": "brawl", "damage": "1d6", "impale": true, "db": true, "cost": 65, "tier": "basic", "category": "近战"},
	"电棍、电击枪(接触)": {"slot": "weapon", "skill": "brawl", "damage": "1d3", "impale": false, "db": false, "cost": 48, "tier": "basic", "category": "近战"},
	"电击枪(远程)": {"slot": "weapon", "skill": "firearms", "damage": "1d3", "impale": false, "db": false, "cost": 120, "tier": "restricted", "category": "手枪"},
	"战斗回力镖": {"slot": "weapon", "skill": "throw", "damage": "1d8", "impale": false, "db": true, "cost": 30, "tier": "basic", "category": "投掷"},
	"伐木斧": {"slot": "weapon", "skill": "brawl", "damage": "1d8+2", "impale": true, "db": true, "cost": 32, "tier": "basic", "category": "近战"},
	"遂发枪": {"slot": "weapon", "skill": "firearms", "damage": "1d6+1", "impale": true, "db": false, "cost": 60, "tier": "basic", "category": "手枪"},
	".22(5.6mm)小型自动手枪": {"slot": "weapon", "skill": "firearms", "damage": "1d6", "impale": true, "db": false, "cost": 55, "tier": "basic", "category": "手枪"},
	".25(6.35mm)短口手枪(单管)": {"slot": "weapon", "skill": "firearms", "damage": "1d6", "impale": true, "db": false, "cost": 45, "tier": "basic", "category": "手枪"},
	".32(7.65mm)左轮手枪": {"slot": "weapon", "skill": "firearms", "damage": "1d8", "impale": true, "db": false, "cost": 65, "tier": "basic", "category": "手枪"},
	".32(7.65mm)自动手枪": {"slot": "weapon", "skill": "firearms", "damage": "1d8", "impale": true, "db": false, "cost": 75, "tier": "basic", "category": "手枪"},
	".357 马格南左轮": {"slot": "weapon", "skill": "firearms", "damage": "1d8+2", "impale": true, "db": false, "cost": 165, "tier": "restricted", "category": "手枪"},
	".38(9mm)左轮手枪": {"slot": "weapon", "skill": "firearms", "damage": "1d10", "impale": true, "db": false, "cost": 85, "tier": "basic", "category": "手枪"},
	".38(9mm)自动手枪": {"slot": "weapon", "skill": "firearms", "damage": "1d10", "impale": true, "db": false, "cost": 95, "tier": "basic", "category": "手枪"},
	"贝瑞塔 M9": {"slot": "weapon", "skill": "firearms", "damage": "1d10", "impale": true, "db": false, "cost": 150, "tier": "restricted", "category": "手枪"},
	"9mm 格洛克 17": {"slot": "weapon", "skill": "firearms", "damage": "1d10", "impale": true, "db": false, "cost": 160, "tier": "restricted", "category": "手枪"},
	"9mm 鲁格 P08": {"slot": "weapon", "skill": "firearms", "damage": "1d10", "impale": true, "db": false, "cost": 175, "tier": "restricted", "category": "手枪"},
	".41(10.4mm) 左轮手枪": {"slot": "weapon", "skill": "firearms", "damage": "1d10", "impale": true, "db": false, "cost": 115, "tier": "restricted", "category": "手枪"},
	".44(11.2mm) 马格南左轮手枪": {"slot": "weapon", "skill": "firearms", "damage": "1d10+4", "impale": true, "db": false, "cost": 220, "tier": "restricted", "category": "手枪"},
	".45(11.43mm) 左轮手枪": {"slot": "weapon", "skill": "firearms", "damage": "1d10+2", "impale": true, "db": false, "cost": 135, "tier": "restricted", "category": "手枪"},
	".45(11.43mm) 自动手枪": {"slot": "weapon", "skill": "firearms", "damage": "1d10+2", "impale": true, "db": false, "cost": 145, "tier": "restricted", "category": "手枪"},
	"IMI 沙漠之鹰": {"slot": "weapon", "skill": "firearms", "damage": "1d10+6", "impale": true, "db": false, "cost": 360, "tier": "black_market", "category": "手枪"},
	".58 (14.7mm)1855 年式春田步枪": {"slot": "weapon", "skill": "firearms", "damage": "1d10+4", "impale": true, "db": false, "cost": 90, "tier": "basic", "category": "步枪"},
	".22 (5.6mm)栓式枪机步枪": {"slot": "weapon", "skill": "firearms", "damage": "1d6+1", "impale": true, "db": false, "cost": 70, "tier": "basic", "category": "步枪"},
	".30 (7.62mm)杠杆式枪机步枪": {"slot": "weapon", "skill": "firearms", "damage": "2d6", "impale": true, "db": false, "cost": 110, "tier": "basic", "category": "步枪"},
	".45 马提尼·亨利步枪": {"slot": "weapon", "skill": "firearms", "damage": "1d8+6", "impale": true, "db": false, "cost": 140, "tier": "restricted", "category": "步枪"},
	"莫兰上校的气动步枪": {"slot": "weapon", "skill": "firearms", "damage": "2d6+1", "impale": true, "db": false, "cost": 260, "tier": "black_market", "category": "步枪"},
	"加兰德M1、M2步枪": {"slot": "weapon", "skill": "firearms", "damage": "2d6+4", "impale": true, "db": false, "cost": 240, "tier": "restricted", "category": "步枪"},
	"SKS 半自动步枪(56 半)": {"slot": "weapon", "skill": "firearms", "damage": "2d6+1", "impale": true, "db": false, "cost": 210, "tier": "restricted", "category": "步枪"},
	".303 (7.7mm) 李·恩菲尔德": {"slot": "weapon", "skill": "firearms", "damage": "2d6+4", "impale": true, "db": false, "cost": 195, "tier": "restricted", "category": "步枪"},
	".30——06 (7.62mm) 栓式枪机步枪": {"slot": "weapon", "skill": "firearms", "damage": "2d6+4", "impale": true, "db": false, "cost": 185, "tier": "restricted", "category": "步枪"},
	".30——06 (7.62mm) 半自动步枪": {"slot": "weapon", "skill": "firearms", "damage": "2d6+4", "impale": true, "db": false, "cost": 230, "tier": "restricted", "category": "步枪"},
	".444 (11.28mm) 马林步枪": {"slot": "weapon", "skill": "firearms", "damage": "2d8+4", "impale": true, "db": false, "cost": 280, "tier": "restricted", "category": "步枪"},
	"猎象枪(双管)": {"slot": "weapon", "skill": "firearms", "damage": "3d6+4", "impale": true, "db": false, "cost": 480, "tier": "restricted", "category": "步枪"},
	"20 号霰弹枪(双管)": {"slot": "weapon", "skill": "firearms", "damage": "2d6", "impale": false, "db": false, "cost": 95, "tier": "basic", "category": "霰弹枪"},
	"16 号霰弹枪(双管)": {"slot": "weapon", "skill": "firearms", "damage": "2d6+2", "impale": false, "db": false, "cost": 115, "tier": "basic", "category": "霰弹枪"},
	"12 号霰弹枪(双管)": {"slot": "weapon", "skill": "firearms", "damage": "4d6", "impale": false, "db": false, "cost": 140, "tier": "basic", "category": "霰弹枪"},
	"12 号霰弹枪(泵动)": {"slot": "weapon", "skill": "firearms", "damage": "4d6", "impale": false, "db": false, "cost": 165, "tier": "basic", "category": "霰弹枪"},
	"12 号霰弹枪(半自动)": {"slot": "weapon", "skill": "firearms", "damage": "4d6", "impale": false, "db": false, "cost": 220, "tier": "restricted", "category": "霰弹枪"},
	"12 号霰弹枪(双管,锯短)": {"slot": "weapon", "skill": "firearms", "damage": "4d6", "impale": false, "db": false, "cost": 160, "tier": "black_market", "category": "霰弹枪"},
	"10 号霰弹枪(双管)": {"slot": "weapon", "skill": "firearms", "damage": "4d6+2", "impale": false, "db": false, "cost": 240, "tier": "restricted", "category": "霰弹枪"},
	"12 号贝里尼 M3(折叠式枪托)": {"slot": "weapon", "skill": "firearms", "damage": "4d6", "impale": false, "db": false, "cost": 310, "tier": "restricted", "category": "霰弹枪"},
	"12 号 SPAS (折叠式枪托)": {"slot": "weapon", "skill": "firearms", "damage": "4d6", "impale": false, "db": false, "cost": 340, "tier": "black_market", "category": "霰弹枪"},
	"AK-47 或 AKM": {"slot": "weapon", "skill": "firearms", "damage": "2d6+1", "impale": true, "db": false, "cost": 380, "tier": "black_market", "category": "步枪"},
	"AK-74": {"slot": "weapon", "skill": "firearms", "damage": "2d6+1", "impale": true, "db": false, "cost": 420, "tier": "black_market", "category": "步枪"},
	"巴雷特M82": {"slot": "weapon", "skill": "firearms", "damage": "2d10+10", "impale": true, "db": false, "cost": 1600, "tier": "black_market", "category": "重武器"},
	"FN FAL": {"slot": "weapon", "skill": "firearms", "damage": "2d6+4", "impale": true, "db": false, "cost": 440, "tier": "black_market", "category": "步枪"},
	"加利尔突击步枪": {"slot": "weapon", "skill": "firearms", "damage": "2d6", "impale": true, "db": false, "cost": 430, "tier": "black_market", "category": "步枪"},
	"M16A2": {"slot": "weapon", "skill": "firearms", "damage": "2d6", "impale": true, "db": false, "cost": 460, "tier": "black_market", "category": "步枪"},
	"M4": {"slot": "weapon", "skill": "firearms", "damage": "2d6", "impale": true, "db": false, "cost": 480, "tier": "black_market", "category": "步枪"},
	"斯泰尔 AUG": {"slot": "weapon", "skill": "firearms", "damage": "2d6", "impale": true, "db": false, "cost": 520, "tier": "black_market", "category": "步枪"},
	"贝雷塔 M70/90": {"slot": "weapon", "skill": "firearms", "damage": "2d6", "impale": true, "db": false, "cost": 450, "tier": "black_market", "category": "步枪"},
	"MP18I/MP28II": {"slot": "weapon", "skill": "firearms", "damage": "1d10", "impale": true, "db": false, "cost": 320, "tier": "restricted", "category": "冲锋枪"},
	"MP5": {"slot": "weapon", "skill": "firearms", "damage": "1d10", "impale": true, "db": false, "cost": 440, "tier": "restricted", "category": "冲锋枪"},
	"MAC-11": {"slot": "weapon", "skill": "firearms", "damage": "1d10", "impale": true, "db": false, "cost": 340, "tier": "black_market", "category": "冲锋枪"},
	"蝎式冲锋枪": {"slot": "weapon", "skill": "firearms", "damage": "1d8", "impale": true, "db": false, "cost": 310, "tier": "black_market", "category": "冲锋枪"},
	"汤普森冲锋枪": {"slot": "weapon", "skill": "firearms", "damage": "1d10+2", "impale": true, "db": false, "cost": 390, "tier": "restricted", "category": "冲锋枪"},
	"乌兹微型冲锋枪": {"slot": "weapon", "skill": "firearms", "damage": "1d10", "impale": true, "db": false, "cost": 370, "tier": "black_market", "category": "冲锋枪"},
	"1882 年式加特林": {"slot": "weapon", "skill": "firearms", "damage": "2d6+4", "impale": true, "db": false, "cost": 1400, "tier": "black_market", "category": "重武器"},
	"M1918 式勃朗宁自动步枪": {"slot": "weapon", "skill": "firearms", "damage": "2d6+4", "impale": true, "db": false, "cost": 720, "tier": "black_market", "category": "重武器"},
	"勃朗宁 M1917A1(7.62mm)": {"slot": "weapon", "skill": "firearms", "damage": "2d6+4", "impale": true, "db": false, "cost": 980, "tier": "black_market", "category": "重武器"},
	"布伦轻机枪": {"slot": "weapon", "skill": "firearms", "damage": "2d6+4", "impale": true, "db": false, "cost": 820, "tier": "black_market", "category": "重武器"},
	"路易斯Ⅰ型机枪": {"slot": "weapon", "skill": "firearms", "damage": "2d6+4", "impale": true, "db": false, "cost": 780, "tier": "black_market", "category": "重武器"},
	"GE M134 式 7.62mm 速射机枪": {"slot": "weapon", "skill": "firearms", "damage": "2d6+4", "impale": true, "db": false, "cost": 2800, "tier": "black_market", "category": "重武器"},
	"FN 米尼米(5.56mm)，弹夹/弹带": {"slot": "weapon", "skill": "firearms", "damage": "2d6", "impale": true, "db": false, "cost": 1150, "tier": "black_market", "category": "重武器"},
	"维克斯.303 机枪": {"slot": "weapon", "skill": "firearms", "damage": "2d6+4", "impale": true, "db": false, "cost": 950, "tier": "black_market", "category": "重武器"},
	"莫洛托夫燃烧瓶": {"slot": "weapon", "skill": "throw", "damage": "2d6", "impale": true, "db": false, "cost": 15, "tier": "black_market", "category": "爆破", "scene_tag": "explosives"},
	"信号枪(信号弹枪)": {"slot": "weapon", "skill": "firearms", "damage": "1d10+2", "impale": true, "db": false, "cost": 45, "tier": "basic", "category": "手枪", "scene_tag": "flare"},
	"M79 40mm 榴弹发射器": {"slot": "weapon", "skill": "firearms", "damage": "3d10", "impale": true, "db": false, "cost": 780, "tier": "black_market", "category": "重武器"},
	"炸药棒": {"slot": "weapon", "skill": "throw", "damage": "4d10", "impale": true, "db": false, "cost": 120, "tier": "black_market", "category": "爆破", "scene_tag": "explosives"},
	"雷管": {"slot": "weapon", "skill": "throw", "damage": "2d10", "impale": true, "db": false, "cost": 65, "tier": "black_market", "category": "爆破", "scene_tag": "explosives"},
	"爆破筒": {"slot": "weapon", "skill": "throw", "damage": "1d10", "impale": true, "db": false, "cost": 95, "tier": "black_market", "category": "爆破", "scene_tag": "explosives"},
	"塑胶炸弹(C4) 100克": {"slot": "weapon", "skill": "throw", "damage": "6d10", "impale": true, "db": false, "cost": 360, "tier": "black_market", "category": "爆破", "scene_tag": "explosives"},
	"手榴弹": {"slot": "weapon", "skill": "throw", "damage": "4d10", "impale": true, "db": false, "cost": 160, "tier": "black_market", "category": "爆破", "scene_tag": "explosives"},
	"81mm迫击炮": {"slot": "weapon", "skill": "firearms", "damage": "6d10", "impale": true, "db": false, "cost": 2200, "tier": "black_market", "category": "重武器"},
	"75mm野战火炮": {"slot": "weapon", "skill": "firearms", "damage": "10d10", "impale": true, "db": false, "cost": 4800, "tier": "black_market", "category": "重武器"},
	"120mm坦克炮(稳定)": {"slot": "weapon", "skill": "firearms", "damage": "10d10", "impale": true, "db": false, "cost": 8500, "tier": "black_market", "category": "重武器"},
	"5英寸舰载炮(稳定)": {"slot": "weapon", "skill": "firearms", "damage": "15d10", "impale": true, "db": false, "cost": 12000, "tier": "black_market", "category": "重武器"},
	"反步兵地雷": {"slot": "weapon", "skill": "throw", "damage": "4d10", "impale": true, "db": false, "cost": 240, "tier": "black_market", "category": "爆破", "scene_tag": "explosives"},
	"阔剑地雷": {"slot": "weapon", "skill": "throw", "damage": "6d6", "impale": true, "db": false, "cost": 290, "tier": "black_market", "category": "爆破", "scene_tag": "explosives"},
	"火焰喷射器": {"slot": "weapon", "skill": "firearms", "damage": "2d6", "impale": true, "db": false, "cost": 880, "tier": "black_market", "category": "重武器"},
	"M72 式单发轻型反坦克炮": {"slot": "weapon", "skill": "firearms", "damage": "8d10", "impale": true, "db": false, "cost": 1450, "tier": "black_market", "category": "重武器"},
}

const ARMOR := {
	"厚重皮夹克": {"slot": "armor", "guard": 1, "cost": 35, "tier": "basic", "category": "常服防护"},
	"一战标准钢盔": {"slot": "armor", "guard": 2, "cost": 45, "tier": "restricted", "category": "头盔面具"},
	"现代美军头盔": {"slot": "armor", "guard": 5, "cost": 160, "tier": "restricted", "category": "头盔面具"},
	"重型凯芙拉防弹背心": {"slot": "armor", "guard": 8, "cost": 420, "tier": "black_market", "category": "战术护甲"},
	"生化网状装甲": {"slot": "armor", "guard": 8, "cost": 580, "tier": "black_market", "category": "战术护甲"},
	"厚皮毡帽": {"slot": "armor", "guard": 1, "cost": 14, "tier": "basic", "category": "头盔面具"},
	"铁面具": {"slot": "armor", "guard": 1, "cost": 28, "tier": "basic", "category": "头盔面具"},
	"击剑面具": {"slot": "armor", "guard": 1, "cost": 32, "tier": "basic", "category": "头盔面具"},
	"冰球面罩": {"slot": "armor", "guard": 3, "cost": 55, "tier": "basic", "category": "头盔面具"},
	"工业防护眼镜": {"slot": "armor", "guard": 10, "cost": 40, "tier": "basic", "category": "头盔面具"},
	"电焊面罩": {"slot": "armor", "guard": 2, "cost": 30, "tier": "basic", "category": "头盔面具"},
	"工地安全帽": {"slot": "armor", "guard": 1, "cost": 16, "tier": "basic", "category": "头盔面具"},
	"全防护摩托车帽": {"slot": "armor", "guard": 2, "cost": 58, "tier": "basic", "category": "头盔面具"},
	"维京头盔": {"slot": "armor", "guard": 3, "cost": 120, "tier": "restricted", "category": "古董护甲"},
	"古罗马头盔": {"slot": "armor", "guard": 3, "cost": 135, "tier": "restricted", "category": "古董护甲"},
	"藤条盔": {"slot": "armor", "guard": 2, "cost": 45, "tier": "basic", "category": "古董护甲"},
	"中世纪全防护头盔": {"slot": "armor", "guard": 4, "cost": 190, "tier": "restricted", "category": "古董护甲"},
	"文艺复兴头盔": {"slot": "armor", "guard": 4, "cost": 210, "tier": "restricted", "category": "古董护甲"},
	"金质镶钻王冠": {"slot": "armor", "guard": 1, "cost": 2400, "tier": "black_market", "category": "古董护甲"},
	"击剑纤维服": {"slot": "armor", "guard": 2, "cost": 70, "tier": "basic", "category": "常服防护"},
	"对练棉甲": {"slot": "armor", "guard": 2, "cost": 65, "tier": "basic", "category": "常服防护"},
	"关节护具": {"slot": "armor", "guard": 2, "cost": 42, "tier": "basic", "category": "手足护具"},
	"护胸板": {"slot": "armor", "guard": 3, "cost": 110, "tier": "restricted", "category": "战术护甲"},
	"锁子甲": {"slot": "armor", "guard": 4, "cost": 240, "tier": "restricted", "category": "古董护甲"},
	"扎甲": {"slot": "armor", "guard": 4, "cost": 220, "tier": "restricted", "category": "古董护甲"},
	"鳞甲": {"slot": "armor", "guard": 4, "cost": 250, "tier": "restricted", "category": "古董护甲"},
	"米兰盔甲": {"slot": "armor", "guard": 5, "cost": 480, "tier": "black_market", "category": "古董护甲"},
	"藤甲": {"slot": "armor", "guard": 4, "cost": 140, "tier": "restricted", "category": "古董护甲"},
	"板甲": {"slot": "armor", "guard": 5, "cost": 450, "tier": "black_market", "category": "古董护甲"},
	"胴丸": {"slot": "armor", "guard": 4, "cost": 320, "tier": "restricted", "category": "古董护甲"},
	"纸甲": {"slot": "armor", "guard": 3, "cost": 95, "tier": "basic", "category": "古董护甲"},
	"防刺服": {"slot": "armor", "guard": 4, "cost": 140, "tier": "restricted", "category": "战术护甲"},
	"常规防弹衣": {"slot": "armor", "guard": 6, "cost": 260, "tier": "restricted", "category": "战术护甲"},
	"防刺西服": {"slot": "armor", "guard": 5, "cost": 320, "tier": "restricted", "category": "常服防护"},
	"军用防暴服": {"slot": "armor", "guard": 12, "cost": 780, "tier": "black_market", "category": "战术护甲"},
	"工作手套": {"slot": "armor", "guard": 1, "cost": 10, "tier": "basic", "category": "手足护具"},
	"防刺手套": {"slot": "armor", "guard": 2, "cost": 32, "tier": "basic", "category": "手足护具"},
	"冰球手套": {"slot": "armor", "guard": 1, "cost": 24, "tier": "basic", "category": "手足护具"},
	"军用特种手套": {"slot": "armor", "guard": 1, "cost": 36, "tier": "basic", "category": "手足护具"},
	"电焊手套": {"slot": "armor", "guard": 2, "cost": 22, "tier": "basic", "category": "手足护具"},
	"铁手甲": {"slot": "armor", "guard": 2, "cost": 65, "tier": "restricted", "category": "古董护甲"},
	"雨靴": {"slot": "armor", "guard": 1, "cost": 16, "tier": "basic", "category": "手足护具"},
	"铁靴": {"slot": "armor", "guard": 2, "cost": 75, "tier": "restricted", "category": "古董护甲"},
	"工业防护靴": {"slot": "armor", "guard": 2, "cost": 38, "tier": "basic", "category": "手足护具"},
	"PC防暴盾": {"slot": "armor", "guard": 9, "cost": 260, "tier": "restricted", "category": "盾牌"},
	"金属镇暴盾": {"slot": "armor", "guard": 25, "cost": 540, "tier": "black_market", "category": "盾牌"},
	"防弹钢盾": {"slot": "armor", "guard": 30, "cost": 760, "tier": "black_market", "category": "盾牌"},
	"格斗盾": {"slot": "armor", "guard": 15, "cost": 340, "tier": "restricted", "category": "盾牌"},
	"圆木盾": {"slot": "armor", "guard": 10, "cost": 85, "tier": "basic", "category": "盾牌"},
	"筝形盾": {"slot": "armor", "guard": 15, "cost": 180, "tier": "restricted", "category": "盾牌"},
	"圆铁盾": {"slot": "armor", "guard": 20, "cost": 240, "tier": "restricted", "category": "盾牌"},
	"剑格、护手": {"slot": "armor", "guard": 20, "cost": 140, "tier": "restricted", "category": "盾牌"},
}

const TOOLS := {
	"手电筒": {
		"slot": "tool", "scene_tag": "light", "category": "照明探测", "cost": 8, "tier": "basic",
		"skill_tags": ["spot_hidden"], "minutes_saved": 5,
		"purpose": "驱散黑暗密室与地下通道，缩短现场搜查耗时。",
		"description": "耐用电池手电，驱散黑暗密室与地下通道，缩短现场搜查耗时。",
	},
	"强光战术手电": {
		"slot": "tool", "scene_tag": "light", "category": "照明探测", "cost": 22, "tier": "basic",
		"skill_tags": ["spot_hidden"], "minutes_saved": 8,
		"purpose": "穿透浓雾与深井黑暗，远距照亮畸变潜伏目标。",
		"description": "高流明金属外壳强光手电，可穿透浓雾与深井黑暗。",
	},
	"防风煤油提灯": {
		"slot": "tool", "scene_tag": "light", "category": "照明探测", "cost": 14, "tier": "basic",
		"skill_tags": ["spot_hidden", "navigate"], "minutes_saved": 6,
		"purpose": "风暴海岸与断电古宅中的持续光源，无惧海风熄灭。",
		"description": "黄铜防风煤油提灯，在风暴海岸与断电古宅中稳定照明。",
	},
	"防毒面具": {
		"slot": "tool", "scene_tag": "gas_mask", "category": "特种防护", "cost": 45, "tier": "restricted",
		"skill_tags": ["spot_hidden", "stealth"], "minutes_saved": 5, "guard": 1,
		"purpose": "隔绝孢子毒雾、腐臭沼气与化学烟尘，安全进入毒气区域。",
		"description": "滤毒罐式全罩面具，隔绝孢子毒雾、腐臭沼气与刺激性烟尘。",
	},
	"水肺潜水套件": {
		"slot": "tool", "scene_tag": "diving", "category": "特种防护", "cost": 240, "tier": "restricted",
		"skill_tags": ["swim"], "minutes_saved": 10,
		"purpose": "支持深海暗礁、水下沉窟与淹没秘道长时间潜行勘探。",
		"description": "气瓶、潜镜与防寒湿衣套装，支持深海暗礁与淹没秘道勘探。",
	},
	"短波无线电台": {
		"slot": "tool", "scene_tag": "radio", "category": "通讯导航", "cost": 120, "tier": "restricted",
		"skill_tags": ["listen", "navigate"], "minutes_saved": 8,
		"purpose": "在孤岛或山区呼叫直升机撤离、截获加密潮汐频道。",
		"description": "军用便携短波电台，可呼叫外援撤离或监听远海加密讯号。",
	},
	"加密对讲机": {
		"slot": "tool", "scene_tag": "radio", "category": "通讯导航", "cost": 65, "tier": "basic",
		"skill_tags": ["listen"], "minutes_saved": 5,
		"purpose": "维持小队近距静默联络与接应信号同步。",
		"description": "双频暗号对讲机，适合雾夜港口与院区内的静默协调。",
	},
	"全套攀岩装具": {
		"slot": "tool", "scene_tag": "climbing", "category": "潜行破障", "cost": 55, "tier": "basic",
		"skill_tags": ["climb", "jump"], "minutes_saved": 10,
		"purpose": "岩钉、安全带与滑轮组合，用于峭壁逃生与钟楼高空垂降。",
		"description": "岩钉、安全带与抓结滑轮套件，安全通过悬崖与高塔外墙。",
	},
	"尼龙攀岩绳索": {
		"slot": "tool", "scene_tag": "rope", "category": "潜行破障", "cost": 18, "tier": "basic",
		"skill_tags": ["climb"], "minutes_saved": 5,
		"purpose": "垂降竖井、捆绑俘虏或搭建应急滑索。",
		"description": "三十米高承重编织绳索，用于垂降竖井与险地牵引。",
	},
	"精密开锁套装": {
		"slot": "tool", "scene_tag": "lockpick", "category": "潜行破障", "cost": 42, "tier": "restricted",
		"skill_tags": ["locksmith"], "minutes_saved": 10,
		"purpose": "无声开启档案室铁锁、保险箱与禁闭病房门锁。",
		"description": "碳钢拨片、扭力扳手与镜检钩组合，无声突破机械门锁。",
	},
	"旧印银质护符": {
		"slot": "tool", "scene_tag": "occult_ward", "category": "神秘防护", "cost": 160, "tier": "black_market",
		"skill_tags": ["occult"], "minutes_saved": 5,
		"purpose": "刻有五芒星旧印的秘仪护符，阻挡异界追猎与仪式反噬。",
		"description": "镌刻古老五芒星纹的纯银护符，能抵御邪祟窥伺并强化封印。",
	},
	"驱邪圣水与粉笔": {
		"slot": "tool", "scene_tag": "occult_ward", "category": "神秘防护", "cost": 26, "tier": "basic",
		"skill_tags": ["occult"], "minutes_saved": 4,
		"purpose": "在地面绘制临时防护法阵，封堵锐角裂缝与灵体侵袭。",
		"description": "祝圣银瓶圣水与仪式白粉笔，可快速勾勒临时结界与防护阵。",
	},
	"法医勘验箱": {
		"slot": "tool", "scene_tag": "forensics", "category": "勘验取证", "cost": 95, "tier": "restricted",
		"skill_tags": ["spot_hidden", "medicine"], "minutes_saved": 10,
		"purpose": "提取指纹、血迹与异常组织样本，识破伪造死因。",
		"description": "含荧光血迹试剂、指纹粉与取样玻片的专业法医勘验盒。",
	},
	"化学试剂检验盒": {
		"slot": "tool", "scene_tag": "forensics", "category": "勘验取证", "cost": 60, "tier": "basic",
		"skill_tags": ["spot_hidden", "library_use"], "minutes_saved": 8,
		"purpose": "现场检测水体污染、毒药成分与诡异黏液化学性质。",
		"description": "便携滴管与比色试纸盒，快速鉴别毒物、盐水异变与不明残留。",
	},
	"定时引信爆破套件": {
		"slot": "tool", "scene_tag": "explosives", "category": "潜行破障", "cost": 280, "tier": "black_market",
		"skill_tags": ["mechanical_repair", "throw"], "minutes_saved": 10,
		"purpose": "定向爆破封闭石门、炸毁祭坛或阻断地下隧道追兵。",
		"description": "延时雷管、导爆索与定向装药包，专用于破除重型石障或祭坛。",
	},
	"急救包": {
		"slot": "medical", "scene_tag": "medical_pro", "category": "医疗急救", "cost": 20, "tier": "basic",
		"heal": 3, "charges": 2, "skill_tags": ["first_aid"], "minutes_saved": 0,
		"purpose": "常规止血绷带与消毒敷料，战地应急处理外伤。",
		"description": "常规止血绷带与消毒敷料，可提供 2 次基础外伤急救包扎。",
	},
	"手术包": {
		"slot": "medical", "scene_tag": "medical_pro", "category": "医疗急救", "cost": 55, "tier": "basic",
		"heal": 4, "charges": 2, "skill_tags": ["medicine", "first_aid"], "minutes_saved": 2,
		"purpose": "专业外科缝合与清创器械，处理重度撕裂与弹片伤。",
		"description": "含止血钳、缝合线与手术刀的便携外科包，高效处理重伤。",
	},
	"野战外科手术箱": {
		"slot": "medical", "scene_tag": "medical_pro", "category": "医疗急救", "cost": 120, "tier": "restricted",
		"heal": 5, "charges": 3, "skill_tags": ["medicine", "first_aid"], "minutes_saved": 5,
		"purpose": "全套急救输液与深度清创设备，在高危秘境保住重伤员性命。",
		"description": "军用级防水外科急救箱，配备强效止血剂、缝合具与镇痛针。",
	},
	"军用止血绷带组": {
		"slot": "medical", "scene_tag": "medical_pro", "category": "医疗急救", "cost": 36, "tier": "basic",
		"heal": 4, "charges": 3, "skill_tags": ["first_aid"], "minutes_saved": 2,
		"purpose": "加压凝血敷料组，可迅速封住爪伤与枪伤动脉出血。",
		"description": "含凝血粉与加压绷带的便携医疗包，适合多次应急止血。",
	},
	"强效镇静剂针筒": {
		"slot": "medical", "scene_tag": "sedative", "category": "医疗急救", "cost": 85, "tier": "restricted",
		"heal": 2, "charges": 2, "skill_tags": ["medicine", "psychology"], "minutes_saved": 0,
		"purpose": "迅速安抚失控病患或缓解剧烈恐慌与急性创伤休克。",
		"description": "医用金属注射器与定量镇静安瓿，用于急救稳神或制服狂乱者。",
	},
	"军用指南针与海图": {
		"slot": "tool", "scene_tag": "navigation", "category": "通讯导航", "cost": 28, "tier": "basic",
		"skill_tags": ["navigate", "track"], "minutes_saved": 10,
		"purpose": "在浓雾海域与无标荒野精准定位潮汐航道与撤离方位。",
		"description": "夜光液体指北针与防水等深海图，大幅缩短寻路与导航耗时。",
	},
	"化妆易容箱": {
		"slot": "tool", "scene_tag": "disguise", "category": "潜行破障", "cost": 65, "tier": "restricted",
		"skill_tags": ["stealth", "fast_talk", "charm"], "minutes_saved": 8,
		"purpose": "假胡须、油彩与制服配件，用于伪装教团成员或院方人员混入禁区。",
		"description": "专业戏服油彩与假发道具盒，助你伪装身份潜入戒备森严区域。",
	},
	"伪造通行证套件": {
		"slot": "tool", "scene_tag": "disguise", "category": "潜行破障", "cost": 180, "tier": "black_market",
		"skill_tags": ["fast_talk", "persuade"], "minutes_saved": 10,
		"purpose": "空白港务徽章、钢印与官方信笺，用于骗过守卫检查站。",
		"description": "高仿真空白证件、仿刻钢印与官方笺纸，可伪造巡查授权。",
	},
	"暗房广角照相机": {
		"slot": "tool", "scene_tag": "camera", "category": "勘验取证", "cost": 75, "tier": "basic",
		"skill_tags": ["spot_hidden"], "minutes_saved": 5,
		"purpose": "拍摄禁忌壁画、教团交易铁证与无法直视的仪式现场。",
		"description": "静音快门低光胶片相机，用于留存关键物证与隐蔽拍录。",
	},
	"红外热成像仪": {
		"slot": "tool", "scene_tag": "thermal", "category": "照明探测", "cost": 420, "tier": "black_market",
		"skill_tags": ["spot_hidden", "track"], "minutes_saved": 10,
		"purpose": "穿透浓雾与薄墙探测活体热源，识别隐身潜伏者与冷血异种。",
		"description": "军用级手持红外热像仪，在完全黑暗或烟雾中辨识温差异常。",
	},
	"电磁异常探测仪": {
		"slot": "tool", "scene_tag": "emf", "category": "神秘防护", "cost": 160, "tier": "restricted",
		"skill_tags": ["spot_hidden", "occult"], "minutes_saved": 8,
		"purpose": "捕捉非欧几里得空间畸变、米-戈仪器辐射与幽灵能量波动。",
		"description": "高灵敏电磁频谱仪，可提前预警时空裂缝与异界仪式能量场。",
	},
	"重型破门撬棍": {
		"slot": "tool", "scene_tag": "crowbar", "category": "潜行破障", "cost": 22, "tier": "basic",
		"skill_tags": ["locksmith", "brawl"], "minutes_saved": 8,
		"purpose": "强行撬开锈死铁栅、木箱封条与地下室检修井盖。",
		"description": "锻钢弯头重型撬棍，专克锈蚀铁门、木板封障与地窖井盖。",
	},
	"高空求救信号弹": {
		"slot": "tool", "scene_tag": "flare", "category": "通讯导航", "cost": 30, "tier": "basic",
		"skill_tags": ["navigate", "throw"], "minutes_saved": 5,
		"purpose": "向海上接应船或搜救直升机标定降落点，亦可短暂驱散畏光怪物。",
		"description": "三支装防水红光高空信号弹，用于撤离标位或紧急强光照明。",
	},
	"定向窃听录音机": {
		"slot": "tool", "scene_tag": "audio_bug", "category": "勘验取证", "cost": 135, "tier": "restricted",
		"skill_tags": ["listen", "stealth"], "minutes_saved": 8,
		"purpose": "隔墙监听密室密谈并录下教团咒语与犯罪供词。",
		"description": "高增益定向拾音器配便携磁带录音机，隔墙捕获清晰人声。",
	},
	"高倍夜视双筒镜": {
		"slot": "tool", "scene_tag": "optics", "category": "照明探测", "cost": 190, "tier": "restricted",
		"skill_tags": ["spot_hidden", "navigate"], "minutes_saved": 8,
		"purpose": "在无月之夜远距离侦察暗礁船只、山顶仪式与守卫换班。",
		"description": "微光增强光学双筒望远镜，黑夜远距侦察利器。",
	},
	"便携电工维修箱": {
		"slot": "tool", "scene_tag": "repair", "category": "潜行破障", "cost": 42, "tier": "basic",
		"skill_tags": ["mechanical_repair"], "minutes_saved": 10,
		"purpose": "修复备用发电机、短接闸门电路或拆除报警线路。",
		"description": "含绝缘钳、万用表与精密起子的便携机电维修套装。",
	},
	"古文字考据词典": {
		"slot": "tool", "scene_tag": "archive", "category": "勘验取证", "cost": 48, "tier": "basic",
		"skill_tags": ["library_use", "history", "occult"], "minutes_saved": 10,
		"purpose": "破译拉丁文残卷、古航海日志与禁忌神话铭文。",
		"description": "收录古拉丁语、象形符号与秘仪词汇的随身考据手册。",
	},
}

const ITEM_KEYWORDS := [
	{"keys": ["手电", "电筒", "提灯", "油灯", "火把", "头灯"], "slot": "tool", "scene_tag": "light", "skill_tags": ["spot_hidden"], "minutes_saved": 5, "cost": 10, "tier": "basic", "description": "照明器具，驱散黑暗并缩短现场搜查耗时。"},
	{"keys": ["手术包", "医疗器械", "听诊器"], "slot": "medical", "scene_tag": "medical_pro", "heal": 4, "charges": 2, "skill_tags": ["medicine", "first_aid"], "cost": 55, "tier": "basic", "description": "专业外科器械，适合战场外伤处置与清创。"},
	{"keys": ["急救", "绷带", "医药", "药箱", "纱布", "止血"], "slot": "medical", "scene_tag": "medical_pro", "heal": 3, "charges": 2, "skill_tags": ["first_aid"], "cost": 20, "tier": "basic", "description": "基础外伤急救包扎耗材。"},
	{"keys": ["酒精", "碘伏", "消毒", "止痛药", "吗啡"], "slot": "medical", "scene_tag": "medical_pro", "heal": 2, "charges": 3, "skill_tags": ["first_aid"], "cost": 15, "tier": "basic", "description": "消毒与镇痛医疗物资。"},
	{"keys": ["撬棍", "铁撬"], "slot": "weapon", "scene_tag": "crowbar", "skill": "brawl", "damage": "1d6", "impale": false, "db": true, "skill_tags": ["locksmith"], "cost": 22, "tier": "basic", "description": "兼作近战钝器与破拆门锁的撬具。"},
	{"keys": ["开锁", "撬锁", "锁具", "万能钥匙"], "slot": "tool", "scene_tag": "lockpick", "skill_tags": ["locksmith"], "minutes_saved": 10, "cost": 40, "tier": "restricted", "description": "精密拨片与开锁套件，加快开锁流程。"},
	{"keys": ["绳", "攀岩索", "麻绳"], "slot": "tool", "scene_tag": "rope", "skill_tags": ["climb"], "minutes_saved": 5, "cost": 18, "tier": "basic", "description": "攀登与垂降辅助绳索。"},
	{"keys": ["相机", "照相机", "拍立得"], "slot": "tool", "scene_tag": "camera", "skill_tags": ["spot_hidden"], "cost": 75, "tier": "basic", "description": "用于固定现场物证与可疑细节。"},
	{"keys": ["放大镜", "显微镜"], "slot": "tool", "scene_tag": "forensics", "skill_tags": ["spot_hidden", "library_use"], "minutes_saved": 5, "cost": 24, "tier": "basic", "description": "光学检视镜具，利于辨识微痕与细小字迹。"},
	{"keys": ["笔记本", "笔记", "速写本", "日记本"], "slot": "tool", "scene_tag": "archive", "skill_tags": ["library_use"], "cost": 4, "tier": "basic", "description": "随身笔录册，整理档案线索与证词。"},
	{"keys": ["指南针", "罗盘", "地图", "海图"], "slot": "tool", "scene_tag": "navigation", "skill_tags": ["navigate", "track"], "minutes_saved": 10, "cost": 24, "tier": "basic", "description": "定位与路径测绘工具，缩短野外寻路耗时。"},
	{"keys": ["望远镜", "双筒镜"], "slot": "tool", "scene_tag": "optics", "skill_tags": ["spot_hidden", "navigate"], "minutes_saved": 5, "cost": 65, "tier": "basic", "description": "远距观察镜具，协助侦察与方位确认。"},
	{"keys": ["工具箱", "扳手", "钳子", "螺丝刀", "维修工具"], "slot": "tool", "scene_tag": "repair", "skill_tags": ["mechanical_repair"], "minutes_saved": 10, "cost": 36, "tier": "basic", "description": "常规五金维修工具，加速机械拆修。"},
	{"keys": ["录音", "窃听", "助听"], "slot": "tool", "scene_tag": "audio_bug", "skill_tags": ["listen"], "minutes_saved": 5, "cost": 80, "tier": "restricted", "description": "音频采集与监听设备。"},
	{"keys": ["典籍", "古籍", "指南", "档案", "词典", "参考书"], "slot": "tool", "scene_tag": "archive", "skill_tags": ["library_use", "history"], "minutes_saved": 10, "cost": 35, "tier": "basic", "description": "考据工具书与历史文献资料。"},
	{"keys": ["护身符", "十字架", "佛像", "菩萨", "圣水", "罗经", "香"], "slot": "tool", "scene_tag": "occult_ward", "skill_tags": ["occult"], "cost": 25, "tier": "basic", "description": "民俗护符与宗教仪式器物。"},
	{"keys": ["打火机", "火柴"], "slot": "tool", "scene_tag": "light", "skill_tags": ["spot_hidden"], "minutes_saved": 2, "cost": 4, "tier": "basic", "description": "便携火种，可用于应急照明或点火。"},
	{"keys": ["潜水", "呼吸器", "救生衣", "泳镜"], "slot": "tool", "scene_tag": "diving", "skill_tags": ["swim"], "minutes_saved": 5, "cost": 120, "tier": "restricted", "description": "涉水与水下作业辅助装具。"},
	{"keys": ["无线电", "电台", "对讲机"], "slot": "tool", "scene_tag": "radio", "skill_tags": ["listen", "navigate"], "minutes_saved": 6, "cost": 90, "tier": "restricted", "description": "远程通讯与呼救无线电装置。"},
	{"keys": ["信号弹", "照明弹"], "slot": "tool", "scene_tag": "flare", "skill_tags": ["navigate", "throw"], "minutes_saved": 5, "cost": 30, "tier": "basic", "description": "应急求救与夜间标位信号弹。"},
	{"keys": ["热成像", "红外"], "slot": "tool", "scene_tag": "thermal", "skill_tags": ["spot_hidden", "track"], "minutes_saved": 10, "cost": 420, "tier": "black_market", "description": "红外热源成像仪，穿透暗影与薄雾。"},
	{"keys": ["电磁", "EMF", "探测仪"], "slot": "tool", "scene_tag": "emf", "skill_tags": ["spot_hidden", "occult"], "minutes_saved": 8, "cost": 160, "tier": "restricted", "description": "监测异常电磁场与超自然波动。"},
	{"keys": ["易容", "化妆", "假证", "通行证"], "slot": "tool", "scene_tag": "disguise", "skill_tags": ["stealth", "fast_talk"], "minutes_saved": 8, "cost": 65, "tier": "restricted", "description": "伪装身份与潜入禁区的辅助道具。"},
	{"keys": ["手表", "怀表", "秒表"], "slot": "tool", "skill_tags": ["navigate"], "cost": 25, "tier": "basic", "description": "精准计时器，辅助推算潮汐与行进节奏。"},
	{"keys": ["背包", "公文包", "随身包"], "slot": "tool", "skill_tags": ["spot_hidden"], "cost": 18, "tier": "basic", "description": "收纳随身装备与调查证物的携行包。"},
	{"keys": ["防毒面具", "呼吸面罩"], "slot": "armor", "scene_tag": "gas_mask", "guard": 1, "cost": 45, "tier": "restricted", "description": "阻隔毒烟与刺激性粉尘的面部护具。"},
	{"keys": ["防弹衣", "防弹背心", "凯芙拉"], "slot": "armor", "guard": 6, "cost": 260, "tier": "restricted", "description": "可吸收枪弹与破片冲击的躯干防弹护具。"},
	{"keys": ["防刺服", "防刺"], "slot": "armor", "guard": 4, "cost": 140, "tier": "restricted", "description": "防护利刃刺击与劈砍的贴身护甲。"},
	{"keys": ["皮夹克", "皮衣", "厚外套"], "slot": "armor", "guard": 1, "cost": 35, "tier": "basic", "description": "厚实皮革或呢料外衣，提供基础钝击防护。"},
	{"keys": ["头盔", "钢盔", "安全帽"], "slot": "armor", "guard": 2, "cost": 45, "tier": "basic", "description": "保护头颅免受坠物与重击伤害。"},
	{"keys": [".45"], "slot": "weapon", "skill": "firearms", "damage": "1d10+2", "impale": true, "db": false, "cost": 145, "tier": "restricted", "description": "大口径点四五制式手枪，停止力强劲。"},
	{"keys": [".32"], "slot": "weapon", "skill": "firearms", "damage": "1d8", "impale": true, "db": false, "cost": 75, "tier": "basic", "description": "紧凑型点三二口径手枪，便于隐蔽携行。"},
	{"keys": ["霰弹枪", "猎枪"], "slot": "weapon", "skill": "firearms", "damage": "4d6", "impale": false, "db": false, "cost": 140, "tier": "basic", "description": "近距离高威力的滑膛霰弹枪械。"},
	{"keys": ["冲锋枪", "汤姆逊", "微冲"], "slot": "weapon", "skill": "firearms", "damage": "1d10", "impale": true, "db": false, "cost": 390, "tier": "restricted", "description": "发射手枪弹的连发自动火器。"},
	{"keys": ["步枪", "卡宾枪", "狙击枪"], "slot": "weapon", "skill": "firearms", "damage": "2d6", "impale": true, "db": false, "cost": 185, "tier": "restricted", "description": "中远距离精准射击的长管步枪。"},
	{"keys": ["左轮", "手枪"], "slot": "weapon", "skill": "firearms", "damage": "1d10", "impale": true, "db": false, "cost": 85, "tier": "basic", "description": "制式手枪，中近距离自卫火器。"},
	{"keys": ["信号枪"], "slot": "weapon", "scene_tag": "flare", "skill": "firearms", "damage": "1d10+2", "impale": true, "db": false, "cost": 45, "tier": "basic", "description": "兼作求救信号与应急防身的信号发射器。"},
	{"keys": ["电击枪", "电棍"], "slot": "weapon", "skill": "brawl", "damage": "1d3", "impale": false, "db": false, "cost": 48, "tier": "basic", "description": "低压脉冲电击防身器具。"},
	{"keys": ["飞刀", "手里剑", "飞镖"], "slot": "weapon", "skill": "throw", "damage": "1d4", "impale": true, "db": true, "cost": 18, "tier": "basic", "description": "用于中近距离投掷的轻型利器。"},
	{"keys": ["匕首", "小刀", "折刀", "折叠刀", "猎刀", "手术刀", "短匕", "短剑"], "slot": "weapon", "skill": "brawl", "damage": "1d4", "impale": true, "db": true, "cost": 15, "tier": "basic", "description": "便于随身携带的短刃刺击武器。"},
	{"keys": ["砍刀", "开山刀", "长刀", "武士刀", "剑"], "slot": "weapon", "skill": "brawl", "damage": "1d8", "impale": true, "db": true, "cost": 65, "tier": "restricted", "description": "长刃劈砍冷兵器。"},
	{"keys": ["手斧", "斧", "工兵铲"], "slot": "weapon", "skill": "brawl", "damage": "1d6", "impale": true, "db": true, "skill_tags": ["climb"], "cost": 25, "tier": "basic", "description": "兼顾破障、掘土与近战的重手工具。"},
	{"keys": ["手杖", "警棍", "棒球棍", "木棍", "铁棍", "甩棍"], "slot": "weapon", "skill": "brawl", "damage": "1d6", "impale": false, "db": true, "cost": 18, "tier": "basic", "description": "钝击防身棍棒。"},
	{"keys": ["指虎", "镇纸"], "slot": "weapon", "skill": "brawl", "damage": "1d3", "impale": false, "db": true, "cost": 12, "tier": "basic", "description": "重金属拳握钝器。"},
]


static func tier_rank(tier: String) -> int:
	return int(TIER_ORDER.get(tier.strip_edges().to_lower(), 0))


static func tier_label(tier: String) -> String:
	return str(TIER_LABELS.get(tier.strip_edges().to_lower(), "常规"))


static func lookup(name: String) -> Dictionary:
	var key := name.strip_edges()
	if key.is_empty():
		return {"slot": "tool"}
	if WEAPONS.has(key):
		return (WEAPONS[key] as Dictionary).duplicate(true)
	if ARMOR.has(key):
		return (ARMOR[key] as Dictionary).duplicate(true)
	if TOOLS.has(key):
		return (TOOLS[key] as Dictionary).duplicate(true)
	var lower_key := key.to_lower()
	for entry: Dictionary in ITEM_KEYWORDS:
		var keys: Array = entry.get("keys", [])
		for token: Variant in keys:
			var token_str := str(token)
			if not token_str.is_empty() and lower_key.contains(token_str.to_lower()):
				var result := entry.duplicate(true)
				result.erase("keys")
				return result
	return {"slot": "tool"}


static func credit_to_budget(credit_rating: int) -> Dictionary:
	var cr := clampi(credit_rating, 0, 99)
	if cr <= 0:
		return {
			"credit_rating": cr,
			"level_name": "身无分文",
			"spending": 1,
			"cash": 15,
			"assets": 0,
			"bribe_tier": 0,
			"max_shop_tier": "basic",
		}
	if cr <= 9:
		return {
			"credit_rating": cr,
			"level_name": "贫穷",
			"spending": 5,
			"cash": maxi(30, cr * 10),
			"assets": cr * 50,
			"bribe_tier": 1,
			"max_shop_tier": "basic",
		}
	if cr <= 49:
		return {
			"credit_rating": cr,
			"level_name": "标准",
			"spending": 25,
			"cash": cr * 20,
			"assets": cr * 500,
			"bribe_tier": 2,
			"max_shop_tier": "restricted" if cr >= 25 else "basic",
		}
	if cr <= 89:
		return {
			"credit_rating": cr,
			"level_name": "小康",
			"spending": 100,
			"cash": cr * 40,
			"assets": cr * 2000,
			"bribe_tier": 3,
			"max_shop_tier": "black_market" if cr >= 65 else "restricted",
		}
	if cr <= 98:
		return {
			"credit_rating": cr,
			"level_name": "富裕",
			"spending": 500,
			"cash": cr * 80,
			"assets": cr * 10000,
			"bribe_tier": 4,
			"max_shop_tier": "black_market",
		}
	return {
		"credit_rating": cr,
		"level_name": "豪富",
		"spending": 5000,
		"cash": 15000,
		"assets": 2500000,
		"bribe_tier": 5,
		"max_shop_tier": "black_market",
	}


static func shop_catalog(filter_slot: String = "", max_tier: String = "black_market") -> Array[Dictionary]:
	var want_slot := filter_slot.strip_edges().to_lower()
	var max_rank := tier_rank(max_tier)
	var items: Array[Dictionary] = []

	for source: Dictionary in [WEAPONS, ARMOR, TOOLS]:
		for raw_name: Variant in source.keys():
			var item_name := str(raw_name)
			var raw_entry: Dictionary = source[raw_name]
			var slot := str(raw_entry.get("slot", "tool")).to_lower()
			if not want_slot.is_empty() and slot != want_slot:
				continue
			var tier := str(raw_entry.get("tier", "basic")).to_lower()
			if tier_rank(tier) > max_rank:
				continue
			var entry := raw_entry.duplicate(true)
			entry["name"] = item_name
			entry["slot"] = slot
			entry["cost"] = int(entry.get("cost", 10))
			entry["tier"] = tier
			entry["category"] = str(entry.get("category", "通用"))
			if not entry.has("purpose"):
				entry["purpose"] = _default_purpose(entry)
			if not entry.has("description"):
				entry["description"] = str(entry["purpose"])
			items.append(entry)

	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := int(SLOT_ORDER.get(str(a.get("slot", "tool")), 9))
		var sb := int(SLOT_ORDER.get(str(b.get("slot", "tool")), 9))
		if sa != sb:
			return sa < sb
		var ta := tier_rank(str(a.get("tier", "basic")))
		var tb := tier_rank(str(b.get("tier", "basic")))
		if ta != tb:
			return ta < tb
		var ca := int(a.get("cost", 0))
		var cb := int(b.get("cost", 0))
		if ca != cb:
			return ca < cb
		return str(a.get("name", "")) < str(b.get("name", ""))
	)
	return items


static func _default_purpose(entry: Dictionary) -> String:
	var slot := str(entry.get("slot", "tool"))
	if slot == "weapon":
		var dmg := str(entry.get("damage", "1d4"))
		var cat := str(entry.get("category", "武器"))
		var imp := " · 可贯穿" if bool(entry.get("impale", false)) else ""
		var db_txt := " · 含DB" if bool(entry.get("db", false)) else ""
		return "%s武器，伤害 %s%s%s。" % [cat, dmg, imp, db_txt]
	if slot == "armor":
		return "%s，提供 %d 点护甲减伤。" % [str(entry.get("category", "护具")), int(entry.get("guard", 1))]
	if slot == "medical":
		return "医疗物资，恢复 %d 点生命（可用 %d 次）。" % [int(entry.get("heal", 2)), int(entry.get("charges", 1))]
	return str(entry.get("description", "专用现场调查工具。"))
