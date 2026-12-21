class_name SurfaceBehavior
extends RefCounted

# 七类地面行为表（GDD 第 3 章）。
# 每类地面：横向摩擦、加速倍率、减速倍率、额外推力、是否影响响应曲线。

const FRICTION := {
	GameConfig.Surface.NORMAL: GameConfig.LATERAL_FRICTION_NORMAL,
	GameConfig.Surface.SLIPPERY: GameConfig.LATERAL_FRICTION_ICE,
	GameConfig.Surface.TRICKY: GameConfig.LATERAL_FRICTION_NORMAL,
	GameConfig.Surface.STICKY: GameConfig.LATERAL_FRICTION_STICKY,
	GameConfig.Surface.BOOST: GameConfig.LATERAL_FRICTION_NORMAL,
	GameConfig.Surface.BURNING: GameConfig.LATERAL_FRICTION_NORMAL,
	GameConfig.Surface.SUPPLIES: GameConfig.LATERAL_FRICTION_NORMAL,
	GameConfig.Surface.OBSTACLE: GameConfig.LATERAL_FRICTION_NORMAL,
	GameConfig.Surface.TUNNEL: GameConfig.LATERAL_FRICTION_NORMAL,
}

const ACCEL_MULT := {
	GameConfig.Surface.NORMAL: 1.0,
	GameConfig.Surface.SLIPPERY: 0.85,
	GameConfig.Surface.TRICKY: 1.0,
	GameConfig.Surface.STICKY: 0.45,
	GameConfig.Surface.BOOST: 1.0,
}

const BRAKE_MULT := {
	GameConfig.Surface.NORMAL: 1.0,
	GameConfig.Surface.SLIPPERY: 0.85,
	GameConfig.Surface.TRICKY: 1.0,
	GameConfig.Surface.STICKY: 2.6,
	GameConfig.Surface.BOOST: 1.0,
}


static func friction(surface: int) -> float:
	return FRICTION.get(surface, GameConfig.LATERAL_FRICTION_NORMAL)


static func accel_mult(surface: int) -> float:
	return ACCEL_MULT.get(surface, 1.0)


static func brake_mult(surface: int) -> float:
	return BRAKE_MULT.get(surface, 1.0)


static func boost_push(surface: int) -> float:
	if surface == GameConfig.Surface.BOOST:
		return GameConfig.BOOST_ACCEL
	return 0.0
