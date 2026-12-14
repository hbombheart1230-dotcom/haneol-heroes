class_name RuleTwist
extends Resource
## 패가 갈래 규칙을 키운다 (사용자 12-14 '추천'): 그 갈래 일반 패(card)를 한 장이라도 가졌고 규칙이 켜져 있으면
## 규칙 값 하나(mod.property, BranchRule의 @export)를 바꾼다 — 첫 장에 한 번 (같은 패 2·3장째는 패 수치만).
## 패 화면에 "잠기면 <규칙>: <line>" / 켜진 뒤 "<규칙>: <line>" 한 줄 (UpgradeCardHints.rule_line).

@export var card: StringName = &""
## target은 안 씀 (규칙 자신). property·op·value만.
@export var mod: StatMod
@export var line: String = ""
