# 潮痕档案

用 Godot 4 制作的中文 2D 离线调查游戏。从「选择调查委托」进入原创案件。没有时间限制的案件可以慢慢调查；在《无人到站》中，每项耗时的行动都会占用潮水封桥前的时间。

| 委托 | 可以做什么 |
| --- | --- |
| 无人到站 | 在 52 分钟的潮汐窗口内核对三名证人的时间，选择救援、作证或撤离。47 个场景，8 种结局。 |
| 底片里的第四人 | 回到即将歇业的照相馆，在暗房、庭院和家属证词之间核对两项推论。40 个场景，6 种结局。 |
| 病区熄灯以后 | 在口袋里留两件物品，穿戴、收起或分次使用；追查登记为已转院的七号床。33 个场景，5 种结局。 |
| 零点回声 | 调查提前十二秒传来的水库求救，寻找值夜人和原始录音。 |
| 末班潮讯 | 沿候潮站和灯塔追查失约的守灯人。 |

「调查笔记」里可以打开证据桌、查看已到过的地点、比较当前行动的实际骰点机会，并另存三份手记。在有「勘验现场」的地点，可以点插画上的编号或文字列表查看局部。能从该处采取的行动和主界面共用同一组检定条件。结案柜只显示自己打出过的结局。

完成两份不同委托后，到「结案柜」召集《潮线复查会》。同一委托有多个已获结局时，可以选择带哪份记录上会。参与案件和原调查员会影响署名资格、复核顺序和三个会议结局。

在「我的调查手帐」里可以标星证物、写自己的判断、复制完整调查报告。从档案库进入导入作品的「设置本作插画」，可沿用作者画面，选择雾港或暗房风格，或从手机本地选一张 JPG / PNG。每份作品只保留一张经过缩放的自选图片。

## 2.2 逐项试玩

| 玩家可验证的更新 | 从哪里玩到 |
| --- | --- |
| 潮汐倒计时 | 进入《无人到站》，做一项标有分钟数的行动，再对照剩余时间。 |
| 证人信任 | 先听证人诉求，再查看证据桌里的信任分。重走同一个选项只能得到一次分数。 |
| 暗房与家属的两条证据链 | 在《底片里的第四人》分别查冲印材料与家属证词，回到能对证的地点提交推论。 |
| 插画勘验 | 在新渡口或照相馆案出现「勘验现场」时点图上编号，可以放大细节，并从证物旁开展调查。 |
| 双格布包与多次治疗 | 在《病区熄灯以后》领两件物品、穿戴或收起。带应急用品受伤后使用一次，笔记会保留剩余次数。 |
| 行动教练与新演练 | 在《交手与撤离》选斗殴弱、敏捷高的人，比较两种行动的实际机会；再进《夜雨交班》练习信任、治疗、推论。 |
| 自建调查员与人物肖像 | 从选择调查员页创建人物卡；雾港与照相馆的六位原作调查员各有肖像。 |
| 固定编号与每日同案 | 选择调查员前打开「本局随机设置」。用同一角色、同一编号重复同一组行动，核对随机事件和骰点。 |
| 三份岔路手记 | 调查中打开「笔记 → 调查存档」，在岔路前留手记，另走一路后可恢复。 |
| 证据桌、路线与个人手帐 | 查看当前证物，标星、写下判断、重新打开，再复制本局报告。 |
| 多结局收藏与跨案复查 | 结案柜只展示已抵达的结果；从不同委托各选一份已获结案，开始《潮线复查会》。 |
| 小说变成两种离线案件 | 导入 DOCX 或 TXT，选择档案馆或转播站。查看原文摘录、带入调查员，并用核验结果走向不同结局。 |
| 自选美术 | 从「设置本作插画」选择相册里的 JPEG 或 PNG，进入作品看效果，需要时可恢复作者画面。 |
| 手机书库 | 打开内置规则书搜索、跳页、重进恢复上次位置；选几页生成可玩的卷宗。两份 Excel 默认人物卡都可以直接启用。 |
| 场景表现与阅读 | 渡口有雾带，暗房有显影光，病区有管道回响。设置可以分别调整环境声、行动音、字号与动效。 |

