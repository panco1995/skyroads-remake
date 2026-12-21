class_name SpaceScenery
extends Node3D

# 太空背景：渐变天穹 + 星球 + 星场。全部程序化生成，不依赖外部素材。

var _theme := {}
var _sun: DirectionalLight3D
var _world_env: WorldEnvironment
var _env: Environment
var _scenery_root: Node3D


## theme: 区域配色
## env_node: 复用的 WorldEnvironment（避免场景里出现多个环境节点）；为 null 时自己创建
## create_environment: 是否允许自己创建环境节点
func setup(theme: Dictionary, env_node: WorldEnvironment = null, create_environment := true) -> void:
	_theme = theme
	_build_sky()
	if env_node != null:
		# 复用外部环境节点（主场景的 PreviewEnv），避免场景里出现多个 WorldEnvironment
		_world_env = env_node
		_world_env.environment = _env
	elif create_environment:
		_world_env = WorldEnvironment.new()
		_world_env.environment = _env
		_world_env.name = "WorldEnv"
		add_child(_world_env)
	_build_lights()
	_scenery_root = Node3D.new()
	_scenery_root.name = "Scenery"
	add_child(_scenery_root)
	_build_planets()
	_build_stars()


func _color(key: String, fallback: Color) -> Color:
	var v = _theme.get(key)
	if v == null:
		return fallback
	if v is Color:
		return v
	if typeof(v) == TYPE_ARRAY and (v as Array).size() >= 3:
		var a: Array = v
		return Color(float(a[0]), float(a[1]), float(a[2]))
	return fallback


func _build_sky() -> void:
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = _color("sky_top", Color(0.04, 0.05, 0.14))
	sky_mat.sky_horizon_color = _color("sky_horizon", Color(0.38, 0.22, 0.20))
	sky_mat.ground_bottom_color = _color("ground_bottom", Color(0.02, 0.02, 0.05))
	sky_mat.ground_horizon_color = _color("sky_horizon", Color(0.38, 0.22, 0.20))
	sky_mat.sun_angle_max = 6.0
	sky_mat.sun_curve = 0.08
	sky.sky_material = sky_mat

	var env := Environment.new()
	_env = env
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.30
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.1
	var fog_col := _color("fog", Color(0.16, 0.13, 0.20))
	env.fog_enabled = true
	env.fog_light_color = fog_col
	env.fog_density = 0.0042
	env.fog_sky_affect = 0.35
	env.fog_aerial_perspective = 0.6

	if _world_env == null:
		_world_env = WorldEnvironment.new()
		_world_env.environment = _env
		_world_env.name = "WorldEnv"
		add_child(_world_env)
	else:
		_world_env.environment = _env


func _build_lights() -> void:
	_sun = DirectionalLight3D.new()
	_sun.light_color = _color("sun", Color(1.0, 0.93, 0.82))
	_sun.light_energy = 0.88
	# 主光从镜头后方打过来，保证朝向玩家的立面不会全黑
	_sun.rotation_degrees = Vector3(-46, 215, 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 160.0
	add_child(_sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = _color("fill", Color(0.45, 0.55, 0.85))
	fill.light_energy = 0.26
	# 补光来自前方，给远端轮廓一点边缘光
	fill.rotation_degrees = Vector3(-18, 30, 0)
	fill.shadow_enabled = false
	add_child(fill)


func _build_planets() -> void:
	var specs := [
		{"pos": Vector3(-150, -70, 520), "radius": 90.0, "color": Color(0.72, 0.36, 0.22)},
		{"pos": Vector3(240, 120, 900), "radius": 150.0, "color": Color(0.30, 0.36, 0.58)},
		{"pos": Vector3(60, 190, 1500), "radius": 220.0, "color": Color(0.16, 0.18, 0.30)},
	]
	for i in range(specs.size()):
		var spec: Dictionary = specs[i]
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = float(spec["radius"])
		sm.height = float(spec["radius"]) * 2.0
		sm.radial_segments = 32
		sm.rings = 16
		mi.mesh = sm
		var mat := StandardMaterial3D.new()
		var base: Color = spec["color"]
		if i == 0:
			base = _color("planet", base)
		mat.albedo_color = base
		mat.roughness = 0.95
		mat.metallic = 0.0
		mi.mesh.surface_set_material(0, mat)
		mi.position = spec["pos"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_scenery_root.add_child(mi)


func _build_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20231221
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 420
	for i in range(count):
		var theta := rng.randf() * TAU
		var phi := acos(rng.randf_range(-0.25, 1.0))
		var radius := rng.randf_range(420.0, 900.0)
		var dir := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
		var p := dir * radius
		var size := rng.randf_range(0.9, 2.6)
		var up := dir.cross(Vector3.UP).normalized()
		if up.length() < 0.01:
			up = Vector3.RIGHT
		var right := up.cross(dir).normalized()
		var c := Color(1, 1, 1, rng.randf_range(0.30, 0.85))
		var a := p - right * size - up * size
		var b := p + right * size - up * size
		var cc := p + right * size + up * size
		var d := p - right * size + up * size
		st.set_normal(-dir)
		st.set_color(c)
		st.add_vertex(a); st.add_vertex(b); st.add_vertex(cc)
		st.add_vertex(a); st.add_vertex(cc); st.add_vertex(d)
	var mesh := st.commit()
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scenery_root.add_child(mi)


## 启用/停用整套布景。停用时连灯光一起关掉，避免和关卡灯光叠加。
func set_active(active: bool) -> void:
	# 隐藏时连同灯光一起关掉，避免和关卡灯光叠加；
	# 环境资源不置空，否则关卡期间会丢失天空。
	visible = active
	if active and _world_env != null:
		_world_env.environment = _env


## 让背景跟着飞船前进，避免玩家开出星空
func follow(z: float) -> void:
	if _scenery_root != null:
		_scenery_root.position.z = z
