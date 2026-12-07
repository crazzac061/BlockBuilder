class_name BuildWorld
extends Node3D
## The 3D building board: a floating island with a grid, the blocks on it,
## an orbit camera, see-through "ghost" guides, dancing and confetti.
## It knows nothing about modes or menus; BuildScreen drives it.

signal changed

const MAX_H := 12
const GROUND_SHADER := """
shader_type spatial;
uniform vec4 base_color : source_color = vec4(0.53, 0.82, 0.45, 1.0);
uniform vec4 alt_color : source_color = vec4(0.49, 0.78, 0.41, 1.0);
uniform vec4 line_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float half_size = 4.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = wpos.xz + vec2(half_size);
	vec2 f = abs(fract(g) - 0.5);
	float line = smoothstep(0.45, 0.48, max(f.x, f.y));
	float checker = mod(floor(g.x) + floor(g.y), 2.0);
	vec3 c = mix(base_color.rgb, alt_color.rgb, checker);
	ALBEDO = mix(c, line_color.rgb, line * 0.55);
	ROUGHNESS = 0.95;
}
"""

var size := 8
var blocks := {}       # Vector3i -> {"part", "color", "rot"}
var nodes := {}        # Vector3i -> Node3D
var target_ghosts := {}  # Vector3i -> Node3D
var undo_stack: Array = []
var dancing := false
var auto_spin := false
## While true the orbit camera stands still and WalkHud moves the camera.
var walking := false

# Camera (the target values; the camera eases toward them)
var yaw := 0.7
var pitch := 0.6
var dist := 14.0
var focus := Vector3(0, 1, 0)
var _yaw := 0.7
var _pitch := 0.6
var _dist := 14.0
var _focus := Vector3(0, 1, 0)

var cam: Camera3D
var blocks_root: Node3D
var ghost_root: Node3D
var _ground: MeshInstance3D
var _grass: MeshInstance3D
var _rock: MeshInstance3D
var _ground_mat: ShaderMaterial
var _hover: Node3D
var _hover_key := ""
var _cursor: MeshInstance3D
var _dance_t := 0.0


func _ready() -> void:
	_make_environment()
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	cam.current = true
	blocks_root = Node3D.new()
	add_child(blocks_root)
	ghost_root = Node3D.new()
	add_child(ghost_root)
	_make_ground()
	_cursor = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 1.04
	_cursor.mesh = box
	_cursor.visible = false
	add_child(_cursor)
	set_grid_size(8)


func _make_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#4fa3ff")
	sky_mat.sky_horizon_color = Color("#cfeaff")
	sky_mat.ground_horizon_color = Color("#cfeaff")
	sky_mat.ground_bottom_color = Color("#8cc8ff")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Soft, neutral fill light: strong or blue-tinted ambient washes paint colors out.
	env.ambient_light_color = Color("#fff8f0")
	env.ambient_light_energy = 0.3
	# Sky reflections wash block colors out (gray looks white); keep paint colors true.
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)


func _make_ground() -> void:
	var shader := Shader.new()
	shader.code = GROUND_SHADER
	_ground_mat = ShaderMaterial.new()
	_ground_mat.shader = shader
	_ground = MeshInstance3D.new()
	_ground.mesh = BoxMesh.new()
	_ground.material_override = _ground_mat
	add_child(_ground)
	_grass = MeshInstance3D.new()
	_grass.mesh = CylinderMesh.new()
	_grass.material_override = Parts.material(Color("#4ade80"))
	add_child(_grass)
	_rock = MeshInstance3D.new()
	_rock.mesh = CylinderMesh.new()
	_rock.material_override = Parts.material(Color("#a16207"))
	add_child(_rock)


func set_grid_size(n: int) -> void:
	size = n
	(_ground.mesh as BoxMesh).size = Vector3(n, 0.3, n)
	_ground.position = Vector3(0, -0.15, 0)
	_ground_mat.set_shader_parameter("half_size", n / 2.0)
	var r := island_radius()
	var g := _grass.mesh as CylinderMesh
	g.top_radius = r
	g.bottom_radius = r * 0.97
	g.height = 0.4
	_grass.position = Vector3(0, -0.3, 0)
	var k := _rock.mesh as CylinderMesh
	k.top_radius = r * 0.97
	k.bottom_radius = r * 0.25
	k.height = r * 0.9
	_rock.position = Vector3(0, -0.5 - k.height / 2.0, 0)


