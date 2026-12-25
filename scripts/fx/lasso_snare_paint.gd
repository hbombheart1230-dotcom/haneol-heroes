class_name LassoSnarePaint
extends RefCounted
## 올가미 낚기의 그리기 (30, LassoSnareFx에서 뗌): 몸 위 = 먼지·줄·고리의 앞쪽, 몸 뒤 바닥 층 = 끌린 자국·그림자·누운 고리·고리의 뒤쪽. 층마다 그리기 한 번.

const TAUT := 0.84  # 팽팽할 때 줄 굵기 (늘어나 가늘어진다)
const SHADOW := 0.6
const RIM_STAY := 0.2  # 고리가 누웠던 자국이 남는 초

static var _strand := RopeStrand.new()


## 순수: 고리가 이 각에서 고른 원의 몇 배인가. 손으로 던져 누운 밧줄: 천천히 들쭉날쭉하고, 매듭 양옆이 눌려 물방울 꼴. 고른 원에서 90~105% 안 (맞는 넓이를 그대로 말하게).
## from_knot = 매듭에서 잰 각, k = 꼴의 세기 (0 = 고른 원).
static func bend(a: float, from_knot: float, k: float, kin: float) -> float:
	var off := absf(wrapf(from_knot, -PI, PI))
	var pinch := exp(-pow((off - 0.62) / 0.36, 2.0))
	return 1.0 + k * (0.022 * sin(2.0 * a + kin) + 0.017 * sin(3.0 * a + kin * 2.3) + 0.009 * sin(5.0 * a + kin * 3.7) - 0.05 * pinch)