玩法参考用户提供的第七版守秘人规则书与微信需求转录。图像、音效和演练文字随包预制，运行时无需网络或模型服务。[参考资料](https://github.com/wohuishuo/tide-archive-godot/tree/4ce7b161c9841aa765aaa45ced06372b1e26e8f7/references)

## 打开游戏

Android 版使用 `dist/TideArchive.apk`，支持 ARM64 手机和平板及 x86-64 Android 模拟器。「新手演练」提供《交手与撤离》和 23 场景的《夜雨交班》，两项演练都独立于正式调查的自动存档。可以直接选预设调查员、从 Excel 导入，或在手机上创建人物卡。选择调查员时可指定本局编号或启用「每日同案」。

```powershell
./tools/build-android.ps1 -Godot '路径/Godot_v4.7.2-stable_win64_console.exe'
```

Android 导出复用 Godot 4.7.2 发布模板、Android SDK 和 JDK，并使用当前 Windows 账户专用的签名密钥。签名文件位于 `%LOCALAPPDATA%/TideArchive/signing`，制作覆盖安装的更新时需保留它们。也可提供 Godot 的三项发布签名环境变量。

Windows 版双击 `dist/TideArchive.exe` 即可运行。从源码生成 Windows 版需要 PowerShell 7、Godot 4.7.2 及同版本的 Windows x86-64 发布模板。

```powershell
./tools/build-windows.ps1 -Godot '路径/Godot_v4.7.2-stable_win64_console.exe'
```

Android 构建完成后，`dist` 保留最新 APK 和 `build.log`。构建脚本在 10 GB 项目预算内检查可用空间，并在退出时清除临时产物。

用 Godot 4.7.2 导入 `project.godot` 并按 F5 运行主场景。从命令行启动时，先让编辑器完成资源导入。

```sh
godot --headless --editor --import
godot
```

PDF 提取需要本机的 `pdftotext`，`pdfinfo` 用于自动显示总页数。Debian/Ubuntu 上可用 `poppler-utils`，macOS 上可用 `brew install poppler`。Windows 会从 PATH 查找这些工具，也能复用 Git for Windows 自带的兼容 `pdftotext`（如有）。TXT、Markdown 和 JSON 导入无需额外依赖。

## 导入和游玩

1. 标题页选「内置资料与文件导入」。两份 PDF 和两份 XLSX 人物卡随包提供。两本书共有 424 个原始物理页，可以在手机上全文搜索、跳页、恢复上次页码，或选取最多 60 页文字导入。纯图页保留页码，完整图版可打开或另存 PDF 原件。 [内置资料来源](https://github.com/wohuishuo/tide-archive-godot/commit/61d64616744753070d1c0d37c6fc168ae524c57e)
2. 小说可导入 DOCX 正文、UTF-8 的 TXT、Markdown 或 JSON。旧版 Word .doc 请在 Word 另存为 DOCX。JSON 剧本可编排分支。电脑端 PDF 每次最多导入 60 页。Android 可先将 PDF 转成 DOCX 或 UTF-8 文本。
3. 在调查员选择页选「内置 Excel 人物卡」，可直接使用带预设姓名的人物卡。导入自己的 XLSX 时，请先填好姓名并保存表格。导入读取已保存的数值。调查员也支持 JSON、DOCX、TXT 和 Markdown。
4. 点击或轻触选项。手机可上下滑动查看正文或更多选项。电脑可按数字键选择，按 J 打开笔记。每次选择会自动保存，返回标题后可继续。已有存档时，开启新调查前会提示确认。

导入小说后可选「逐页阅读」「封库之前」或「停播前的信号」。后两种玩法保存原文，将真实摘录编入单独撰写的档案馆或转播站案情，支持使用自建或导入的调查员。想自行指定人物关系、场景和线索，可导入完整分支剧本。 [内容格式](CONTENT_FORMAT.md)

导入文件和存档保存在本机的 Godot 用户数据目录。运行时无需模型 API。

## 验证

发布目录里的 `build.log` 记录当前 APK 的签名、包内文件哈希校验和验收结果。源码中保留了以下可复现的检查。

| 检查脚本 | 实际检查 |
| --- | --- |
| `tests/release_ui.gd` | 通过主场景的按钮坐标操作桌面和竖屏界面，检查真实场景跳转、存读档、勘验、手帐和跨案复查。 |
| `tests/followup_case.gd` | 加 `-- --all-combinations` 枚举五案所有合法结案组合，每种都通过实际选择和存档回放走三种复查结局。 |
| `tests/expedition_soak.gd` | 固定种子连续游玩四份委托，记录行动次数、完整结局、恢复后的骰点及失败种子。 |
| `tests/ui_endurance.gd` | 轮流进入五份委托与两项演练，反复打开笔记、勘验和设置，重建界面并恢复调查，监测遗留节点。 |

完成资源导入后，用临时用户目录跑冒烟测试。Windows 下使用 PowerShell 7。

```powershell
$tideTestData = [IO.Directory]::CreateTempSubdirectory('tide-smoke-')
$tidePreviousAppData = $env:APPDATA
try {
    $env:APPDATA = $tideTestData.FullName
    godot --headless --script res://tests/smoke.gd
} finally {
    $env:APPDATA = $tidePreviousAppData
    $tideTestData.Delete($true)
}
```

Linux 可使用以下命令。

```sh
tide_test_dir="$(mktemp -d)"
trap 'rmdir "$tide_test_dir" 2>/dev/null || rm -rf -- "$tide_test_dir"' EXIT
XDG_DATA_HOME="$tide_test_dir" godot --headless --script res://tests/smoke.gd
```

场景图为本项目生成，音效由程序合成。Noto CJK 修改子集使用 SIL Open Font License。 [字体许可证](art/FONT_LICENSE.txt)

## 参考资料

用户提供的规则书、微信需求转录和接手说明见 [参考资料与交接](references/README.md)。
