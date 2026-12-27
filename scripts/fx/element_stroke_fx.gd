class_name ElementStrokeFx
extends Node2D
## 대장 원소 붓 획 하나 (사임당 틀, 12-20 와키 바람): 붓끝이 길을 따라 draw_on초에 1-(1-k)²로 그어지고(그림 가로를 지나온 길에
## 맞춰 늘 날카로운 끝이 붓끝에 있음), 수명 내내 굵기 1.0 → grow, 머문 뒤 ink_stroke 셰이더로 꼬리부터 마른다.
## 판정은 건드리지 않는다 (EnemyAttackFx.strike가 정한 자리·방향을 읽기만). 노드 하나 = 그리기 호출 하나.

const SEGS := 28
const SHADER := preload("res://shaders/ink_stroke.gdshader")

var data: ElementStrokeData
var dir := Vector2.RIGHT
## 부채: 반지름(px)·반각(rad)·쓸어 가는 쪽(±1). 획은 -half → +half를 side 방향으로.
var radius := 150.0
var half := 0.8
var side := 1.0
## 반지름이 길 따라 r × lerp(spiral_in, spiral_out, p) — 안에서 밖으로 휘어 나가는 바람.
var spiral_in := 0.86
var spiral_out := 1.06
var width := 64.0
## 0보다 크면 바깥으로 터져 나가는 획, 휘는 각 rad (ElementStrokeData.lead_deg, 0 = 없음).
var lead := 0.0
var delay := 0.0
## 쓸어 가는 각을 옮김 (rad, 뒤따르는 획의 엇갈린 끝).
var shift := 0.0
var tex: Texture2D
## 그림에서 쓰는 자리 (UV, 폭이 음수면 뒤집음 — 먹이 찬 곳만 잘라 띠를 채울 때, BandMarkFx).
var uv := Rect2(0, 0, 1, 1)
## 꼬인 줄 (twist): 길이 px (0 = 부채·둘레 호), 흔들림 폭 px, 감김 시작 각.
var line_len := 0.0
var twist_amp := 0.0
var phase := 0.0
var turns_k := 1.0
## 둘레를 비울 영웅 (꼬인 줄, data.clear_r > 0일 때). 매 그림마다 지금 자리를 읽는다 (당겨지며 움직임).
var clear_ref: WeakRef
## 시트 속 휜 획 (ElementStrokeData.sheet_lines, BossElementFx.sweep): 마디마다 휜 줄 위의 그림 자리와 옆 반폭 (그림 좌표). 비면 그림을 곧게.
var sheet_at := PackedVector2Array()
var sheet_n := PackedVector2Array()
var bow_px := 0.0
## 늦게 나올 줄이 기다리는 공격 (BossElementFx.spread): 예고가 끊기면 나오지 않고 사라진다. null = 안 봄.
var wait_for: WeakRef
## 나이를 밖에서 받는다 (BossElementFx.lead_brush: 칠 때까지 남은 시간에 맞춤). NAN을 받으면 사라진다. 비면 제 시계.
var clock := Callable()
var _t := 0.0


