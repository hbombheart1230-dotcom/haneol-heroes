class_name BranchCutLayer
extends Node2D
## 칼자국 보이기 (BranchRuleCut, 사용자 12-14 '다'). 전장(FxLayer 옆)에 하나, 한 _draw에서 모두 그린다 (같은 그림 → 한 번에 묶임).
## 시간 순서: 벨 때마다 머리 위 한 줄에 칼획이 하나씩 진해지고 (빈 자리는 옅게 = 몇 번 남았나), 다 차면 몸 위로 칼획 둘이 차례로
## 엇갈려 지나가고 먹이 튄다. 칼자국 줄은 몸 위(머리 위)에만 — 적을 가리지 않는다. 터짐 획은 burst_life초 안에 흐려진다.

const NAME := &"BranchCutLayer"

static var instance: BranchCutLayer
## [weakref(Enemy), BranchRuleCut]
var _tracked: Array = []
## [자리, 크기, 나이, BranchRuleCut]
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


## 칼자국이 하나 늘었다.
static func note(fx: Node, en: Enemy, rule: BranchRuleCut) -> void:
	var l := ensure(fx)
	if l == null:
		return
	for p in l._tracked:
		if p[0].get_ref() == en:
			return
	if l._tracked.size() >= rule.max_drawn:  # 그리기 상한 (쌓임은 그대로 센다)
		return
	l._tracked.append([weakref(en), rule])


## 다 차서 터졌다.
static func burst(fx: Node, en: Enemy, rule: BranchRuleCut) -> void:
	var l := ensure(fx)
	if l == null or en == null:
		return
	var r := en.body_radius * en.size_mult
	l._bursts.append([en.global_position - Vector2(0, r * rule.burst_rise), r * rule.burst_scale, 0.0, rule])


func live_count() -> int:
	return _tracked.size() + _bursts.size()


func _process(delta: float) -> void:
	for i in range(_tracked.size() - 1, -1, -1):
		var en := _tracked[i][0].get_ref() as Enemy
		if en == null or not is_instance_valid(en) or en.health == null or not en.health.is_alive() or (_tracked[i][1] as BranchRuleCut).count(en) <= 0:
			_tracked.remove_at(i)
	for i in range(_bursts.size() - 1, -1, -1):
		var b: Array = _bursts[i]
		var rule: BranchRuleCut = b[3]
		b[2] += delta
		if float(b[2]) >= rule.burst_life + rule.second_delay:
			_bursts.remove_at(i)
	var busy := not _tracked.is_empty() or not _bursts.is_empty()
	if busy or _drawn:  # 비면 한 번 지우고 멈춤
		queue_redraw()
	_drawn = busy


func _draw() -> void:
	for p in _tracked:
		var en := p[0].get_ref() as Enemy
		var rule: BranchRuleCut = p[1]
		if en == null or rule.stroke_tex == null:
			continue
		var n := rule.count(en)
		var need := rule.need_of(en)
		var r := en.body_radius * en.size_mult
		var mid := to_local(en.global_position) + Vector2(0, -r * rule.row_rise)
		for i in need:
			var at := mid + Vector2((i - (need - 1) * 0.5) * rule.stroke_gap, 0)
			var on := i < n
			_stroke(rule.stroke_tex, at, rule.stroke_size * (rule.shade_pad + 0.07 if on else 1.0), -0.9, Color(rule.shade, rule.shade.a * (1.0 if on else 0.35)))
			if on:
				_stroke(rule.stroke_tex, at, rule.stroke_size, -0.9, rule.color)
	for b in _bursts:
		var rule: BranchRuleCut = b[3]
		var age := float(b[2])
		var at := to_local(b[0] as Vector2)
		var sz := float(b[1])
		if rule.splat_tex:
			var fade := 1.0 - clampf(age / (rule.burst_life + rule.second_delay), 0.0, 1.0)
			draw_texture_rect(rule.splat_tex, Rect2(at - Vector2(sz, sz) * 0.35, Vector2(sz, sz) * 0.7), false, Color(rule.shade, rule.shade.a * 0.6 * fade))
		if rule.burst_tex == null:
			continue
		for k in 2:  # 둘째 획은 조금 늦게 (시간 순서: 한 번, 또 한 번)
			var t := age - k * rule.second_delay
			if t < 0.0 or t > rule.burst_life:
				continue
			var u := t / rule.burst_life
			var col := Color(rule.color, rule.color.a * rule.burst_alpha * (1.0 - u))
			var s := Vector2(sz, sz * 0.4) * (0.8 + 0.3 * minf(u * 4.0, 1.0))
			var ang := -0.7 if k == 0 else 0.7
			_stroke(rule.burst_tex, at, s * rule.shade_pad, ang, Color(rule.shade, rule.shade.a * rule.burst_alpha * (1.0 - u)))
			_stroke(rule.burst_tex, at, s, ang, col)
	draw_set_transform(Vector2.ZERO)


func _stroke(tex: Texture2D, at: Vector2, sz: Vector2, ang: float, col: Color) -> void:
	draw_set_transform(at, ang)
	draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, col)
