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

### v1.5.6

- 新增充电横幅板：充电时复用驻车同款翼片横带 + 切角板，绿色斜纹右滑；未充满主标题轮换「外部电源接触没有异常」「外接电源连接正常」（每条 5 秒），副标题 `EXTERNAL POWER OK` / `EXTERNAL LINK NORMAL`；满电 100% 显示「内部电源充电完毕 / CHARGE COMPLETE」
- 满电后左上 `CHARGING` 标签与右上 `kW · 充電` 退回常规态，功率数字不再强制绿色
- 横幅优先级：0%/无读数耗尽板 > 充电板 > 低电告警板 > 驻车板，同一时刻只出一块
- 充电态电量分段条绿色呼吸、功率区显示充电方向（`kW · 充電`）

### v1.5.5

- 0% / 无读数告警改为与「电量告急」同款的翼片横带 + 切角板：黄黑斜纹右滑铺满两端，板用深红描边 + 呼吸外框，主标题在「能源耗尽」「已达活动时限」之间轮换，副标题 `ENERGY DEPLETED` / `ACTIVE LIMIT`
- 移除旧的同步率表内黄色警戒框；∞ 状态下隐藏同步率底部百分比读数，告警由中央板承担
- 负载 LOAD 条与读数由蓝色改为深红（回收能量仍为绿色）

### v1.5.4

- 低电告警板重做：去掉旧的顶部窄斜纹带 + 全宽英文板，改为与驻车横幅同款的翼片横带——板高 60、贴英雄区底、横贯全宽，黄黑斜纹从左到右循环右滑，铺满两端不断裂
- 横带中央悬浮 252×60 切角板，黑底黄描边 + 呼吸外框，板内主标题「电量告急」（系统字体），副标题 `LOW POWER · INTERNAL`（机械体）
- 驻车横幅同样加上同款右滑斜纹动画；低电报位置与驻车板贴底对齐，0% / 无读数仍让位给 ∞ 警戒框

### v1.5.3

- 电池 0% 或完全无读数时，电量分段条位置同样替换为黄色 `∞` 限制器标记，与同步率表的 ∞ 警戒状态保持一致；大百分比数字保留不动
- 触发判定与同步率表相同：0% 实读数、锁存 0%、或完全无电池读数

### v1.5.2

- ∞ 告警重做：去掉上下横贯斜纹带，改为只在同步率表四周画闪烁的切角警戒框（黄底淡填 + 黄描边），∞ 留在表内，不碰速度表与电量块
- 字体统一：所有拉丁标签、数字、符号改用内置机械体（Chakra Petch 窄身粗体）；含中文的行保留系统字体，避免缺字形出豆腐块

### v1.5.1

- 电池 0% 或完全无读数时，同步率显示 `SYNC: ∞`，标题切换为 `SYNC · LIMIT`，同步条全亮警戒黄
- 英雄区上沿、下沿各拉一条黄色斜纹警戒线，重复 `LIMITER` 字样，随时间呼吸；警戒线只贴槽位边缘，不压速度数字与电量块
- 无读数不按 0% 处理；0% / 无读数状态下低电板让位给警戒线，两层横幅不叠加

### v1.5.0

- 电量 ≤20% 时触发低电量警报：参考原作内部电源警示屏，英雄区顶部横贯危险斜纹带，下方切角面板显示 `ACTIVE TIME REMAINING` 标签、`INTERNAL / MAIN ENERGY SUPPLY SYSTEM` 标题与剩余百分比
- 警报按 5.4 Hz 呼吸闪烁，红琥珀配色；驻车时面板让位给驻车横幅，仅保留顶部斜纹
- 协议不上报剩余续航时间，时间字段保持 `REMAIN --:--` 占位，不伪造倒计时

### v1.4.0

- 左上角新增 `UNIT-02 / PILOT：ASUKA` 点阵标牌，外框细定位角标；电量区标题改为 `INTERNAL BATTERY` 并加 `EST. REMAIN --:--`
- 顶部状态徽章恢复三态：绿 `READY` / 琥珀 `PARK` / 红 `CAUTION`（超 55 km/h 或负载饱和时闪烁）
- 人物层新增战术 HUD：英雄区滚动扫描线、红色四角取景框、头部 AT 力场双六边形（随档位染色、随速度收紧）
- 左侧 `SYNC WAVE` 绿色波形（驻车时平缓、加速时抖动变大），右侧 `TARGET / MAG` 距离读数
- 同步条改名 `SYNCHRONIZATION RATE`，两端加三角标尺，条下左 `LIMITER` 右 `SYNC: xx%`，过热时转红闪烁
- 底部四格表头改为 `RANGE / VELOCITY / MAX SPEED / MISSION TIME`
- 右上新增 `GPS FIX`（绿，导航中）/ `GPS LOST`（黄），7 寸及以上显示 `COORD --` 预留位
- 底边新增故障噪点线（随机闪烁），英雄区下沿加极淡 `NERV` 水印
- 背景新增以人物为中心的近亮远暗光晕，六边形网格中心更亮、向边框沉降

### v1.3.5

- X2 改为人物立绘 `evaconsole_asuka_x2`：白色驾驶服半身，洋红边缘光对应 X2 档位色

