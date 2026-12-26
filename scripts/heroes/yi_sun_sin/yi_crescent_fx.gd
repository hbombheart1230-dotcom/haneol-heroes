class_name YiCrescentFx
extends RefCounted
## 순신 칼바람의 초승달 검기 (12-25): 칼 한 번 = 휜 칼날 한 획. 한 끝에서 다른 끝으로 확 그어져 판정 순간에 다 그어지고, 꼬리부터 마른다.
## 불룩한 쪽 = 겨눈 쪽. 긋는 것은 벤 자국 부품(BladeCutFx) 그대로, 여기는 자리·기울기·길이만 정한다. 그림만 (판정·시각은 BladeStormSkill).

static var _fit: Dictionary = {}


## 잔 칼 k번째 (hit_in초 뒤 판정, gap = 다음 칼까지 초). 반환: 그 획의 자리 (시험).
static func cut(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, k: int, hit_in: float, gap: float, side := false) -> Array:
	var l := s.look.crescent
	var p := place(s, center, dir, k, side)
	var pair := s.side_cuts > 0
	var dry := clampf(gap * l.dry_gaps * (l.pair_gap_k if pair else 1.0), l.pair_dry if pair else l.dry.x, l.dry.y)
	_at(ctx, l.cut.draw, hit_in, func(parent: Node, age: float) -> void:
		_aged(_brush_cut(ctx, parent, l, dried(l.cut, dry), p, age), age))
	return p


## 획의 자리 (순수): [긋기 시작, 끝, 휜 폭 px, 불룩한 쪽]. 칼 번호의 수열로 엇갈린다.
static func _len_r(s: BladeStormSkill) -> float:
	var l := s.look.crescent
	return minf(s.radius, l.len_radius) if l.len_radius > 0.0 else s.radius


static func place(s: BladeStormSkill, center: Vector2, dir: Vector2, k: int, side := false) -> Array:
	var l := s.look.crescent
	var narrow := side or s.is_line()  # 옆 칼·외줄기: 겨눈 줄 위에 짧은 획이 차례로
	var turn: float = 0.0 if narrow else deg_to_rad(l.spread_deg) * [-1.0, 1.0, 0.0][k % 3] * lerpf(0.75, 1.0, _seq(k, 0.569840))
	var a := dir.rotated(turn)
	var out := a.rotated(deg_to_rad(l.lean_deg) * (0.4 if narrow else 1.0) * (1.0 if k % 2 == 0 else -1.0) * lerpf(0.4, 1.0, _seq(k, 0.754878)))
	var length := _len_r(s) * (l.side_len_k if side else l.line_len_k if narrow else lerpf(l.len_k.x, l.len_k.y, _seq(k, 0.618034)))
	var bend := length * lerpf(l.bend_k.x, l.bend_k.y, _seq(k, 0.381966)) * GrowthStep.k(l.thick_by_stage, s.vfx_level)
	var tip := center + a * s.radius * (1.0 if side else l.reach_k[k % l.reach_k.size()])
	var mid := tip - out * bend * 0.5  # 부품의 띠 가운데 줄: 날은 거기서 반 폭 앞
	var over := 0.0  # 기운 획의 어깨가 맞는 거리를 넘으면 그만큼 안으로
	for i in 9:
		var u := i / 4.0 - 1.0
		over = maxf(over, (mid - center + out.orthogonal() * length * 0.5 * u + out * bend * (0.5 - l.cut.bow * u * u)).length() - s.radius)
	mid -= a * over
	var along := out.orthogonal() * length * 0.5 * (1.0 if k % 2 == 0 else -1.0)  # 오가는 칼
	return [mid - along, mid + along, bend, out]


## 막타: 가장 큰 초승달 한 획이 맞는 끝을 따라 부채를 훑는다 (판정 순간 = 다 그어진 때).
static func last(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, hit_in: float) -> void:
	_sweep(ctx, s, s.look.crescent.last, center, dir, hit_in, 1.0, 1.0)


static func _sweep(ctx: SkillContext, s: BladeStormSkill, d: BladeCutData, center: Vector2, dir: Vector2, hit_in: float, size: float,
		side: float) -> void:
	_at(ctx, d.draw, hit_in, func(parent: Node, age: float) -> void:
		_aged(cone(ctx, parent, d, center, dir, s.radius * size, last_deg(s), side, s.look.crescent), age))


