class_name YiBraidData
extends Resource
## 해룡참 많이의 꽈배기 용 (32, 사용자 12-26 "용 마리수가 잘 안 보여, 동시에 나와서. 4마리까지 꽈배기 어때?"). 그림·재질은 clean_dragon 그대로.

const PATH := "res://data/heroes/ink_dragon/yi_braid.tres"
static var _d: YiBraidData

@export var most: int = 4  ## 용은 이만큼까지. 그 위의 장은 끝에서 한꺼번에 무는 것으로
@export_group("꼬임")
## 마리 수(2부터)마다 한 마리의 몸 굵기·머리 크기 (같은 넓게 장 수의 큰 용 = 1). 같은 묶음 안에서는 모두 같다.
@export var body_k: PackedFloat32Array = PackedFloat32Array([0.74, 0.6, 0.5])
@export var head_k: PackedFloat32Array = PackedFloat32Array([0.66, 0.55, 0.47])
## 가운데 줄에서 좌우로 흔들리는 폭(px): 꼬인 몸 전체의 폭 = 이것 × 2 + 몸 굵기.
@export var swing_px: PackedFloat32Array = PackedFloat32Array([42.0, 46.0, 49.0])
## 부채 끝에서 끝까지 감기는 바퀴 수·마리마다 물결 때를 더 미는 몫(바퀴).
@export var turns: float = 1.25
@export var phase: PackedFloat32Array = PackedFloat32Array([0.25, 0.28, 0.21, 0.27])
## 한 마리가 보이는 몸 길이 (길 대비). 문 뒤에도 남는 길이.
@export var body_len: float = 1.0
@export var keep_len: float = 0.55
@export_group("갈라져 물기")
## 뒤 용이 앞 용보다 먼저 갈라지는 간격 (길 대비)·갈라져 나가는 길이·머리 앞끝이 닿는 자리 (닿는 끝 대비).
@export var gap: PackedFloat32Array = PackedFloat32Array([0.32, 0.23, 0.175])
@export var out_len: float = 0.2
@export var out_k: float = 1.12
@export_group("박자")
@export var late: float = 0.02  ## 뒤 용이 뒤따르는 시각(초)
@export var bite: PackedFloat32Array = PackedFloat32Array([0.16, 0.19, 0.22, 0.25])  ## 마리마다 무는 시각(초)
@export var bite_all: float = 0.24  ## 넷째 장: 네 머리가 한꺼번에 무는 시각
@export var shake_all: float = 6.0
@export var all_damage: float = 1.2  ## 넷째 장의 덧용 피해 배율: 한꺼번에 무는 때가 첫 벰에 밀려난 뒤라 덜 맞는 몫
@export var hold: float = 0.07
@export var fade: float = 0.1
## 머리는 무는 순간 앞뒤 이만큼(초)만 적 위로 올라온다 (합 0.1초: 적과 예고를 더 오래 덮지 않게). 몸은 늘 적 아래.
@export var over_before: float = 0.04
@export var over_after: float = 0.06
@export var over_z: int = 12


static func get_default() -> YiBraidData:
	if _d == null:
		_d = load(PATH) as YiBraidData
	return _d


static func of(a: PackedFloat32Array, n: int) -> float:
	return a[clampi(n - 2, 0, a.size() - 1)]
