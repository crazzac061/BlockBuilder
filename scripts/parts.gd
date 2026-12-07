class_name Parts
extends RefCounted
## Every buildable piece and every paint color: what they are called and
## how their 3D model is put together. Each part fills exactly one grid cell.
## "Front" of a part is +Z; rotation is in quarter turns around Y.

const COLORS := {
	"red": Color("#ef4444"),
	"orange": Color("#f97316"),
	"yellow": Color("#facc15"),
	"green": Color("#22c55e"),
	"grass": Color("#15803d"),
	"sky": Color("#7dd3fc"),
	"blue": Color("#2563eb"),
	"purple": Color("#a855f7"),
	"pink": Color("#f472b6"),
	"white": Color("#f8fafc"),
	"gray": Color("#9ca3af"),
	"black": Color("#1f2937"),
	"brown": Color("#92400e"),
	"sand": Color("#fde68a"),
}
const COLOR_ORDER := ["red", "orange", "yellow", "green", "grass", "sky", "blue",
	"purple", "pink", "white", "gray", "black", "brown", "sand"]

## rot = how many different-looking turns the part has (1 = looks the same every way).
const INFO := {
	"cube": {"name": "Cube", "plural": "cubes", "rot": 1, "icon": "blue"},
	"slab": {"name": "Half", "plural": "half blocks", "rot": 1, "icon": "orange"},
	"ramp": {"name": "Ramp", "plural": "ramps", "rot": 4, "icon": "red"},
	"cylinder": {"name": "Tube", "plural": "tubes", "rot": 1, "icon": "yellow"},
	"cone": {"name": "Cone", "plural": "cones", "rot": 1, "icon": "purple"},
	"sphere": {"name": "Ball", "plural": "balls", "rot": 1, "icon": "pink"},
	"window": {"name": "Window", "plural": "windows", "rot": 2, "icon": "white"},
	"door": {"name": "Door", "plural": "doors", "rot": 2, "icon": "brown"},
	"wheel": {"name": "Wheel", "plural": "wheels", "rot": 2, "icon": "red"},
	"eye": {"name": "Eye", "plural": "eyes", "rot": 4, "icon": "blue"},
	"tree": {"name": "Tree", "plural": "trees", "rot": 1, "icon": "green"},
	"flower": {"name": "Flower", "plural": "flowers", "rot": 1, "icon": "pink"},
}
const ORDER := ["cube", "slab", "ramp", "cylinder", "cone", "sphere",
	"window", "door", "wheel", "eye", "tree", "flower"]

static var _mats := {}
static var _meshes := {}


static func color(name: String) -> Color:
	return COLORS.get(name, Color.WHITE)


static func display_name(part: String) -> String:
	return INFO[part]["name"] if INFO.has(part) else part.capitalize()


static func plural(part: String) -> String:
	return INFO[part]["plural"] if INFO.has(part) else part + "s"


static func rot_mod(part: String) -> int:
	return int(INFO[part]["rot"]) if INFO.has(part) else 1


static func material(c: Color, alpha := 1.0) -> Material:
	var key := "%s|%.2f" % [c.to_html(), alpha]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c, alpha)
	m.roughness = 0.6
	m.metallic_specular = 0.25
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = false
	_mats[key] = m
	return m


static func _cached(key: String, make: Callable) -> Mesh:
	if not _meshes.has(key):
		_meshes[key] = make.call()
	return _meshes[key]


static func _box(x: float, y: float, z: float) -> Mesh:
	return _cached("box%f,%f,%f" % [x, y, z], func():
		var m := BoxMesh.new()
		m.size = Vector3(x, y, z)
		return m)


static func _cyl(top: float, bottom: float, h: float) -> Mesh:
	return _cached("cyl%f,%f,%f" % [top, bottom, h], func():
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = h
		m.radial_segments = 24
		m.rings = 1
		return m)


static func _sphere(r: float) -> Mesh:
	return _cached("sph%f" % r, func():
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 20
		m.rings = 10
		return m)


