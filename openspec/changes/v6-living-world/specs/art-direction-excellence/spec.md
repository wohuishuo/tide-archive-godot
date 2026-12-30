## Purpose
定义《潮痕档案》的统一高级审美与视听圣美标准，确保暗黑哥特 × 二次元 VTuber 级立绘、统一材质语言、100+ 网格分块物理人偶、深度视差电影层、物品检视、属性外观联动、自适应音乐分轨与 1080p+/4K 源资产在全界面保持单一高水准画风。

## ADDED Requirements

### Requirement: Single Gothic-Anime Art Bible and Ban on AI-PPT Styling
全项目美术与界面 MUST 遵循单一暗黑哥特 × 高品质二次元 VTuber 画风圣经（黑/红/格纹朋克哥特时尚参考），SHALL NOT 出现“AI PPT”拼装框、混用字体、廉价通用渐变或互不兼容的写实/二次元风格混搭。

#### Scenario: Auditing UI panels against the art bible
- **WHEN** 审查任意游戏界面截图
- **THEN** 角色、背景、边框、图标与字体属于同一暗黑哥特二次元色温与材质体系，无廉价圆角线框卡与风格割裂

### Requirement: Unified UI Material Language, Grid, and Type Scale
所有界面面板 MUST 统一采用黄铜细框、黑曜石玻璃、羊皮纸、火漆印章与墨迹转场五类核心材质语言，并严格遵循 8pt 间距网格与 3 级字号体系。

#### Scenario: Comparing spacing and typography across core panels
- **WHEN** 在 1080×1920 竖屏下对比标题、选案、对话、选项、装备与结局面板
- **THEN** 各面板边距均为 8pt 倍数，主标题/正文/辅助标注严格收敛于统一 3 级字阶且全站使用同一套中文字体族

### Requirement: 100+ Part Live2D-Grade Puppets with Physics and Monster Motions
主要角色人偶 MUST 支持 100+ 网格分块、发丝与衣物物理摆动、朝向说话人的视线追踪、呼吸、眨眼、VO 振幅口型同步及表情平滑混合；怪物人偶 MUST 拥有专属待机与攻击动画。

#### Scenario: Speaking dialogue with a main character puppet
- **WHEN** 主角或核心 NPC 播报中文配音并切换情绪标签
- **THEN** 人偶展现呼吸/眨眼/物理随动、视线聚焦说话方，且口型开合与 VO 能量实时同步

### Requirement: Cinematic Layer with Depth Parallax and Ink Transitions
场景表现层 MUST 整合缓慢 Ken Burns 运镜、基于 `*_dn` 深度图的视差偏移、雨/雾/烛火粒子、细腻胶片颗粒、低 SAN 色差偏移与场景间屏幕空间墨迹转场。

#### Scenario: Rendering a low-SAN rainy scene transition
- **WHEN** 玩家在低 SAN 状态下进入雨夜场景
- **THEN** 背景叠加深度视差、雨雾粒子与轻度色差偏移，转场采用墨迹擦除而非硬切

### Requirement: Per-Item Pickup, Unique SFX, and Inspect View
每件重要道具与线索物 MUST 拥有独立拾取动画、专属音效与可旋转/缩放/阅读正文铭文的检视视图。

#### Scenario: Inspecting a newly acquired relic
- **WHEN** 玩家获取或从背包打开任意道具的检视页
- **THEN** 触发对应拾取/展示动效与专属 SFX，并允许缩放、旋转及清晰阅读物面文字

### Requirement: Attribute-Driven Visuals, Adaptive Audio Stems, and 1080p+ Asset Audit
角色属性变化 MUST 实时映射至外观与界面（如重伤出现绷带、低 SAN 畸变立绘与字形、财富影响服饰）；音频 MUST 支持探索/紧张/战斗/疯狂 4 分轨自适应交叉淡入、双耳环境音与情感版全中文配音；所有发布美术源资产 MUST 为 1080p+ / 4K 源并清除模糊 720p 遗留图。

#### Scenario: Auditing asset resolution before release
- **WHEN** 执行发布前资产分辨率审计
- **THEN** 所有主背景与立绘满足 `>= 1080p` 标准，零未处理的 720p 模糊核心图
