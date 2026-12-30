# Tasks: v6-living-world

> 与 Beads Epics `E13`–`E16`（`tools/beads_tide.py`）一一对应；运行 `python tools/beads_tide.py sync-epics --update-tasks` 后自动回填 Beads ID。

## E13 作弊调试台与一键 JSON 导出（`cheat-console` · P0）
- [ ] E13-00 [tide-0z7.1] 最初 idea：超详细作弊调试台 + 一键导出设置 JSON 方便回传调试
- [ ] E13-01 [tide-0z7.2] 需求/Spec：`openspec/changes/v6-living-world/specs/cheat-console/spec.md`
- [ ] E13-02 [tide-0z7.3] 新增 `TideDebug` 模块、`UTideCheatRegistry` 与 UE 控制台 `tide.*` 命令（含 `tide.help`）
- [ ] E13-03 [tide-0z7.4] 手机端 `UTideDebugConsoleWidget` 覆盖层（4 指轻触/左上角长按 2s、搜索/历史/自动补全、≥144px）
- [ ] E13-04 [tide-0z7.5] 实现 Session、Stats、Dice 三大调试分页与全部对应 `tide.*` 命令
- [ ] E13-05 [tide-0z7.6] 实现 Items、Clues/Deductions/Trust、Companions/Shops/Combat 分页与命令
- [ ] E13-06 [tide-0z7.7] 实现 Visual/Audio、Content QA 分页（69 人偶检视/安全区框/性能 HUD/不可达检测/自动跑线）
- [ ] E13-07 [tide-0z7.8] 实现 `tide.export`/`tide.import`（`tide-debug/1` JSON、剪贴板、`Saved/TideDebug/`、Android Download）
- [ ] E13-08 [tide-0z7.9] 编写 `Tide.Cheat.*` 自动化测试（含 `Tide.Cheat.ExportRoundTrip` 往返校验）
- [ ] E13-09 [tide-0z7.10] 实现存档 `cheated=true` 持久标记与 UI 小徽章展示

## E14 活态世界高自由度沙盒（`living-world-freedom` · P1）
- [ ] E14-00 [tide-0kn.1] 最初 idea：像小说里面游戏一样的超高自由度活态世界
- [ ] E14-01 [tide-0kn.2] 需求/Spec：`openspec/changes/v6-living-world/specs/living-world-freedom/spec.md`
- [ ] E14-02 [tide-0kn.3] 每案自由漫游街区地图（按线索与时间解锁节点）
- [ ] E14-03 [tide-0kn.4] 每地点 ≥3 种接近动词（观察/交谈/潜行/强闯/贿赂/调查/道具/施法）
- [ ] E14-04 [tide-0kn.5] 系统化 NPC（时钟日程、记忆、信任/恐惧/怀疑值、流言传播、说谎与心理学识破）
- [ ] E14-05 [tide-0kn.6] 声响热度、警觉与邪教警戒后果系统
- [ ] E14-06 [tide-0kn.7] 世界状态旗标图与文本变体驱动
- [ ] E14-07 [tide-0kn.8] 多解法 ≥3 族结局与向前失败（重伤/疯狂替代立即死亡）
- [ ] E14-08 [tide-0kn.9] 自由拖拽推理板与错误假说后果
- [ ] E14-09 [tide-0kn.10] 时间成本、限时任务与潮汐月相怪物周期联动
- [ ] E14-10 [tide-0kn.11] NG+“档案官”跨周目记忆与 Meta 对话
- [ ] E14-11 [tide-0kn.12] 纯 C++17 `TideRules` WorldState/NPC 日程扩展与 v6 黄金轨迹（从 `reef_oath` 试点）

## E15 高级审美与视听圣美（`art-direction-excellence` · P1）
- [ ] E15-00 [tide-8by.1] 最初 idea：顶级暗黑哥特 × 二次元 VTuber 高级审美与全方位视听融合
- [ ] E15-01 [tide-8by.2] 需求/Spec：`openspec/changes/v6-living-world/specs/art-direction-excellence/spec.md`
- [ ] E15-02 [tide-8by.3] 撰写并固化统一美术圣经（色板/参考画风/禁用清单）
- [ ] E15-03 [tide-8by.4] 统一 UI 材质语言（黄铜细框/黑曜石玻璃/羊皮纸/火漆/墨迹转场 + 8pt 网格/3 级字阶）
- [ ] E15-04 [tide-8by.5] 主角 100+ 网格分块、发丝衣物物理、视线追踪与怪物专属待机/攻击动画
- [ ] E15-05 [tide-8by.6] 电影化演出层（Ken Burns、`*_dn` 深度视差、雨雾烛火、胶片颗粒、低 SAN 色差、墨迹转场）
- [ ] E15-06 [tide-8by.7] 全物品拾取动画、独立音效与 3D/旋转缩放检视视图
- [ ] E15-07 [tide-8by.8] 属性→外观与 UI 动态联动（伤病绷带、低 SAN 畸变、财富服饰）
- [ ] E15-08 [tide-8by.9] 自适应音乐 4 分轨交叉淡入、双耳环境音与情感版全中文配音
- [ ] E15-09 [tide-8by.10] 全量 1080p+/4K 源资产审计（清除模糊 720 资源）

## E16 离谱脑洞实验室（`wild-ideas` · P3 · 全特性开关）
- [ ] E16-00 [tide-dbe.1] 最初 idea：各种离谱脑洞创意作为独立特性开关沉淀
- [ ] E16-01 [tide-dbe.2] 需求/Spec：`openspec/changes/v6-living-world/specs/wild-ideas/spec.md`
- [ ] E16-02 [tide-dbe.3] 手机硬件感知（低电量灯暗、真实夜晚更易掉 SAN、摇晃驱散幻觉）
- [ ] E16-03 [tide-dbe.4] 与 SAN 同步的心跳触觉震动
- [ ] E16-04 [tide-dbe.5] 第四面墙邪教（VO 频谱隐藏密码解锁隐藏案）
- [ ] E16-05 [tide-dbe.6] 低 SAN 不可靠 UI（按钮换字、伪选项、正文句中自改）
- [ ] E16-06 [tide-dbe.7] 自我改写的档案（特定结局后旧案卷文字微妙变化）
- [ ] E16-07 [tide-dbe.8] 倒叙梦境章节演出
- [ ] E16-08 [tide-dbe.9] 双机局域网守秘人（Keeper）协作模式（远期）
- [ ] E16-09 [tide-dbe.10] 基于世界旗标图的无 AI 程序化流言生成器
- [ ] E16-10 [tide-dbe.11] 通关后解锁的叙事内作弊神器（通灵板控制台）
