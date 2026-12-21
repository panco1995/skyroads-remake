class_name Track
extends Node3D

# 赛道：负责把关卡 ASCII 网格转换成可运行的世界。
# - 用高度场 + 裙边的方式拼出连续路面（每格一条顶面，无内部面、无 Z-fighting）
# - 所有碰撞判定都基于网格查询，不依赖物理引擎，便于对齐原版规则

var level: LevelData
var grid_width := GameConfig.ROAD_COLS
var row_count := 0
var half_width := 0.0
var start_z := 0.0
var spawn_z := 0.0

var surface := PackedByteArray()      # 每格的地面类型
var tier := PackedByteArray()         # 每格的高度层级
var collected := PackedByteArray()    # 补给格是否已被吃掉

var finish_row := -1
var finish_z := 0.0
var total_length := 1.0

var _supply_nodes: Array[MeshInstance3D] = []
var _supply_cells: Array[Vector2i] = []
var _road_material: StandardMaterial3D


func build(lv: LevelData) -> void:
	level = lv
	grid_width = lv.grid_width
	row_count = lv.rows.size() + lv.runway_rows
	half_width = grid_width * GameConfig.TILE * 0.5
	start_z = 0.0
	spawn_z = GameConfig.TILE * 0.5

	surface.resize(row_count * grid_width)
	tier.resize(row_count * grid_width)
	collected.resize(row_count * grid_width)

	# 起飞跑道
	for r in range(lv.runway_rows):
		for c in range(grid_width):
			_put(r, c, GameConfig.Surface.NORMAL, 0)

	# 设计行
	for i in range(lv.rows.size()):
		var row_text := lv.rows[i]
		for c in range(grid_width):
			var ch := "."
			if c < row_text.length():
				ch = row_text[c]
			if ch == "":
				ch = "."
			var entry = GameConfig.CHAR_TABLE.get(ch, null)
			if entry == null:
				entry = GameConfig.CHAR_TABLE["."]
			_put(i + lv.runway_rows, c, int(entry[0]), int(entry[1]))

	_find_finish()
	total_length = maxf(1.0, finish_z - spawn_z)
	_build_meshes()


func _put(r: int, c: int, s: int, t: int) -> void:
	if r < 0 or r >= row_count or c < 0 or c >= grid_width:
		return
	var i := r * grid_width + c
	surface[i] = s
	tier[i] = t
	collected[i] = 0


func _find_finish() -> void:
	finish_row = -1
	for r in range(row_count):
		for c in range(grid_width):
			if surface[r * grid_width + c] == GameConfig.Surface.TUNNEL:
				finish_row = r
	if finish_row < 0:
		finish_row = row_count - 1
	finish_z = start_z + finish_row * GameConfig.TILE + GameConfig.TILE * 0.5


# ---------------- 网格查询 ----------------

func row_of(z: float) -> int:
	return int(floor((z - start_z) / GameConfig.TILE))


func col_of(x: float) -> int:
	return int(floor((x + half_width) / GameConfig.TILE))


func in_bounds(r: int, c: int) -> bool:
	return r >= 0 and r < row_count and c >= 0 and c < grid_width


func cell_surface(r: int, c: int) -> int:
	if not in_bounds(r, c):
		return GameConfig.Surface.GAP
	return surface[r * grid_width + c]


func cell_tier(r: int, c: int) -> int:
	if not in_bounds(r, c):
		return 0
	return tier[r * grid_width + c]


## 该格顶面高度；缺口返回 NAN
func cell_top(r: int, c: int) -> float:
	if not in_bounds(r, c):
		return NAN
	var s := surface[r * grid_width + c]
	if s == GameConfig.Surface.GAP:
		return NAN
	var t := float(tier[r * grid_width + c]) * GameConfig.TIER_HEIGHT
	if s == GameConfig.Surface.OBSTACLE:
		t += GameConfig.OBSTACLE_HEIGHT
	return t


## 世界坐标处的地面高度；缺口返回 NAN
func ground_at(x: float, z: float) -> float:
	return cell_top(row_of(z), col_of(x))