## How far the grassy island reaches from the middle of the board.
func island_radius() -> float:
	return size * 0.72 + 1.0


func reset_view() -> void:
	yaw = 0.7
	pitch = 0.62
	dist = size * 1.45 + 3.0
	focus = Vector3(0, 1.0, 0)


func snap_camera() -> void:
	_yaw = yaw
	_pitch = pitch
	_dist = dist
	_focus = focus


func _process(delta: float) -> void:
	if auto_spin:
		yaw += delta * 0.18
	var t := 1.0 - exp(-10.0 * delta)
	_yaw = lerpf(_yaw, yaw, t)
	_pitch = lerpf(_pitch, pitch, t)
	_dist = lerpf(_dist, dist, t)
	_focus = _focus.lerp(focus, t)
	if not walking:
		var off := Vector3(cos(_pitch) * sin(_yaw), sin(_pitch), cos(_pitch) * cos(_yaw)) * _dist
		cam.position = _focus + off
		cam.look_at(_focus, Vector3.UP)
	if dancing:
		_dance_t += delta
		blocks_root.rotation.y += delta * 0.9
		for c in nodes:
			var ph: float = _dance_t * 7.0 - c.y * 0.7 + (c.x + c.z) * 0.4
			var n: Node3D = nodes[c]
			n.position = cell_to_pos(c) + Vector3(0, maxf(0.0, sin(ph)) * 0.35, 0)


# ---------------------------------------------------------------- camera input

func orbit(rel: Vector2) -> void:
	yaw -= rel.x * 0.008
	pitch = clampf(pitch + rel.y * 0.006, 0.12, 1.45)


func zoom(factor: float) -> void:
	dist = clampf(dist * factor, 4.0, size * 3.0 + 6.0)


func pan(rel: Vector2) -> void:
	var right := cam.global_transform.basis.x
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	focus += (-right * rel.x + fwd * rel.y) * dist * 0.0016
	var h := size / 2.0
	focus = Vector3(clampf(focus.x, -h, h), clampf(focus.y, 0.0, MAX_H / 2.0), clampf(focus.z, -h, h))


# ---------------------------------------------------------------- grid helpers

func cell_to_pos(c: Vector3i) -> Vector3:
	return Vector3(c.x - size / 2.0 + 0.5, c.y + 0.5, c.z - size / 2.0 + 0.5)


func in_bounds(c: Vector3i) -> bool:
	return c.x >= 0 and c.z >= 0 and c.y >= 0 and c.x < size and c.z < size and c.y < MAX_H


## Finds what is under a screen point. Returns {} or
## {"type": "block", "cell", "normal"} or {"type": "ground", "cell"}.
func pick(screen_pos: Vector2) -> Dictionary:
	return voxel_pick(cam.project_ray_origin(screen_pos), cam.project_ray_normal(screen_pos))


