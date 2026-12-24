class_name BotHop
extends RefCounted
## 구역 넘기 길 찾기 (12-24, 12-25 고침): 난간으로 곧장만 밀던 봇이 땅의 모서리에 걸려 600초를 섰다 (만주 씨앗 2056 · 4군 어려움 씨앗 18).
## STALL초 동안 안 가까워지면 그 구역에서는 걸을 땅 (Player.walk_area, 돌은 빼고) 위의 길을 찾아 (AStarGrid2D, CELL px) 그 길로 간다.
## 막히지 않은 판은 받은 방향 그대로라 예전과 같다.

const STALL := 1.0
const CELL := 40.0
const AHEAD := 100.0  ## 길 위에서 이만큼 앞의 자리를 향한다
static var turns := 0  ## 길을 찾아 간 틱 수
static var _best := INF
static var _still := 0.0
static var _wait := 0.0
static var _grid: AStarGrid2D


static func reset() -> void:
	turns = 0
	_best = INF
	_still = 0.0
	_wait = 0.0
	_grid = null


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
	var to := next_spot(_grid, p.global_position, p.global_position + dir * dist)
	return dir if to == Vector2.INF else (to - p.global_position).normalized()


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
	for q in path:
		if q.distance_to(from) >= AHEAD:
			return q
	return path[-1] if path.size() > 1 else Vector2.INF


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
	print("[bot-hop] %.0f초 영웅 %s 거리 %.0f/%.0f 쪽 %s 내닫는 중 %s 칸 %d 걷기 잠금 %s 묶임 %s 바닥 안 %s 넘을 뜻 %s 허락 %s 돌기 %d" % [_wait, p.global_position.round(), dist, reach, dir.snapped(Vector2(0.01, 0.01)),
		p.is_dashing(), p.dash.charges, p.walk_locked, p.cc_guard.rooted(), WalkArea.contains(p.walk_area, p.global_position), zh._wants_hop if zh else "-", zh._hop_allowed(p) if zh else "-", turns])
