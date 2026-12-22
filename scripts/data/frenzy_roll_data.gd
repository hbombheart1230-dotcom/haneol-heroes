class_name FrenzyRollData
extends Resource
## 광폭 시작 뽑기·채우기 (FrenzyRoll, 사용자 12-20 "광폭은 10 20 30 40 50 에 골고루 시작하고 50까지 채워주는걸로… 예측 못하는게 좋지"):
## 우두머리(is_boss)만. 정예·중장 광폭은 그대로.

## 시험 스위치 '광폭 시점' (12-22 사용자 "넣어 스위치로"): 거짓 = 지금 (틀 frenzy_at 50% 고정, 채우기 없음, 막대 눈금,
## 틀 광폭 기다림 0.78·걷기 1.15), 참 = 무작위 (starts 뽑기 + 총량 고정 + 문턱 멈춤 + 뒤 기다림·걷기 아래 값). 우두머리가 나올 때 한 번 읽는다.
@export var on: bool = false
## 광폭 시작 체력 몫 후보: 싸움마다 하나를 고르게 (판 씨앗).
@export var starts: PackedFloat32Array = PackedFloat32Array([0.1, 0.2, 0.3, 0.4, 0.5])
## 외침 동안 고르게 채울 목표 체력 몫 (이미 그 이상이면 안 채움).
@export var refill_to: float = 0.5
## 틀 없는 우두머리의 외침 길이(초) — 틀 우두머리는 frenzy_invuln (7초)과 맞춤.
@export var unframed_roar: float = 7.0
## 무작위 광폭 뒤 공격 기다림 곱 (예고 그대로라 0.62 ≈ 간격 × 0.75)·걷기 곱 (12-22, 틀 값 대신 — 겹치지 않게).
@export var post_wait_mult: float = 0.62
@export var post_speed_mult: float = 1.35
## 기다림 바닥 (보통 대비): 고른 '대장 빠르기' 기다림 곱(gap_mult) × post_wait_mult가 이 밑으로 안 내려간다 —
## 아주 빠르게 0.66 × 0.62 = 0.41 → 0.45 (두 번 곱해 너무 빠르지 않게).
@export var wait_floor: float = 0.45
