class_name YiStormStrokes
extends RefCounted
## 칼바람의 물결 획을 놓는다 (YiBowStroke에서 뗌, 400줄 규칙 39): 잔 칼 줄, 긴 칼바람 줄, 막타의 흰 줄이 같은 재료(물결 초승달)를 쓴다.
## 획 하나를 그리는 법은 YiBowStroke, 줄의 자리와 시각은 YiStormRows.

## 잔 칼 물결 한 획의 높이 px: 자료의 wave_px를 장마다.
static func wave_px(s: BladeStormSkill) -> float:
	return GrowthStep.k(s.look.crescent.wave_px, s.vfx_level, 48.0)


## 물결 초승달 한 장 (잔 칼 줄, 막타의 날아가는 흰 줄).
static func crescent(ctx: SkillContext, s: BladeStormSkill, sw: SwingStripData, center: Vector2, dir: Vector2, p_side: float, th: float, chord: float, front: float) -> YiBowStroke:
	var d := sw.duplicate() as SwingStripData
	d.bright_k = s.look.streak_bright  # 29와 같은 밝기 (정점 더 밝힘 없음)와 밑 먹 그림자
	d.ink_peak = 0.0
	var n := YiBowStroke.spawn(ctx, s.look.streak_tex, d, center, dir, p_side, front, 1.0, th)
	if n == null:
		return null
	n.material = YiBowStroke.wave_material()
	n.cres_th = th
	n._ctx = ctx
	n.cres_shade = s.look.streak_shadow
	n.cres_shade_k = s.look.streak_shadow_size
	if n.cres_shade.a > 0.0:
		n._add_shade()
	n.cres_chord = chord
	n.cres_dry = 0.0
	n.cres_chord0_k = 1.0
	n.cres_root = s.look.crescent.brush_root  # 모든 물결 (잔 칼·긴 칼바람·번지는 바람·막타의 흰 줄·부른 물결)
	n.arc_half = 0.1
	n.arc_r = front
	return n


## 33 붓획 재료로 줄 하나: 같은 거리의 원호 (양 끝 부채 끝, 불룩한 쪽 앞)에 29의 흰 물결 결 띠, 번갈아 왼→오·오→왼.
static var _recent: Array = []  ## 방금 그은 줄들 (새 줄부터 100% · 95% · 80%, 그 앞은 마르기 시작)


static func row(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, j: int, r: int, t: float, total: float) -> void:
	var step := YiCrescentFx.charge_step(s, total)
	var sw := YiFinisherFrame.get_default().swing_hit.duplicate() as SwingStripData
	sw.draw = l.row_draw
	sw.peak_at = 1.0
	sw.hold = YiStormRows.stay(s, l, j, r, t, total, l.row_stay.x * l.charge_stay[step])  # 뒤 줄이 남은 채 새 줄이 더 앞에 쌓인다 (또렷한 줄은 셋까지)
	sw.dry = l.row_stay.y * l.charge_stay[step]
	var burst := YiStormBurst.of(s)
	if burst:
		sw.draw = burst.draw
		sw.hold = burst.hold
		sw.dry = burst.dry
	sw.swell.y = 0.85  # 마를 때 통째로 가늘어지지 않고 꼬리부터 (37)
	var seen := YiFinalWave.seen(ctx, center, dir)
	if s.is_line():
		_long(ctx, s, l, center, dir, j, r, t, total, sw, seen)
		return
	var g := YiStormRows.on_screen(s, l, center, dir, j, r, seen, YiFinalWave.across(ctx, dir))  # 맞는 자리 그대로: [시작, 끝]. 그림은 그 두 끝을 잇는 얇은 초승달, 화면 끝을 넘으면 안쪽에
	var a: Vector2 = g[0]
	var b: Vector2 = g[1]
	var mid := (a + b) * 0.5
	var chord := a.distance_to(b)
	var fwd := (b - a).orthogonal().normalized()
	if fwd.dot(dir) < 0.0:
		fwd = -fwd
	var rc := crescent_rc(0.0, chord)
	var sag := chord * float(g[2]) if g.size() > 2 else rc * (1.0 - cos(asin(minf(chord * 0.5 / rc, 0.9))))
	var sgn := 1.0 if YiCrescentFx.ltr(l, j, dir) else -1.0  # 긋는 쪽 = 칼끝 표 (side +1 = 몸 기준 왼→오)
	YiCrescentFx._at(ctx, sw.peak_t(), t, func(_parent: Node, age: float) -> void:
		var n := crescent(ctx, s, sw, mid, fwd, sgn, wave_px(s) * l.charge_thick[step] * (l.spread_thick if s.side_cuts > 0 else 1.0), chord, sag)
		if n == null:
			return
		if ctx.has_meta(SynergyEcho.META_ECHO):
			YiStormRows.called(n, l)
		n.cres_seed = 12 + j
		n._t = age
		if g.size() > 2:  # 번지는 바람: 처짐에 맞는 휨 (반원까지)
			n.cres_sin = sin(2.0 * atan(2.0 * float(g[2])))
			n.cres_ratio = 0.5 / n.cres_sin
		_keep_three(n, s.side_cuts > 0, 1 if s.side_cuts > 0 else 2))
	if burst and g.size() == 2 and t + burst.echo_late < total - 0.03:
		YiStormBurst.echo(burst, ctx, s, sw, center, mid, fwd, sgn, Vector3(wave_px(s) * l.charge_thick[step], chord, sag), j, t)


