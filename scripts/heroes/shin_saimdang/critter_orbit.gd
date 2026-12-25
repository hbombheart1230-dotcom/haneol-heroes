class_name CritterOrbit
extends RefCounted
## 한 적에 모인 풀벌레의 보이는 자리 (31, 메인 12-25 "나비가 포개져 보라 덩어리가 되고 적을 가린다"): 겹치지 않게 그 적 둘레를 돈다.
## 센 적에 모이는 규칙(CritterPile)·무는 거리·피해는 그대로 — 그림만 비켜 그린다. 혼자 앉은 벌레는 예전 자리(perch).

const GAP := 0.95    ## 이웃 나비 사이 (나비 크기의 몫, 날갯짓에 폭이 0.55~1배라 이만큼이면 안 겹친다)
const SPIN := 0.9    ## 도는 빠르기 (rad/초), 줄마다 반대로
const ARC := 0.22    ## 많이 한 장마다 뒤에 끌리는 붓 호의 길이 (rad)

const KIN_PER_CARD := 2  ## 많이 한 장 = 한 번 부를 때 작은 나비 둘 더 (벌레 수와 상관없이, 넷이면 여덟)
const KIN_SIZE := 0.8

static var _at := -1
static var _by: Dictionary = {}  ## 이 물리 틱의 적 id → 그 적을 노리는 풀벌레 (한 틱에 한 번만 센다)


## 매 틱 (그림만): 벌레의 보이는 자리와 따라온 작은 나비들의 자리. to = 적까지, near = 그 적에 붙었나.
static func tick(c: SummonCritter, delta: float, to: Vector2, near: bool) -> void:
	var k := minf(delta * 8.0, 1.0)
	var slot := slot_of(c) if near else Vector2i(-1, 0)
	c._seat = _at_slot(c, slot.x, slot.y)
	c._sit = c._sit.lerp(to + offset(c._seat) if c._seat.x > 0.0 else Vector2.from_angle(c._wobble) * (c.perch if near else 0.0), k)
	var live := kin_left(c)
	while c._kin.size() < live:
		c._kin.append(Vector2.ZERO)
	for j in c._kin.size():
		var goal := Vector2.from_angle(c._wobble + j * 2.4 + c._age * 2.0) * c.art_size * 0.6  # 날아가는 동안은 둘레에 흩어져 따라간다
		if j >= live:
			goal = to if near else Vector2.ZERO  # 제 입을 다 문 나비는 적에게 내려앉아 사라진다
		elif c._seat.x > 0.0:
			goal = to + offset(_at_slot(c, slot.x + 1 + j, slot.y))
		c._kin[j] = c._kin[j].lerp(goal, k)
	var last := c._kin.size() - 1
	if last >= live and c._kin[last].distance_to(to if near else Vector2.ZERO) < 14.0:
		c._kin.remove_at(last)


## 많이 패로 는 입을 나눠 문 작은 나비 가운데 아직 남은 수 (두 입에 한 마리 몫). 늘어난 입을 먼저 쓰고, 다 쓰면 큰 벌레만 남는다.
static func kin_left(c: SummonCritter) -> int:
	return ceili(c.kin * clampf(float(c.kin_bites - c.hits) / c.kin_bites, 0.0, 1.0)) if c.kin > 0 and c.kin_bites > 0 else 0


## i번째 벌레를 따르는 작은 나비 수: 많이 패가 부른 나비를 벌레들이 차례로 고르게 나눠 거느린다.
static func kin_for(cards: int, worms: int, i: int) -> int:
	return maxi(cards * KIN_PER_CARD + worms - 1 - i, 0) / maxi(worms, 1)


