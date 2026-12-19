class_name SwordTrail3D
extends MeshInstance3D

var hilt_marker: Node3D
var tip_marker: Node3D
var emitting: bool = false
var is_dt: bool = false

var _base_core := Color("#FFF0A6")
var _base_tail := Color("#EB5612")
var _points: Array[Dictionary] = [] # {"hilt": Vector3, "tip": Vector3, "age": float}
var _imm: ImmediateMesh
var _mat: ShaderMaterial
var _was_emitting: bool = false

const MAX_AGE: float = 0.21
const MAX_POINTS: int = 36
const SUBDIVS: int = 5
const TIP_EXTENSION: float = 0.16

func _ready() -> void:
	top_level = true
	_imm = ImmediateMesh.new()
	mesh = _imm
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/blade_trail.gdshader")
	material_override = _mat

func set_style_colors(core: Color, tail: Color) -> void:
	_base_core = core
	_base_tail = tail

func clear_trail() -> void:
	_points.clear()
	if _imm != null:
		_imm.clear_surfaces()

func set_emitting(active: bool, dt_on: bool = false) -> void:
	if active and not _was_emitting:
		if not _points.is_empty():
			var oldest_gap: float = float(_points[0]["age"])
			var far_jump: bool = false
			if hilt_marker != null and is_instance_valid(hilt_marker):
				far_jump = hilt_marker.global_position.distance_to(_points[0]["hilt"]) > 1.8
			if oldest_gap > 0.08 or far_jump:
				_points.clear()
	_was_emitting = active
	emitting = active
	is_dt = dt_on
	if _mat != null:
		_mat.set_shader_parameter("core_color", Color("#FFF49A") if dt_on else _base_core)
		_mat.set_shader_parameter("tail_color", Color("#FF2A04") if dt_on else _base_tail)
		_mat.set_shader_parameter("intensity", 4.6 if dt_on else 3.1)

func _process(delta: float) -> void:
	for i in range(_points.size() - 1, -1, -1):
		_points[i]["age"] = float(_points[i]["age"]) + delta
		if float(_points[i]["age"]) >= MAX_AGE:
			_points.remove_at(i)

	if emitting and hilt_marker != null and tip_marker != null and is_instance_valid(hilt_marker) and is_instance_valid(tip_marker):
		var hp: Vector3 = hilt_marker.global_position
		var raw_tp: Vector3 = tip_marker.global_position
		var axis: Vector3 = raw_tp - hp
		var tp: Vector3 = raw_tp + (axis.normalized() * TIP_EXTENSION if axis.length_squared() > 0.0001 else Vector3.ZERO)
		var moved_enough: bool = _points.is_empty() or hp.distance_squared_to(_points[0]["hilt"]) > 0.0004 or tp.distance_squared_to(_points[0]["tip"]) > 0.0009
		if moved_enough:
			_points.push_front({"hilt": hp, "tip": tp, "age": 0.0})
			if _points.size() > MAX_POINTS:
				_points.pop_back()

	_rebuild_mesh()

static func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2: float = t * t
	var t3: float = t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)

func _rebuild_mesh() -> void:
	if _imm == null:
		return
	_imm.clear_surfaces()
	var cnt: int = _points.size()
	if cnt < 2:
		return
	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)

	for i in range(cnt - 1):
		var i0: int = maxi(0, i - 1)
		var i1: int = i
		var i2: int = i + 1
		var i3: int = mini(cnt - 1, i + 2)
		var steps: int = SUBDIVS if cnt >= 3 else 1
		for s in range(steps):
			var f: float = float(s) / float(steps)
			var u: float = clampf(lerpf(float(_points[i1]["age"]), float(_points[i2]["age"]), f) / MAX_AGE, 0.0, 1.0)
			var hp: Vector3 = _catmull(_points[i0]["hilt"], _points[i1]["hilt"], _points[i2]["hilt"], _points[i3]["hilt"], f)
			var tp: Vector3 = _catmull(_points[i0]["tip"], _points[i1]["tip"], _points[i2]["tip"], _points[i3]["tip"], f)
			_imm.surface_set_uv(Vector2(u, 0.0))
			_imm.surface_add_vertex(to_local(hp))
			_imm.surface_set_uv(Vector2(u, 1.0))
			_imm.surface_add_vertex(to_local(tp))

	var last: Dictionary = _points[cnt - 1]
	var u_last: float = clampf(float(last["age"]) / MAX_AGE, 0.0, 1.0)
	_imm.surface_set_uv(Vector2(u_last, 0.0))
	_imm.surface_add_vertex(to_local(last["hilt"]))
	_imm.surface_set_uv(Vector2(u_last, 1.0))
	_imm.surface_add_vertex(to_local(last["tip"]))
	_imm.surface_end()
