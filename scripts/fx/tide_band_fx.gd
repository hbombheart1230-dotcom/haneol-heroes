class_name TideBandFx
extends Polygon2D
## 띠를 가로질러 밀고 가는 물 하나 (BossHitData.surge, 30): 네모 하나, 그리기 한 번. 솟는 막을 띠에 늘어놓으면 얼음 덤불로 보여서 따로 둔다.
## 물마루의 가운데 줄이 판정 띠 끝에서 멈춘다 (구불거리는 만큼만 넘나듦). 적과 영웅 아래, 다 빠지면 스스로 없어진다.

const SHADER := preload("res://shaders/tide_band.gdshader")
const PAD := 0.14  # 나가는 쪽의 여유 (폭의 몫): 물마루가 판정 끝에 닿되 네모의 곧은 변에 잘리지 않게

var _age := 0.03  # 맞는 순간 이미 들어와 있게 (BossHitData.surge_from)


## at = 띠 가운데, dir = 긴 쪽, from = 물이 들어오는 쪽의 자리 (친 적).
static func play(d: BossHitData, at: Vector2, dir: Vector2, length: float, width: float, from: Vector2) -> TideBandFx:
	var f := Feedback.instance
	if d == null or d.palette == null or f == null or f.fx == null or not f.fx.is_inside_tree() or length <= 1.0 or width <= 1.0:
		return null
	var host: Node = f.fx.get_parent().get_node_or_null(^"EnemySpawner") if f.fx.get_parent() else null
	if host == null:
		host = f.fx
	var n := make(d, length, width)
	host.add_child(n)
	var x := dir.normalized()
	if (from - at).dot(x.orthogonal()) > 0.0:  # 물은 늘 친 적 쪽에서 온다 (orthogonal = 들어오는 쪽 → 반대쪽이 되게)
		x = -x
	n.global_transform = Transform2D(x, x.orthogonal(), at)
	BossHitFx.below_bodies(host, n)
	return n


static func make(d: BossHitData, length: float, width: float) -> TideBandFx:
	var n := TideBandFx.new()
	var h := Vector2(length, width) * 0.5
	n.polygon = PackedVector2Array([-h, Vector2(h.x, -h.y), Vector2(h.x, h.y + width * PAD), Vector2(-h.x, h.y + width * PAD)])
	n.texture = InkNoise.texture()
	var px := n.texture.get_size()
	n.uv = PackedVector2Array([Vector2.ZERO, Vector2(px.x, 0), Vector2(px.x, px.y * (1.0 + PAD)), Vector2(0, px.y * (1.0 + PAD))])
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("size_px", Vector2(length, width))
	m.set_shader_parameter("life", d.life)
	for k: String in ["hot", "core", "body", "deep", "ink"]:
		m.set_shader_parameter(k, d.palette.get(k))
	n.material = m
	n._age = d.surge_from
	n._show(d.life)
	return n


func _show(life: float) -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("age", minf(_age, life))


func _process(delta: float) -> void:
	_age += delta
	var life := float((material as ShaderMaterial).get_shader_parameter("life"))
	_show(life)
	if _age >= life:
		queue_free()
