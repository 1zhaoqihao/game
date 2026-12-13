# 幽灯神隐

从仓库根目录执行 `npm ci`、`npm run dev`，打开 `/?shrine`。提交前运行 `npm test` 和 `npm run build`，同步更新 docs/ROADMAP.md。

规则保持独立于 DOM。平衡参数放 data/shrine.json，随机过程使用传入种子。修改规则时补充 tests/shrine.test.js。玩法和技术选择参见 docs/GDD.md 与 docs/DECISIONS.md。
