# NinebotDash 官方社区主题索引仓库（NinebotDash-Themes）

本仓库是 **NinebotDash** 双端（iOS / Android）应用内「主题市场」的去中心化索引源。  
社区作者**无需把源码和图片提交到本仓库**——只需维护自己的独立 Git 仓库，向本仓库 `repos/` 目录提交一个 5–10 行的 JSON 注册文件 PR，CI 会自动校验、锁定 `commitSha`、计算每文件 `SHA-256` 指纹并发布到 `registry-dist` 分支的 `dist/index.v1.json`。

## 3 步上架你的主题

1. **创建你的主题仓库**（可直接复制本仓库 `template/` 目录，或用主仓库 `python3 Tools/theme_pkg.py init` 生成）：
   - 包含 `theme.json`、`*Theme.swift`、`LICENSE`（GPL-3.0-only）以及可选 `preview.jpg` 与 `assets/*.png`。
   - 强烈建议同时在 **Gitee / GitCode / AtomGit** 配置同步镜像，国内车友下载将秒开直连！
2. **在本地预检与实时预览**：
   ```bash
   python3 Tools/theme_pkg.py validate /path/to/your-theme
   swift run NinebotDashPreview --hot-theme /path/to/your-theme --port 9888
   ```
3. **提交 PR 到本仓库 `repos/<your-github>-<theme_id>.json`**：
   ```json
   {
     "repo": "https://github.com/yourname/ninebot-theme-neon-pulse",
     "subpath": "",
     "ref": "main",
     "mirrors": [
       "https://gitee.com/yourname/ninebot-theme-neon-pulse"
     ]
   }
   ```
   PR 通过 `Verify Theme Submission` 自动检查并合并后，`Publish Registry Index` 会自动刷新 `dist/index.v1.json`，所有车友在 App 内刷新「主题市场」即可一键热加载安装！

## 仓库目录结构

- `repos/`：社区主题注册清单（每个主题一个 `*.json`）
- `template/`：最小可运行主题仓库模板（含响应式 `NeonPulseTheme.swift`）
- `scripts/build_registry.py`：CI 校验与 `dist/index.v1.json` 聚合生成脚本
- `.github/workflows/`：PR 自动校验与 `registry-dist` 索引自动发布流水线
