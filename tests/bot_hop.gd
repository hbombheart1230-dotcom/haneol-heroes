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


static func reset() -> void:
	turns = 0
	_best = INF
	_still = 0.0
	_side = 0.0


## dir = 난간 쪽, dist = 난간까지, reach = 넘기 거리. 매 틱.
static func steer(dir: Vector2, dist: float, reach: float, dt: float) -> Vector2:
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
