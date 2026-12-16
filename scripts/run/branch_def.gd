class_name BranchDef
extends Resource
## 영웅 강화 패의 갈래 (사용자 12-08 카드 개편 '가'): 영웅마다 성격이 다른 둘 (예: 순신 물결 / 칼).
## 일반 패는 UpgradeDef.branch로 한 갈래에 속한다 (비면 공용: 발놀림·막기 등). 카드 위 띠에 갈래 이름·색.

@export var id: StringName = &""
## 짧은 이름 (예: 물결) — 카드 띠에 "물결 · 세게"처럼.
@export var title: String = ""
## 카드 띠 글 색 (빨강은 적 경고 전용이라 쓰지 않는다).
@export var color: Color = Color(0.8, 0.8, 0.8)
## 패 테두리 색 (BranchShowData.on일 때 — 갈래마다 다르게, 빨강·금은 쓰지 않는다). 알파 0이면 color.
@export var frame: Color = Color(0, 0, 0, 0)
## 갈래 변형 (조각 3·4): 이 갈래 일반 패를 reward_at장 모으면 다음 고르기에 반드시 뜨는 큰 패 (BranchReward). 비면 없음.
## 그 패의 branch도 이 갈래 id로 둔다 (띠에 갈래 이름).
@export var reward: UpgradeDef
@export var reward_at: int = 3
## 갈래 고유 규칙 (사용자 12-14 '다', BranchRules): 이 갈래로 잠기면 켜지는 '싸우는 법' 하나 (effect = BranchRule, 예: 물살·칼자국).
## title·description은 잠김 띠 아랫줄에 쓴다. 비면 없음.
@export var rule: SynergyDef
