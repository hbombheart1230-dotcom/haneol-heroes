class_name FrenzyRollData
extends Resource
## 광폭 시작 뽑기·채우기 (FrenzyRoll, 사용자 12-20 "광폭은 10 20 30 40 50 에 골고루 시작하고 50까지 채워주는걸로… 예측 못하는게 좋지"):
## 우두머리(is_boss)만. 정예·중장 광폭은 그대로.

## 끄면 예전 (틀 frenzy_at·광폭 hp_frac 고정 문턱, 채우기 없음·heal_frac, 막대 눈금, 틀 광폭 쿨타임·이동 배율).
@export var on: bool = true
## 광폭 시작 체력 몫 후보: 싸움마다 하나를 고르게 (판 씨앗).
@export var starts: PackedFloat32Array = PackedFloat32Array([0.1, 0.2, 0.3, 0.4, 0.5])
## 외침 동안 고르게 채울 목표 체력 몫 (이미 그 이상이면 안 채움).
@export var refill_to: float = 0.5
## 틀 없는 우두머리의 외침 길이(초) — 틀 우두머리는 frenzy_invuln (7초)과 맞춤.
@export var unframed_roar: float = 7.0
