class_name Mascot
extends Node3D
## Cubby, the game's guide: a friendly block buddy built from simple shapes.
## It bobs, blinks and looks around on its own. Call wave(), hop() or cheer(),
## and set `talking` while it speaks to move its mouth.
## The front of the mascot faces +Z.

const NAME := "Cubby"
const BODY := Color("#fb923c")
const FEET := Color("#c2410c")
const MOUTH := Color("#7c2d12")
const CHEEK := Color("#f9a8d4")
const ANTENNA := Color("#facc15")

var talking := false

var _t := 0.0
var _wave_left := 0.0
var _cheer_left := 0.0
var _blink_in := 1.5
var _hop: Node3D
var _body: Node3D
var _eyes: Array[Node3D] = []
var _smile: Node3D
var _mouth: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _antenna: Node3D
var _shadow: MeshInstance3D
var _hop_tween: Tween


func _init() -> void:
	_shadow = _add(self, _cyl(0.55, 0.55, 0.01), Parts.material(Color.BLACK, 0.16), Vector3(0, 0.005, 0))
	_hop = Node3D.new()
	add_child(_hop)
	# Legs and feet stay put while the body bobs.
	for sx in [-1.0, 1.0]:
		_add(_hop, _cyl(0.07, 0.07, 0.16), _mat(FEET), Vector3(sx * 0.24, 0.26, 0))
		_add(_hop, _box(Vector3(0.34, 0.2, 0.46)), _mat(FEET), Vector3(sx * 0.24, 0.1, 0.05))
	_body = Node3D.new()
	_hop.add_child(_body)
	_add(_body, _box(Vector3(1.0, 0.95, 0.9)), _mat(BODY), Vector3(0, 0.78, 0))
	# A toy-brick bump on top, so Cubby looks like one of the blocks.
	_add(_body, _cyl(0.2, 0.2, 0.1), _mat(BODY.lightened(0.15)), Vector3(0, 1.3, 0))
	_make_face()
	_arm_l = _make_arm(-1.0)
	_arm_r = _make_arm(1.0)
	_antenna = Node3D.new()
	_antenna.position = Vector3(0.28, 1.25, 0)
	_body.add_child(_antenna)
	_add(_antenna, _cyl(0.025, 0.03, 0.3), _mat(FEET), Vector3(0, 0.15, 0))
	_add(_antenna, _sphere(0.09), _mat(ANTENNA), Vector3(0, 0.33, 0))


func _make_face() -> void:
	var z := 0.45
	for sx in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(sx * 0.21, 0.9, z)
		_body.add_child(eye)
		_add(eye, _sphere(0.18), _mat(Color.WHITE), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.45))
		_add(eye, _sphere(0.1), _mat(Color("#1f2937")), Vector3(0, -0.01, 0.06), Vector3.ZERO, Vector3(1, 1, 0.5))
		_add(eye, _sphere(0.035), _mat(Color.WHITE), Vector3(0.035, 0.04, 0.115))
		_eyes.append(eye)
		_add(_body, _sphere(0.07), _mat(CHEEK), Vector3(sx * 0.36, 0.69, z), Vector3.ZERO, Vector3(1, 0.7, 0.3))
	# Smile: a curve of small beads.
	_smile = Node3D.new()
	_body.add_child(_smile)
	for i in 9:
		var a := lerpf(-1.0, 1.0, i / 8.0)
		_add(_smile, _sphere(0.028), _mat(MOUTH), Vector3(sin(a) * 0.13, 0.75 - cos(a) * 0.13, z + 0.005))
	# Open mouth, shown while talking.
	_mouth = Node3D.new()
	_mouth.position = Vector3(0, 0.66, z)
	_mouth.visible = false
	_body.add_child(_mouth)
	_add(_mouth, _sphere(0.1), _mat(MOUTH), Vector3.ZERO, Vector3.ZERO, Vector3(1.2, 0.8, 0.25))
	_add(_mouth, _sphere(0.05), _mat(Color("#f472b6")), Vector3(0, -0.035, 0.012), Vector3.ZERO, Vector3(1.3, 0.6, 0.3))


func _make_arm(side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(side * 0.53, 0.98, 0)
	_body.add_child(pivot)
	_add(pivot, _capsule(0.085, 0.5), _mat(BODY.darkened(0.08)), Vector3(0, -0.22, 0))
	_add(pivot, _sphere(0.12), _mat(BODY.lightened(0.1)), Vector3(0, -0.46, 0))
	pivot.rotation.z = side * 0.28
	return pivot


# ---------------------------------------------------------------- actions

func wave(seconds := 2.0) -> void:
	_wave_left = seconds


func cheer(seconds := 2.5) -> void:
	_cheer_left = seconds
	hop(3)


func hop(times := 1) -> void:
	if _hop_tween:
		_hop_tween.kill()
	_hop_tween = create_tween()
	for i in times:
		_hop_tween.tween_property(_hop, "position:y", 0.45, 0.18) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_hop_tween.tween_property(_hop, "position:y", 0.0, 0.2) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		# Squash a little on landing.
		_hop_tween.tween_property(_hop, "scale", Vector3(1.12, 0.86, 1.12), 0.06)
		_hop_tween.tween_property(_hop, "scale", Vector3.ONE, 0.1)


func _blink() -> void:
	for e in _eyes:
		var tw := e.create_tween()
		tw.tween_property(e, "scale:y", 0.1, 0.07)
		tw.tween_property(e, "scale:y", 1.0, 0.09)


func _process(delta: float) -> void:
	_t += delta
	_body.position.y = sin(_t * 2.2) * 0.035
	rotation.y = sin(_t * 0.6) * 0.2
	_antenna.rotation.z = sin(_t * 3.1) * 0.25
	var lift := clampf(_hop.position.y / 0.45, 0.0, 1.0)
	_shadow.scale = Vector3.ONE * (1.0 - lift * 0.35)

	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink()
		_blink_in = randf_range(2.0, 4.5)

	var want_r := 0.28
	var want_l := -0.28
	if talking:
		want_r += sin(_t * 5.0) * 0.18
		want_l -= sin(_t * 4.0 + 1.0) * 0.12
	if _wave_left > 0.0:
		_wave_left -= delta
		want_r = 2.55 + sin(_t * 11.0) * 0.35
	if _cheer_left > 0.0:
		_cheer_left -= delta
		want_r = 2.7 + sin(_t * 9.0) * 0.2
		want_l = -2.7 - sin(_t * 9.0) * 0.2
	var k := minf(1.0, delta * 10.0)
	_arm_r.rotation.z = lerpf(_arm_r.rotation.z, want_r, k)
	_arm_l.rotation.z = lerpf(_arm_l.rotation.z, want_l, k)

	_mouth.visible = talking
	_smile.visible = not talking
	if talking:
		_mouth.scale = Vector3(1, 0.35 + absf(sin(_t * 13.0)) * 0.9, 1)


# ---------------------------------------------------------------- shapes

static func _mat(c: Color) -> Material:
	return Parts.material(c)


static func _add(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO,
		rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _box(s: Vector3) -> Mesh:
	var m := BoxMesh.new()
	m.size = s
	return m


static func _cyl(top: float, bottom: float, h: float) -> Mesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 24
	m.rings = 1
	return m


static func _sphere(r: float) -> Mesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 20
	m.rings = 10
	return m


static func _capsule(r: float, h: float) -> Mesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 16
	m.rings = 4
	return m
