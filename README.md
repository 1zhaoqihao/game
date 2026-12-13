# 月落铃途 · 四境

Godot 4.7 动作 RPG。Windows 运行 MoonfallWilds.exe。编辑器导入 project.godot 后按 F5。斜俯视 2D 投影，四个区域连续开放，净化四位守护者后可继续探索。

WASD 或方向键移动。按住 J 自动朝近敌连斩，鼠标左键手动瞄准。K 释放月华，空格或右键闪避。命中十次后按 L 释放千樱流星。H 使用药草。M 查看地图，Esc 暂停。倒下后回车复活。

金色标记为首领，绿色表示已净化。宝箱靠近自动拾取。升级回复生命并增加攻击。位置、成长、药草、宝箱和首领进度自动保存到 `user://wilds.json`。重新启动后普通怪物重置。

运行 `godot --headless --script tests/action.gd` 测试动作规则。创建 build 目录后运行 `godot --headless --export-release Windows`。角色图案和音效由项目脚本生成。引擎许可见 https://godotengine.org/license/ 。
