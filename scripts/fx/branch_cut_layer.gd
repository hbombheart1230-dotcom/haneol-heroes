class_name BranchCutLayer
extends Node2D
## 칼자국 보이기 (BranchRuleCut, 사용자 12-14 '다'). 전장(FxLayer 옆)에 하나, 한 _draw에서 모두 그린다 (같은 그림 → 한 번에 묶임).
## 시간 순서: 벨 때마다 머리 위 한 줄에 칼획이 하나씩 진해지고 (빈 자리는 옅게 = 몇 번 남았나), 다 차면 몸에 작은 먹만 튄다
## (사용자 12-22: 몸 위 큰 칼획은 거인에서 몸을 덮어 뺐다 — burst_tex 없음; 있으면 예전처럼 그린다). 칼자국 줄은 머리 위에만.
## 그림 수치는 BranchRuleCut.look (BranchCutLook) — 동작 파일과 나뉘어 효과 쪽이 바꿔 끼운다.

const NAME := &"BranchCutLayer"

static var instance: BranchCutLayer
## [weakref(Enemy), BranchRuleCut, 나이 (음수 = 아직 기다림)]
var _tracked: Array = []
## [자리, 크기, 나이, BranchRuleCut, 굵기 배율]
var _bursts: Array = []
var _drawn := false


static func ensure(fx: Node) -> BranchCutLayer:
	if is_instance_valid(instance) and instance.is_inside_tree():
		return instance
	if fx == null or not is_instance_valid(fx) or fx.get_parent() == null:
		return null
	var l := fx.get_parent().get_node_or_null(NodePath(String(NAME))) as BranchCutLayer
	if l == null:
		l = BranchCutLayer.new()
		l.name = NAME
		l.z_index = 6
		fx.get_parent().add_child(l)
	instance = l
	return l


## 기본 칼 명중에서 그릴 곳 (FxLayer): 층이 있으면 그 층, 없으면 영웅 기술 도구의 FxLayer.
static func fx_of(player: Player) -> Node:
	if is_instance_valid(instance) and instance.is_inside_tree():
		return instance
	var c := player.get_node_or_null("SkillCaster") as SkillCaster if player else null
	return c.context().fx if c else null


## 칼자국이 하나 늘었다. after초 뒤부터 그린다 (옮겨붙음은 터짐이 60% 지난 뒤 — 한 순간 겹 수 ≤3, 효과 쪽 12-14).
static func note(fx: Node, en: Enemy, rule: BranchRuleCut, after: float = 0.0) -> void:
	if HeadMark.cuts(en, rule):  # 정예·중장·대장은 머리 위 표식으로 (12-24): 거인도 머리 위 제자리
		return
	var l := ensure(fx)
	if l == null or rule.look == null:
		return
	for p in l._tracked:
		if p[0].get_ref() == en:
			return
	if l._tracked.size() >= rule.look.max_drawn:  # 그리기 상한 (쌓임은 그대로 센다)
		return
	l._tracked.append([weakref(en), rule, -after])


## 다 차서 터졌다. 큰 터짐(burst_size)은 길이 대신 획 굵기로 (크기 ≤ 본체 1.1배, 효과 쪽 12-14).
static func burst(fx: Node, en: Enemy, rule: BranchRuleCut) -> void:
	var l := ensure(fx)
	if l == null or en == null or rule.look == null:
		return
	var r := en.body_radius * en.size_mult
	l._bursts.append([en.global_position - Vector2(0, r * rule.look.burst_rise), r * rule.look.burst_scale, 0.0, rule,
		float(rule.v(&"burst_size"))])


func live_count() -> int:
	return _tracked.size() + _bursts.size()


func _process(delta: float) -> void:
	for i in range(_tracked.size() - 1, -1, -1):
		var en := _tracked[i][0].get_ref() as Enemy
		_tracked[i][2] = float(_tracked[i][2]) + delta
		if float(_tracked[i][2]) < 0.0:
			continue
		if en == null or not is_instance_valid(en) or en.health == null or not en.health.is_alive() or (_tracked[i][1] as BranchRuleCut).count(en) <= 0:
			_tracked.remove_at(i)
	for i in range(_bursts.size() - 1, -1, -1):
		var b: Array = _bursts[i]
		var lk: BranchCutLook = (b[3] as BranchRuleCut).look
		b[2] += delta
		if float(b[2]) >= lk.burst_total():
			_bursts.remove_at(i)
	var busy := not _tracked.is_empty() or not _bursts.is_empty()
	if busy or _drawn:  # 비면 한 번 지우고 멈춤
		queue_redraw()
	_drawn = busy