## Walks the ray through the grid one cell at a time (Amanatides & Woo).
func voxel_pick(origin: Vector3, d: Vector3) -> Dictionary:
	var h := size / 2.0
	var o := origin + Vector3(h, 0, h)
	var bmax := Vector3(size, MAX_H, size)
	var tmin := -INF
	var tmax := INF
	var enter_axis := -1
	for a in 3:
		if absf(d[a]) < 1e-9:
			if o[a] < 0.0 or o[a] > bmax[a]:
				return {}
			continue
		var t1 := (0.0 - o[a]) / d[a]
		var t2 := (bmax[a] - o[a]) / d[a]
		if t1 > t2:
			var tmp := t1
			t1 = t2
			t2 = tmp
		if t1 > tmin:
			tmin = t1
			enter_axis = a
		tmax = minf(tmax, t2)
	if tmax < maxf(tmin, 0.0):
		return {}
	var t := maxf(tmin, 0.0)
	var p := o + d * (t + 1e-4)
	var cell := Vector3i(clampi(floori(p.x), 0, size - 1), clampi(floori(p.y), 0, MAX_H - 1),
		clampi(floori(p.z), 0, size - 1))
	var normal := Vector3i.ZERO
	if tmin > 0.0 and enter_axis >= 0:
		normal[enter_axis] = -int(signf(d[enter_axis]))
	var step := Vector3i(int(signf(d.x)), int(signf(d.y)), int(signf(d.z)))
	var t_next := Vector3.ZERO
	var t_delta := Vector3.ZERO
	for a in 3:
		if step[a] != 0:
			var boundary := float(cell[a] + (1 if step[a] > 0 else 0))
			t_next[a] = (boundary - o[a]) / d[a]
			t_delta[a] = absf(1.0 / d[a])
		else:
			t_next[a] = INF
			t_delta[a] = INF
	for _i in 256:
		if blocks.has(cell):
			return {"type": "block", "cell": cell, "normal": normal}
		var a := 0
		if t_next.y < t_next[a]:
			a = 1
		if t_next.z < t_next[a]:
			a = 2
		if a == 1 and step.y < 0 and cell.y == 0:
			return {"type": "ground", "cell": cell}
		cell[a] += step[a]
		t_next[a] += t_delta[a]
		normal = Vector3i.ZERO
		normal[a] = -step[a]
		if not in_bounds(cell):
			return {}
	return {}


## The cell a new block would go into for a pick result, or null.
func place_target(hit: Dictionary) -> Variant:
	if hit.is_empty():
		return null
	var c: Vector3i = hit["cell"]
	if hit["type"] == "block":
		if hit["normal"] == Vector3i.ZERO:
			return null
		c += hit["normal"]
	if not in_bounds(c) or blocks.has(c):
		return null
	return c


# ---------------------------------------------------------------- editing

func place(c: Vector3i, part: String, color: String, rot: int) -> bool:
	if not in_bounds(c) or blocks.has(c):
		return false
	_record({c: null})
	_set_cell(c, {"part": part, "color": color, "rot": rot % 4}, true)
	changed.emit()
	return true


func erase(c: Vector3i) -> bool:
	if not blocks.has(c):
		return false
	_record({c: blocks[c].duplicate()})
	_set_cell(c, null, true)
	changed.emit()
	return true


func paint(c: Vector3i, color: String) -> bool:
	if not blocks.has(c) or blocks[c]["color"] == color:
		return false
	_record({c: blocks[c].duplicate()})
	var d: Dictionary = blocks[c].duplicate()
	d["color"] = color
	_set_cell(c, d, true)
	changed.emit()
	return true


func undo() -> bool:
	if undo_stack.is_empty():
		return false
	var entry: Dictionary = undo_stack.pop_back()
	for c in entry:
		_set_cell(c, entry[c], true)
	changed.emit()
	return true


func clear(record := true) -> void:
	if record and not blocks.is_empty():
		var entry := {}
		for c in blocks:
			entry[c] = blocks[c].duplicate()
		_record(entry)
	for c in blocks.keys():
		_set_cell(c, null, record)
	if not record:
		undo_stack.clear()
	changed.emit()


func _record(entry: Dictionary) -> void:
	undo_stack.append(entry)
	if undo_stack.size() > 200:
		undo_stack.pop_front()