func surface_at(x: float, z: float) -> int:
	return cell_surface(row_of(z), col_of(x))


func progress_of(z: float) -> float:
	return clampf((z - spawn_z) / total_length, 0.0, 1.0)


## 船体中心是否压在燃烧危险区上。
## 规则：燃烧格中央区域致命，贴着格子边缘可以通过（GDD 第 3 章“有效接触区域”）。
func burning_hazard(ship_x: float, ship_z: float) -> bool:
	var c := col_of(ship_x)
	var r := row_of(ship_z)
	if not in_bounds(r, c):
		return false
	if surface[r * grid_width + c] != GameConfig.Surface.BURNING:
		return false
	var safe := GameConfig.BURN_SAFE_EDGE
	var x0 := -half_width + c * GameConfig.TILE + safe
	var x1 := -half_width + (c + 1) * GameConfig.TILE - safe
	var z0 := start_z + r * GameConfig.TILE + safe
	var z1 := start_z + (r + 1) * GameConfig.TILE - safe
	return ship_x > x0 and ship_x < x1 and ship_z > z0 and ship_z < z1


## 吃到补给：返回本次补充的格数
func take_supplies(ship_x: float, ship_z: float) -> int:
	var got := 0
	var half_w := GameConfig.SHIP_WIDTH * 0.5
	var half_l := GameConfig.SHIP_LENGTH * 0.5
	var c0 := col_of(ship_x - half_w)
	var c1 := col_of(ship_x + half_w)
	var r0 := row_of(ship_z - half_l)
	var r1 := row_of(ship_z + half_l)
	for r in range(r0, r1 + 1):
		for c in range(c0, c1 + 1):
			if not in_bounds(r, c):
				continue
			var i := r * grid_width + c
			if surface[i] != GameConfig.Surface.SUPPLIES or collected[i] == 1:
				continue
			collected[i] = 1
			got += 1
			_hide_supply_node(i)
	return got


func _hide_supply_node(index: int) -> void:
	for n in _supply_nodes.size():
		if n < _supply_cells.size() and _supply_cells[n] == Vector2i(index, 0):
			if is_instance_valid(_supply_nodes[n]):
				_supply_nodes[n].visible = false
			return


# ---------------- 网格构建 ----------------

func _build_meshes() -> void:
	for child in get_children():
		child.queue_free()
	_supply_nodes.clear()
	_supply_cells.clear()

	_build_road()
	_build_obstacles()
	_build_burning()
	_build_supplies()
	_build_tunnels()


func _vary(base: Color, r: int, c: int) -> Color:
	var h := float(((r * 73856093) ^ (c * 19349663)) % 1000) / 1000.0
	var f := 0.90 + 0.18 * h
	return Color(clampf(base.r * f, 0.0, 1.0), clampf(base.g * f, 0.0, 1.0), clampf(base.b * f, 0.0, 1.0))


