# 潮痕档案

用 Godot 4 制作的中文 2D 离线互动阅读工具。支持按页导入 PDF、导入纯文本小说、加载 JSON 分支剧本，并用选项、D100 检定和调查笔记组织游玩。

## 打开游戏

用 Godot 4.7.2 导入 `project.godot` 并按 F5 运行主场景。从命令行启动时，先让编辑器完成资源导入。

```sh
godot --headless --editor --import
godot
```

PDF 功能依赖本机 Poppler 的 `pdftotext` 和 `pdfinfo`。Debian/Ubuntu 上安装 `poppler-utils`，macOS 上可用 `brew install poppler`，Windows 需安装 Poppler 并把其工具目录加入 PATH。TXT、Markdown 和 JSON 导入无需额外依赖。

## 导入和游玩

1. 在标题界面选「导入文档或剧本」，或将单个文件拖到标题界面。
2. PDF 按阅读器显示的物理页码导入，每次最多 60 页。扫描件可先做本地 OCR。TXT、Markdown 用 UTF-8。JSON 剧本可以配置独立的选项、判定、线索与结局。
3. 选调查员即可开始，也可以导入多张 JSON、TXT 或 Markdown 人物卡。分支剧本可以把当前调查员的姓名和职业写进场景。
4. 点击选项或按数字键选择。按 J 打开笔记。每次选择会自动保存，返回标题后可继续。

文档模式保留抽取的正文，在段落之间加入复核检定、随机事件和阅读记录选项。逐场景的剧情分支、角色登场和叙事结局需由作者在 JSON 剧本中标明。项目包含可直接导入的字段模板。 [内容格式](CONTENT_FORMAT.md)

导入文件和存档保存在本机的 Godot 用户数据目录。运行时无需模型 API。

## 验证

```sh
tide_test_dir="$(mktemp -d)"
XDG_DATA_HOME="$tide_test_dir" godot --headless --script res://tests/smoke.gd
```

场景图为本项目生成，音效由程序合成。Noto CJK 修改子集使用 SIL Open Font License。 [字体许可证](art/FONT_LICENSE.txt)

## 参考资料

用户提供的规则书、微信需求转录和接手说明见 [参考资料与交接](references/README.md)。
