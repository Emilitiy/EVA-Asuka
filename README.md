# EVA 终端 · NERV 座舱（NinebotDash 热加载主题）

九号电动车仪表 App [NinebotDash](https://github.com/zyfzsi/NinebotDash) 的热加载主题，FluxVM 沙盒运行，改完推上去就能更新，不用重新打包 App。

- 主题 id：`eva_nerv_console`
- 作者：Duang
- 需要 App：v1.7.0 及以上（热加载从 v1.7.0 开始支持）
- 协议：GPL-3.0-only

## 目录结构

```
.
├── theme.json                 # 主题清单（Schema v1）
├── EvaNervConsole.swift      # 主题源码，入口 drawEvaConsoleTheme
├── preview.jpg                # 市场卡片预览图 848×480
├── LICENSE                    # GPL-3.0
└── assets/                    # 6 张档位立绘
    ├── evaconsole_asuka_school.png    # A 档
    ├── evaconsole_asuka_casual.png    # E 档
    ├── evaconsole_asuka_coast.png     # C 档（金属插入栓座机）
    ├── evaconsole_02_berserk.png      # F 档（二号机全幅）
    ├── evaconsole_asuka_combat.png    # X1 档
    └── evaconsole_02.png              # X2 档
```

## 本地预览

在 NinebotDash 仓库目录下执行，`--hot-theme` 传**本目录的绝对路径**，保存 `.swift` 后 0.5 秒自动热重载：

```
cd ~/Desktop/NinebotDash
swift run NinebotDashPreview --hot-theme ~/Desktop/eva-console-hot --port 9888
```

浏览器打开 `http://127.0.0.1:9888`。

导出多工况静态图检查：

```
swift run NinebotDashPreview --hot-theme ~/Desktop/eva-console-hot --dump-states ./preview_out
```

打包成离线安装包：

```
python3.12 Tools/theme_pkg.py validate ~/Desktop/eva-console-hot
python3.12 Tools/theme_pkg.py pack ~/Desktop/eva-console-hot -o ./eva_nerv_console-v1.1.5.ndtheme
```

## 上传到自己的仓库

1. 在 GitHub 新建**公开**仓库，例如 `NineBot-theme-eva-asuka`，不要勾选任何初始化文件。

2. 把本目录的**内容**（不是目录本身）作为仓库根推上去：

```
cd ~/Desktop/eva-console-hot
git init
git add .
git commit -m "feat: EVA 终端 v1.1.5"
git branch -M main
git remote add origin https://github.com/Emilitiy/NineBot-theme-eva-asuka.git
git push -u origin main
```

3. 确认仓库根能看到 `theme.json`。如果 `theme.json` 在子目录里，导入时要带 `#子目录`。

## 在 App 里导入

打开 NinebotDash → 底部「主题画廊」→ 右上角进入「主题市场 / 导入」→ 选 **Git 仓库**，输入下面任意一种：

```
Emilitiy/NineBot-theme-eva-asuka
```

```
https://github.com/Emilitiy/NineBot-theme-eva-asuka
```

带版本或子目录时：

```
github:Emilitiy/NineBot-theme-eva-asuka@main
github:Emilitiy/NineBot-theme-eva-asuka@main#themes/eva
```

也支持 Gitee / GitCode / AtomGit，把前缀换成 `gitee:` / `gitcode:` / `atomgit:` 即可。装好后在主题库里选「EVA 终端」使用。

## 怎么更新

改完源码直接：

```
git add -A && git commit -m "tweak: ..." && git push
```

App 每次启动会在后台静默比对仓库里 `theme.json` 的版本号和入口源码的 SHA-256，发现变化后在首页顶部弹「发现 1 个主题有更新 · 一键更新」。也可以进「主题库」，右上角按钮会高亮成「可更新(1)」。

改 `theme.json` 里的 `version` 字段（`1.0.0` → `1.0.1`）比只改代码更容易识别，建议每次有实际改动都递增。

## 更新记录

### v1.1.6

- 修复真机上功率读数间歇性消失：BLE 侧在 3 秒无更新后会把 `vehiclePowerWatts` 清空，主题原本据此把整个功率区让给 G 值。现在只要有非零历史值且蓝牙在线，就继续显示该读数（透明度 0.55），单位行改为 `kW · 保持` 以示区分；真实 0 W 待机仍会正常切回 G 值
- 修复电量读数间歇性变成 `--`：电量有 15 秒新鲜度窗口，BMS 静默时会掉。新增跨帧锁存，保持值前加 `~` 标记（如 `~76%`），恢复实时值后自动去掉
- 顺带修正一个旧问题：只有电压没有百分比时，原来会显示 `0%`，现在显示 `--` 或锁存值

### v1.1.5

- 氮气警报带标题「AT 力場 · 展開」从带高中线（`bandH * 0.50`）下移到 `bandH * 0.78`，避开加高后带子上半部分的空档
- 速度数字改用机甲字体 `DashFontDesign.mecha`（Chakra Petch Bold，取不到时退回 DIN Condensed Bold），并加约 3° 前倾（`skew: 0.055`）
- 速度数字字距由 `-2.0` 放宽到 `-1.0`，适配机甲体的窄字身
- 底部 `KM/H 時速` 仍用系统字体，机甲体只作用于数字，避免整屏字形同质化

## 上架官方市场（可选）

想让全网车友在「主题市场」里直接搜到，向 [zyfzsi/NinebotDash-Themes](https://github.com/zyfzsi/NinebotDash-Themes) 的 `repos/` 提交一个注册文件 `repos/emilitiy-eva_nerv_console.json`：

```json
{
  "repo": "https://github.com/Emilitiy/NineBot-theme-eva-asuka",
  "subpath": "",
  "ref": "main",
  "mirrors": []
}
```

PR 合并后 CI 会锁定 commit SHA、为每个文件生成 SHA-256 并发布索引，索引每 6 小时自动巡检一次你的仓库。

## 已知限制

FluxVM 沙盒没有墙钟（`Date`）也没有 `squareRoot`，主题已针对性地改写：

- 动画时间源改为按帧累加 `ctx.fx.dt`，并新增 `EvaClock` 驱动同步率条的呼吸相位
- `ctx.fx.didSnap` 为真（BLE 断包、帧间隔超 2 秒）时，驻车横幅与立绘直接跳到终态，而不是冻在半展开
- 4 处 `.squareRoot()` 换成手写牛顿迭代 `evaSqrt`
- 元组返回与强制解包全部改为单值返回 / `if let`

所以脚撑放下瞬间如果立刻断连，看到的是已经展开好的「駐車中」面板，不是完整播放的动画。

## 驻车判定

BLE 回包里没有脚撑字段，所以「駐車中」只能靠静止特征推断，两条任一成立即触发：

1. **断电型**：`vehicleMainPowerOn == false` 且速度 < 2.5 km/h。脚撑放下会切断整车电源，连一条就是它。
2. **H 档型**：速度 ≤ 0.5 km/h、功率稳定落在 30–100 W、且连续保持 3 秒。

第 2 条对应 H 档驻车——控制器仍然通电，只是留了一点自耗维持。起始时刻记在 `EvaParkTimeline.trickleSince`，任一条件中断立即清零重计。

同一个横幅还要抗住断电：车辆断电后 BLE 会在几秒内断开、字段清空，所以判定一旦成立就 latch 住，直到速度 > 3.5 km/h 或「通电且不在小功率状态」才释放。

**误判提醒**：即便收到 30–100 W，等红灯时若控制器自耗恰好落在这个区间、速度归零，三秒后同样会亮出驻车面板。三个阈值都在 `evaParkTrickle` 里，可按实车再调。
