class_name FireGrid
extends RefCounted
## 들불 칸들 (순수 로직): 마른 풀 → 불 → 재 → (다시 자라) 마른 풀. 불은 spread_delay마다 네 이웃으로 번진다.

enum State { DRY, BURNING, ASH }

var data: FireData
var at := PackedVector2Array()
var state := PackedInt32Array()
## 불: 붙은 뒤 흐른 시간, 재: 재가 된 뒤 흐른 시간.
var age := PackedFloat32Array()
## 칸 상태가 바뀔 때마다 1씩 (그림이 다시 그릴 때를 알게, 2026-12-03 한가한 틀). 타는 칸 수.
var version := 0
var burning := 0
## 가장 최근에 재가 된 뒤 흐른 초 (재 자국이 옅어지는 동안 다시 그린다, GrassFire).
var ash_since := 1e9
## 예고에 비켜 작아졌다가 다시 자라는 중 남은 초 (0보다 크면 영웅은 그 칸에서 데지 않는다).
var calm := PackedFloat32Array()
## 타지 않고 젖기만 한 칸 (1): 재처럼 regrow_time까지 안 붙지만 탄 적이 없으니 재 자국을 그리지 않는다 (38: 물 기술이 지나간 마른 자리마다 큰 검은 얼룩이 졌다).
var wet := PackedByteArray()
var _index := {}
var _near: Array[PackedInt32Array] = []


func _init(d: FireData) -> void:
	data = d
	for p in d.patches:
		var r := p.z
		var c0 := Vector2i(floori((p.x - r) / d.cell), floori((p.y - r) / d.cell))
		var c1 := Vector2i(ceili((p.x + r) / d.cell), ceili((p.y + r) / d.cell))
		for y in range(c0.y, c1.y + 1):
			for x in range(c0.x, c1.x + 1):
				var k := Vector2i(x, y)
				var center := (Vector2(k) + Vector2(0.5, 0.5)) * d.cell
				if _index.has(k) or center.distance_to(Vector2(p.x, p.y)) > r:
					continue
				_index[k] = at.size()
				at.append(center)
				state.append(State.DRY)
				age.append(0.0)
				calm.append(0.0)
				wet.append(0)
	for i in at.size():
		var k := _key(at[i])
		var n := PackedInt32Array()
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if _index.has(k + o):
				n.append(_index[k + o])
		_near.append(n)


func _key(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / data.cell), floori(p.y / data.cell))


func size() -> int:
	return at.size()


## p가 든 칸 번호 (풀밭 밖이면 -1).
func cell_at(p: Vector2) -> int:
	return _index.get(_key(p), -1)


func burning_at(p: Vector2) -> bool:
	var i := cell_at(p)
	return i >= 0 and state[i] == State.BURNING


## p가 불난 자리 안으로 들어온 깊이 (px, 타지 않는 둘레 여덟 칸까지 가장 짧은 거리, 많아야 칸 한 변). 타는 칸이 아니면 -1.
func depth_at(p: Vector2) -> float:
	if not burning_at(p):
		return -1.0
	var c := data.cell
	var q := p.posmod(c)
	var least := c
	for y in range(-1, 2):
		for x in range(-1, 2):
			if (x != 0 or y != 0) and not burning_at(p + Vector2(x, y) * c):
				var far := Vector2(q.x if x < 0 else (c - q.x if x > 0 else 0.0), q.y if y < 0 else (c - q.y if y > 0 else 0.0))
				least = minf(least, far.length())
	return least


## 영웅이 p에서 데는가: 보이는 불 안이고 (그림은 칸 끝에서 조금 안으로 파인다, hero_inset), 예고에 비켜 작아진 칸이 아닐 때.
func burns_hero(p: Vector2) -> bool:
	var i := cell_at(p)
	return i >= 0 and state[i] == State.BURNING and calm[i] <= 0.0 and depth_at(p) > data.hero_inset


## dt초 흐름: hush가 켜진 칸은 작아져 있고, 꺼지면 calm_regrow초 자란 뒤에 다시 덴다.
func rest(hush: PackedByteArray, dt: float) -> void:
	for i in calm.size():
		calm[i] = data.calm_regrow if hush[i] else maxf(calm[i] - dt, 0.0)


