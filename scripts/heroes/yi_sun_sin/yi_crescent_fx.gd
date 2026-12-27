class_name YiCrescentFx
extends RefCounted
## 순신 칼바람의 초승달 검기 (12-25): 칼 한 번 = 휜 칼날 한 획. 한 끝에서 다른 끝으로 확 그어져 판정 순간에 다 그어지고, 꼬리부터 마른다.
## 불룩한 쪽 = 겨눈 쪽. 긋는 것은 벤 자국 부품(BladeCutFx) 그대로, 여기는 자리·기울기·길이만 정한다. 그림만 (판정·시각은 BladeStormSkill).

static var _fit: Dictionary = {}


## 잔 칼 k번째 (hit_in초 뒤 판정, gap = 다음 칼까지 초). 반환: 그 획의 자리 (시험).
static func cut(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, k: int, hit_in: float, gap: float, side := false, n := 0, last_in := 0.0) -> Array:
	var l := s.look.crescent
	var p := place(s, center, dir, k, side, n)
	var pair := s.side_cuts > 0
	var dry := clampf(gap * l.dry_gaps * (l.pair_gap_k if pair else 1.0), l.pair_dry if pair else l.dry.x, l.dry.y)
	var cd := dried(l.cut, dry)
	if n > 0 and not side and not s.is_line():  # 가로 베기를 앞으로 쌓기: 앞서 그은 획은 남았다가, 막타가 그어진 뒤 가까운 줄부터 사라진다
		cd = held(l.cut, last_in + l.stack_hold + k * l.stack_step, l.stack_dry)
	_at(ctx, l.cut.draw, hit_in, func(parent: Node, age: float) -> void:
		_aged(_brush_cut(ctx, parent, l, cd, p, age), age))
	return p


## 획의 자리 (순수): [긋기 시작, 끝, 휜 폭 px, 불룩한 쪽]. 칼 번호의 수열로 엇갈린다.
static func _len_r(s: BladeStormSkill) -> float:
	var l := s.look.crescent
	return minf(s.radius, l.len_radius) if l.len_radius > 0.0 else s.radius


const LINE_FILL := 0.8  ## 외줄기 앞 칼질 획의 현 = 그 자리 맞는 폭 × 이 값


static func place(s: BladeStormSkill, center: Vector2, dir: Vector2, k: int, side := false, n := 0) -> Array:
	var l := s.look.crescent
	var narrow := side or s.is_line()  # 옆 칼·외줄기: 겨눈 줄 위에 짧은 획이 차례로
	if not narrow and n > 1:
		return _row(s, l, center, dir, k, n)
	if not narrow:
		return _forward(s, l, center, dir, k)
	var a := dir
	var out := a.rotated(deg_to_rad(l.lean_deg) * 0.4 * (1.0 if k % 2 == 0 else -1.0) * lerpf(0.4, 1.0, _seq(k, 0.754878)))
	var length := _len_r(s) * (l.side_len_k if side else l.line_len_k)
	if not side and s.is_line():  # 외줄기의 앞 칼질도 그 자리에서 실제로 맞는 부채 폭의 LINE_FILL배까지 (짧은 획 조각으로만 보이던 것, 메인 12-27)
		var tip_d := s.radius * l.reach_k[k % l.reach_k.size()]
		length = maxf(length, LINE_FILL * 2.0 * tip_d * tan(deg_to_rad(s.cone_deg) * 0.5))
	var bend := length * lerpf(l.bend_k.x, l.bend_k.y, _seq(k, 0.381966)) * GrowthStep.k(l.thick_by_stage, s.vfx_level)
	var tip := center + a * s.radius * (1.0 if side else l.reach_k[k % l.reach_k.size()])
	var mid := tip - out * bend * 0.5  # 부품의 띠 가운데 줄: 날은 거기서 반 폭 앞
	mid -= a * _over(l, center, mid - out.orthogonal() * length * 0.5, mid + out.orthogonal() * length * 0.5, out, bend, s.radius)
	var along := out.orthogonal() * length * 0.5 * (1.0 if k % 2 == 0 else -1.0)  # 오가는 칼
	return [mid - along, mid + along, bend, out]