func _add_quad(st: SurfaceTool, n: Vector3, col: Color, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(d)


func _add_box(st: SurfaceTool, mn: Vector3, mx: Vector3, top_col: Color, side_col: Color) -> void:
	# 顶
	_add_quad(st, Vector3.UP, top_col,
		Vector3(mn.x, mx.y, mn.z), Vector3(mx.x, mx.y, mn.z),
		Vector3(mx.x, mx.y, mx.z), Vector3(mn.x, mx.y, mx.z))
	# 底
	_add_quad(st, Vector3.DOWN, side_col.darkened(0.4),
		Vector3(mn.x, mn.y, mx.z), Vector3(mx.x, mn.y, mx.z),
		Vector3(mx.x, mn.y, mn.z), Vector3(mn.x, mn.y, mn.z))
	# +Z / -Z
	_add_quad(st, Vector3(0, 0, 1), side_col,
		Vector3(mn.x, mn.y, mx.z), Vector3(mx.x, mn.y, mx.z),
		Vector3(mx.x, mx.y, mn.z), Vector3(mn.x, mn.y, mn.z))
	_add_quad(st, Vector3(0, 0, -1), side_col,
		Vector3(mx.x, mn.y, mn.z), Vector3(mn.x, mn.y, mn.z),
		Vector3(mn.x, mn.y, mx.z), Vector3(mx.x, mn.y, mx.z))
	# +X / -X
	_add_quad(st, Vector3(1, 0, 0), side_col,
		Vector3(mx.x, mn.y, mx.z), Vector3(mx.x, mn.y, mn.z),
		Vector3(mx.x, mx.y, mn.z), Vector3(mx.x, mx.y, mx.z))
	_add_quad(st, Vector3(-1, 0, 0), side_col,
		Vector3(mn.x, mn.y, mn.z), Vector3(mn.x, mn.y, mx.z),
		Vector3(mn.x, mn.y, mx.z), Vector3(mn.x, mn.y, mn.z))


func _skirt(st: SurfaceTool, r: int, c: int, side_col: Color, top: float) -> void:
	var x0 := -half_width + c * GameConfig.TILE
	var x1 := x0 + GameConfig.TILE
	var z0 := start_z + r * GameConfig.TILE
	var z1 := z0 + GameConfig.TILE
	var dirs := [
		[Vector3(-1, 0, 0), -1, 0, Vector3(x0, top, z0), Vector3(x0, top, z1)],
		[Vector3(1, 0, 0), 1, 0, Vector3(x1, top, z1), Vector3(x1, top, z0)],
		[Vector3(0, 0, -1), 0, -1, Vector3(x1, top, z0), Vector3(x0, top, z0)],
		[Vector3(0, 0, 1), 0, 1, Vector3(x0, top, z1), Vector3(x1, top, z1)],
	]
	for d in dirs:
		var n: Vector3 = d[0]
		var dr: int = d[1]
		var dc: int = d[2]
		var a: Vector3 = d[3]
		var b: Vector3 = d[4]
		var nr := r + dr
		var nc := c + dc
		var bottom: float
		if not in_bounds(nr, nc):
			bottom = top - GameConfig.SKIRT_DEPTH
		else:
			var ns := surface[nr * grid_width + nc]
			if ns == GameConfig.Surface.GAP:
				bottom = top - GameConfig.SKIRT_DEPTH
			else:
				bottom = float(tier[nr * grid_width + nc]) * GameConfig.TIER_HEIGHT
				if bottom >= top - 0.01:
					continue
		_add_quad(st, n, side_col, a, b, Vector3(b.x, bottom, b.z), Vector3(a.x, bottom, a.z))


func _commit(st: SurfaceTool, mat: Material) -> MeshInstance3D:
	var mesh := st.commit()
	if mesh == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _build_road() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(row_count):
		for c in range(grid_width):
			var i := r * grid_width + c
			var s := surface[i]
			if s == GameConfig.Surface.GAP:
				continue
			var top := float(tier[i]) * GameConfig.TIER_HEIGHT
			var col := _vary(GameConfig.surface_color(s), r, c)
			var side := col.darkened(0.38)
			if s == GameConfig.Surface.TRICKY:
				side = Color(0.30, 0.30, 0.34)
			var x0 := -half_width + c * GameConfig.TILE
			var x1 := x0 + GameConfig.TILE
			var z0 := start_z + r * GameConfig.TILE
			var z1 := z0 + GameConfig.TILE
			_add_quad(st, Vector3.UP, col,
				Vector3(x0, top, z0), Vector3(x1, top, z0),
				Vector3(x1, top, z1), Vector3(x0, top, z1))
			_skirt(st, r, c, side, top)
	_road_material = StandardMaterial3D.new()
	_road_material.vertex_color_use_as_albedo = true
	_road_material.roughness = 0.62
	_road_material.metallic = 0.06
	_commit(st, _road_material)


func _build_obstacles() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for r in range(row_count):
		for c in range(grid_width):
			var i := r * grid_width + c
			if surface[i] != GameConfig.Surface.OBSTACLE:
				continue
			any = true
			var base := float(tier[i]) * GameConfig.TIER_HEIGHT
			var inset := GameConfig.TILE * 0.06
			var x0 := -half_width + c * GameConfig.TILE + inset
			var x1 := -half_width + (c + 1) * GameConfig.TILE - inset
			var z0 := start_z + r * GameConfig.TILE + inset
			var z1 := start_z + (r + 1) * GameConfig.TILE - inset
			_add_box(st, Vector3(x0, base, z0), Vector3(x1, base + GameConfig.OBSTACLE_HEIGHT, z1),
				Color(0.88, 0.70, 0.12), GameConfig.COLOR_OBSTACLE)
	if not any:
		return
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.55
	_commit(st, mat)


func _build_burning() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var safe := GameConfig.BURN_SAFE_EDGE
	for r in range(row_count):
		for c in range(grid_width):
			var i := r * grid_width + c
			if surface[i] != GameConfig.Surface.BURNING:
				continue
			any = true
			var top := float(tier[i]) * GameConfig.TIER_HEIGHT
			var x0 := -half_width + c * GameConfig.TILE + safe
			var x1 := -half_width + (c + 1) * GameConfig.TILE - safe
			var z0 := start_z + r * GameConfig.TILE + safe
			var z1 := start_z + (r + 1) * GameConfig.TILE - safe
			_add_box(st, Vector3(x0, top, z0), Vector3(x1, top + 0.12, z1),
				Color(0.88, 0.34, 0.05), Color(0.78, 0.15, 0.05))
	if not any:
		return
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.30, 0.05)
	mat.emission_energy_multiplier = 0.55
	_commit(st, mat)


