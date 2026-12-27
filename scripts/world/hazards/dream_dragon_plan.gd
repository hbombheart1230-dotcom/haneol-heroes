class_name DreamDragonPlan
extends RefCounted
## 꿈속 검은 용의 움직임 (33, DreamDragonSceneData): 때 u와 화면 크기만 받아 등뼈·꼬리치기·오죽의 휨을 낸다 (그리기·판정과 무관, 시험이 바로 읽는다).

var d: DreamDragonSceneData
var s: SetPieceStroke
var size := Vector2(720, 1280)
var spine := PackedVector2Array()  ## 목 → 꼬리
var face := Vector2.DOWN  ## 머리가 향한 쪽
## 몸이 영웅을 넘어가는 중 (둘레를 비우지 못하는 짧은 때: 그리는 쪽이 영웅 아래 층으로 보낸다).
var crossing := false
var _u := INF
var _near := 0.0
var _side := 0.0  # 영웅을 비켜 도는 쪽
var _aside := PackedVector2Array()  # 길을 STEP마다 끊은 자리의 비킴: 천천히 따라가 몸이 한 번에 튀지 않는다
var _firm := 1.0  # 둘레 비우기의 세기 (쪽이 바뀌면 0으로 풀렸다 다시)
var _wait := 0.0
var _duck := Vector2.ZERO  # 머리의 비킴
var _angle := 0.0  # 지금 꼬리의 각

const STEP := 100.0


func _init(data: DreamDragonSceneData, stroke: SetPieceStroke) -> void:
	d = data
	s = stroke


func begin() -> void:
	_u = INF


## 머리가 길을 따라간 거리 (px, 끝을 지나서도 같은 빠르기로).
func head_way(u: float) -> float:
	return (u - s.from_u) / maxf(s.to_u - s.from_u, 0.001) * s.curve(size).get_baked_length()


## 길 위 way의 자리와 쪽 (끝 밖은 곧게 잇는다).
func on(way: float) -> Transform2D:
	var c := s.curve(size)
	var full := c.get_baked_length()
	var at := c.sample_baked_with_rotation(clampf(way, 0.0, full), true)
	at.origin += at.x.normalized() * (minf(way, 0.0) + maxf(way - full, 0.0))
	return at


## 등뼈를 다시 잰다. hero = 비킬 자리 (화면 왼쪽 위 기준).
func pose(u: float, hero: Vector2) -> void:
	var first := _u == INF or u < _u
	var step := 0.0 if first else u - _u
	_u = u
	var head := head_way(u)
	_step_aside(head, hero, first, step)
	spine.clear()
	for k in d.joints:
		var t := float(k) / (d.joints - 1)
		var way := head - t * d.body_len
		var at := on(way)
		var sway := sin(u * 9.0 - t * 8.5) * lerpf(d.wave.x, d.wave.y, t)
		var bin := clampf((way + d.body_len) / STEP, 0.0, _aside.size() - 1.001)
		spine.append(at.origin - at.x.normalized().orthogonal() * sway + _aside[int(bin)].lerp(_aside[int(bin) + 1], fposmod(bin, 1.0)))
	for k in spine.size():  # 흔들림까지 더한 뒤에도 영웅 둘레를 비운다 (남은 만큼만 바깥으로)
		var room := d.hero_room + half(float(k) / (d.joints - 1))
		var off := spine[k] - hero
		if off.length() < room:
			spine[k] += (off.normalized() if off != Vector2.ZERO else Vector2.UP) * (room - off.length()) * _firm
	_duck_head(hero, first, step)
	_whip(lash(u), hero, first, step)


## 길의 자리마다 영웅을 비켜 도는 거리. 영웅이 몸을 가로지르면 쪽을 바꾸되 스르르 넘어간다.
func _step_aside(head: float, hero: Vector2, first: bool, step: float) -> void:
	var near := s.curve(size).get_closest_offset(hero)
	var q := on(near)
	var out := q.x.normalized().orthogonal()
	var gap := (q.origin - hero).dot(out)
	var other := absf(near - _near) > 300.0  # 가까운 굽이가 바뀌었다
	if first or other or _side * gap < -60.0:
		var side := 1.0 if gap >= 0.0 else -1.0
		if not first and (other or side != _side):
			_wait = 0.12
		_side = side
	_near = near
	_wait = 0.0 if first else maxf(_wait - step, 0.0)
	_firm = 1.0 if first else clampf(_firm + (step * 8.0 if _wait <= 0.0 else -step * 30.0), 0.0, 1.0)
	crossing = _firm < 1.0
	var count := ceili((s.curve(size).get_baked_length() + d.body_len * 2.5) / STEP) + 2
	if first or _aside.size() != count:
		_aside.resize(count)
		first = true
	var ease := 1.0 if first else 1.0 - exp(-step / d.aside_time)
	for k in count:
		var way := k * STEP - d.body_len
		var room := d.hero_room + half(clampf((head - way) / d.body_len, 0.0, 1.0)) + 20.0
		var turn := clampf((way - near) / (room * 2.4), -1.0, 1.0)
		var goal := out * _side * maxf(room * 1.12 - _side * gap, 0.0) * pow(cos(turn * PI * 0.5), 2.0)
		_aside[k] = goal if first else _aside[k].lerp(goal, ease)


