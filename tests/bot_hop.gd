class_name BotHop
extends RefCounted
## 구역 넘기 길 찾기 (12-24, 12-25 고침): 난간으로 곧장만 밀던 봇이 땅의 모서리에 걸려 600초를 섰다 (만주 씨앗 2056 · 4군 어려움 씨앗 18).
## STALL초 동안 안 가까워지면 그 구역에서는 걸을 땅 (Player.walk_area, 돌은 빼고) 위의 길을 찾아 (AStarGrid2D, CELL px) 그 길로 간다.
## 막히지 않은 판은 받은 방향 그대로라 예전과 같다.

const STALL := 1.0
const CELL := 40.0
const LATE := 15.0  ## 이만큼(초) 못 넘었으면 내닫을 칸을 기다리는 동안에도 난간 쪽으로 걷는다 [짐작] (그 전에 넘는 판은 예전과 같다)
const AHEAD := 100.0  ## 길 위에서 이만큼 앞의 자리를 향한다
static var turns := 0  ## 길을 찾아 간 틱 수
static var _best := INF
static var _still := 0.0
static var _wait := 0.0
static var _grid: AStarGrid2D
static var _found := false  ## 지난 틱에 길을 찾았나
static var lost := 0  ## 길을 못 찾은 틱 수


static func reset() -> void:
	turns = 0
	_best = INF
	_still = 0.0
	_wait = 0.0
	_grid = null
	_found = false
	lost = 0


## dir = 난간 쪽, dist = 난간까지, reach = 넘기 거리. 매 틱.
static func steer(dir: Vector2, dist: float, reach: float, dt: float) -> Vector2:
	_told(dir, dist, reach, dt)
	if dist > _best + 900.0 or dist <= reach * 0.8 or not is_finite(dist):  # 새 구역이거나 닿는 거리
		reset()
		return dir
	if _grid == null:
		if dist < _best - 5.0:
			_best = dist
			_still = 0.0
			return dir
		_still += dt
		if _still < STALL:
			return dir
	var p := _player()
	if p == null or p.walk_area.size() < 3:
		return dir
	if _grid == null:
		var m := (Engine.get_main_loop() as SceneTree).current_scene
		var arena := m.get_node_or_null("Arena") as Arena
		_grid = grid_of(p.walk_area, func(q: Vector2) -> bool: return arena != null and arena.obstacles != null and arena.obstacles.blocks(q, p.body_radius))
	turns += 1
	return _take(next_spot(_grid, p.global_position, p.global_position + dir * dist), p.global_position, dir)


## 찾은 자리 쪽으로, 못 찾았으면(INF) 받은 방향 그대로 (walking이 거짓이 되어 다시 내닫는다).
static func _take(to: Vector2, from: Vector2, dir: Vector2) -> Vector2:
	_found = to != Vector2.INF
	lost += 0 if _found else 1
	return (to - from).normalized() if _found else dir


## 찾은 길로 걷는 중인가 (한 구역에서 60초까지): 내닫기는 길 모서리를 넘어 옆 구석으로 튀어 600초를 맴돌았다 (4군 지옥 씨앗 11, 내닫기 500번).
## 길을 못 찾았으면 거짓: 곧장 미는 것뿐이라 예전처럼 내닫는다 (통합 검토 12-25: 60초 동안 안 내닫고 벽만 밀 수 있었다).
static func walking() -> bool:
	return _grid != null and _found and turns < 3600


static func _player() -> Player:
	var m: Node = (Engine.get_main_loop() as SceneTree).current_scene
	return m.get(&"player") if m else null


## 순수: 걸을 땅의 칸 (다각형 밖·막힌 곳은 못 감).
static func grid_of(poly: PackedVector2Array, blocked: Callable) -> AStarGrid2D:
	var r := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		r = r.expand(v)
	var g := AStarGrid2D.new()
	g.region = Rect2i(Vector2i((r.position / CELL).floor()), Vector2i((r.size / CELL).ceil()) + Vector2i.ONE)
	g.cell_size = Vector2(CELL, CELL)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for y in range(g.region.position.y, g.region.end.y):
		for x in range(g.region.position.x, g.region.end.x):
			var q := Vector2(x, y) * CELL
			g.set_point_solid(Vector2i(x, y), not WalkArea.contains(poly, q) or bool(blocked.call(q)))
	return g


