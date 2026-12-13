# 月落铃途

Godot 4.7 独立单人 RPG。使用 Godot 导入 `project.godot` 后按 F5 运行。Windows 导出使用内嵌资源，中文显示依赖系统字体。

阿澪要寻回失踪的妹妹。沿途开启宝箱、收集遗铃、在泉水边补给。击败右下角钟楼的守护者，挑选祝福并前往下一层。第五层的食月之影在半血时强化。

方向键或 WASD 移动，也可以点击地面寻路。H 使用药草，回车在通关后下楼，Esc 打开菜单。每次行动自动保存至 `user://journey.json`。重新开局会替换存档。

战斗使用数字 1 至 4 或点击指令。铃击积攒 1 点月华，格挡减伤 12 并积攒 2 点。满月消耗 3 点月华，造成两倍攻击伤害并削减两层护甲。破防打断当前敌招，下一次伤害翻倍。

`run.gd` 管理生成、战斗与成长，`data/book.json` 存放关卡和数值，`main.gd` 负责交互、原创像素图形与合成音效。

运行 `godot --headless --script tests/check.gd` 验证规则。创建 build 文件夹后运行 `godot --headless --export-release Windows` 导出。引擎许可见 https://godotengine.org/license/ 。
