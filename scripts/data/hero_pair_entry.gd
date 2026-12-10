class_name HeroPairEntry
extends Resource
## 같이 싸우기 짝 말 한 쌍: 손님(원정 온 영웅)과 주인(그 전장 주인, 부름에 나타난 영웅)의 세 줄.
## 줄 순서: 0 주인이 나타날 때 · 1 손님의 답 · 2 주인이 물러갈 때. 일부만 쓰려면 앞에서부터 채운다.

@export var guest_id: StringName = &""
@export var owner_id: StringName = &""
@export var lines: PackedStringArray = PackedStringArray()
