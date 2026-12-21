class_name GiantAuraData
extends Resource
## 거인 기운 (12-20 사용자 승인 '추천안', 12-21 astra와 합의한 설계 — GiantAura): 소다 '불붙은 먹'·모용희 '몰아치는 설묵'.
## 겹은 시간에 따른 단계: B 늘 (옷자락·발밑) → A 광폭 때 더함 (몸 양옆 큰 획 / 세 방향 눈보라) → C 마지막에 화면 가장자리만.
## 지킬 것: 획 층은 모두 몸 그림 뒤 (적·영웅 앞에 획 없음), 닫힌 원·바닥 조각 없음, 보라 금지, 예고 모양에 빨강 금지.

## 켜지는 데 걸리는 시간 (초): 나타날 때·광폭·마지막 모두.
@export var fade: float = 1.2

@export_group("B 늘")
@export var body: AuraStrokeSet
@export var b_slots: Array[AuraSlot] = []
## 광폭 동안 B가 나는 몫 (A에 자리를 내준다).
@export var b_in_frenzy: float = 0.5

@export_group("A 광폭")
@export var a: AuraStrokeSet
## 차례로 돌아가며 난다 (모용희: 왼쪽 위 → 왼쪽 아래 → 밑단 → 오른쪽 = 도는 느낌).
@export var a_slots: Array[AuraSlot] = []
## 물결 (0이면 a.rate로 고르게): 자리들을 이 간격(초)으로 연달아 내고 a_wave_rest초 쉰다.
@export var a_wave_gap: float = 0.0
@export var a_wave_rest: float = 0.6

@export_group("C 마지막 — 화면 가장자리")
## 체력이 이 몫 이하면 켠다.
@export var c_hp: float = 0.25
@export var c: AuraStrokeSet
@export var c_slots: Array[AuraSlot] = []