## 부채꼴 베기 한 박자: 본 획 + 등급만큼 뒤따르는 획 + 먹 가루. parent = 효과 층, origin = 몸, 반지름·각은 판정 그대로.
static func cone(parent: Node, d: ElementStrokeData, origin: Vector2, aim: Vector2, p_radius: float, deg: float,
		p_side: float, tier: int, size_k: float = 1.0) -> Array[ElementStrokeFx]:
	var out: Array[ElementStrokeFx] = []
	if parent == null or d == null or d.body_tex == null:
		return out
	for i in d.strokes(tier):
		var fx := ElementStrokeFx.new()
		fx.data = d
		fx.dir = aim.normalized()
		fx.radius = p_radius * d.radius_k * d.echo_r(i)
		fx.half = deg_to_rad(deg) * 0.5 * d.sweep_k
		fx.tex = d.body_tex
		if i > 0:  # 떨어진 가는 바람 줄: 짧게, 끝이 엇갈리게
			var trim := VfxRng.range_f(d.echo_trim.x, d.echo_trim.y)
			fx.shift = VfxRng.range_f(-1.0, 1.0) * fx.half * (1.0 - trim)
			if d.echo_lead > 0.0:  # 앞질러 나가는 바람 줄: 쓸어 가는 쪽으로 밀고 끝이 바깥으로 흩어짐
				fx.shift = p_side * fx.half * d.echo_lead * VfxRng.range_f(0.6, 1.0)
				fx.spiral_out += d.echo_flare
			fx.half *= trim
			if d.echo_tex:
				fx.tex = d.echo_tex
		fx.side = p_side
		fx.width = d.width_at(tier) * size_k * (1.0 if i == 0 else pow(d.echo_width_k, i))
		if d.width_ref_r > 0.0:
			fx.width *= pow(p_radius / d.width_ref_r, d.width_ref_pow)
		if d.fit_edge:
			fx.width = minf(fx.width, p_radius * 0.5 / maxf(d.grow, 1.0))
			fx.radius = p_radius - fx.width * maxf(d.grow, 1.0) * 0.5
		if d.edge_arc:
			fx.spiral_in = 1.0
			fx.spiral_out = 1.0
			if deg <= d.lead_deg:
				fx.lead = d.lead_bend
				fx.width = p_radius * d.lead_width
				fx.radius = p_radius
		fx.delay = d.echo_delay * i
		fx._t = d.start_age()
		fx.z_index = 5
		if d.under_bodies:
			fx.z_as_relative = false
			fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
		parent.add_child(fx)
		fx.global_position = origin
		fx._attach()
		out.append(fx)
	if not out.is_empty():
		ElementDustFx.along(parent, d, out[0], tier, size_k)
	return out


## 둘레 쓸기 (12-20 칼바람 쓸기): 바람 칼날 strokes(tier)갈래가 고리를 고루 나눠 같은 쪽으로 휘감는다.
## 갈래마다 반지름이 안(r_in 쪽) → 밖(r_out)으로 나선, 길이 = 한 칸 × sweep_k (겹치게). 머리마다 바람 베임·먹 가루.
static func ring(parent: Node, d: ElementStrokeData, origin: Vector2, aim: Vector2, r_out: float, r_in: float,
		tier: int, size_k: float = 1.0) -> Array[ElementStrokeFx]:
	var out: Array[ElementStrokeFx] = []
	if parent == null or d == null or d.body_tex == null:
		return out
	var n := maxi(d.strokes(tier), 1)
	var base := aim.normalized() if aim != Vector2.ZERO else Vector2.RIGHT
	var r := lerpf(r_in, r_out, d.radius_k)
	for i in n:
		var fx := ElementStrokeFx.new()
		fx.data = d
		fx.dir = base.rotated(TAU * i / n + VfxRng.range_f(-0.15, 0.15) + VfxRng.range_f(-0.26, 0.26) * d.vary)
		fx.radius = r
		fx.half = PI / n * d.sweep_k * (1.0 + VfxRng.range_f(-0.25, 0.25) * d.vary)
		fx.spiral_in = lerpf(r_in, r_out, d.ring_span.x) / r
		fx.spiral_out = lerpf(r_in, r_out, d.ring_span.y) / r
		fx.tex = d.body_tex
		fx.uv = Rect2(0, d.tex_rows.x, 1, d.tex_rows.y - d.tex_rows.x)
		fx.side = 1.0
		fx.width = d.width_at(tier) * size_k * (1.0 if i == 0 else d.echo_width_k) * (1.0 + VfxRng.range_f(-0.3, 0.3) * d.vary)
		if d.ring_fit:
			fx.width /= maxf(size_k, 0.01)
			fx.spiral_out = minf(fx.spiral_out, (r_out - fx.width * maxf(d.grow, 1.0) * 0.5) / r)
			fx.spiral_in = minf(fx.spiral_in, fx.spiral_out)
		fx.delay = d.echo_delay * i
		fx._t = d.start_age()
		fx.z_index = 5
		if d.ring_under:  # 영웅을 덮지 않게 몸 아래 바닥으로 (오이당 배 튕기기 33)
			fx.z_as_relative = false
			fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
		parent.add_child(fx)
		fx.global_position = origin
		fx._attach()
		out.append(fx)
		ElementDustFx.along(parent, d, fx, tier, size_k)
	return out


