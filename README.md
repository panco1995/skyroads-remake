# SkyRoads 核心玩法复刻

以 1993 年 DOS 游戏 **SkyRoads** 为玩法基准的 3D 重制版。目标不是"受启发的新玩法"，而是把原版的核心体验
—— 驾驶飞船沿悬空道路前进，靠左右移动、加减速和跳跃，在燃料与氧气耗尽前避开缺口、障碍与危险地面，
最终正确驶入终点隧道 —— 完整还原。

规则设计依据见目录下的 `SkyRoads核心玩法复刻_GDD_V1.0.docx`。

![主菜单](shots/menu.png)

---

## 运行

需要 Godot **4.8**（Forward Mobile 渲染器已配好）。

```bash
# 用编辑器打开
godot --path .

# 直接运行
godot --path . --path . --   # 或者直接运行项目
```

首次打开时 Godot 会导入 `data/levels/*.json`（纯数据，无需导入器）。

---

## 操作

| 按键 | 功能 |
| --- | --- |
| `←` / `A` | 左移（有惯性，冰面几乎停不住） |
| `→` / `D` | 右移 |
| `↑` / `W` | 加速 |
| `↓` / `S` | 减速 |
| `Space` / `J` | 跳跃（按住可连续起跳） |
| `Esc` / `P` | 暂停 |
| `R` | 重新开始本关 |

所有按键都能在「设置」里重映射（设置面板在主菜单和暂停菜单里都能打开）。

---

## 核心规则

### 胜负条件

* **胜利**：必须把飞船开进终点隧道的开口里。**从隧道顶上跳过去不算通关**，会直接判失败。
* **失败**：正面撞上障碍 / 掉进缺口 / 踩到燃烧区 / 燃料耗尽 / 氧气耗尽 / 冲过终点隧道。
* 失败后无限次重试当前道路，没有传统 Game Over。

### 双资源

* **燃料**：基础消耗 + 速度相关消耗（`1.7 + 0.15 × 速度` 每秒）。飞得越快越费油，所以不能无脑贴满速。
* **氧气**：纯时间消耗（`2.6`/秒），构成关卡的时限压力。
* 两者独立结算，蓝色补给块同时补满两种资源。

### 七类地面

| 字符 | 地面 | 效果 |
| --- | --- | --- |
| `.` | 普通 | 无特殊效果 |
| `,` | 冰面 | 横向摩擦几乎为 0，刹不住；加速减速都变钝 |
| `%` | 黑色 | 视觉伪装：从上方几乎看不出与普通地面的区别，靠侧面轮廓辨认 |
| `s` | 粘性 | 刹车极快、加速极慢 |
| `b` | 加速带 | 持续把速度推向上限 |
| `!` | 燃烧 | 格子的**中央**是致命区，贴着格子左右边缘可以通过 |
| `+` | 补给 | 恢复燃料与氧气 |
| `x` | 方块 | 站在路面上的实体障碍，正面撞上即失败（可以跳上去） |
| `T` | 终点隧道 | 驶入即通关 |

### 重力

每关独立配置（`Gravity`），重力越大跳得越低、滞空越短。

| 重力 | 滞空 | 跳高 | 最远跳距 |
| --- | --- | --- | --- |
| 280 | 1.58s | 5.4m | 28.6m（7 格） |
| 500（默认） | 0.90s | 3.0m | 16.2m（4 格） |
| 900 | 0.50s | 1.7m | 9.0m（2 格） |

### 坐标系约定（重要）

赛道沿**世界 +Z** 延伸，摄像机在飞船后方朝 +Z 俯视。由 `look_at` 的基向量可知：

* **屏幕右 = 世界 −X**
* 屏幕左 = 世界 +X

所以「按右键」对应的世界位移是 −X。代码里用 `GameConfig.SCREEN_RIGHT_X = -1.0` 统一处理，
横向移动、侧倾动画、自动驾驶都按这个约定走。改镜头时别忘了这条。

---

## 目录结构

