## MODIFIED Requirements

### Requirement: Minimum Touch Target Size
UE 5.9 `TideUI`（UMG + CommonUI）全部可交互按钮与菜单行 SHALL 满足 Android 48dp 标准（1080×1920 >= 144px），并同步修复结局面板首帧重叠与对话框第 4 行纵向裁剪。

#### Scenario: Auditing interactive controls on portrait viewport
- **WHEN** 运行移动端 UI 尺寸巡检脚本
- **THEN** 主交互控件高度均不低于基准阈值且无截断溢出

#### Scenario: Rendering ending panel and dialogue in UE 5.9
- **WHEN** 玩家在 1080×1920 Android 竖屏进入结局面板与长对话
- **THEN** 首帧无徽章标题重叠，第 4 行文字完整可见不被裁剪