func _set_cell(c: Vector3i, d: Variant, animate: bool) -> void:
	if nodes.has(c):
		var old: Node3D = nodes[c]
		nodes.erase(c)
		if animate and d == null:
			var tw := old.create_tween()
			tw.tween_property(old, "scale", Vector3.ONE * 0.01, 0.15)
			tw.tween_callback(old.queue_free)
		else:
			old.queue_free()
	if d == null:
		blocks.erase(c)
	else:
		blocks[c] = d
		var n := Parts.build(d["part"], d["color"])
		n.position = cell_to_pos(c)
		n.rotation.y = int(d["rot"]) * PI / 2.0
		blocks_root.add_child(n)
		nodes[c] = n
		if animate:
			n.scale = Vector3.ONE * 0.3
			var tw := n.create_tween()
			tw.tween_property(n, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if target_ghosts.has(c):
		target_ghosts[c].visible = not blocks.has(c)


## Blocks as plain arrays [x, y, z, part, color, rot] (for saving and checking).
func to_array() -> Array:
	var out: Array = []
	for c in blocks:
		var d: Dictionary = blocks[c]
		out.append([c.x, c.y, c.z, d["part"], d["color"], int(d["rot"])])
	return out


func load_array(arr: Array, animate := false) -> void:
	clear(false)
	for b in arr:
		var c := Vector3i(int(b[0]), int(b[1]), int(b[2]))
		if in_bounds(c):
			_set_cell(c, {"part": str(b[3]), "color": str(b[4]), "rot": int(b[5])}, animate)
	undo_stack.clear()
	changed.emit()


## Where a model's blocks land when centered on the board.
func centered_offset(arr: Array) -> Vector3i:
	if arr.is_empty():
		return Vector3i.ZERO
	var lo := Vector3i(999, 999, 999)
	var hi := Vector3i(-999, -999, -999)
	for b in arr:
		lo = Vector3i(mini(lo.x, int(b[0])), mini(lo.y, int(b[1])), mini(lo.z, int(b[2])))
		hi = Vector3i(maxi(hi.x, int(b[0])), maxi(hi.y, int(b[1])), maxi(hi.z, int(b[2])))
	var w := hi - lo + Vector3i.ONE
	return Vector3i((size - w.x) / 2 - lo.x, -lo.y, (size - w.z) / 2 - lo.z)


# ---------------------------------------------------------------- guides

func show_target_ghosts(arr: Array, offset: Vector3i) -> void:
	clear_target_ghosts()
	for b in arr:
		var c := Vector3i(int(b[0]), int(b[1]), int(b[2])) + offset
		var g := Parts.build(str(b[3]), str(b[4]), 0.38)
		g.position = cell_to_pos(c)
		g.rotation.y = int(b[5]) * PI / 2.0
		ghost_root.add_child(g)
		target_ghosts[c] = g
		g.visible = not blocks.has(c)


func clear_target_ghosts() -> void:
	for c in target_ghosts:
		target_ghosts[c].queue_free()
	target_ghosts.clear()


## Shows what a tap would do at this cell. tool: "build", "paint", "erase" or "" to hide.
func set_hover(cell: Variant, tool: String, part := "", color := "", rot := 0) -> void:
	_cursor.visible = false
	if cell == null or tool == "" or dancing:
		if _hover:
			_hover.visible = false
		return
	if tool == "build":
		var key := "%s|%s|%d" % [part, color, rot]
		if key != _hover_key or _hover == null:
			if _hover:
				_hover.queue_free()
			_hover = Parts.build(part, color, 0.55)
			add_child(_hover)
			_hover_key = key
		_hover.visible = true
		_hover.position = cell_to_pos(cell)
		_hover.rotation.y = rot * PI / 2.0
	else:
		if _hover:
			_hover.visible = false
		_cursor.visible = true
		_cursor.position = cell_to_pos(cell)
		var c := Color("#ef4444") if tool == "erase" else Parts.color(color)
		_cursor.material_override = Parts.material(c, 0.45)


# ---------------------------------------------------------------- fun

func set_dancing(on: bool) -> void:
	dancing = on
	_dance_t = 0.0
	if not on:
		blocks_root.rotation.y = 0.0
		for c in nodes:
			nodes[c].position = cell_to_pos(c)
	set_hover(null, "")


func clear_confetti() -> void:
	for p in get_tree().get_nodes_in_group("confetti"):
		p.queue_free()


func celebrate() -> void:
	var top := 2.0
	for c in blocks:
		top = maxf(top, c.y + 1.0)
	var p := CPUParticles3D.new()
	p.amount = 140
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 2.6
	p.direction = Vector3.UP
	p.spread = 65.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 10.0
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	var m := BoxMesh.new()
	m.size = Vector3(0.18, 0.18, 0.04)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	g.colors = PackedColorArray([Color("#ef4444"), Color("#f97316"), Color("#facc15"),
		Color("#22c55e"), Color("#3b82f6"), Color("#a855f7")])
	p.color_initial_ramp = g
	p.position = Vector3(0, top, 0)
	p.add_to_group("confetti")
	add_child(p)
	p.emitting = true
	get_tree().create_timer(p.lifetime + 0.5).timeout.connect(p.queue_free)