static func _wedge() -> Mesh:
	return _cached("wedge", func():
		var m := PrismMesh.new()
		m.left_to_right = 0.0
		m.size = Vector3(0.96, 0.96, 0.96)
		return m)


static func _add(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO,
		rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


## Builds the 3D model for one part. alpha < 1 makes a see-through "ghost".
static func build(part: String, color_name: String, alpha := 1.0) -> Node3D:
	var root := Node3D.new()
	var c := color(color_name)
	var main := material(c, alpha)
	var col := func(name: String) -> Material: return material(color(name), alpha)
	match part:
		"cube":
			_add(root, _box(0.96, 0.96, 0.96), main)
		"slab":
			_add(root, _box(0.96, 0.48, 0.96), main, Vector3(0, -0.24, 0))
		"ramp":
			# Wedge whose slope runs down toward the front (+Z).
			_add(root, _wedge(), main, Vector3.ZERO, Vector3(0, -PI / 2, 0))
		"cylinder":
			_add(root, _cyl(0.46, 0.46, 0.96), main)
		"cone":
			_add(root, _cyl(0.0, 0.48, 0.96), main)
		"sphere":
			_add(root, _sphere(0.48), main)
		"window":
			_add(root, _box(0.96, 0.16, 0.96), main, Vector3(0, 0.4, 0))
			_add(root, _box(0.96, 0.16, 0.96), main, Vector3(0, -0.4, 0))
			_add(root, _box(0.16, 0.64, 0.96), main, Vector3(-0.4, 0, 0))
			_add(root, _box(0.16, 0.64, 0.96), main, Vector3(0.4, 0, 0))
			_add(root, _box(0.64, 0.64, 0.08), material(color("sky"), minf(alpha, 0.6)))
			_add(root, _box(0.05, 0.64, 0.12), main)
			_add(root, _box(0.64, 0.05, 0.12), main)
		"door":
			_add(root, _box(0.96, 0.96, 0.9), main)
			_add(root, _box(0.66, 0.84, 0.96), material(c.darkened(0.25), alpha), Vector3(0, -0.04, 0))
			_add(root, _sphere(0.06), col.call("yellow"), Vector3(0.22, -0.05, 0.49))
			_add(root, _sphere(0.06), col.call("yellow"), Vector3(0.22, -0.05, -0.49))
		"wheel":
			_add(root, _cyl(0.46, 0.46, 0.34), col.call("black"), Vector3.ZERO, Vector3(0, 0, PI / 2))
			_add(root, _cyl(0.22, 0.22, 0.4), main, Vector3.ZERO, Vector3(0, 0, PI / 2))
		"eye":
			_add(root, _sphere(0.46), col.call("white"))
			_add(root, _sphere(0.22), main, Vector3(0, 0, 0.33), Vector3.ZERO, Vector3(1, 1, 0.5))
			_add(root, _sphere(0.11), col.call("black"), Vector3(0, 0, 0.43), Vector3.ZERO, Vector3(1, 1, 0.5))
			_add(root, _sphere(0.04), col.call("white"), Vector3(0.06, 0.08, 0.47))
		"tree":
			_add(root, _cyl(0.1, 0.13, 0.42), col.call("brown"), Vector3(0, -0.27, 0))
			_add(root, _cyl(0.0, 0.42, 0.72), main, Vector3(0, 0.12, 0))
		"flower":
			_add(root, _cyl(0.035, 0.035, 0.56), col.call("grass"), Vector3(0, -0.2, 0))
			for i in 6:
				var a := TAU * i / 6.0
				_add(root, _sphere(0.12), main, Vector3(cos(a) * 0.17, 0.12, sin(a) * 0.17),
					Vector3.ZERO, Vector3(1, 0.5, 1))
			_add(root, _sphere(0.1), col.call("yellow"), Vector3(0, 0.14, 0))
		_:
			_add(root, _box(0.96, 0.96, 0.96), main)
	return root