static func _free(g: AStarGrid2D, at: Vector2) -> Vector2i:
	var c := Vector2i((at / CELL).round())
	var best := Vector2i.MAX
	var low := INF
	for y in range(g.region.position.y, g.region.end.y):
		for x in range(g.region.position.x, g.region.end.x):
			var v := Vector2i(x, y)
			if not g.is_point_solid(v) and Vector2(v - c).length_squared() < low:
				low = Vector2(v - c).length_squared()
				best = v
	return best


## 순수: from에서 to(에 가장 가까운 걸을 땅)까지의 길에서 AHEAD 앞의 자리. 길이 없으면 INF.
static func next_spot(g: AStarGrid2D, from: Vector2, to: Vector2) -> Vector2:
	var a := _free(g, from)
	var b := _free(g, to)
	if a == Vector2i.MAX or b == Vector2i.MAX:
		return Vector2.INF
	var path := g.get_point_path(a, b)
	if path.size() < 2:
		return Vector2.INF
	# 첫 두 칸 사이에 이미 서 있으면 다음 칸으로 (12-26: 첫 칸으로 되돌아갔다가 다시 나오기를 되풀이해 대마도 포구 (-417, 200)에서 600초를 섰다)
	var out := path[1] if from.distance_to(Geometry2D.get_closest_point_to_segment(from, path[0], path[1])) <= 8.0 else path[0]
	for q in path.slice(1):  # 곧장 가도 땅을 안 벗어나는 만큼만 앞을 본다 (모서리를 가로지르지 않게)
		if q.distance_to(from) > AHEAD * 1.6 or not _clear(g, from, q):
			break
		out = q
	return out


static func _clear(g: AStarGrid2D, a: Vector2, b: Vector2) -> bool:
	var n := maxi(ceili(a.distance_to(b) / 10.0), 1)
	for i in range(1, n + 1):
		var at := a.lerp(b, float(i) / n) / CELL
		var lo := at.floor()
		var hi := at.ceil()
		for c: Vector2i in [Vector2i(lo), Vector2i(hi), Vector2i(lo.x, hi.y), Vector2i(hi.x, lo.y)]:  # 둘레 네 칸이 모두 비어야 (칸 사이로 모서리를 스치지 않게)
			if not g.region.has_point(c) or g.is_point_solid(c):
				return false
	return true


static var _tick := -10


## 구역을 10초 넘게 못 넘으면 10초마다 까닭을 남긴다 ([bot-hop] 줄): 자리·난간·주머니·묶임·넘을 뜻.
static func _told(dir: Vector2, dist: float, reach: float, dt: float) -> void:
	var now := Engine.get_physics_frames()
	_wait = _wait + dt if now - _tick <= 2 else 0.0
	_tick = now
	if fmod(_wait, 10.0) >= dt or _wait < 9.0 or _wait > 60.0:
		return
	var m: Node = (Engine.get_main_loop() as SceneTree).current_scene
	var p := _player()
	if p == null:
		return
	var zh: ZoneHop = null
	for c in m.get_children():
		if c is ZoneHop:
			zh = c
	print("[bot-hop] %.0f초 영웅 %s 거리 %.0f/%.0f 쪽 %s 내닫는 중 %s 칸 %d 걷기 잠금 %s 묶임 %s 바닥 안 %s 넘을 뜻 %s 허락 %s 돌기 %d 길 못 찾음 %d" % [_wait, p.global_position.round(), dist, reach, dir.snapped(Vector2(0.01, 0.01)),
		p.is_dashing(), p.dash.charges, p.walk_locked, p.cc_guard.rooted(), WalkArea.contains(p.walk_area, p.global_position), zh._wants_hop if zh else "-", zh._hop_allowed(p) if zh else "-", turns, lost])