```
project.godot            Godot 4.8 项目配置（主场景 res://scenes/main.tscn）
scenes/main.tscn         唯一场景，入口挂在 src/main.gd
src/
  main.gd                主菜单 ⇄ 游戏会话调度
  core/
    game_config.gd       ★ 全部手感参数集中在这里
    input_setup.gd       运行时注册输入动作 + 重映射
    level_data.gd        单条道路的数据结构
    level_library.gd     加载 data/levels/*.json
    save_data.gd         本地存档（进度 / 最佳成绩 / 设置）
  world/
    track.gd             赛道网格：网格查询 + 程序化路面网格生成
    ship.gd              飞船运动模型（速度 / 横向 / 跳跃 / 碰撞）
    surface_behavior.gd  七类地面的行为表
    space_scenery.gd     天空、星球、星场、灯光
  game/
    game_session.gd      一局游戏的运行时：装比赛道 / 飞船 / 相机 / HUD
    resource_manager.gd  燃料与氧气
  ui/
    hud.gd               速度表 / 燃料 / 氧气 / 进度 / 重力
    menu_screen.gd       主菜单 + 关卡选择
    pause_menu.gd        暂停界面
    result_panel.gd      通关 / 失败结算
    settings_panel.gd    音量 / 按键 / 清除进度
    ui_theme.gd          统一字体与配色
  dev/
    autopilot_bot.gd     自动驾驶策略（验证与截图用）
data/levels/area01..10.json  30 条道路的设计数据
tools/
  autopilot.gd           离线自动通关验证器
  selftest.gd            数据 / 物理 / 存档自检
shots/                   运行截图
```

---

## 关卡数据格式

每条道路是一个 5 列的 ASCII 网格，一行一个网格块（一个块 = 4 米）：

```json
{
  "id": "A01_R03", "area": 1, "road": 3, "title": "登台跳远",
  "gravity": 500,
  "rows": [
    ".....",
    ".. ..",
    "..:..",
    "TTTTT"
  ]
}
```

* 空格 = 缺口，`T` = 终点隧道，`:` = 抬高一层的高台。
* 大写 / 符号变体（`S` `B` `R` `=` `X` `U` `<` `&`）表示该类型抬高一层。
* **最后一行必须是终点隧道**；中间出现的隧道是**假隧道**，驶入不会通关。
* 区域主题写在 `areaXX.json` 的 `theme` 字段里，自动合并给该区域的 3 条道路。

改关卡只要编辑 JSON，不用碰代码。

---

## 调参

手感相关的数字全在 `src/core/game_config.gd`：

```gdscript
const TILE := 4.0            # 网格块尺寸
const DEFAULT_GRAVITY := 500.0
const GRAVITY_SCALE := 0.06  # 配置重力值 → m/s²
const JUMP_IMPULSE := 13.5   # 起跳垂直初速
const MAX_SPEED := 18.0
const ACCEL := 13.0
const BRAKE := 19.0
const LATERAL_MAX := 9.0
const FUEL_IDLE_DRAIN := 1.7
const FUEL_PER_SPEED := 0.15
const OXYGEN_DRAIN := 2.6
```

GDD 第 2.1 / 5 章提到的"原版资料中 500 作为典型默认值，具体范围需通过原版实机标定"，
当前参数是在**缺少原版实机对照**的前提下按手感合理性取的基准值，都做成了常量方便替换。

---

## 验证工具

```bash
# 1) 自动通关验证：用自动驾驶机器人跑完 30 条道路，检查缺口宽度/重力/资源是否自洽
godot --headless --path . --script res://tools/autopilot.gd

# 2) 自检：关卡数据、主题合并、物理基准、按键、存档
godot --headless --path . --script res://tools/selftest.gd

# 3) 截图：指定关卡 / 界面，让机器人开一段后截图退出
godot --path . -- "--capture=A05_R02|8.0|res://shots/burn.png"
godot --path . -- "--capture=menu|2|res://shots/menu.png"
godot --path . -- "--capture=levels|2|res://shots/levels.png"
godot --path . -- "--capture=result:A01_R01|5|res://shots/result.png"
godot --path . -- "--capture=pause:A01_R02|4|res://shots/pause.png"
godot --path . -- "--capture=settings|2|res://shots/settings.png"
godot --path . -- "--capture=xpos:A01_R01|2|res://shots/xpos.png|6.0"   # 把飞船放到世界 x=6，验证左右方向
```

当前状态：自动通关 **30 / 30**，自检 **27 / 27**（含左右方向回归测试）。

