# ADR-006：全量移植至 Unreal Engine 5.9（Android 竖屏为主）

状态：proposed
决策者与接受依据：用户 2026-12-30 明确指示（“你可以开始准备移植到 unreal engine 5.9 我真正在线，godot 还是有点差劲儿”；“android 为主”；“直接一次性把 10 个案件和所有系统全部迁过去”）
日期：2026-12-30
取代 / 被取代：无（补充并承接 ADR-001..005 的领域与体验契约，运行时底座由 Godot 4.7 迁移至 UE 5.9）
实现状态：未实施（架构与黄金轨迹准备中）
验证状态：未验证

## 背景
Godot 4.7（GL Compatibility）在 2D/3D 混合演出、复杂 Live2D 合成、渲染管线上限与高端商业质感上触及天花板。UE 5.9 已于 2026-12-10 正式发布，用户正在安装引擎并要求以 **Android 竖屏为主**一次性全量迁移全部 10 个主案（+ 3 演练案）及全部系统。
当前本机约束：Intel Core Ultra 5 225H + Intel Arc 130T 核显；装完 UE 5.9 后 C 盘约剩 24GB，D 盘 92.6GB，E 盘 70.0GB；尚未安装 Visual Studio / NDK / JDK。关联特征：`C-001`、`C-002`、`C-003`、`C-004`、`C-005`、`C-006`；风险：`R-007`、`R-008`、`R-009`、`R-010`。

## 决策与理由
1. **核心规则层：纯 C++17 静态库 `TideRules`（零 UObject 依赖）**
   - 承载 `StorySession`、CoC 7e 检定与骰子、`CombatEngine`（含 `COMPANION_SKILL_BASE=40`）、`ItemCatalog`、`EraRules`、`CompanionCatalog`、`Occupations`、`SpellCatalog`、存档序列化。
   - 外层由 UE 模块 `TideCore`（`UGameInstanceSubsystem` / UObject 桥接）封装。
   - 收益：可脱离 Unreal Editor 用 CMake/CTest 毫秒级回归，并与 Godot 导出的黄金轨迹 `port/golden/*.jsonl` 逐行比对；同时也能在 UE Automation 中运行。
2. **数据与资产权威：原样保留案件 JSON / 美术 / 音频**
   - 案件 JSON 保持 `scenes` 为 list 的原始格式，打包进 `+DirectoriesToAlwaysStageAsNonUFS`（或 `Content/Data`），运行时由 `FFileHelper` 读取并解析，**不转成 DataAsset**，保证与 Godot 版可逐字节对照与热审阅。
3. **UI 层：UMG + CommonUI（竖屏 1080×1920 安全区）**
   - 触控目标 ≥144px，沿用 `ADR-005` 雕花板材（78 张 `ui_aaa` 与 64 枚图标）与单一 Theme/Style 资产，严禁散装 AI-PPT 风格。
   - 彻底根除 Godot 版已登记的 3 个缺陷：结局面板首帧排版前淡入防重叠、对话框第 4 行防裁剪、掷骰动画期间延迟章节标题卡（或提高骰盘 Canvas/ZOrder）。
4. **3D 骰子剧场：`SceneCapture2D` → `UTextureRenderTarget2D` → 顶层 UMG**
   - 真 3D 物理/四元数翻滚双 d10，渲染到透明 RenderTarget 后放入最高 ZOrder 的常驻 UMG Overlay（永不 reparent），滚动完毕保留 0.55s 定格并支持轻触跳过。
5. **自研 Live2D 人偶运行时：UMG/Slate 自定义 Widget（优先方案）**
   - 现有 69 套人偶（`art/puppets/`）是自研图集+骨骼格式（**非**官方 Cubism `.moc3`）。
   - **对比**：
     - 方案 A（推荐默认）：C++ `SLeafWidget` / `UWidget` 自定义绘制，利用 `FSlateDrawElement::MakeCustomVerts` 做网格变形、透明混合、呼吸/眨眼/口型/表情切换。UI 层直接合成，无额外离屏渲染开销，最适合移动端。
     - 方案 B（备选）：`UProceduralMeshComponent` + `SceneCapture2D`。开发直觉强但每名同屏人偶增加离屏渲染与显存成本，仅在方案 A 遇着色器/合批硬伤时启用。
6. **音频与特效**：SoundClass/SoundMix + MetaSounds（复用 1,892 个离线音频资产，零付费 API）；UI 粒子优先采用 Niagara UI Renderer 插件，若 UE 5.9 默认未启用/缺失则平滑退回 UMG 材质动画。
7. **移动端渲染管线**：**Mobile Forward + Vulkan / OpenGL ES 3.1**，禁用 Lumen 与 Nanite，Android 默认中档画质，ASTC 纹理压缩。
8. **工程路径与存储保护**：新建独立 Git 仓库 **`E:\TideArchiveUE`**，`Content/**/*.uasset` 走 Git LFS；`DerivedDataCache` 定向至 `E:\TideArchiveUE\DDC`，`Intermediate` 与打包输出全部放 E 盘，避免挤爆仅剩 24GB 的 C 盘。

## 替代方案
- **继续留在 Godot 4.7**：迁移成本为 0，但无法满足用户对引擎渲染/品质上限的预期。已被用户明确否决。
- **使用第三方 Godot-to-UE 自动转换工具**：无法处理自研 Live2D 图集、CoC 7e 规则与 25 个复杂 UI 面板，会制造不可维护的蓝图垃圾。放弃。
- **把规则全写成 Blueprint**：无法与黄金轨迹做快速 CLI 逐行对照，且合并冲突灾难。放弃。

## 后果
- **正面**：纯 C++17 `TideRules` 可独立极速单测并 100% 锁定行为一致性；UE 5.9 提供更高上限的材质、粒子与音频管线；JSON/美术/音频源保持单一事实来源。
- **负面**：需要补齐 VS + Android NDK/JDK 工具链；C 盘空间极度紧张；自研 Live2D 网格变形器需重写；UE Android 包体显著大于 Godot 的 287MB。
- **残余风险**：由 `R-007`（核显卡顿）、`R-008`（C 盘空间）、`R-009`（Live2D 移植工时）、`R-010`（包体膨胀）跟踪。

## 合规性与验证
- 黄金轨迹对照（`engine-port-parity`）：Godot 导出的 10 案 × 8 路线 `port/golden/*.jsonl` 与 `TideRules` 运行输出在结局、线索、HP/SAN/MP/幸运、物品、时钟上 100% 一致；
- UE 侧 `UnrealEditor-Cmd` + UBT Win64 Development Editor 编译通过、Android ASTC 打包通过、Automation `Tide` 全绿。

## 重评条件与备注
若本机 C 盘无法容纳 VS 共享组件（8–15GB），或 Intel Arc 130T 核显上 UE 5.9 编辑器/Android 打包完全不可用，或 Live2D 两种方案均遇阻塞，则交回用户/Planner 重评（如改用云/他机编译或精简模块）。
