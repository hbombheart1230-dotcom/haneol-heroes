class_name ButterflyFlock
extends RefCounted
## 나비 떼의 움직임 (33, ButterflySceneData): 때 u와 화면 크기만 받아 한 마리의 자리·쪽·날개 폭을 낸다 (그리기·판정과 무관, 시험이 바로 읽는다).

var d: ButterflySceneData
var order: Array[int] = []  ## 작은 나비부터 (큰 나비가 위에)
var width := PackedFloat32Array()
var lag := PackedFloat32Array()  ## 머리보다 늦는 시간
var kind := PackedInt32Array()  ## 시트의 칸 (빛깔)
var light := PackedFloat32Array()
var hz := PackedFloat32Array()
var turn := PackedFloat32Array()  ## 도는 쪽 (±1)
var _gold := PackedFloat32Array()
var _lane := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _wander := PackedFloat32Array()
var _off := PackedFloat32Array()
var _calm := PackedFloat32Array()  # 제자리에서 흔들리는 몫 (큰 나비는 줄에서 덜 벗어난다)
var _away := PackedVector2Array()


func _init(data: ButterflySceneData) -> void:
	d = data
	var rng := RandomNumberGenerator.new()
	rng.seed = d.seed_value  # 장면이 정해 둔 씨: 사건·그림 rng 순서를 건드리지 않는다
	for i in d.crowd.count:
		var g := fposmod(i * 0.618034, 1.0)
		var w := d.big if g < d.big_part else d.small
		order.append(i)
		_gold.append(g)
		lag.append(d.tail_time * pow(g, d.tail_pow))
		width.append(rng.randf_range(w.x, w.y))
		hz.append(d.flap_hz * pow(80.0 / width[i], 0.45) * rng.randf_range(0.85, 1.15))
		turn.append(-1.0 if rng.randf() < 0.5 else 1.0)
		rng.randf()  # 나머지 값의 차례를 지킨다
		kind.append(_pick(fposmod(i * 0.569840, 1.0)))  # 빛깔 몫이 씨에 따라 쏠리지 않고 고르게 섞인다
		light.append(1.0 - rng.randf() * d.uneven_light)
		_lane.append(rng.randf_range(-1.0, 1.0))
		_phase.append(rng.randf())
		_wander.append(rng.randf_range(0.7, 1.5))
		_off.append(rng.randf() * TAU)
		_calm.append(1.0)
		_away.append(Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.15, 0.85)) * 1.5)
	_line_up_big()
	order.sort_custom(func(a: int, b: int) -> bool: return width[a] < width[b])


## 큰 나비는 앞에 한 줄로, 왼쪽·오른쪽 번갈아: 서로 몸 하나만큼 떨어지고 날갯짓 때도 고르게 어긋난다 (겹쳐 한 뭉치로 보이지 않게).
func _line_up_big() -> void:
	var bigs: Array[int] = []
	for i in order:
		if _gold[i] < d.big_part:
			bigs.append(i)
	bigs.sort_custom(func(a: int, b: int) -> bool: return _gold[a] < _gold[b])
	for j in bigs.size():
		var i := bigs[j]
		lag[i] = d.big_gap * j
		_lane[i] = d.big_lane * (1.0 if j % 2 == 0 else -1.0)
		_phase[i] = fposmod(j * 0.618034, 1.0)
		_calm[i] = d.big_calm


func _pick(r: float) -> int:
	for k in d.kinds.size():
		r -= d.kinds[k]
		if r < 0.0:
			return k
	return 0


## 영웅 자리 c 둘레 room 안을 비운다: 가까운 나비일수록 바깥으로 돌아간다 (튀지 않게 room의 1.8배부터 휜다).
static func around(p: Vector2, c: Vector2, room: float) -> Vector2:
	var far := p.distance_to(c)
	var edge := room * 1.8
	if room <= 0.0 or far >= edge:
		return p
	var dir := (p - c) / far if far > 0.01 else Vector2.UP
	return c + dir * lerpf(room, edge, far / edge)


## 나비 i가 적을 비켜 가나 (몇은 그대로 적 위로 지나간다).
func dodges(i: int) -> bool:
	return fposmod(i * 0.754878, 1.0) >= d.over_foes


## p가 적의 몸들(foes) 위면 밖으로 밀리는 거리 (가까운 몸일수록 세게, most까지).
static func aside(p: Vector2, foes: PackedVector2Array, room: float, most: float) -> Vector2:
	var out := Vector2.ZERO
	var edge := room * 1.8
	for f in foes:
		var v := p - f
		var far2 := v.length_squared()
		if far2 < edge * edge and far2 > 0.01:
			var far := sqrt(far2)
			out += v / far * (edge - far) * (room / edge)
	return out.limit_length(most)


## 나비 i의 자리(화면 왼쪽 위 기준)와 머리가 향한 쪽 (Transform2D, 위 = 머리).
func pose(i: int, u: float, s: SetPieceStroke, size: Vector2) -> Transform2D:
	var c := s.curve(size)
	var full := c.get_baked_length()
	var k := (u - lag[i] - s.from_u) / maxf(s.to_u - s.from_u, 0.001)
	var on := c.sample_baked_with_rotation(clampf(k, 0.0, 1.0) * full, true)
	var dir := on.x.normalized()
	var side := dir.orthogonal()
	var o := _off[i]
	var w := _wander[i]
	var at := on.origin + dir * (minf(k, 0.0) + maxf(k - 1.0, 0.0) * 0.6) * full  # 끝점에 몰리지 않게 그대로 지나간다
	at += side * (_lane[i] * d.lane * (1.0 + 0.35 * _calm[i] * sin(3.0 * clampf(k, 0.0, 1.0) + o)) + sin(u * w * 6.9 + o) * d.sway.y * _calm[i] * turn[i])
	at += dir * sin(u * w * 5.0 + o * 2.0) * d.sway.x * _calm[i]
	var face := dir
	var t := u - lerpf(d.part_u.x, d.part_u.y, _phase[i])
	if t > 0.0:  # 흩어짐: 저마다 다른 때·쪽·빠르기 (고리로 퍼지지 않게)
		var q := ((at - size * Vector2(0.45, 0.36)) / (size.x * 0.72) + _away[i]).normalized()
		at += q * (d.part_push * t * t + d.part_speed * t) * (0.35 + 0.9 * _gold[i]) + q.orthogonal() * turn[i] * sin(t * 5.0) * 70.0
		face = Vector2.from_angle(lerp_angle(dir.angle(), q.angle(), minf(t * 6.0, 1.0)))
	return Transform2D(face.angle() + PI * 0.5 + 0.25 * sin(u * 7.0 + o), at)


## 날개 폭 몫 (x = 왼쪽, y = 오른쪽): 편 채로 오래, 접는 것은 짧게. 두 쪽이 조금씩 다르다.
func wings(i: int, u: float) -> Vector2:
	var x := fposmod(u * hz[i] + _phase[i], 1.0)
	var f := lerpf(d.fold, 1.0, pow(0.5 + 0.5 * cos(TAU * pow(x, 0.8)), d.open_long))
	var tilt := 0.18 * sin(u * 4.0 + _off[i])
	return Vector2(minf(f * (1.0 + tilt), 1.0), minf(f * (1.0 - tilt), 1.0))
