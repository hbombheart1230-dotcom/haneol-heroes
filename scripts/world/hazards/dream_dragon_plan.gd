class_name DreamDragonPlan
extends RefCounted
## 꿈속 검은 용의 움직임 (33, DreamDragonSceneData): 때 u와 화면 크기만 받아 등뼈·꼬리치기·오죽의 휨을 낸다 (그리기·판정과 무관, 시험이 바로 읽는다).

var d: DreamDragonSceneData
var s: SetPieceStroke
var size := Vector2(720, 1280)
var spine := PackedVector2Array()  ## 목 → 꼬리
var face := Vector2.DOWN  ## 머리가 향한 쪽
var _side := 0.0  ## 영웅을 비켜 도는 쪽 (한 번 정하면 그대로: 몸이 좌우로 튀지 않게)


func _init(data: DreamDragonSceneData, stroke: SetPieceStroke) -> void:
	d = data
	s = stroke


func begin() -> void:
	_side = 0.0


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
	spine.clear()
	var head := head_way(u)
	var c := s.curve(size)
	var near := c.get_closest_offset(hero)
	var q := on(near)
	var out := q.x.normalized().orthogonal()
	var gap := (q.origin - hero).dot(out)
	if _side == 0.0 or absf(gap) > d.hero_room * 2.0:
		_side = 1.0 if gap >= 0.0 else -1.0
	for k in d.joints:
		var t := float(k) / (d.joints - 1)
		var way := head - t * d.body_len
		var on_path := on(way)
		var side := on_path.x.normalized().orthogonal()
		var room := d.hero_room + half(t) + 20.0
		var turn := clampf((way - near) / (room * 2.4), -1.0, 1.0)
		var lift := maxf(room * 1.12 - _side * gap, 0.0) * pow(cos(turn * PI * 0.5), 2.0)
		var sway := sin(u * 9.0 - t * 8.5) * lerpf(d.wave.x, d.wave.y, t)
		spine.append(on_path.origin - side * sway + out * _side * lift)
	face = (spine[0] - spine[1]).normalized()
	_clear(hero)
	_whip(lash(u), hero)


## 꼬리치기: 마디의 쪽을 꼬리로 갈수록 더 튼다 (옆으로 밀지 않는다: 마디 길이가 그대로라 접히지 않는다). 영웅 자리에 걸리면 걸리지 않을 만큼만.
func _whip(angle: float, hero: Vector2) -> void:
	if angle == 0.0:
		return
	var base := spine.duplicate()
	if _swing(base, angle, hero):
		return
	var low := 0.0
	var high := 1.0
	for i in 6:
		var mid := (low + high) * 0.5
		if _swing(base, angle * mid, hero):
			low = mid
		else:
			high = mid
	_swing(base, angle * low, hero)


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


## 흔들림까지 더한 뒤에도 영웅 둘레를 비운다 (남은 만큼만 바깥으로).
func _clear(hero: Vector2) -> void:
	for k in spine.size():
		var room := d.hero_room + half(float(k) / (d.joints - 1))
		var off := spine[k] - hero
		if off.length() < room:
			spine[k] = hero + (off.normalized() if off != Vector2.ZERO else Vector2.UP) * room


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
