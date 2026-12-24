class_name BotHop
extends RefCounted
## 구역 넘기 길 찾기 (12-24): 난간으로 곧장만 밀던 봇이 막는 것에 걸려 600초를 섰다 (만주, 씨앗 2056, (570,-1113) → 난간 (-6,-1330)).
## 난간에서 멀고 (넘기 거리 밖) STALL초 동안 안 가까워졌을 때만 SIDE초씩 옆으로 돈다 (왼쪽·오른쪽 번갈아, 갈수록 오래). 막히지 않은 판은 받은 방향 그대로라 예전과 같다.

const STALL := 1.0
const SIDE := 0.6
static var turns := 0
static var _best := INF
static var _still := 0.0
static var _side := 0.0
static var _wait := 0.0


static func reset() -> void:
	turns = 0
	_best = INF
	_still = 0.0
	_side = 0.0
	_wait = 0.0


## dir = 난간 쪽, dist = 난간까지, reach = 넘기 거리. 매 틱.
static func steer(dir: Vector2, dist: float, reach: float, dt: float) -> Vector2:
	_told(dir, dist, reach, dt)
	if dist > _best + 700.0 or dist <= reach or not is_finite(dist):  # 새 구역이거나 닿는 거리
		reset()
		return dir
	if _side > 0.0:
		_side -= dt
		if _side <= 0.0:
			_best = dist
			_still = 0.0
		return dir.rotated(deg_to_rad(100.0) * (1.0 if turns % 2 == 1 else -1.0))
	if dist < _best - 5.0:
		_best = dist
		_still = 0.0
		return dir
	_still += dt
	if _still >= STALL:
		turns += 1
		_side = SIDE * (1.0 + 0.5 * (turns - 1))
	return dir


static var _tick := -10


## 구역을 10초 넘게 못 넘으면 10초마다 까닭을 남긴다 ([bot-hop] 줄): 자리·난간·주머니·묶임·넘을 뜻.
static func _told(dir: Vector2, dist: float, reach: float, dt: float) -> void:
	var now := Engine.get_physics_frames()
	_wait = _wait + dt if now - _tick <= 2 else 0.0
	_tick = now
	if fmod(_wait, 10.0) >= dt or _wait < 9.0 or _wait > 60.0:
		return
	var m: Node = (Engine.get_main_loop() as SceneTree).current_scene
	var p: Player = m.get(&"player") if m else null
	if p == null:
		return
	var zh: ZoneHop = null
	for c in m.get_children():
		if c is ZoneHop:
			zh = c
	print("[bot-hop] %.0f초 영웅 %s 거리 %.0f/%.0f 쪽 %s 내닫는 중 %s 칸 %d 걷기 잠금 %s 묶임 %s 바닥 안 %s 넘을 뜻 %s 허락 %s 돌기 %d" % [_wait, p.global_position.round(), dist, reach, dir.snapped(Vector2(0.01, 0.01)),
		p.is_dashing(), p.dash.charges, p.walk_locked, p.cc_guard.rooted(), WalkArea.contains(p.walk_area, p.global_position), zh._wants_hop if zh else "-", zh._hop_allowed(p) if zh else "-", turns])
