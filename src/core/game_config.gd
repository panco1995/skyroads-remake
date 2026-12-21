class_name GameConfig
extends RefCounted

# ============================================================
# SkyRoads 复刻 —— 全局可调参数
# 所有手感相关的数值都集中在这里，方便按 GDD 第 2/5 章调参。
# ============================================================

# ---------- 世界尺度 ----------
const TILE := 4.0                 # 一个网格块的世界尺寸（米）
const TIER_HEIGHT := 1.8          # 每个高度层级的高度
const OBSTACLE_HEIGHT := 2.8      # 站在平台上的方块高度
const TUNNEL_OPENING := 5.0       # 隧道开口净高
const SKIRT_DEPTH := 1.7          # 赛道边缘悬垂厚度
const ROAD_COLS := 5              # 默认横向列数

# ---------- 运动 ----------
const DEFAULT_GRAVITY := 500.0    # GDD 原版资料中的典型默认值
const GRAVITY_SCALE := 0.06       # 配置重力值 → m/s²
const JUMP_IMPULSE := 13.5        # 起跳垂直初速
const MAX_SPEED := 18.0           # 纵向最高速度
const ACCEL := 13.0               # 常规加速度
const BRAKE := 19.0               # 常规减速度
const IDLE_DRAG := 2.6            # 松开油门后的自然减速
const BOOST_ACCEL := 27.0         # Boost 地面的额外推力
const LATERAL_MAX := 9.0          # 横向最高速度
const LATERAL_ACCEL := 40.0       # 横向加速度
const LATERAL_FRICTION_NORMAL := 20.0
const LATERAL_FRICTION_ICE := 1.2
const LATERAL_FRICTION_STICKY := 55.0
const COYOTE_TIME := 0.12         # 离开平台后仍可起跳的宽容时间
const JUMP_BUFFER := 0.12         # 落地前提前按跳的缓存时间
const JUMP_CUT_MULT := 2.2        # 松开跳跃键后的额外下坠倍率
const AUTO_REJUMP_WHILE_HELD := true   # 按住跳跃键可连续起跳（GDD 2.2 待实机核对项）
const FALL_DEATH_Y := -22.0       # 低于该高度判定坠落

# ---------- 坐标约定 ----------
# 赛道沿世界 +Z 延伸，摄像机在飞船后方朝 +Z 俯视。
# 由 look_at 的基向量可知：屏幕右方向 = 世界 -X。
# 因此「玩家按右键」对应世界 -X，横向移动统一乘这个系数。
const SCREEN_RIGHT_X := -1.0

# ---------- 船体 ----------
const SHIP_LENGTH := 3.4
const SHIP_WIDTH := 2.4
const SHIP_HEIGHT := 1.2

# ---------- 资源 ----------
const MAX_FUEL := 100.0
const MAX_OXYGEN := 100.0
const FUEL_IDLE_DRAIN := 1.7      # 静止时的最低燃料消耗
const FUEL_PER_SPEED := 0.15      # 每单位速度额外燃料消耗
const OXYGEN_DRAIN := 2.6         # 氧气按时间消耗
const SUPPLY_FUEL := 38.0
const SUPPLY_OXYGEN := 38.0
const LOW_RESOURCE_RATIO := 0.25  # 低资源警告阈值

# ---------- 表面 ----------
const BURN_SAFE_EDGE := 1.6       # 燃烧格中央危险区的内缩边距（贴边可通过）
const LOW_FUEL_SPAWN := 0.0

enum Surface {
	NORMAL,
	SLIPPERY,
	TRICKY,
	STICKY,
	BOOST,
	BURNING,
	SUPPLIES,
	OBSTACLE,
	TUNNEL,
	GAP,
}

# 关卡 ASCII 网格字符 → (地面类型, 高度层级)
#   .  普通      ,  冰面      %  黑色(难辨)  s  粘性
#   b  加速      !  燃烧      +  补给        x  方块
#   T  终点隧道   (空格) 缺口
# 大写 / 符号变体表示抬高一层（:  <  &  S  B  R  =  X  U）
const CHAR_TABLE := {
	".": [Surface.NORMAL, 0],
	":": [Surface.NORMAL, 1],
	";": [Surface.NORMAL, 2],
	",": [Surface.SLIPPERY, 0],
	"<": [Surface.SLIPPERY, 1],
	"%": [Surface.TRICKY, 0],
	"&": [Surface.TRICKY, 1],
	"s": [Surface.STICKY, 0],
	"S": [Surface.STICKY, 1],
	"b": [Surface.BOOST, 0],
	"B": [Surface.BOOST, 1],
	"!": [Surface.BURNING, 0],
	"R": [Surface.BURNING, 1],
	"+": [Surface.SUPPLIES, 0],
	"=": [Surface.SUPPLIES, 1],
	"x": [Surface.OBSTACLE, 0],
	"X": [Surface.OBSTACLE, 1],
	"T": [Surface.TUNNEL, 0],
	"U": [Surface.TUNNEL, 1],
	" ": [Surface.GAP, 0],
}

# ---------- 配色 ----------
const COLOR_NORMAL := Color(0.27, 0.29, 0.34)
const COLOR_SLIPPERY := Color(0.82, 0.88, 0.96)
const COLOR_TRICKY := Color(0.035, 0.035, 0.045)
const COLOR_STICKY := Color(0.11, 0.34, 0.14)
const COLOR_BOOST := Color(0.38, 0.74, 0.26)
const COLOR_BURNING := Color(0.66, 0.15, 0.18)
const COLOR_SUPPLIES := Color(0.20, 0.45, 0.92)
const COLOR_OBSTACLE := Color(0.66, 0.40, 0.15)
const COLOR_TUNNEL := Color(0.30, 0.30, 0.38)

static func surface_color(surface: int) -> Color:
	match surface:
		Surface.NORMAL: return COLOR_NORMAL
		Surface.SLIPPERY: return COLOR_SLIPPERY
		Surface.TRICKY: return COLOR_TRICKY
		Surface.STICKY: return COLOR_STICKY
		Surface.BOOST: return COLOR_BOOST
		Surface.BURNING: return COLOR_BURNING
		Surface.SUPPLIES: return COLOR_SUPPLIES
		Surface.OBSTACLE: return COLOR_OBSTACLE
		Surface.TUNNEL: return COLOR_TUNNEL
	return Color(0.5, 0.0, 0.5)


static func surface_name(surface: int) -> String:
	match surface:
		Surface.NORMAL: return "普通地面"
		Surface.SLIPPERY: return "冰面"
		Surface.TRICKY: return "黑色地面"
		Surface.STICKY: return "粘性地面"
		Surface.BOOST: return "加速地面"
		Surface.BURNING: return "燃烧地面"
		Surface.SUPPLIES: return "补给"
		Surface.OBSTACLE: return "方块"
		Surface.TUNNEL: return "终点隧道"
		Surface.GAP: return "缺口"
	return "未知"