## 가로 베기 줄 (12-27 사용자 "가로로 그으면서 앞쪽으로 쌓아 나가"): k째 잔 칼 = 영웅 앞 d 거리에서 부채를 가로지르는 살짝 휜 초승달 (왼→오, 다음은 오→왼).
## 첫 줄은 영웅 바로 앞(row_near px), 줄 사이는 고르게, 막타(부채를 훑는 큰 획)가 맨 끝 줄. 폭 = 그 거리의 부채 폭.
## 반환: [시작, 끝, 휜 폭 px, 불룩한 쪽(앞)].
static func _row(s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, k: int, n: int) -> Array:
	var m := maxi(n - 2, 1)
	var u := clampf(float(k) / m, 0.0, 1.0)
	var d := lerpf(l.row_near, s.radius * l.row_far_k, u)
	var half := deg_to_rad(s.cone_deg) * 0.5
	var a := center + dir.rotated(-half) * d
	var b := center + dir.rotated(half) * d
	var bend := lerpf(l.row_bend.x, l.row_bend.y, u) * GrowthStep.k(l.thick_by_stage, s.vfx_level)
	if k % 2 == 1:
		return [b, a, bend, dir]
	return [a, b, bend, dir]


## 막지 않고 남아 있다가 마르는 자료 (hold초 뒤 dry초).
static func held(d: BladeCutData, hold: float, dry: float) -> BladeCutData:
	var key := "k%d:%d:%d" % [d.get_instance_id(), roundi(hold * 100.0), roundi(dry * 100.0)]
	if not _fit.has(key):
		var c := d.duplicate() as BladeCutData
		c.hold = roundf(hold * 100.0) / 100.0
		c.dry = dry
		_fit[key] = c
	return _fit[key]


## 부채 칼질: 영웅 앞에서 시작해 겨눈 쪽으로 길게 나가 맞는 끝(reach_k 몫)에 닿는 한 획 (12-27). 휜 쪽은 칼마다 번갈아.
## 반환: [시작, 끝, 휜 폭 px, 불룩한 쪽].
static func _forward(s: BladeStormSkill, l: YiCrescentData, center: Vector2, dir: Vector2, k: int) -> Array:
	var half := deg_to_rad(s.cone_deg) * 0.5
	var turn: float = minf(deg_to_rad(l.spread_deg), half * 0.75) * [-1.0, 1.0, 0.0][k % 3] * lerpf(0.75, 1.0, _seq(k, 0.569840))
	var sgn := 1.0 if k % 2 == 0 else -1.0
	var a := dir.rotated(turn)
	var lean := deg_to_rad(l.lean_deg) * sgn * lerpf(0.4, 1.0, _seq(k, 0.754878))  # 끝이 한쪽으로 쓸려 나감
	var tip_dir := a.rotated(lean)
	var from := center + a.rotated(-lean * 0.8) * s.radius * lerpf(l.start_k.x, l.start_k.y, _seq(k, 0.618034))
	var to := center + tip_dir * s.radius * l.reach_k[k % l.reach_k.size()] * l.reach_over
	var length := from.distance_to(to)
	var bend := length * lerpf(l.bend_k.x, l.bend_k.y, _seq(k, 0.381966)) * GrowthStep.k(l.thick_by_stage, s.vfx_level)
	var out := (to - from).normalized().orthogonal() * sgn  # 불룩한 쪽 (길 옆)
	var back := _over(l, center, from, to, out, bend, s.radius * l.reach_over) * 0.2  # 획 끝이 실제 맞는 끝까지 닿게: 날의 불룩한 쪽이 조금 넘는 것은 그대로 둔다
	if back > 0.0:  # 날이 맞는 끝을 넘으면 그만큼 안으로
		var m := (to - from).normalized()
		from -= m * back
		to -= m * back
	return [from, to, bend, out]


