class_name TitleDef
extends Resource
## 칭호 하나 (자료, data/titles/titles.tres). 조건 종류(kind)는 TitleRules가 읽는다. 능력치 없음 — 보이는 한 줄뿐.

@export var id: StringName = &""
@export var title: String = ""
## 귀한 정도 (클수록 귀함): 판 끝에 한 줄만 보일 때 이것이 큰 것을 고른다.
@export var rank: int = 1
## 조건 종류: first_carve, first_win, rose, at_once, falls, no_hit, first_place, beat_self, heroes, stages, hell_win, hero_hell.
@export var kind: StringName = &""
## 난이도 단계 (0 보통·1 어려움·2 지옥). no_hit는 정확히 이 단계, 그 밖은 이 단계 이상에서만 닿는다 (닫힌 단계는 권하지 않는다).
@export var level: int = 0
## 수 (falls: 진 판 수, beat_self: 앞당긴 초, heroes: 영웅 수, stages: 전장 수).
@export var amount: int = 0
## hero_hell: 이 영웅.
@export var hero: StringName = &""
