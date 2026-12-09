## 主题注册信息 / Theme Submission

- **主题名称与 ID**：
- **作者独立仓库地址**：（例如 `https://github.com/yourname/ninebot-theme-xxx`）
- **国内镜像地址（强烈推荐）**：（可选，如 Gitee / GitCode / AtomGit 镜像地址）
- **主题简介与适配范围**：（说明视觉风格、适配品牌/屏幕尺寸，建议在此贴 1 张预览图）

## 提交前检查 / Checklist

- [ ] 本 PR 仅在 `repos/` 下新增/更新了对应的 JSON 注册文件（**未将主题 `.swift` 源码或图片提交到本索引仓**）
- [ ] 已使用主仓 `python3 Tools/theme_pkg.py validate <主题目录>` 校验通过（无保留 ID 冲突、配额与图片尺寸合规）
- [ ] 已使用 `NinebotDashPreview --hot-theme` 或真机实测确认渲染无遮挡/报错，支持导航让位与纯 GPS 模式
- [ ] `authorUrl` 仅填写 GitHub 个人主页（无微信/QQ/商业引流链接）

## 原创与 GPL-3.0-only 开源确认

- [ ] 本主题为本人原创（或本人拥有完整著作权并有权以 `GPL-3.0-only` 开源），不含未经授权的第三方动漫/游戏 IP、车企商标 Logo 或商业水印，主题仓库已附 `LICENSE`（GPL-3.0-only）。
