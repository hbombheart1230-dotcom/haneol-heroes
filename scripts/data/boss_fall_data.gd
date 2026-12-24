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
## 빠져나가는 원소: 몸 키의 몫 (불길 높이, 너비), 조각 수 배, 퍼지는 거리(몸 키의 몫), 기꺾은 이만큼만.
@export var rise: float = 1.55
@export var wide: float = 0.85
@export var bits_mult: float = 2.5
@export var bits_reach: float = 1.15
@export var small: float = 0.55
@export var element_time: float = 1.25
## 하얀 화면: 진하기, 시간 (예전 0.7, 2.1).
@export var flash_alpha: float = 0.28
@export var flash_time: float = 0.1
## 글 띠·'승리'가 나오는 때 (사라지기 시작한 뒤), 놓을 수 있는 높이 (화면 몫) — 대장과 영웅에게서 가장 먼 곳.
@export var word_at: float = 1.95
@export var band_ys: PackedFloat32Array = PackedFloat32Array([0.24, 0.5, 0.78])
@export var stamp_ys: PackedFloat32Array = PackedFloat32Array([0.4, 0.66, 0.84])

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


## 순수: 놓을 수 있는 높이 가운데 피할 것들에게서 가장 먼 곳 (같으면 앞의 것).
static func clear_y(ys: PackedFloat32Array, avoid: Array) -> float:
	var best := ys[0] if not ys.is_empty() else 0.34
	var room := -1.0
	for y in ys:
		var near := INF
		for a: float in avoid:
			near = minf(near, absf(a - y))
		if near > room + 0.001:
			room = near
			best = y
	return best