### v1.3.4

- X2 回滚为标准二号机全身立绘（`evaconsole_02`）
- 移除不再引用的 `evaconsole_02_strike` 与 `evaconsole_asuka_combat`

### v1.3.3

- X2 立绘改为用户提供的军绿装甲二号机（半身，头到腰）

### v1.3.2

- X2 立绘改为白服半身侧脸（头顶到大腿根），比例 0.677 / 0.760

### v1.3.1

- X2 立绘改为明日香的四分之三侧脸头部特写（红色驾驶服），替换原来的二号机全身像

### v1.3.0

- X1 换成立绘 `evaconsole_asuka_white`：沿用 C 档的插入栓座机构图，驾驶服改为新剧场版 Q 的白色款
- X2 换成立绘 `evaconsole_02_strike`：二号机人形全装战斗姿态，与 F 档的兽化形态区分
- 两张新图沿用同一套 2 倍真机尺寸采样与透明边缘处理

### v1.2.3

- 駐車中面板从 hero 区垂直居中改为贴着 hero 底边（下移约 82 px），不再压住 C 档立绘的脸；P/H 档本来就不画立绘，位置同样安全

### v1.2.2

- 去掉巡航时的 READY 徽章（压在速度数字上方的绿色小牌），PARK 徽章保留

### v1.2.1

- 驻车 H 档判据改为一次性确认：功率进入 30–150 W 且速度 < 1 km/h 并且连续满足 3 秒后即锁存，之后控制器自耗在区间里进出不再重新计时，直到速度超过 3.5 km/h 才复位
- 修掉「功率瞬跳 → 横幅闪灭 → 再等三秒」的反复

### v1.2.0

- 性能：蜂窝底纹从「每格一次描边」改为「整屏一个路径一次描边」。稳态下每帧约 100 次 `strokePath` 降到 1 次，六边形顶点改用预计算偏移，每帧省掉约 1200 次 `sin`/`cos`。换挡扫光的那不到一秒仍按格着色，视觉与之前完全一致
- 瘦身：6 张立绘按真机（848×480）绘制尺寸的 2 倍重新采样，包体 4.9 MB → 2.3 MB（-53%），贴图解码 20.5 MB → 8.8 MB。真机像素下 SSIM 0.9985–0.9989，肉眼无差异
- 功能无增减

### v1.1.10

- 断电型驻车增加「零速零功率」路径：速度 < 0.5 km/h 且功率读数在 ±5 W 内也判定为断电驻车，用来覆盖不上报锁位（`0x01:0xB2` 返回 nil）的控制器
- 该路径与「等红灯通电怠速」重叠，靠 `evaParkDeploy` 的 latch 兜底：只要 `vehicleMainPowerOn` 仍为 true，请求在同一帧就被丢弃
- 功率必须是明确读数，缺数据（nil）不算 0 W，避免 BLE 断流时误亮

### v1.1.9

- 驻车 H 档判据放宽：速度阈值由 `<= 0.5` 改为 `< 1.0` km/h，功率区间由 30–100 W 改为 30–150 W，连续 3 秒仍不变
- 高功率段覆盖到 150 W 后，原地怠速自耗偏高的车型（如改装后控制器待机偏大）也能正确触发驻车面板

### v1.1.8

- 新增「AT 力場干涉」过渡：换人或立绘首次出场时，速度区展开三圈错峰六边形力场，数字在干涉峰上断信号再重连
- 力场环：三圈六边形自中心外扩（半径 0.26→0.66 倍字高），每圈滞后 0.18 个进度单位，透明度随扩张线性衰减，0.42 s 走完
- 信号中断：前 2/3 区间内用方波门（`dRem(sweep * 11, 2) > 1`）把数字切断两次，切断瞬间字形转为琥珀色，读起来像终端掉同步而不是调暗
- 四角括号同步收拢，框住正在重算的数值；`KM/H 時速` 在扫描期间压暗到 55%
- 只在换人／出场瞬间触发一次，巡航零开销（`sweepA <= 0.02` 时全部跳过）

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

1. **断电型**：`vehicleMainPowerOn == false` 且速度 < 2.5 km/h。脚撑放下会切断整车电源，连一条就是它。若车型压根不报这个锁位（字段为 nil），补一条静默断电判据：速度 < 0.5 km/h 且功率读数明确落在 ±5 W 内。
2. **H 档型**：速度 < 1 km/h、功率稳定落在 30–150 W、且连续保持 3 秒。

第 2 条对应 H 档驻车——控制器仍然通电，只是留了一点自耗维持。起始时刻记在 `EvaParkTimeline.trickleSince`，任一条件中断立即清零重计。

同一个横幅还要抗住断电：车辆断电后 BLE 会在几秒内断开、字段清空，所以判定一旦成立就 latch 住，直到速度 > 3.5 km/h 或「通电且不在小功率状态」才释放。

**误判提醒**：即便收到 30–150 W，等红灯时若控制器自耗恰好落在这个区间、速度归零，三秒后同样会亮出驻车面板。三个阈值都在 `evaParkTrickle` 里，可按实车再调。
