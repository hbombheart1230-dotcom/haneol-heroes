class_name CritterOrbit
extends RefCounted
## 한 적에 모인 풀벌레의 보이는 자리 (31, 메인 12-25 "나비가 포개져 보라 덩어리가 되고 적을 가린다"): 겹치지 않게 그 적 둘레를 돈다.
## 센 적에 모이는 규칙(CritterPile)·무는 거리·피해는 그대로 — 그림만 비켜 그린다. 혼자 앉은 벌레는 예전 자리(perch).

const GAP := 0.95    ## 이웃 나비 사이 (나비 크기의 몫, 날갯짓에 폭이 0.55~1배라 이만큼이면 안 겹친다)
const SPIN := 0.9    ## 도는 빠르기 (rad/초), 줄마다 반대로
const ARC := 0.22    ## 많이 한 장마다 뒤에 끌리는 붓 호의 길이 (rad)

static var _at := -1
static var _by: Dictionary = {}  ## 이 물리 틱의 적 id → 그 적을 노리는 풀벌레 (한 틱에 한 번만 센다)
static var _size: Dictionary = {}  ## 적 id → 그 무리에서 가장 큰 그림 크기


## 이 풀벌레의 자리 (반지름, 각, 도는 쪽). 혼자면 반지름 0.
static func seat(c: SummonCritter) -> Vector3:
	if not is_instance_valid(c.target) or not c.is_inside_tree():
		return Vector3.ZERO
	_count(c.get_tree())
	var mates: Array = _by.get(c.target.get_instance_id(), [])
	var i := mates.find(c)
	if i < 0 or mates.size() < 2:
		return Vector3.ZERO
	var size: float = _size[c.target.get_instance_id()]  # 모두 가장 큰 벌레의 크기로 칸을 센다 (작은 나비와 칸이 어긋나 겹치지 않게)
	return place(i, mates.size(), maxf(c.target.body_radius * c.target.size_mult * 1.4, 34.0) + size * 0.55, size, Engine.get_physics_frames() / 60.0)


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
	_size.clear()
	for n in tree.get_nodes_in_group(CritterSkill.GROUP):
		var c := n as SummonCritter
		if c and c.perch > 0.0 and not c.is_queued_for_deletion() and is_instance_valid(c.target):
			var id := c.target.get_instance_id()
			if not _by.has(id):
				_by[id] = []
			(_by[id] as Array).append(c)
			_size[id] = maxf(float(_size.get(id, 0.0)), c.art_size)
