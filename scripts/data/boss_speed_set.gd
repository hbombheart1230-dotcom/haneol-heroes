class_name BossSpeedSet
extends Resource
## 대장 빠르기 묶음 (BossSpeed): 단계 목록과 광폭 전 기본(pick)·광폭 뒤 기본(pick_after, 12-22). 시험판은 스위치 차례의 levels[차례].

@export var levels: Array[BossSpeedData] = []
@export var pick: BossSpeedData
## 스위치 '광폭 전 빠르기' (12-22 '대장 빠르기'에서 이름·id 바꿈 — 옛 저장 값이 넘어오지 않게 새 id).
@export var toggle_id: StringName = &"boss_speed_pre"
## 광폭 뒤 기본 (없으면 광폭 전과 같음) · 스위치 '광폭 뒤 빠르기'.
@export var pick_after: BossSpeedData
@export var toggle_after: StringName = &"boss_speed_post"