## 곧은 띠 한 획 (12-22 덮치기·찌르기): 몸(origin) → 띠 끝으로 긋고 꼬리부터 지워진다. 끝 = 띠 끝, 폭 = 띠 폭.
static func band(parent: Node, d: ElementStrokeData, origin: Vector2, aim: Vector2, length: float, band_w: float) -> ElementStrokeFx:
	if parent == null or d == null or d.body_tex == null or aim == Vector2.ZERO:
		return null
	var fx := ElementStrokeFx.new()
	fx.data = d
	fx.dir = -aim.normalized()  # 길은 끝에서 거꾸로 잰다 (point: p 0 = 몸, 1 = 띠 끝)
	fx.line_len = length
	fx.tex = d.body_tex
	fx.width = band_w / maxf(d.grow, 1.0)
	fx._t = d.start_age()
	fx.z_index = 5
	if d.under_bodies:
		fx.z_as_relative = false
		fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	parent.add_child(fx)
	fx.global_position = origin + aim.normalized() * length
	fx._attach()
	return fx


## 휜 줄을 마디 수만큼 나눠 그림 자리와 옆 반폭을 미리 셈한다. 마르는 차례(꼬리부터)도 그 줄의 쪽으로.
func read_sheet(line: PackedVector2Array, half_u: float) -> void:
	var size := tex.get_size()
	var c := Curve2D.new()
	for i in line.size():
		var h := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]) * size / 6.0
		c.add_point(line[i] * size, -h, h)
	var total := c.get_baked_length()
	for i in SEGS + 1:
		var at := total * i / SEGS
		var tan := c.sample_baked(minf(at + 4.0, total)) - c.sample_baked(maxf(at - 4.0, 0.0))
		sheet_at.append(c.sample_baked(at) / size)
		sheet_n.append(tan.normalized().rotated(PI * 0.5) * half_u * size.x / size \
			* lerpf(data.sheet_tail, 1.0, smoothstep(0.0, 0.6, float(i) / SEGS)))
	(material as ShaderMaterial).set_shader_parameter("axis", (line[line.size() - 1] - line[0]).normalized())


## 꼬인 줄 (12-20 갈고리 당기기): 판정 띠(몸 → aim × length)를 따라 strokes(tier)가닥이 서로 엇갈려 감기며 끝에서 몸으로 그어진다 (당김 쪽).
static func twist(parent: Node, d: ElementStrokeData, origin: Vector2, aim: Vector2, length: float, band_w: float,
		tier: int, size_k: float = 1.0, hero: Node2D = null) -> Array[ElementStrokeFx]:
	var out: Array[ElementStrokeFx] = []
	if parent == null or d == null or d.body_tex == null:
		return out
	var n := maxi(d.strokes(tier), 1)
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
		out.append(fx)
	if not out.is_empty():
		ElementDustFx.along(parent, d, out[0], tier, size_k)
	return out


func _attach() -> void:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var r := StrokeReveal.data()
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("axis", Vector2.RIGHT)
	m.set_shader_parameter("soft", r.soft)
	m.set_shader_parameter("jitter", r.jitter)
	m.set_shader_parameter("front_ink", r.front_ink)
	m.set_shader_parameter("ink", r.ink)
	m.set_shader_parameter("noise_uv", r.noise_uv)
	m.set_shader_parameter("tail_dry", 0.0 if data and data.whole_fade else 0.5)
	m.set_shader_parameter("erode_gain", r.erode_gain)
	m.set_shader_parameter("reveal", 1.0)
	m.set_shader_parameter("erode", 0.0)
	m.set_shader_parameter("taper", 1.0)  # 폭을 UV.y에 싣는다 (width_no)
	material = m
	if data and data.body_color.a > 0.0:
		colour(data.body_color, data.rim_color, data.light_color)


## 세 색으로 칠한다: 몸(원소색)·테(가는 먹)·밝은 결. 자료의 body_color와 같은 일 — 그림마다 색이 다른 곳(띠)이 직접 부른다.
func colour(body: Color, rim: Color, light: Color) -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("body_col", body)
	m.set_shader_parameter("rim_col", rim)
	m.set_shader_parameter("light_col", light)


func age() -> float:
	return _t - delay


## 붓끝이 간 몫 (0~1, 빨리 긋고 끝에서 느려짐).
func tip() -> float:
	return StrokeReveal.progress(age(), data.draw_on)


