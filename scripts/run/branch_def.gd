class_name BranchDef
extends Resource
## 영웅 강화 패의 갈래 (사용자 12-08 카드 개편 '가'): 영웅마다 성격이 다른 둘 (예: 순신 물결 / 칼).
## 일반 패는 UpgradeDef.branch로 한 갈래에 속한다 (비면 공용: 발놀림·막기 등). 카드 위 띠에 갈래 이름·색.
## 같은 갈래 3장이면 갈래 변형 (뒤 조각) — 여기는 이름·색만.

@export var id: StringName = &""
## 짧은 이름 (예: 물결) — 카드 띠에 "물결 · 세게"처럼.
@export var title: String = ""
## 카드 띠 글 색 (빨강은 적 경고 전용이라 쓰지 않는다).
@export var color: Color = Color(0.8, 0.8, 0.8)