func count(s: State) -> int:
	var n := 0
	for v in state:
		if v == s:
			n += 1
	return n


## 반경 안 마른 칸에 불. 반환: 새로 붙은 칸 수.
func ignite(p: Vector2, r: float) -> int:
	var n := 0
	for i in at.size():
		if state[i] == State.DRY and at[i].distance_to(p) <= r + data.cell * 0.5:
			state[i] = State.BURNING
			age[i] = 0.0
			n += 1
	burning += n
	version += int(n > 0)
	return n


## 반경 안 불·마른 풀을 재로 (물에 젖어 그 판 동안 regrow_time까지 다시 안 붙는다). 반환: 꺼진 불 칸 수.
func douse(p: Vector2, r: float) -> int:
	var n := 0
	for i in at.size():
		if state[i] != State.ASH and at[i].distance_to(p) <= r + data.cell * 0.5:
			wet[i] = int(state[i] == State.DRY)
			if state[i] == State.BURNING:
				n += 1
				burning -= 1
				ash_since = 0.0
			state[i] = State.ASH
			age[i] = 0.0
			version += 1
	return n


## dt초 흐름: 번지기·타 버리기·다시 자라기. 반환: 이번에 새로 붙은 칸들.
func step(dt: float) -> PackedInt32Array:
	var spread := PackedInt32Array()
	ash_since += dt
	for i in at.size():
		match state[i]:
			State.BURNING:
				var before := age[i]
				age[i] += dt
				if before < data.spread_delay and age[i] >= data.spread_delay:
					for j in _near[i]:
						if state[j] == State.DRY and not spread.has(j):
							spread.append(j)
				if age[i] >= data.burn_time:
					state[i] = State.ASH
					age[i] = 0.0
					ash_since = 0.0
					burning -= 1
					version += 1
			State.ASH:
				age[i] += dt
				if age[i] >= data.regrow_time:
					state[i] = State.DRY
					wet[i] = 0
					age[i] = 0.0
					version += 1
	for j in spread:
		state[j] = State.BURNING
		age[j] = 0.0
	burning += spread.size()
	version += int(not spread.is_empty())
	return spread


## 탄 적 없는 칸인가 (마른 풀 그림 그대로): 마른 칸과 젖기만 한 칸.
func unburnt(i: int) -> bool:
	return state[i] == State.DRY or wet[i] == 1


## 곧 불이 옮겨붙을 마른 칸인가 (이웃 불이 smoke_time 안에 번진다) — 연기로 미리 보인다.
func smoking(i: int) -> bool:
	return smoke_part(i) >= 0.0


## 곧 붙을 칸이 얼마나 그을렸나 (0 = 연기가 막 오름 → 1 = 붙기 직전), 아니면 -1.
func smoke_part(i: int) -> float:
	var most := -1.0
	if state[i] != State.DRY:
		return most
	for j in _near[i]:
		if state[j] == State.BURNING and age[j] >= data.spread_delay - data.smoke_time and age[j] < data.spread_delay:
			most = maxf(most, 1.0 - (data.spread_delay - age[j]) / maxf(data.smoke_time, 0.01))
	return most


## 타는 칸 i의 dir 쪽이 불의 가장자리인가: 1 = 아직 안 탄 풀이나 풀밭 밖 (번지는 앞쪽), 0.55 = 이미 탄 재, 0 = 거기도 탄다.
func edge(i: int, dir: Vector2i) -> float:
	var j: int = _index.get(_key(at[i]) + dir, -1)
	if j < 0 or state[j] == State.DRY:
		return 1.0
	return 0.0 if state[j] == State.BURNING else 0.55


## 불씨 자리: 화면 안 마른 칸 중 반경 안 적이 가장 많은 칸 (같으면 영웅에게 가까운 칸). 화면 안에 없으면 -1.
func pick_ember(view: Rect2, hero: Vector2, enemies: PackedVector2Array, r: float) -> int:
	var best := -1
	var best_score := -INF
	for i in at.size():
		if state[i] != State.DRY or not view.has_point(at[i]):
			continue
		var n := 0
		for e in enemies:
			if e.distance_to(at[i]) <= r:
				n += 1
		var score := float(n) - at[i].distance_to(hero) / 100000.0
		if score > best_score:
			best_score = score
			best = i
	return best