## 머리(몸보다 넓고 목 앞으로 나간다)도 영웅 둘레를 비우게 앞 마디들을 함께 민다.
func _duck_head(hero: Vector2, first: bool, step: float) -> void:
	var goal := Vector2.ZERO
	if _wait <= 0.0:
		for i in 4:
			var neck := spine[0] + goal
			var dir := (neck - spine[2] - goal * _duck_part(2)).normalized()
			var worst := 0.0
			var push := Vector2.ZERO
			for c in d.head_round:
				var off := neck + dir * c.x - hero
				var need := d.hero_room + d.head_spare + c.y - off.length()
				if need > worst:
					worst = need
					push = off.normalized()
			if worst <= 0.0:
				break
			goal += push * worst
	_duck = goal if first else _duck.lerp(goal, 1.0 - exp(-step / 0.05))
	for k in d.head_joints:
		spine[k] += _duck * _duck_part(k)
	face = (spine[0] - spine[2]).normalized()


func _duck_part(k: int) -> float:
	return pow(cos(minf(float(k) / d.head_joints, 1.0) * PI * 0.5), 2.0)


## 꼬리치기: 마디의 쪽을 꼬리로 갈수록 더 튼다 (옆으로 밀지 않는다: 마디 길이가 그대로라 접히지 않는다).
## 지금 각에서 조금씩 돌리다 영웅 둘레에 걸리면 거기서 멈춘다 (걸리지 않는 각을 건너뛰어 고르면 꼬리가 순간이동한다).
func _whip(goal: float, hero: Vector2, first: bool, step: float) -> void:
	if first:
		_angle = 0.0
	var most := PI if first else d.lash_rate * step
	var base := spine.duplicate()
	var free := _swing(base, _angle, hero)
	var go := clampf(goal - _angle if free else -_angle, -most, most)  # 몸이 움직여 이미 걸렸으면 푼다
	var n := ceili(absf(go) / 0.08)
	for i in n:
		var was := _angle
		_angle += go / n
		var ok := _swing(base, _angle, hero)
		if free and not ok:
			_angle = was
			_swing(base, _angle, hero)
			return
		if not free and ok:
			return


## base를 angle만큼 튼 등뼈를 만들고, 영웅 둘레가 비었는지 답한다.
func _swing(base: PackedVector2Array, angle: float, hero: Vector2) -> bool:
	var free := true
	for k in range(1, d.joints):
		var t := float(k) / (d.joints - 1)
		if t <= d.lash_from:
			continue
		spine[k] = spine[k - 1] + (base[k] - base[k - 1]).rotated(angle * pow((t - d.lash_from) / (1.0 - d.lash_from), 1.3))
		free = free and spine[k].distance_to(hero) >= d.hero_room + half(t) - 0.05
	return free


## 꼬리 끝이 도는 각 (감았다 → 큰 타에 후려침 → 돌아옴).
func lash(u: float) -> float:
	var x := d.lash_u
	if u <= x[0] or u >= x[x.size() - 1]:
		return 0.0
	for k in x.size() - 1:
		if u <= x[k + 1]:
			return d.lash * lerpf(d.lash_at[k], d.lash_at[k + 1], (u - x[k]) / (x[k + 1] - x[k]))
	return 0.0


## 몸의 반폭 (0 = 목, 1 = 꼬리 끝).
func half(t: float) -> float:
	var w := lerpf(0.8, 1.0, t / 0.1) if t < 0.1 else (lerpf(1.0, 0.8, (t - 0.1) / 0.45) if t < 0.55 else lerpf(0.8, 0.03, (t - 0.55) / 0.45))
	return d.body_width * 0.5 * w


## 뿌리가 root(화면 왼쪽 위 기준)인 오죽 i의 휨 (라디안): 몸이 닿는 때부터 눕고, 꼬리가 지나면 저마다 다른 떨림으로 돌아온다.
func bend(i: int, u: float, root: Vector2) -> float:
	var top := root - Vector2(0, d.bamboo_tall * 0.3)
	var c := s.curve(size)
	var way := c.get_closest_offset(top)
	var q := on(way)
	var far := q.origin.distance_to(top)
	var k := exp(-maxf(far - d.bamboo_reach.x, 0.0) / d.bamboo_reach.y)
	var age := (head_way(u) - way) / maxf(c.get_baked_length(), 1.0) * (s.to_u - s.from_u) + 0.05
	var rest := 0.05 * sin(u * 3.0 + i * 1.7)
	if age <= 0.0:
		return rest
	var push := (1.0 if q.x.x >= 0.0 else -1.0) * d.bamboo_bend * k
	var gone := age - d.body_len / maxf(c.get_baked_length(), 1.0) * (s.to_u - s.from_u)
	if gone > 0.0:
		return rest + push * exp(-gone * 5.0) * cos(gone * (13.0 + i * 1.6))
	return rest + push * minf(age / 0.1, 1.0)
