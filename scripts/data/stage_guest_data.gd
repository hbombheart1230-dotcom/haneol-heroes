class_name StageGuestData
extends Resource
## 전장 하나의 떠도는 적장 표 (WaveSetData.guests, StageGuests): 난이도가 오를수록 다른 영웅 줄의 손님이 더해진다.
## 보통 = 손님 없음, 어려움 = 손님 정예 1종 (드물게), 지옥 = + 손님 중간 1 (중간 셋 한 자리). 한 판 손님은 max_guests종까지.
## 표는 build 노트 promotion_table_12-08.md 둘째 표 (메인 승인 12-08).

@export var rows: Array[StageGuestRow] = []
@export var max_guests: int = 2