---

## 与 GDD 的对应关系

| GDD 章节 | 落地情况 |
| --- | --- |
| 0 复刻边界 | 保留了速度可控 / 左右移动 / 跳跃 / 燃料+氧气双资源 / 平台类型 / 缺口障碍假隧道 / 必须驶入隧道通关 / 原版关卡结构；未加入多人、改装成长、随机地图 |
| 1 原版游戏循环 | 选择区域→读取重力与地图→驾驶→跳跃→补给→驶入隧道→结算，失败即重试 |
| 2 控制与运动模型 | `ship.gd` 独立实现 ForwardSpeed / LateralVelocity / JumpVelocity / Gravity，燃料与氧气消耗曲线分离 |
| 3 七类地面 | `surface_behavior.gd` + 独立视觉，全部按原规则实现 |
| 4 地图与关卡结构 | 5 列离散网格 + 高度层级 + 隧道标记，30 条道路逐关手工设计（非随机生成） |
| 5 重力与可达性 | 每关独立重力，滞空/跳高随重力变化；已用自动通关验证每关缺口与重力匹配 |
| 6 资源与失败 | 燃料/氧气独立结算，撞击、坠落、燃烧、资源耗尽、冲过隧道均能正确失败 |
| 7 关卡与进度 | 10 区域 × 3 道路 = 30 关，逐关记录重力与机制组合 |
| 8 现代化 UI | 速度表 / 燃料 / 氧气 / 进度 / 重力五项 HUD，现代菜单、音效位（未接）、存档与设置 |
| 9 工程系统拆分 | VehicleMotion→`ship.gd`、GravityProfile→`game_config.gd`、SurfaceBehavior→`surface_behavior.gd`、ResourceManager→`resource_manager.gd`、TrackRuntime→`track.gd`、CollisionResolver→`track.gd` 网格查询、LevelFlow→`game_session.gd`、HUD→`hud.gd`、LevelDataImporter→`level_library.gd` |
| 10 开发顺序 | 原型 0.1–0.6 的功能点已全部落地并通过自动验证；内容阶段 30 关已完成；现代化阶段完成模型/灯光/粒子/UI，音效与手柄尚未接入 |
| 11 验收标准 | 控制、速度跳跃关系、七类地面、双资源、失败分支、隧道判胜、30 关结构均已实现并可验证 |

### 故障排查

| 现象 | 原因与处理 |
| --- | --- |
| 启动后一片灰屏 | 先用 `godot --path .` 从终端跑——这条路径已验证正常。如果只有编辑器里灰屏，说明编辑器会话是旧的（这个编辑器从项目还是空壳的时候就一直开着），**关掉项目重新打开**（或直接重启编辑器）即可。Godot 需要重新扫描 `src/` 才会注册 `class_name` 全局类，旧会话里 `main.gd` 会解析失败并只显示灰屏。 |
| 关卡数据加载失败 | `res://data/levels/` 下缺 `area01..area10.json`，此时菜单会直接显示红色错误提示而不是空白。 |
| 中文显示成方块 | 代码里挂的是 `SystemFont` + 系统中文字体（苹方 / 微软雅黑），换系统可能需要调整 `UITheme.FONT_CANDIDATES`。 |

### 明确的取舍与待办

1. **参数未经原版实机标定**。GDD 反复强调"需以实际运行的目标 DOS 版本画面和行为为最终依据"，
   当前所有手感常量都是自洽的基准值，实机对照后应整体回调 `game_config.gd`。
2. **燃烧区的判定采用"中央致命、贴边可通过"**，且判定用的是飞船中心点而非包围盒——
   原版的确切边界规则待实机确认。
3. **碰撞不使用物理引擎**，全部基于网格查询手工判定。这样更容易对齐原版的正面 / 侧面差别，
   代价是高精度碰撞体（球 / 胶囊）无法表现。
4. **音效与手柄未接入**。项目内没有任何音频素材，目前是静音运行。
5. **关卡长度约 60–80 行**（满速约 15 秒，正常节奏 25–40 秒），短于原版单条道路的长度，
   扩充关卡只需要往 JSON 里继续加行。
6. **模型与贴图全部程序化生成**（Box / Sphere 组合 + 顶点色），没有使用外部美术资源。
