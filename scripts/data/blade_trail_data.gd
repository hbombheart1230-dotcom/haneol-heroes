class_name BladeTrailData
extends Resource
## 칼끝 먹 띠 수치 (BladeTrailFx, 12-16 사용자 고름 '나').
## 실시간 3D 영웅의 손뼈 + 칼끝 몫(뼈 좌표)을 매 프레임 화면으로 옮겨, 실제 휘두른 호를 따라 가늘어지는 붓 띠를 그린다.

## 영웅 id → {"bone": 손뼈 이름, "tip": 뼈 좌표 칼끝 (Vector3), "slots": {SkillCaster.Slot 이름: 쓴 뒤 띠를 그리는 초},
## "color": 띠 색 (없으면 color), "edge": 가장자리 먹 색 (없으면 셰이더 기본 먹), "blade_share"·"life": 폭 몫·점 수명 (없으면 아래 값; 광개토 긴 창은 좁고 짧게 — 굵은 막대로 읽혔다, Codex 12-16)}. 순신 쪽빛 먹, 광개토 짙은 먹 (파랑·보라 없음 — 연출 세션 12-16 색 바꿈).
## 칼끝은 스킨 묶음 자세에서 그 뼈에 묶인 꼭짓점 중 가장 먼 것 (tools/shots/blade_tip_probe 방식, 순신 오른손 칼 1.3m).
@export var heroes: Dictionary = {}
## 점 하나가 남는 시간(초) — 띠 길이. 점 사이 최소 거리(px).
@export var life: float = 0.22
@export var min_step: float = 6.0
## 띠 폭 = 칼끝에서 손 쪽으로 칼 길이의 이 몫 (새 점일수록 넓고, 오래된 점은 칼끝 한 줄로 좁아진다).
@export var blade_share: float = 0.35
## 기본 색 (순신 쪽빛 '나': swing_color 계열 짙은 쪽빛), 빨강·금빛 없음.
@export var color: Color = Color(0.28, 0.42, 0.52, 0.95)
## 붓 가장자리 (ink_vfx): 갉기 세기, 가장자리 먹 물들임.
@export var roughness: float = 0.45
@export var edge_ink: float = 0.65
## 붓 띠 그림 (왼쪽 굵은 털 → 오른쪽 붓끝).
@export var tex: Texture2D