## 막타가 훑는 각 (도).
static func last_deg(s: BladeStormSkill) -> float:
	return minf(s.cone_deg * s.look.crescent.last_arc_k, s.look.crescent.last_max_deg)


## 완성의 막타: 작은 획이 반대쪽에서 먼저 스치고, 큰 획 하나.
static func grand_last(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, hit_in: float) -> void:
	var l := s.look.crescent
	_sweep(ctx, s, dried(l.last, l.pre_dry), center, dir, hit_in - l.pre_lead, l.pre_k, -1.0)
	last(ctx, s, center, dir, hit_in)


## 마르는 초만 바꾼 자료 (0.01초마다 하나만 만들어 다시 쓴다).
static func dried(d: BladeCutData, sec: float) -> BladeCutData:
	var key := "%d:%d" % [d.get_instance_id(), roundi(sec * 100.0)]
	if not _fit.has(key):
		var c := d.duplicate() as BladeCutData
		c.dry = roundf(sec * 100.0) / 100.0
		_fit[key] = c
	return _fit[key]


static func _seq(k: int, step: float) -> float:
	return fposmod(k * step + 0.3, 1.0)


## 판정 hit_in초 전, 긋는 초만큼 앞서 띄운다. 이미 늦었으면 (첫 칼) 반쯤 그어진 채로 바로.
static func _at(ctx: SkillContext, draw: float, hit_in: float, fn: Callable) -> void:
	if ctx == null or ctx.fx == null:
		return
	var fx := ctx.fx
	var wait := hit_in - draw
	if wait <= 0.0:
		fn.call(fx, minf(-wait, draw * 0.5))
	elif is_instance_valid(ctx.player):
		TickDelay.after(ctx.player, wait, func() -> void:
			if is_instance_valid(fx) and not ctx.stopped:
				fn.call(fx, 0.0))


## 순신 기술의 한 붓: 파도격이 쓰는 물결 그림 (흰 물마루 + 쪽빛 몸). 회색 매화 붓(brush_stroke)이 아니다 (12-26 잿빛).
static func wave() -> Texture2D:
	return load("res://assets/vfx/wave_band.png") as Texture2D


## 파도 붓 재료: 울돌목 휜 획과 같은 붓 그림·띠 값. 없으면 (붓 값이 없는 판·시험) null → 예전 벤 자국 부품.
static func brush() -> Array:
	var art := wave() if Feedback.instance else null
	var hit := YiFinisherFrame.get_default().swing_hit
	return [art, hit] if art != null and hit != null and YiSwingStroke.on() else []


## 잔 칼 한 획 (p = place()): 파도 붓 휜 획. 29의 쪽빛 붓결 + 흰 물마루 앞날, 단색 파랑 면 없음.
static func _brush_cut(ctx: SkillContext, parent: Node, l: YiCrescentData, d: BladeCutData, p: Array, age: float) -> Node2D:
	var b := brush()
	if b.is_empty():
		return BladeCutFx.play(parent, d, p[0], p[1], p[2], p[3])
	return YiArcStroke.cut(ctx, b[0], YiArcStroke.timed(b[1], maxf(d.draw, 0.06), d.dry), p[0], p[1], p[2], p[3], p[2] * l.brush_w, l.brush_ink, age)


## 막타·날아가는 초승달: 부채를 도는 파도 붓 한 획 (같은 붓, 크기만 다르다).
static func cone(ctx: SkillContext, parent: Node, d: BladeCutData, origin: Vector2, aim: Vector2, radius: float, deg: float, side: float,
		l: YiCrescentData) -> Node2D:
	var b := brush()
	if b.is_empty() or l == null:
		return BladeCutFx.cone(parent, d, origin, aim, radius, deg, side)
	return YiArcStroke.sweep(ctx, b[0], YiArcStroke.timed(b[1], maxf(d.draw, 0.07), d.dry), origin, aim, radius, deg, side, radius * l.last_w,
		d.spiral, l.brush_ink)


static func _aged(fx: Node2D, age: float) -> void:
	if fx == null or age <= 0.0:
		return
	if fx is BladeCutFx:
		(fx as BladeCutFx)._t = age
		(fx as BladeCutFx)._step()