func _build_supplies() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = GameConfig.COLOR_SUPPLIES
	mat.emission_enabled = true
	mat.emission = Color(0.25, 0.55, 1.0)
	mat.emission_energy_multiplier = 1.8
	mat.roughness = 0.3
	for r in range(row_count):
		for c in range(grid_width):
			var i := r * grid_width + c
			if surface[i] != GameConfig.Surface.SUPPLIES:
				continue
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(1.4, 1.4, 1.4)
			mi.mesh = bm
			mi.material_override = mat
			mi.position = Vector3(
				-half_width + (c + 0.5) * GameConfig.TILE,
				float(tier[i]) * GameConfig.TIER_HEIGHT + 1.25,
				start_z + (r + 0.5) * GameConfig.TILE
			)
			add_child(mi)
			_supply_nodes.append(mi)
			_supply_cells.append(Vector2i(i, 0))


func _build_tunnels() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.5
	for r in range(row_count):
		var has := false
		for c in range(grid_width):
			if surface[r * grid_width + c] == GameConfig.Surface.TUNNEL:
				has = true
				break
		if not has:
			continue
		var z0 := start_z + r * GameConfig.TILE
		var z1 := z0 + GameConfig.TILE
		var pillar := 1.6
		var top := GameConfig.TUNNEL_OPENING
		# 左右立柱
		_add_box(st, Vector3(-half_width, 0, z0), Vector3(-half_width + pillar, top + 1.4, z1),
			Color(0.42, 0.42, 0.52), GameConfig.COLOR_TUNNEL)
		_add_box(st, Vector3(half_width - pillar, 0, z0), Vector3(half_width, top + 1.4, z1),
			Color(0.42, 0.42, 0.52), GameConfig.COLOR_TUNNEL)
		# 顶盖
		_add_box(st, Vector3(-half_width, top, z0), Vector3(half_width, top + 1.4, z1),
			Color(0.34, 0.34, 0.44), GameConfig.COLOR_TUNNEL)
	_commit(st, mat)

	# 终点光门
	if finish_row >= 0:
		var zc := start_z + finish_row * GameConfig.TILE + GameConfig.TILE * 0.5
		var portal := MeshInstance3D.new()
		var pm := QuadMesh.new()
		pm.size = Vector2(half_width * 2.0 - 3.2, GameConfig.TUNNEL_OPENING)
		portal.mesh = pm
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.35, 0.85, 1.0, 0.55)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.emission_enabled = true
		pmat.emission = Color(0.35, 0.85, 1.0)
		pmat.emission_energy_multiplier = 2.2
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		portal.mesh.surface_set_material(0, pmat)
		portal.position = Vector3(0, GameConfig.TUNNEL_OPENING * 0.5, zc)
		add_child(portal)