## 순수: 고리의 자리마다 (굵기 배, 밝기 배): 매듭은 뭉툭하고, 눌린 곳은 굵고 짙다.
static func coarse(from: float, span: float, n: int, knot_at: float, k: float, kin: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := from + span * i / maxi(n - 1, 1)
		var knot := exp(-pow(wrapf(a - knot_at, -PI, PI) / 0.13, 2.0))
		out.append(Vector2(1.0 + k * (0.09 * sin(4.0 * a + kin * 1.7) + 0.07 * sin(7.0 * a + kin) + 0.45 * knot), 1.0 + k * (0.13 * sin(3.0 * a + kin * 2.9) + 0.07 * sin(6.0 * a + kin * 1.3) - 0.06)))
	return out


## 순수: 고리의 점들. from·span = 그릴 도막 (몸 앞뒤를 나눈다), wave = 풀린 고리의 출렁임 (0 = 팽팽).
static func ring(at: Vector2, r: Vector2, turn: float, from: float, span: float, wave: float, clock: float,
		knot_at: float = 0.0, k: float = 0.0, kin: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(roundi(32.0 * span / TAU), 8)
	for i in n + 1:
		var a := from + span * i / n
		out.append(at + (Vector2.from_angle(a) * r * (bend(a, a - knot_at, k, kin) + wave * sin(a * 3.0 + clock * 11.0))).rotated(turn))
	return out


## 순수: 한 발꿈치가 끌린 길. 대장 반대쪽 → 영웅 발밑 (발밑이 가장 넓고 진하다).
static func heel(at: Vector2, boss: Vector2, long: float, side: float) -> PackedVector2Array:
	var away := (at - boss).normalized() if at.distance_to(boss) > 1.0 else Vector2.DOWN
	var out := PackedVector2Array()
	for i in 6:
		var u := 1.0 - i / 5.0
		out.append(at + away * long * u + away.orthogonal() * (side + sin(u * 4.0 + side) * 4.0))
	return out


## 줄의 몇째 점부터 영웅의 몸 뒤인가: 대장이 화면 위쪽(더 먼 쪽)이면 허리에 닿는 끝 도막은 머리와 등 뒤로 지난다. 아니면 끝 점 (뒤 도막 없음).
static func behind_from(v: LassoSnareFx) -> int:
	var last := v.rope.points.size() - 1
	if v.phase != LassoSnareFx.Phase.HOLD or v._foot.y > v.floor_y - 20.0:
		return last
	var i := last
	while i > 1 and v.rope.points[i].distance_to(v.rope.points[last]) < v.data.behind_px:
		i -= 1
	return i


static func _length(pts: PackedVector2Array) -> float:
	var out := 0.0
	for i in range(1, pts.size()):
		out += pts[i].distance_to(pts[i - 1])
	return out


static func over(v: LassoSnareFx) -> void:
	var d := v.data
	_strand.clear()
	for x in v.puffs:
		var k := float(x["t"]) / float(x["life"])
		_strand.puff((x["at"] as Vector2) + (x["go"] as Vector2) * ease(k, 0.35), float(x["px"]) * (0.6 + 0.8 * ease(k, 0.5)), Color(d.dust, d.dust.a * (1.0 - k)))
	var hold := v.phase == LassoSnareFx.Phase.HOLD
	var lit := _lit(v)
	var tint := Color(lit, lit, lit, v.fade())
	if v.rope:
		var cut := behind_from(v)
		var far_part := v.rope.points.slice(cut)
		_strand.line(v.rope.points.slice(0, cut + 1), d.wide * (TAUT if hold else 1.0), tint, -_length(far_part), Vector2.ZERO, true)  # 꼬임이 뒤 도막과 이어지게
	if not v.lying():
		var tight := hold or (v.phase == LassoSnareFx.Phase.CINCH and v.held() != null)
		_noose(v, 0.0, PI if tight else TAU, tint)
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
			_strand.smear(heel(v.stood, v._foot, d.furrow_long * grow, side * d.furrow_px * 0.7), d.furrow_px, Color(d.furrow, d.furrow.a * a))
	if cinch or ((hold or v.phase == LassoSnareFx.Phase.REEL) and v._t < RIM_STAY):  # 고리가 누웠던 자국
		var mark := ring(v.land, Vector2(v.radius, v.radius) * 0.98, 0.0, 0.0, TAU, 0.0, 0.0, v.mark_knot, 1.0, v.kin)
		var worn := PackedFloat32Array()  # 자리마다 옅고 번진 몫: 고른 테가 아니라 군데군데 끊긴 쓸린 자국
		for i in mark.size():
			var t := TAU * i / (mark.size() - 1)
			worn.append(maxf(0.0, 260.0 * sin(2.0 * t + v.kin * 1.9) + 220.0 * sin(5.0 * t + v.kin)))
		_strand._soft(mark, worn, d.wide * 0.8, Color(d.furrow, d.furrow.a * 0.55 * (1.0 if cinch else 1.0 - v._t / RIM_STAY)))
	if v.rope:
		_strand.cast(v.rope.points, v.rope.floors, d.wide, SHADOW * a)
	var whole := ring(v.tip, v.loop, v.turn, 0.0, TAU, _wave(v), v._t, v.knot_angle(), v.rough, v.kin)
	_strand.cast_lifted(whole, 0.0 if v.lying() else maxf(v.floor_y - v.tip.y, 0.0), d.wide * 0.9, SHADOW * a)
	if v.lying():
		_noose(v, 0.0, TAU, Color(1, 1, 1, a))
	elif hold or (cinch and v.held() != null):
		_noose(v, PI, PI, Color(0.74, 0.7, 0.66, a))
	if v.rope and behind_from(v) < v.rope.points.size() - 1:
		_strand.line(v.rope.points.slice(behind_from(v)), d.wide * TAUT, Color(_lit(v), _lit(v), _lit(v), a), 0.0, Vector2.ZERO, true)
	_strand.flush(canvas)


## 고리 한 도막.
static func _noose(v: LassoSnareFx, from: float, span: float, tint: Color) -> void:
	var pts := ring(v.tip, v.loop, v.turn, from, span, _wave(v), v._t, v.knot_angle(), v.rough, v.kin)
	_strand.line(pts, _wide(v), tint, 0.0, Vector2.ZERO, false, coarse(from, span, pts.size(), v.knot_angle(), v.rough, v.kin))


## 팽팽해지는 틀: 줄이 번쩍 밝다.
static func _lit(v: LassoSnareFx) -> float:
	return 1.0 + 0.55 * (1.0 - clampf(v._t / 0.09, 0.0, 1.0)) if v.phase == LassoSnareFx.Phase.HOLD else 1.0


## 고리 굵기: 조이는 순간 가장 굵다.
static func _wide(v: LassoSnareFx) -> float:
	if v.phase == LassoSnareFx.Phase.CINCH or (v.phase == LassoSnareFx.Phase.HOLD and v._t < 0.1):
		return v.data.wide * 1.3
	return v.data.wide * 0.9


static func _wave(v: LassoSnareFx) -> float:
	return 0.05 if v.phase == LassoSnareFx.Phase.FLY else (0.025 if v.phase == LassoSnareFx.Phase.SPIN else 0.0)