## 꼬리가 간 몫 (tail_chase만큼 늦게 앞끝을 뒤쫓음, 0이면 제자리).
func tail() -> float:
	return StrokeReveal.progress(age() - data.tail_chase, data.draw_on) if data.tail_chase > 0.0 else 0.0


## 굵기 배율 (그어지는 동안 1.0 → grow, 칼 닿은 박자(태어난 때)부터 마를 때까지 thin_to로 가늘어짐).
func swell() -> float:
	var s0 := data.start_age()
	var after := clampf((age() - s0) / maxf(data.life() - s0, 0.001), 0.0, 1.0)
	return lerpf(1.0, data.grow, tip()) * lerpf(1.0, data.thin_to, after)


## 칼 닿은 뒤 더 나아간 각 (rad, ease-out). p = 길 위 자리 (꼬리는 travel_tail 몫만).
func moved(p: float = 1.0) -> float:
	if data.travel == 0.0:
		return 0.0
	var k := clampf((age() - data.start_age()) / maxf(data.travel_time, 0.001), 0.0, 1.0)
	return side * data.travel * lerpf(data.travel_tail, 1.0, p) * (1.0 - pow(1.0 - k, 2.0))


## 길 위 p(0~1)의 자리 (몸 기준).
func point(p: float) -> Vector2:
	if line_len > 0.0:
		var env := smoothstep(0.0, 0.18, p) * (1.0 - 0.5 * smoothstep(0.8, 1.0, p))
		if bow_px != 0.0:  # 휜 획 (sweep): 가는 쪽 = -dir, 그 오른쪽이 +
			return dir * line_len * (1.0 - p) + (-dir).rotated(PI * 0.5) * bow_px * (0.5 - (2.0 * p - 1.0) * (2.0 * p - 1.0))
		return dir * line_len * (1.0 - p) + dir.orthogonal() * twist_amp * env * sin(TAU * data.twist_turns * turns_k * p + phase)
	if data == null or data.straighten <= 0.0:
		return _arc(p)
	return _arc(p).lerp(_arc(0.0).lerp(_arc(1.0), p), data.straighten)


## 부채 호 위의 자리 (straighten 전).
func _arc(p: float) -> Vector2:
	if lead > 0.0:  # 좁고 먼 부채: 몸 앞 → 바깥 끝으로 터져 나감
		return Vector2.from_angle(dir.angle() + side * lerpf(-lead, lead, p)) * radius * lerpf(0.06, 1.0, p)
	var a := dir.angle() + shift + moved(p) + side * lerpf(-half, half, p)
	return Vector2.from_angle(a) * radius * lerpf(spiral_in, spiral_out, p)


## 영웅 둘레 굵기 배율: clear_r 안은 clear_k, 그 바깥 1.5배까지 부드럽게 1로 (hero_at = INF면 1).
func clear_mul(at: Vector2, hero_at: Vector2) -> float:
	if data.clear_r <= 0.0 or hero_at == Vector2.INF:
		return 1.0
	return lerpf(data.clear_k, 1.0, smoothstep(data.clear_r, data.clear_r * 1.5, at.distance_to(hero_at)))


## 길 따라 굵기 몫: 꼬리는 가늘게 시작, 끝은 날카롭게.
func profile(u: float) -> float:
	return lerpf(data.tail_w * (0.5 if lead > 0.0 else 1.0), 1.0, smoothstep(0.0, 0.35, u)) * lerpf(1.0, maxf(data.tip_w, 0.75) if lead > 0.0 else data.tip_w, smoothstep(0.7, 1.0, u))


## 기다리던 예고가 끊겼나 (아직 안 나온 줄만).
func called_off() -> bool:
	if wait_for == null or age() >= 0.0:
		return false
	var a := wait_for.get_ref() as EnemyAttack
	return a == null or a.state != EnemyAttack.State.WINDUP


func _process(delta: float) -> void:
	_t = float(clock.call()) if clock.is_valid() else _t + delta
	if is_nan(_t) or called_off():
		queue_free()
		return
	var m := material as ShaderMaterial
	if m:
		var e := clampf((age() - data.draw_on - data.hold) / maxf(data.dry, 0.001), 0.0, 1.0)
		if data.whole_fade:  # 통째 사라짐: 갉지 않고 옅어짐 (꼬리 마름도 끔, _attach)
			modulate.a = 1.0 - e
		else:
			m.set_shader_parameter("erode", e)
			modulate.a = 1.0 - e * data.dry_fade
	if age() >= data.life():
		queue_free()
	queue_redraw()