## 사라짐: 앞 60%는 그대로, 마지막 40%는 가장자리부터 갉아먹듯 (획 굵기가 먼저 줄고 알파는 늦게, 선형 알파 X).
static func erode(u: float, from: float) -> Vector2:
	var e := clampf((u - from) / maxf(1.0 - from, 0.001), 0.0, 1.0)
	return Vector2(1.0 - e * e, 1.0 - e)  # x = 남은 알파, y = 남은 굵기


func _draw() -> void:
	for p in _tracked:
		var en := p[0].get_ref() as Enemy
		var rule: BranchRuleCut = p[1]
		var lk := rule.look
		if en == null or lk.stroke_tex == null or float(p[2]) < 0.0:
			continue
		var n := rule.count(en)
		var need := rule.need_of(en)
		var r := en.body_radius * en.size_mult
		var mid := to_local(en.global_position) + Vector2(0, -r * lk.row_rise)
		for i in need:
			var at := mid + Vector2((i - (need - 1) * 0.5) * lk.stroke_gap, 0)
			var on := i < n
			_stroke(lk.stroke_tex, at, lk.stroke_size * (lk.shade_pad + 0.07 if on else 1.0), -0.9, Color(lk.shade, lk.shade.a * (1.0 if on else 0.35)))
			if on:
				_stroke(lk.stroke_tex, at, lk.stroke_size, -0.9, lk.color)
	for b in _bursts:
		var lk: BranchCutLook = (b[3] as BranchRuleCut).look
		var age := float(b[2])
		var at := to_local(b[0] as Vector2)
		var sz := float(b[1])
		var thick := float(b[4])
		var whole := lk.burst_total()
		if lk.splat_tex and age < minf(lk.splat_time, whole):
			var ef := erode(age / minf(lk.splat_time, whole), lk.erode_from)
			var ss := Vector2.ONE * splat_px(sz, ef.y, lk)
			draw_texture_rect(lk.splat_tex, Rect2(at - ss * 0.5, ss), false, Color(lk.shade, lk.splat_alpha * ef.x))
		if lk.burst_tex == null:
			continue
		var w := sz * 0.4 * thick
		var ink := span(age + lk.ink_lead, lk)
		_part(lk.burst_tex, at, Vector2(sz, w) * lk.shade_pad, lk.burst_angle, ink, Color(lk.shade, lk.shade.a * lk.burst_alpha))
		var col := span(age, lk)
		_part(lk.burst_tex, at, Vector2(sz, w), lk.burst_angle, col, Color(lk.burst_color, lk.burst_color.a * lk.burst_alpha))
		var lt := clampf(1.0 - (age - lk.burst_draw) / maxf(lk.light_time, 0.001), 0.0, 1.0) if age >= lk.burst_draw * 0.7 else 0.0
		if lt > 0.0:  # 머리가 끝에 닿는 순간 빛 심 (가장 진하고 밝음), light_time초에 걷힘
			_part(lk.burst_tex, at, Vector2(sz, w * lk.light_w), lk.burst_angle, col, Color(lk.burst_light, lk.burst_light.a * lt))
	draw_set_transform(Vector2.ZERO)


## 터짐 획의 보이는 구간 (x = 꼬리, y = 머리, 0~1): burst_draw초에 머리가 칠함 곡선으로 나아가고, 그 뒤 burst_life초에 꼬리가 따라간다.
static func span(t: float, lk: BranchCutLook) -> Vector2:
	var k := clampf(t / maxf(lk.burst_draw, 0.001), 0.0, 1.0)
	var d := clampf((t - lk.burst_draw) / maxf(lk.burst_life, 0.001), 0.0, 1.0)
	return Vector2(1.0 - (1.0 - d) * (1.0 - d), 1.0 - (1.0 - k) * (1.0 - k))


## 터짐 먹 튐 지름 (sz = 몸 반경 × burst_scale, k = 남은 굵기): 거인도 splat_max를 넘지 않는다.
static func splat_px(sz: float, k: float, lk: BranchCutLook) -> float:
	return minf(sz * 0.7, lk.splat_max) * (0.6 + 0.4 * k)


## 획을 [꼬리, 머리] 구간에만 (그림 한 장을 그 길이로 펴서 — 붓끝 뾰족함이 머리에 그대로 남아 달려가며 그어짐).
func _part(tex: Texture2D, at: Vector2, sz: Vector2, ang: float, sp: Vector2, col: Color) -> void:
	if sp.y - sp.x <= 0.01 or col.a <= 0.0:
		return
	draw_set_transform(at, ang)
	draw_texture_rect(tex, Rect2(Vector2(-sz.x * 0.5 + sz.x * sp.x, -sz.y * 0.5), Vector2(sz.x * (sp.y - sp.x), sz.y)), false, col)


func _stroke(tex: Texture2D, at: Vector2, sz: Vector2, ang: float, col: Color) -> void:
	draw_set_transform(at, ang)
	draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, col)
