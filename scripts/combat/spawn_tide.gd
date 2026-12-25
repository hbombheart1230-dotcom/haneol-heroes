class_name SpawnTide
extends RefCounted
## 밀물의 등장 자리 (WaveTide): 한 밀물은 한 방향의 부채(WaveSetData.tide_fan도) 안에서, 다음 밀물은 다른 방향에서.
## 첫 밀물은 화면 안에서 솟아오르고(SpawnEntry.rise), 그다음은 화면 밖에서 걸어 들어온다 — 모습은 예전 그대로, 방향만 모은다.

const DIRS := 8
## 새 방향은 앞 방향에서 적어도 이만큼(라디안) 떨어진 것 (거의 90도).
const TURN := PI * 0.49
## 부채 안에 고르게 흩는 걸음 (황금비): 몇 마리가 오든 줄이 한쪽에 몰리지 않는다.
const STEP := 0.618034
const TRIES := 6
## 벽에 밀려 이만큼(px) 넘게 옮겨지면 막힌 쪽으로 본다.
const SHIFT := 60.0


## 화면 안에서 솟는 자리 (첫 밀물).
static func rise_point(sp: EnemySpawner, center: Vector2) -> Vector2:
	var ws := sp.waves.data
	_aim(sp, center, ws.spawn_max, true)
	for i in TRIES:
		var off := Vector2.from_angle(_angle(sp, i)) * sp.rng.randf_range(ws.spawn_min, ws.spawn_max)
		var p := sp.bounded(center + sp.fit_view(off, ws.spawn_max))
		if p.distance_to(center) >= ws.spawn_min * 0.5 and not _blocked(sp, p):
			return sp.pockets.out(p)
	return sp.near_point(center, ws.spawn_min, ws.spawn_max)


## 화면 바로 밖 자리 (둘째 밀물부터). 부채 안에 자리가 없으면 예전처럼 아무 방향 (SpawnEntry.walk_in_point).
static func walk_point(sp: EnemySpawner, center: Vector2, w: WaveData, d: EnemyData) -> Vector2:
	_aim(sp, center, w.walk_in_dist, false, w)
	var pushed := Vector2.INF
	for i in TRIES:
		var want := SpawnEntry.edge_point(sp, center, _angle(sp, i), w, d)
		var p := sp.bounded(want)
		if _blocked(sp, p):
			continue
		p = sp.pockets.out(p)
		if not SpawnEntry.outside(sp, center, p):
			continue
		if p.distance_to(want) < SHIFT:
			return p
		if pushed == Vector2.INF:  # 벽이 민 자리는 여럿이 한 모서리에 겹치기 쉽다 → 다른 칸이 없을 때만
			pushed = p
	if pushed != Vector2.INF:
		return pushed
	return SpawnEntry.walk_in_point(sp, center, w, sp.waves.data, d)


## i번째 시도의 각도: 밀물 안 차례로 부채를 고르게, 다시 뽑을 때는 다음 칸으로.
static func _angle(sp: EnemySpawner, i: int) -> float:
	var t := sp.waves.tide
	var u := fposmod((t.nth() + i * 0.37) * STEP + 0.5, 1.0) - 0.5
	return t.dir + u * deg_to_rad(sp.waves.data.tide_fan)


static func _blocked(sp: EnemySpawner, p: Vector2) -> bool:
	return sp.blocked_check.is_valid() and bool(sp.blocked_check.call(p, sp.spawn_clearance))


## 밀물마다 한 번 방향을 고른다: 앞 방향과 거의 90도 넘게 떨어진 것 중 부채가 가장 많이 열린 쪽 (같으면 먼저 뽑힌 것).
static func _aim(sp: EnemySpawner, center: Vector2, dist: float, inside: bool, w: WaveData = null) -> void:
	var t := sp.waves.tide
	if t.dir_for == t.index:
		return
	var first := t.dir_for < 0
	var start := sp.rng.randi_range(0, DIRS - 1)
	var best := -1
	var best_dir := 0.0
	for k in DIRS:
		var a := TAU * ((start + k * 3) % DIRS) / DIRS  # 3칸씩: 여덟 방향을 다 돌되 이웃을 먼저 보지 않게
		if not first and absf(angle_difference(a, t.dir)) < TURN:
			continue
		var open := 0
		for j in 5:
			var b := a + deg_to_rad(sp.waves.data.tide_fan) * (j - 2) * 0.25
			var want := center + sp.fit_view(Vector2.from_angle(b) * dist, dist) if inside else SpawnEntry.edge_point(sp, center, b, w)
			var p := sp.bounded(want)
			if _blocked(sp, p) or not (inside or SpawnEntry.outside(sp, center, p)):
				continue
			if p.distance_to(want) < SHIFT:
				open += 3
			elif not inside:  # 화면 밖이긴 하나 벽에 밀린 자리: 조금만 쳐준다
				open += 1
		if open > best:
			best = open
			best_dir = a
	t.dir = best_dir
	t.dir_for = t.index