## 순수: 그 마디 폭의 번호 (¼px 눈금, 1~4000). 셰이더가 무게로 써서 폭이 줄어드는 마디의 그림 결을 곧게 편다 (ink_stroke taper, 12-28 톱니).
static func width_no(w: float) -> float:
	return clampf(roundf(w * 4.0), 1.0, 4000.0)


## 이번 틀의 띠: 마디마다 두 점과 그림 좌표 (세모 차례·색은 안 변해 그대로 쓴다).
var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


func _draw() -> void:
	var h := tip()
	var h0 := tail()
	if h - h0 <= 0.001:
		return
	_build(h0, h)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(),
		PackedFloat32Array(), tex.get_rid())


## 꼬리 h0 ~ 앞끝 h의 띠를 셈한다. 곧게 편·터져 나가는·꼬인 줄이 아닌 보통 호는 각과 반지름이 길 몫에 곧은 비례라
## 마디마다 point()를 세 번 부르지 않고 바로 셈한다 (12-23 틀마다 스크립트 2.8ms까지, 답은 같다).
func _build(h0: float, h: float) -> void:
	var sw := width * swell()
	var hero := clear_ref.get_ref() as Node2D if clear_ref else null
	var hero_at := to_local(hero.global_position) if is_instance_valid(hero) else Vector2.INF
	var clears := data.clear_r > 0.0 and hero_at != Vector2.INF
	var segs := SEGS if line_len < 700.0 or not sheet_at.is_empty() else SEGS * 3  # 긴 띠: 마디가 길면 가늘어지는 꼬리가 톱니로 꺾여 보인다
	var arc := line_len <= 0.0 and data.straighten <= 0.0 and lead <= 0.0
	var a0 := dir.angle() + shift + moved(0.0) - side * half
	var a1 := moved(1.0) - moved(0.0) + side * half * 2.0
	var r0 := radius * spiral_in
	var r1 := radius * (spiral_out - spiral_in)
	var tag := data.tint
	if _cols.size() != (segs + 1) * 2 or _cols[0] != tag:
		_cols.resize((segs + 1) * 2)
		_cols.fill(tag)
	if _idx.size() != segs * 6:
		_idx.clear()
		for i in segs:
			var k := i * 2
			_idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	_pts.clear()
	_uvs.clear()
	for i in segs + 1:
		var u := float(i) / segs
		var q := lerpf(h0, h, u)
		var at: Vector2
		var tan: Vector2
		if arc:
			at = Vector2.from_angle(a0 + a1 * q) * (r0 + r1 * q)
			tan = Vector2.from_angle(a0 + a1 * (q + 0.01)) * (r0 + r1 * (q + 0.01)) \
				- Vector2.from_angle(a0 + a1 * (q - 0.01)) * (r0 + r1 * (q - 0.01))
		else:
			at = point(q)
			tan = point(q + 0.01) - point(q - 0.01)
		var along := q / h if h0 > 0.0 else u  # 꼬리가 지워질 때 그림을 찌그러뜨리지 않게: 앞끝 기준 자리
		var w := sw * profile(along) * (smoothstep(0.0, 0.35, u) if h0 > 0.0 else 1.0)
		if clears:
			w *= clear_mul(at, hero_at)
		var n := tan.normalized().orthogonal() * (-0.5 * side * w)
		_pts.append(at - n)
		_pts.append(at + n)
		if not sheet_at.is_empty():
			var j := mini(int(along * SEGS), SEGS - 1)
			var c := sheet_at[j].lerp(sheet_at[j + 1], along * SEGS - j)
			var m := sheet_n[j].lerp(sheet_n[j + 1], along * SEGS - j)
			_uvs.append(c - m)
			_uvs.append(c + m)
			continue
		var x := uv.position.x + along * data.tex_end * uv.size.x
		var wide_no := width_no(w)
		_uvs.append(Vector2(x, wide_no + uv.position.y * 0.5))
		_uvs.append(Vector2(x, wide_no + uv.end.y * 0.5))