## 작은 나비들 (방아깨비를 따라도 나비다). 제 몫을 다 문 나비는 적에게 다가갈수록 옅어진다.
static func draw_kin(c: SummonCritter, a: float) -> void:
	if c.kin_art == null or c._kin.is_empty():
		return
	var w := c.art_size * KIN_SIZE
	var h := w * c.kin_art.get_height() / maxf(c.kin_art.get_width(), 1.0)
	var live := kin_left(c)
	var home := c.target.global_position - c.global_position if is_instance_valid(c.target) else Vector2.ZERO
	for j in c._kin.size():
		var fade := clampf(c._kin[j].distance_to(home) / 60.0, 0.0, 1.0) if j >= live else 1.0
		c.draw_set_transform(c._kin[j], 0.25 * sin(c._age * 3.0 + j * 1.9), Vector2(0.55 + 0.45 * absf(sin(c._age * 24.0 + j * 1.7)), 1.0))
		c.draw_texture_rect(c.kin_art, Rect2(-w * 0.5, -h * 0.5, w, h), false, Color(1, 1, 1, a * fade * clampf(c._age / 0.3, 0.0, 1.0)))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 이 풀벌레의 자리 (반지름, 각, 도는 쪽). 혼자면 반지름 0.
static func seat(c: SummonCritter) -> Vector3:
	var slot := slot_of(c)
	return _at_slot(c, slot.x, slot.y)


## 같은 적에 붙은 것들 가운데 (이 벌레의 첫 칸, 모든 칸 수): 벌레 하나와 그 작은 나비마다 한 칸. 없으면 (-1, 0).
static func slot_of(c: SummonCritter) -> Vector2i:
	if not is_instance_valid(c.target) or not c.is_inside_tree():
		return Vector2i(-1, 0)
	_count(c.get_tree())
	var first := -1
	var n := 0
	for m: SummonCritter in _by.get(c.target.get_instance_id(), []):
		if not is_instance_valid(m):
			continue
		if m == c:
			first = n
		n += 1 + kin_left(m)
	return Vector2i(first, n)


static func _at_slot(c: SummonCritter, i: int, n: int) -> Vector3:
	if i < 0 or n < 2:
		return Vector3.ZERO
	return place(i, n, maxf(c.target.body_radius * c.target.size_mult * 1.4, 34.0) + c.art_size * 0.55, c.art_size, Engine.get_physics_frames() / 60.0)


## 순수: n마리 가운데 i번째의 자리. 안쪽 줄부터 채우고, 줄마다 고르게 벌려 선다.
static func place(i: int, n: int, r0: float, size: float, t: float) -> Vector3:
	var r := r0
	var side := 1.0
	var left := n
	var k := i
	while true:
		var room := maxi(floori(TAU * r / (size * GAP)), 1)
		var here := mini(room, left)
		if k < here:
			return Vector3(r, TAU * k / here + side * SPIN * t, side)
		k -= here
		left -= here
		r += size * 1.05
		side = -side
	return Vector3.ZERO


static func offset(s: Vector3) -> Vector2:
	return Vector2.from_angle(s.y) * s.x


## 도는 뒤로 끌리는 옅은 붓 호 (많이 패가 길게 한다). 벌레 노드의 _draw에서 부른다.
static func ribbon(c: SummonCritter, s: Vector3, arc: float, a: float) -> void:
	if s.x <= 0.0 or arc <= 0.0 or not is_instance_valid(c.target):
		return
	var out := c.global_position + c._sit - c.target.global_position  # 지금 보이는 자리에서 (자리가 바뀌는 동안 호가 나비와 떨어지지 않게)
	var on := 1.0 - clampf(absf(out.length() - s.x) / (s.x * 0.5), 0.0, 1.0)  # 줄에 다 오를수록 진하게
	if on <= 0.0:
		return
	var pts := PackedVector2Array()
	for j in 7:
		var back := arc * (1.0 - j / 6.0)
		pts.append(c.to_local(c.target.global_position + Vector2.from_angle(out.angle() - s.z * back) * out.length()))
	InkPaint.path(c, InkPaint.STREAK, pts, c.trail_width, Color(c.trail_color, c.trail_color.a * a * on))


static func _count(tree: SceneTree) -> void:
	if _at == Engine.get_physics_frames():
		return
	_at = Engine.get_physics_frames()
	_by.clear()
	for n in tree.get_nodes_in_group(CritterSkill.GROUP):
		var c := n as SummonCritter
		if c and c.perch > 0.0 and not c.is_queued_for_deletion() and is_instance_valid(c.target):
			var id := c.target.get_instance_id()
			if not _by.has(id):
				_by[id] = []
			(_by[id] as Array).append(c)
