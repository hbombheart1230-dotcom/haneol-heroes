class_name LassoSnarePaint
extends RefCounted
## 올가미 낚기의 그리기 (30, LassoSnareFx에서 뗌): 몸 위 = 먼지·줄·고리의 앞쪽, 몸 뒤 바닥 층 = 끌린 자국·그림자·누운 고리·고리의 뒤쪽. 층마다 그리기 한 번.

const TAUT := 0.84  # 팽팽할 때 줄 굵기 (늘어나 가늘어진다)
const SHADOW := 0.6
const RIM_STAY := 0.4  # 고리가 누웠던 자국이 남는 초

static var _strand := RopeStrand.new()


## 순수: 고리의 점들. from·span = 그릴 도막 (몸 앞뒤를 나눈다), wave = 풀린 고리의 출렁임 (0 = 팽팽).
static func ring(at: Vector2, r: Vector2, turn: float, from: float, span: float, wave: float, clock: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(roundi(26.0 * span / TAU), 8)
	for i in n + 1:
		var a := from + span * i / n
		out.append(at + (Vector2.from_angle(a) * r * (1.0 + wave * sin(a * 3.0 + clock * 11.0))).rotated(turn))
	return out


## 순수: 한 발꿈치가 끌린 길. 대장 반대쪽 → 영웅 발밑 (발밑이 가장 넓고 진하다).
static func heel(at: Vector2, boss: Vector2, long: float, side: float) -> PackedVector2Array:
	var away := (at - boss).normalized() if at.distance_to(boss) > 1.0 else Vector2.DOWN
	var out := PackedVector2Array()
	for i in 6:
		var u := 1.0 - i / 5.0
		out.append(at + away * long * u + away.orthogonal() * (side + sin(u * 4.0 + side) * 4.0))
	return out


static func over(v: LassoSnareFx) -> void:
	var d := v.data
	_strand.clear()
	for x in v.puffs:
		var k := float(x["t"]) / float(x["life"])
		_strand.puff((x["at"] as Vector2) + (x["go"] as Vector2) * ease(k, 0.35), float(x["px"]) * (0.6 + 0.8 * ease(k, 0.5)), Color(d.dust, d.dust.a * (1.0 - k)))
	var hold := v.phase == LassoSnareFx.Phase.HOLD
	var lit := 1.0 + 0.55 * (1.0 - clampf(v._t / 0.09, 0.0, 1.0)) if hold else 1.0  # 팽팽해지는 틀: 줄이 번쩍 밝다
	var tint := Color(lit, lit, lit, v.fade())
	if v.rope:
		_strand.line(v.rope.points, d.wide * (TAUT if hold else 1.0), tint, 0.0, Vector2.ZERO, true)
	if not v.lying():
		var tight := hold or (v.phase == LassoSnareFx.Phase.CINCH and v.held() != null)
		_strand.line(ring(v.tip, v.loop, v.turn, 0.0, PI if tight else TAU, _wave(v), v._t), _wide(v), tint)
	_strand.flush(v)


static func under(v: LassoSnareFx, canvas: Node2D) -> void:
	var d := v.data
	var a := v.fade()
	var hold := v.phase == LassoSnareFx.Phase.HOLD
	var cinch := v.phase == LassoSnareFx.Phase.CINCH
	_strand.clear()
	if v.caught:
		var grow := ease(clampf(v._t / 0.22, 0.0, 1.0), 0.4) if hold else 1.0
		for side: float in [-1.0, 1.0]:  # 낚아채인 두 발꿈치가 버티며 긁은 골
			_strand.smear(heel(v.stood, v._foot, d.furrow_long * grow, side * d.furrow_px * 0.55), d.furrow_px, Color(d.furrow, d.furrow.a * a))
	if cinch or ((hold or v.phase == LassoSnareFx.Phase.REEL) and v._t < RIM_STAY):  # 고리가 누웠던 자국
		var mark := ring(v.land, Vector2(v.radius, v.radius) * 0.97, 0.0, 0.0, TAU, 0.0, 0.0)
		var flat := PackedFloat32Array()
		flat.resize(mark.size())
		_strand._soft(mark, flat, d.wide * 0.8, Color(d.furrow, d.furrow.a * 0.8 * (1.0 if cinch else 1.0 - v._t / RIM_STAY)))
	if v.rope:
		_strand.cast(v.rope.points, v.rope.floors, d.wide, SHADOW * a)
	var whole := ring(v.tip, v.loop, v.turn, 0.0, TAU, _wave(v), v._t)
	_strand.cast_lifted(whole, 0.0 if v.lying() else maxf(v.floor_y - v.tip.y, 0.0), d.wide * 0.9, SHADOW * a)
	if v.lying():
		_strand.line(whole, _wide(v), Color(1, 1, 1, a))
	elif hold or (cinch and v.held() != null):
		_strand.line(ring(v.tip, v.loop, v.turn, PI, PI, 0.0, v._t), _wide(v), Color(0.74, 0.7, 0.66, a))
	_strand.flush(canvas)


## 고리 굵기: 조이는 순간 가장 굵다.
static func _wide(v: LassoSnareFx) -> float:
	if v.phase == LassoSnareFx.Phase.CINCH or (v.phase == LassoSnareFx.Phase.HOLD and v._t < 0.1):
		return v.data.wide * 1.3
	return v.data.wide * 0.9


static func _wave(v: LassoSnareFx) -> float:
	return 0.05 if v.phase == LassoSnareFx.Phase.FLY else (0.025 if v.phase == LassoSnareFx.Phase.SPIN else 0.0)
