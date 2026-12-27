class_name ElementStrokePaths
extends RefCounted
## ElementStrokeFx에서 뗀 길 만들기 (400줄): 시트 속 휜 획, 꼬인 줄.


## 휜 줄을 마디 수만큼 나눠 그림 자리와 옆 반폭을 미리 셈한다. 마르는 차례(꼬리부터)도 그 줄의 쪽으로.
static func read_sheet(fx: ElementStrokeFx, line: PackedVector2Array, half_u: float) -> void:
	var size := fx.tex.get_size()
	var c := Curve2D.new()
	for i in line.size():
		var h := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]) * size / 6.0
		c.add_point(line[i] * size, -h, h)
	var total := c.get_baked_length()
	for i in ElementStrokeFx.SEGS + 1:
		var at := total * i / ElementStrokeFx.SEGS
		var tan := c.sample_baked(minf(at + 4.0, total)) - c.sample_baked(maxf(at - 4.0, 0.0))
		fx.sheet_at.append(c.sample_baked(at) / size)
		fx.sheet_n.append(tan.normalized().rotated(PI * 0.5) * half_u * size.x / size \
			* lerpf(fx.data.sheet_tail, 1.0, smoothstep(0.0, 0.6, float(i) / ElementStrokeFx.SEGS)))
	(fx.material as ShaderMaterial).set_shader_parameter("axis", (line[line.size() - 1] - line[0]).normalized())
	(fx.material as ShaderMaterial).set_shader_parameter("taper", 0.0)  # 시트 속 획은 UV가 그림 자리 그대로 (폭 번호가 아니다)


## 꼬인 줄 (12-20 갈고리 당기기): 판정 띠(몸 → aim × length)를 따라 strokes(tier)가닥이 서로 엇갈려 감기며 끝에서 몸으로 그어진다 (당김 쪽).
static func twist(parent: Node, d: ElementStrokeData, origin: Vector2, aim: Vector2, length: float, band_w: float,
		tier: int, size_k: float = 1.0, hero: Node2D = null) -> Array[ElementStrokeFx]:
	var out: Array[ElementStrokeFx] = []
	if parent == null or d == null or d.body_tex == null:
		return out
	var n := maxi(d.strokes(tier), 1) + FxWeightData.data().again(tier)
	for i in n:
		var fx := ElementStrokeFx.new()
		fx.data = d
		fx.clear_ref = weakref(hero) if hero and d.clear_r > 0.0 else null
		fx.dir = aim.normalized() if aim != Vector2.ZERO else Vector2.RIGHT
		fx.line_len = length * d.radius_k
		fx.twist_amp = band_w * 0.5 * d.twist_amp_k * [1.0, 0.7, 0.5][mini(i, 2)]  # 가닥마다 폭이 달라 덜 기계적
		fx.phase = PI * i + VfxRng.range_f(-0.3, 0.3)
		fx.turns_k = 1.0 + 0.35 * i + VfxRng.range_f(-0.1, 0.1)  # 가닥마다 감김이 달라 밧줄처럼 안 땋임
		fx.tex = d.body_tex
		fx.width = d.width_at(tier) * size_k * (1.0 if i == 0 else d.echo_width_k)
		fx.delay = d.echo_delay * i
		fx._t = d.start_age()
		fx.z_index = 5
		if d.under_bodies:  # 돌진이 지나간 흙·불: 바닥 쪽 (몸 앞이면 영웅을 꿰뚫은 말뚝처럼 보였다, 12-24)
			fx.z_as_relative = false
			fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
		parent.add_child(fx)
		fx.global_position = origin
		fx._attach()
		fx.weigh(tier, fx.twist_amp, band_w * 0.5, i == n - 1)
		out.append(fx)
	if not out.is_empty():
		ElementDustFx.along(parent, d, out[0], tier, size_k)
	return out