## 긴 칼바람의 한 줄 (37): 칼에서 앞으로 길게 뻗는 가는 획. 칼 쪽부터 그어지고 칼 쪽(꼬리)부터 마른다. 끝은 그때 맞는 거리까지.
static func _long(ctx: SkillContext, s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, j: int, r: int, t: float, total: float, sw: SwingStripData, seen: float) -> void:
	var th := l.long_px * GrowthStep.k(l.thick_by_stage, s.vfx_level) * l.charge_thick[YiCrescentFx.charge_step(s, total)]
	var p := YiStormRows.long_at(s, l, center, dir, j, r, t, total, seen, th)
	var a: Vector2 = p[0]
	var b: Vector2 = p[1]
	var bow: float = p[2]
	th = p[3]
	var chord := a.distance_to(b)
	var rc := chord * l.long_ratio
	var sag := rc - sqrt(rc * rc - chord * chord * 0.25)
	YiCrescentFx._at(ctx, sw.peak_t(), t, func(_parent: Node, age: float) -> void:
		var n := crescent(ctx, s, sw, (a + b) * 0.5, (b - a).normalized().orthogonal() * bow, bow, th, chord, (sag + th) * 0.5)  # 굵기의 가운데가 줄 위에 (어느 쪽으로 휘어도 부채 끝이 같게)
		if n == null:
			return
		n.cres_ratio = l.long_ratio
		n.cres_tip = l.long_tip
		n.cres_seed = 12 + j
		n._t = age
		_keep_three(n, true))


## 또렷한 줄은 셋까지: 새 줄 100% · 95% · 80%, 그 앞은 마르기 시작 (clear = 새 줄 말고 또렷이 둘 줄 수, quick = 새 줄이 그어지는 동안 다 걷힌다).
static func _keep_three(n: YiBowStroke, quick: bool, clear := 2) -> void:
	_recent = _recent.filter(func(o: Variant) -> bool: return is_instance_valid(o) and (o as Node).is_inside_tree())
	var mine := _recent.filter(func(o: YiBowStroke) -> bool: return o._ctx == n._ctx)  # 겹친 다른 칼바람(동료·짝패)의 줄은 안 건드린다
	for q in mine.size():  # 뒤에서부터 q째 줄
		var o: YiBowStroke = mine[mine.size() - 1 - q]
		if q < clear:
			o.cres_mul = [0.95, 0.8][q]
			o.cres_dry = 0.1 * (q + 1)
		else:
			o._t = maxf(o._t, o.sw.draw + o.sw.hold)  # 그 앞 줄은 지금부터 결대로 마른다
			if quick:
				o.sw.dry = minf(o.sw.dry, o._t - o.sw.draw - o.sw.hold + 0.1)
	_recent.append(n)


static func crescent_rc(_reach: float, chord: float) -> float:
	return maxf(chord * 0.528, chord * 0.5 / 0.9)


## 막 그어질 때만 적 위로 (lift_s초), 그 뒤엔 적 밑으로 내린다.
static func lift_then_drop(node: Node2D, l: YiCrescentData, behind := false) -> void:
	if node == null or not node.is_inside_tree() or l.lift_s <= 0.0:  # lift_s 0 = 올리지 않는다 (순신 위를 덮지 않게, 33)
		return
	var z := node.z_index
	var rel := node.z_as_relative
	node.z_as_relative = false
	node.z_index = l.head_z
	node.get_tree().create_timer(l.lift_s, false).timeout.connect(func() -> void:
		if is_instance_valid(node):
			node.z_index = l.row_z if behind else z
			node.z_as_relative = rel and not behind)
