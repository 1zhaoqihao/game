# 月落铃途 · 四境

Godot 4.7 动作 RPG。Windows 运行 Moonfall-0.2.0-alpha.exe。编辑器导入 project.godot 后按 F5。斜俯视 2D 投影，四个区域连续开放，净化四位守护者后可继续探索。

暂停时左右方向键调整音量，F 切换全屏和窗口。设置保存在用户目录 settings.cfg。

WASD 或方向键移动。按住 J 自动朝近敌连斩，鼠标左键手动瞄准。K 释放月华，空格或右键闪避。命中十次后按 L 释放千樱流星。H 使用药草。M 查看地图，Esc 暂停。倒下后回车复活。

金色标记为首领，绿色表示已净化。宝箱靠近自动拾取。升级回复生命并增加攻击。首领半血后进入狂怒，内圈收至中心时结算攻击。

0.2.0 Alpha 首次启动自动导入旧版 wilds.json。新进度保存在 `%APPDATA%\Godot\app_userdata\Moonfall Wilds` 的 journey_v1.json 和 journey_v1.bak 中。重启后普通怪和未击败的首领重置。出现存档异常时先退出并复制整个目录，保留原始文件。

[玩法设计](docs/GDD.md) · [技术设计](docs/TECH.md) · [制作与发行](docs/PRODUCTION.md) · [测试记录](docs/QA.md)

源码构建在 PowerShell 7 中运行 `./build.ps1 -Godot "Godot 可执行文件完整路径"`。脚本执行战斗、存档与导出包冒烟测试，在 build 生成包含许可声明的 ZIP。0.2 试玩包直接运行 Moonfall-0.2.0-alpha.exe。

运行 `godot --headless --script tests/action.gd` 测试动作规则。创建 build 目录后运行 `godot --headless --export-release Windows`。角色图案和音效由项目脚本生成。引擎许可见 https://godotengine.org/license/ 。
