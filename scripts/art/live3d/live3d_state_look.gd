class_name Live3DStateLook
extends RefCounted
## 상태별 몸 재질을 모델 메시에 덮어 씌운다 (Live3DHeroData.state_look, Live3DRig.setup). 원래 그림은 그대로 albedo로 넘긴다.
## 같은 SubViewport 안 재질만 바꾸니 그리기 호출은 늘지 않는다. on_giant 재질은 reveal(e, k)로 발끝부터 번져 오른다.

const SHADER := preload("res://shaders/live3d_state.gdshader")
const META := &"state_look_mat"


## 덮어 씌운 재질 (없으면 null). 메시의 원래 재질에서 albedo 그림을 가져오고, 몸 높이(y 범위)는 메시 경계 상자로.
static func apply(model: Node3D, d: Live3DHeroData) -> ShaderMaterial:
	if model == null or d == null or d.state_look == null:
		return null
	var m := ShaderMaterial.new()
	m.shader = SHADER
	d.state_look.apply_to(m)
	var lo := INF
	var hi := -INF
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var src := mi.get_active_material(0) as BaseMaterial3D
		if src and src.albedo_texture and m.get_shader_parameter("albedo_tex") == null:
			m.set_shader_parameter("albedo_tex", src.albedo_texture)
		var box := mi.mesh.get_aabb()
		lo = minf(lo, box.position.y)
		hi = maxf(hi, box.end.y)
		mi.material_override = m
	if lo >= hi:
		return null
	var span := body_span(model)  # 뼈대가 있으면 정점은 뼈대 단위(cm): 몸 높이를 뼈 자리로 재고 m로 맞춘다
	var k := (hi - lo) / (span.y - span.x) if span.y > span.x else 1.0
	m.set_shader_parameter("pos_scale", k)
	m.set_shader_parameter("y_min", (span.x * k) if span.y > span.x else lo)
	m.set_shader_parameter("y_max", (span.y * k) if span.y > span.x else hi)
	model.set_meta(META, m)
	set_on(m, 0.0 if d.state_look.on_giant else 1.0)
	return m


## 뼈대 단위 몸 높이 (발끝 = 가장 낮은 뼈, 머리끝 = 가장 높은 뼈 + 8%). 뼈대가 없으면 (0, 0).
static func body_span(model: Node3D) -> Vector2:
	var found := model.find_children("*", "Skeleton3D", true, false)
	var sk := found[0] as Skeleton3D if not found.is_empty() else null
	if sk == null or sk.get_bone_count() == 0:
		return Vector2.ZERO
	var lo := INF
	var hi := -INF
	for b in sk.get_bone_count():
		var y := sk.get_bone_global_rest(b).origin.y
		lo = minf(lo, y)
		hi = maxf(hi, y)
	lo = minf(lo, 0.0)  # 발끝 = 바닥 (뼈대 원점)
	return Vector2(lo, hi + (hi - lo) * 0.08)


static func set_on(m: ShaderMaterial, k: float) -> void:
	if m:
		m.set_shader_parameter("reveal", clampf(k, 0.0, 1.0))
		m.set_shader_parameter("amount", 1.0 if k > 0.0 else 0.0)


## 거인 변신 정도 k (0~1)만큼 번져 오름 (GiantForm._set_size, 3D 그림을 다시 붙일 때). on_giant가 아닌 재질은 늘 1.
static func reveal(e: Enemy, k: float) -> void:
	var rig := EnemySprite3D.rig_of(e) if e else null
	var pivot := MetaRef.valid(rig.get("pivot")) as Node3D if rig else null
	var d := rig.get("data") as Live3DHeroData if rig else null
	if pivot == null or d == null or d.state_look == null or not d.state_look.on_giant:
		return
	for model in pivot.get_children():
		if model.has_meta(META):
			set_on(model.get_meta(META) as ShaderMaterial, k)
