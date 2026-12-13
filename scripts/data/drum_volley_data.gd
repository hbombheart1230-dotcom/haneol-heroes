class_name DrumVolleyData
extends Resource
## 북 박자 맞춰 일제히 치기 (중간 우두머리 성질, 사용자 결정 2026-11-30): 북잡이가 북을 세 번(둥·둥·둥) 울리면
## 둘레 몹들이 마지막 박자에 한꺼번에 덤빈다. 속도·체력·피해는 그대로 — 박자(때)만 맞춘다 (DrumVolley).

## 판에 나온 뒤 첫 북까지(초), 그 뒤 북 묶음 사이(초, 첫 북부터 다음 첫 북까지).
@export var first_delay: float = 3.0
@export var every: float = 7.0
## 북 치는 횟수와 박자 사이(초). 마지막 박자에 덤빈다.
@export var beats: int = 3
@export var beat_gap: float = 0.5
## 박자 맞춰 쏘는 정예(EnemyData.fire_on_beat, 철포 대장)가 마지막으로 친 뒤 이만큼(초) 지나도록 박자를 못 받으면
## 혼자 쏜다 (마지막 박자에 기절·사거리 밖이었거나 북잡이가 휘청여 박자가 끊긴 경우 — 시험판 10 한산 멈춤). 0이면 끔.
## 기본 = 묶음 간격 every + 1초 (메인 결정 가).
@export var solo_after: float = 8.0
## 마지막 박자 때 동시 예고 상한(EnemyAttack.max_concurrent)에 일제 한 자리가 없으면 이만큼(초)마다 다시 본다 (K5).
@export var cap_retry: float = 0.15
## 북잡이 둘레 이 반지름(px) 안의 잡몹이 함께 덤빈다 (정예·우두머리는 빼고), 한 번에 최대 max_joiners.
@export var radius: float = 320.0
@export var max_joiners: int = 6
## 공격이 닿지 않는 몹은 마지막 박자에 영웅 쪽으로 이만큼 뛰어든다 (넉백과 같은 순간 힘, px/s).
@export var pounce_impulse: float = 380.0

@export_group("예고")
## 박자마다 북잡이 둘레 먹 고리 (반지름 px, 그려지는 시간 초, 색). 박자마다 고리가 커진다 (ring_grow배씩).
@export var ring_radius: float = 44.0
@export var ring_grow: float = 1.35
@export var ring_time: float = 0.35
@export var beat_color: Color = Color(0.09, 0.09, 0.11, 0.7)
## 마지막 박자: 덤비는 몹마다 발밑 고리 (적 위험 표시라 붉은 인주).
@export var final_color: Color = Color(0.72, 0.13, 0.1, 0.85)
@export var joiner_ring: float = 30.0
@export var sfx: StringName = &"gugak_buk"
