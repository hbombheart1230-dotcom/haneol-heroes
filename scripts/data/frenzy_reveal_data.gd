class_name FrenzyRevealData
extends Resource
## 광폭 변신 박자 (Live3DHeroData.frenzy_reveal, FrenzyReveal — 12-21 사용자 '불타는 배가 올라탄 거야? … 계기가 있어야지, 모용희처럼 광폭하면 변하든가'):
## 평소엔 등 배 조각(attachments)·잉걸 금(ember_cracks) 없이 시작하고, 광폭이 켜지는 순간 한 박자로 변한다 (몸 크기는 그대로).
##   등 뒤 화약 폭발 먹 번짐 (blast_at) → 불타는 배 조각이 등에 박힘 (wreck_at) → 잉걸 금이 몸을 따라 번짐 (crack_at) → 광폭 불길 기운 (aura_at).
## 시각은 광폭이 켜진 뒤 게임 시간 (초). 겉모습만 — 판정·공격은 그대로.

@export_group("화약 폭발 먹 번짐 (몸 뒤)")
@export var blast_at: float = 0.4
## 획 한 벌 (자리마다 하나씩 한 번에)과 화면 자리 (기준 330x587 px, 몸을 따라 좌우로).
@export var blast: AuraStrokeSet
@export var blast_slots: Array[AuraSlot] = []

@export_group("배 조각 박힘")
@export var wreck_at: float = 0.55
## 박히는 시간과 넘침 (크기 0 → over → 1: 꽂히며 한 번 튕김).
@export var wreck_pop: float = 0.18
@export var wreck_over: float = 1.18

@export_group("잉걸 금 번짐")
@export var crack_at: float = 0.75
## 금 전체가 차례로 번지는 시간과, 금 하나가 그어지는 몫 (0~1, 클수록 여러 금이 겹쳐 그어짐).
@export var crack_time: float = 0.9
@export_range(0.05, 1.0) var crack_draw: float = 0.3

@export_group("광폭 불길 기운")
@export var aura_at: float = 1.5