## 띠(from → to, 날 쪽 out, 폭 bend)의 날이 반경을 넘는 만큼 (px, 없으면 0).
static func _over(l: YiCrescentData, center: Vector2, from: Vector2, to: Vector2, out: Vector2, bend: float, radius: float) -> float:
	var over := 0.0
	var bow := l.cut.bow if l.cut else 0.55
	for i in 9:
		var u := i / 4.0 - 1.0
		var p := from.lerp(to, (u + 1.0) * 0.5) + out * bend * (0.5 - bow * u * u)
		over = maxf(over, (p - center).length() - radius)
	return over


## 막타: 가장 큰 초승달 한 획이 맞는 끝을 따라 부채를 훑는다 (판정 순간 = 다 그어진 때).
static func last(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, hit_in: float) -> void:
	_sweep(ctx, s, s.look.crescent.last, center, dir, hit_in, s.look.crescent.last_over, 1.0)


static func _sweep(ctx: SkillContext, s: BladeStormSkill, d: BladeCutData, center: Vector2, dir: Vector2, hit_in: float, size: float,
		side: float) -> void:
	_at(ctx, d.draw, hit_in, func(parent: Node, age: float) -> void:
		_aged(cone(ctx, parent, d, center, dir, s.radius * size, last_deg(s), side, s.look.crescent, age), age))


## 막타가 훑는 각 (도).
static func last_deg(s: BladeStormSkill) -> float:
	return minf(s.cone_deg * s.look.crescent.last_arc_k, s.look.crescent.last_max_deg)


## 완성의 막타: 작은 획이 반대쪽에서 먼저 스치고, 큰 획 하나.
static func grand_last(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, hit_in: float) -> void:
	var l := s.look.crescent
	_sweep(ctx, s, dried(l.last, l.pre_dry), center, dir, hit_in - l.pre_lead, l.pre_k * l.last_over, -1.0)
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
	return load("res://assets/vfx/wave_band_indigo.png") as Texture2D


## 잔 칼 한 획 (p = place()): 31의 이어진 초승달 모양 (BladeCutFx), 색·붓결만 파도 붓 (BladeCutData.brush).
static func _brush_cut(_ctx: SkillContext, parent: Node, l: YiCrescentData, d: BladeCutData, p: Array, age: float) -> Node2D:
	var h := BladeCutFx.play(parent, head_data(d, l), p[0], p[1], p[2], p[3]) if l.head_span > 0.0 else null
	if h:
		h.z_as_relative = false
		h.z_index = l.head_z
		h.set_meta(&"head", true)
		_aged(h, age)
	return BladeCutFx.play(parent, d, p[0], p[1], p[2], p[3])


## 앞머리 그림 자료: 보이는 길이가 head_span뿐이고 바로 마른다 (적 몸 위에서 지금 베는 자리만).
static func head_data(d: BladeCutData, l: YiCrescentData) -> BladeCutData:
	var key := "h%d:%d" % [d.get_instance_id(), roundi(l.head_span * 100.0)]
	if not _fit.has(key):
		var c := d.duplicate() as BladeCutData
		c.span = l.head_span
		c.hold = 0.0
		c.dry = minf(c.dry, 0.04)
		_fit[key] = c
	return _fit[key]


## 막타·날아가는 초승달: 부채를 도는 한 획 (같은 모양·같은 붓, 크기만 다르다).
static func cone(_ctx: SkillContext, parent: Node, d: BladeCutData, origin: Vector2, aim: Vector2, radius: float, deg: float, side: float,
		l: YiCrescentData, age := 0.0) -> Node2D:
	if l.head_span > 0.0:
		var h := BladeCutFx.cone(parent, head_data(d, l), origin, aim, radius, deg, side)
		if h:
			h.z_as_relative = false
			h.z_index = l.head_z
			h.set_meta(&"head", true)
			_aged(h, age)
	return BladeCutFx.cone(parent, d, origin, aim, radius, deg, side)


static func _aged(fx: Node2D, age: float) -> void:
	if fx == null or age <= 0.0:
		return
	if fx is BladeCutFx:
		(fx as BladeCutFx)._t = age
		(fx as BladeCutFx)._step()
