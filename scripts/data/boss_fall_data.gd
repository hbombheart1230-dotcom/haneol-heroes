class_name BossFallData
extends Resource
## 대장이 쓰러지는 순간의 박자 (BossFall, 12-24): 숨 멈춤 → 무릎 꿇음·쓰러짐 → 원소가 몸에서 크게 빠져나감 → 원소에 싸여 사라짐 → 글 띠.
## 처치부터의 실제 초. 처치 연출(finale_time)이 짧은 중간 우두머리는 같은 비율로 줄인다. 조각·불길 꼴은 PilsalHitLookData의 대장 표, 색은 광폭 기운.

const PATH := "res://data/feel/boss_fall.tres"

## 이 박자들이 다 들어가는 처치 연출 길이 (초).
@export var full: float = 3.9
@export var hush: float = 0.35
@export var fall: float = 0.75
## 쓰러진 몸이 또렷이 보이는 시간, 사라지는 시간.
@export var rest: float = 0.45
@export var gone: float = 0.85
## 빠져나가는 원소: 광폭 기운의 솟는 거리 배, 조각 수 배, 퍼지는 거리(몸 키의 몫), 피어 있는 초. 기꺾은 small만큼만.
@export var tall: float = 1.45
@export var bits_mult: float = 1.8
@export var bits_reach: float = 1.1
@export var element_time: float = 1.35
@export var small: float = 0.55
## 화면이 영웅에서 대장 쪽으로 기우는 몫.
@export var look: float = 0.6
## 숨 멈춤 뒤 제 빠르기로 돌아오는 초, 멈춘 빠르기.
@export var hush_back: float = 0.3
@export var hush_scale: float = 0.04
## 하얀 화면: 진하기, 시간 (예전 0.7, 2.1).
@export var flash_alpha: float = 0.28
@export var flash_time: float = 0.1
## 글 띠·'승리'가 나오는 때 (처치 뒤 초). 높이 (화면 몫, x 띠 · y 승리): 두 몸이 가운데면 split (띠는 위, 승리는 아래), 위면 below, 아래면 above.
@export var word_at: float = 1.95
@export var below: Vector2 = Vector2(0.80, 0.585)
@export var split: Vector2 = Vector2(0.185, 0.8)
@export var above: Vector2 = Vector2(0.2, 0.4)

static var _cached: BossFallData


static func get_default() -> BossFallData:
	if _cached == null:
		_cached = load(PATH) as BossFallData if ResourceLoader.exists(PATH) else BossFallData.new()
	return _cached


## 순수: 처치 뒤 t초 (비율 k로 줄인 박자) → x 쓰러진 몫, y 사라진 몫, z 원소가 나올 때가 됐나 (1).
func at(t: float, k: float) -> Vector3:
	var u := t / maxf(k, 0.01)
	var out := hush + fall + rest
	return Vector3(clampf((u - hush) / fall, 0.0, 1.0), clampf((u - out) / gone, 0.0, 1.0), 1.0 if u >= out - 0.12 else 0.0)


## 처치부터 남은 기운까지 다 걷히는 초.
func end() -> float:
	return maxf(hush + fall + rest + gone, hush + fall + rest - 0.12 + element_time + 0.05)


## 순수: 글이 설 높이들 — 대장과 영웅(높이들)에서 더 먼 쪽 한 벌.
func words(bodies: Array) -> Vector2:
	var best := split
	var room := -INF
	for v: Vector2 in [split, below, above]:
		var near := INF
		for b: float in bodies:
			near = minf(near, minf(absf(b - v.x), absf(b - v.y)))
		if near > room + 0.001:
			room = near
			best = v
	return best
