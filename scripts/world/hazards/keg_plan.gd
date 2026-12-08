class_name KegPlan
extends RefCounted
## 화약통 순수 계산: 놓을 자리, 맞은 통, 이어 터질 통. 통 상태는 at(자리)·fuse(심지 남은 초, <0 = 안 붙음)·down(다시 놓일 때까지, >0 = 없음).

var at := PackedVector2Array()
var fuse := PackedFloat32Array()
var down := PackedFloat32Array()


func add(p: Vector2) -> void:
	at.append(p)
	fuse.append(-1.0)
	down.append(0.0)


func alive(i: int) -> bool:
	return down[i] <= 0.0


func lit(i: int) -> bool:
	return alive(i) and fuse[i] >= 0.0


## 원(c, r)에 닿는 서 있는 통에 심지를 붙인다 (이미 붙은 통은 더 짧은 쪽). 붙인 수.
func light_in(c: Vector2, r: float, body: float, t: float) -> int:
	var n := 0
	for i in at.size():
		if alive(i) and at[i].distance_to(c) <= r + body:
			if fuse[i] < 0.0:
				n += 1
				fuse[i] = t
			else:
				fuse[i] = minf(fuse[i], t)
	return n


## 선분 a→b(반폭 hw)에 닿는 통에 심지.
func light_seg(a: Vector2, b: Vector2, hw: float, body: float, t: float) -> int:
	var n := 0
	for i in at.size():
		if alive(i) and Geometry2D.get_closest_point_to_segment(at[i], a, b).distance_to(at[i]) <= hw + body and fuse[i] < 0.0:
			fuse[i] = t
			n += 1
	return n


## 부채꼴(가운데 c, 방향 dir, 반지름 r, 반각 half)에 닿는 통에 심지 (기본 근접 휘두름).
func light_arc(c: Vector2, dir: Vector2, r: float, half: float, body: float, t: float) -> int:
	var n := 0
	for i in at.size():
		var to := at[i] - c
		if alive(i) and fuse[i] < 0.0 and to.length() <= r + body and (to.length() < body or absf(dir.angle_to(to)) <= half):
			fuse[i] = t
			n += 1
	return n


## 시간을 흘린다: 심지가 다 탄 통 번호들 (터짐 — 부르는 쪽이 피해·이어 붙이기), 쓰러진 통의 다시 놓일 시간.
## 터진 통은 down = respawn (respawn 0이면 영영 없음 = INF).
func tick(delta: float, respawn: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in at.size():
		if down[i] > 0.0:
			continue
		if fuse[i] >= 0.0:
			fuse[i] -= delta
			if fuse[i] < 0.0:
				out.append(i)
				fuse[i] = -1.0
				down[i] = respawn if respawn > 0.0 else INF
	return out


## 다시 놓일 때가 된 통 번호들 (down이 0 밑으로) — 부르는 쪽이 새 자리를 정해 at[i]에 넣는다.
func tick_respawn(delta: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in at.size():
		if down[i] > 0.0 and down[i] != INF:
			down[i] -= delta
			if down[i] <= 0.0:
				down[i] = 0.0
				out.append(i)
	return out


## 빈자리 고르기: rect 안 무작위 30번, ok(p) 참이고 영웅에게서 clear, 다른 통에서 gap 이상인 첫 자리 (없으면 가장 덜 붐비는 곳).
static func pick(rng: RandomNumberGenerator, rect: Rect2, others: PackedVector2Array, hero: Vector2, gap: float, clear: float,
		ok: Callable) -> Vector2:
	var best := rect.get_center()
	var best_d := -1.0
	for k in 30:
		var p := Vector2(rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(rect.position.y, rect.end.y))
		if (ok.is_valid() and not ok.call(p)) or p.distance_to(hero) < clear:
			continue
		var d := INF
		for q in others:
			d = minf(d, p.distance_to(q))
		if d >= gap:
			return p
		if d > best_d:
			best_d = d
			best = p
	return best
