class_name YiBraidData
extends Resource
## 해룡참 많이의 꽈배기 용 (32, 사용자 12-26 "용 마리수가 잘 안 보여, 동시에 나와서. 4마리까지 꽈배기 어때?"). 그림·재질은 clean_dragon 그대로.

const PATH := "res://data/heroes/ink_dragon/yi_braid.tres"
static var _d: YiBraidData

@export var most: int = 4  ## 용은 이만큼까지. 그 위의 장은 끝에서 한꺼번에 무는 것으로
@export_group("꼬임")
## 마리 수(2부터)마다 한 마리의 몸 굵기·머리 크기 (지금 큰 용 = 1). 같은 묶음 안에서는 모두 같다.
@export var body_k: PackedFloat32Array = PackedFloat32Array([0.8, 0.68, 0.58])
@export var head_k: PackedFloat32Array = PackedFloat32Array([0.8, 0.7, 0.62])
## 꼬인 몸 전체의 폭 (지금 큰 용의 몸 폭 대비).
@export var band_k: float = 1.6
## 가운데 줄의 반지름 (닿는 끝 대비)·부채 끝에서 끝까지 감기는 바퀴 수·마리마다 물결 때를 더 미는 몫(바퀴).
@export var radius_k: float = 0.64
@export var turns: float = 1.3
@export var phase: PackedFloat32Array = PackedFloat32Array([0.0, 0.03, -0.04, 0.02])
## 한 마리가 보이는 몸 길이 (길 대비). 문 뒤에도 남는 길이.
@export var body_len: float = 0.8
@export var keep_len: float = 0.42
@export_group("갈라져 물기")
## 뒤 용이 앞 용보다 먼저 갈라지는 간격 (길 대비)·갈라져 나가는 길이·머리 앞끝이 닿는 자리 (닿는 끝 대비).
@export var gap: PackedFloat32Array = PackedFloat32Array([0.4, 0.3, 0.23])
@export var out_len: float = 0.26
@export var out_k: float = 1.06
@export_group("박자")
@export var late: float = 0.03  ## 뒤 용이 뒤따르는 시각(초)
@export var bite: PackedFloat32Array = PackedFloat32Array([0.16, 0.19, 0.22, 0.25])  ## 마리마다 무는 시각(초)
@export var bite_all: float = 0.24  ## 넷째 장: 네 머리가 한꺼번에 무는 시각
@export var shake_all: float = 6.0
@export var hold: float = 0.07
@export var fade: float = 0.1


static func get_default() -> YiBraidData:
	if _d == null:
		_d = load(PATH) as YiBraidData
	return _d


static func of(a: PackedFloat32Array, n: int) -> float:
	return a[clampi(n - 2, 0, a.size() - 1)]
