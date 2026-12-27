class_name BladeTrailData
extends Resource
## 칼끝 먹 띠 수치 (BladeTrailFx, 12-16 사용자 고름 '나').
## 실시간 3D 영웅의 손뼈 + 칼끝 몫(뼈 좌표)을 매 프레임 화면으로 옮겨, 실제 휘두른 호를 따라 가늘어지는 붓 띠를 그린다.

## 영웅 id → {"bone": 손뼈 이름, "tip": 뼈 좌표 칼끝 (Vector3), "slots": {SkillCaster.Slot 이름: 쓴 뒤 띠를 그리는 초},
## "color": 띠 색 (없으면 color), "edge": 가장자리 색 (없으면 셰이더 기본 먹), "rim_ink": 그 바깥 가는 먹 테두리 세기 (0 = 없음), "blade_share"·"life": 폭 몫·점 수명 (없으면 아래 값)}. 순신 = 파도 색띠 먹 (12-16), 광개토 = 번개 노랑 속·주황 가장자리·가는 먹 테두리 (메인 12-16 "광개토는 칼끝이 아니야?" — 짙은 먹이라 안 보였다; 무력화 금빛 36~48° 밖).
## "parry_share": 반격 때 띠 폭 몫, 없으면 여느 띠 그대로 (12-26). "parry_gold": 그 색을 반격 칼자국 색(ParryFeelData.slash_color)으로 — 광개토만, 사임당은 제 남보라 먹 (영웅마다 붓 하나).
## "parry_sweep": 반격 띠가 도는 가장 큰 각(도), 그 안에서 꼬리부터 마른다 (0 = 안 자름).
## slots에 "BASIC"이 있으면 평타 휘두를 때(AutoAttack.melee_windup)도 그 초만큼 (사임당 붓끝 가는 먹 띠, 칼이 아니라 붓 — 12-16).
## 칼끝은 스킨 묶음 자세에서 그 뼈에 묶인 꼭짓점 중 가장 먼 것 (tools/shots/blade_tip_probe 방식, 순신 오른손 칼 1.3m).
@export var heroes: Dictionary = {}
## 적 id → heroes와 같은 칸 (bone·tip·color·edge·rim_ink·blade_share·life) + "lead"·"after": 예고 끝 몇 초 전부터 친 뒤 몇 초까지 그림
## (EnemyBladeTrail, 스위치 '대장 원소' 새로만, 12-20 와키 바람).
@export var enemies: Dictionary = {}
## 한 번 휘두르면 획은 하나 (12-22 메인): 제 그림(휘두름·맞닿음·원소 획)이 있는 공격에는 적 칼끝 띠를 그리지 않는다 — 그림 없는 평타에서만.
@export var enemies_only_plain: bool = true
## 점 하나가 남는 시간(초) — 띠 길이. 점 사이 최소 거리(px).
@export var life: float = 0.22
@export var min_step: float = 6.0
## 칼끝이 초당 이만큼(px/s) 넘게 튀면 (타와 타 사이 자세가 바뀔 때) 옛 띠를 잇지 않고 새로 시작한다 (가는 철사처럼 꺾인 선, 12-28). 틀 수가 아니라 속도라 30·60틀이 같게 끊는다. 0 = 안 끊음.
@export var max_speed: float = 8400.0
## 띠 폭 = 칼끝에서 손 쪽으로 칼 길이의 이 몫 (새 점일수록 넓고, 오래된 점은 칼끝 한 줄로 좁아진다).
@export var blade_share: float = 0.35
## 기본 색 (순신 쪽빛 '나': swing_color 계열 짙은 쪽빛), 빨강·금빛 없음.
@export var color: Color = Color(0.28, 0.42, 0.52, 0.95)
## 붓 가장자리 (ink_vfx): 갉기 세기, 가장자리 먹 물들임.
@export var roughness: float = 0.45
@export var edge_ink: float = 0.65
## 붓 띠 그림 (왼쪽 굵은 털 → 오른쪽 붓끝).
@export var tex: Texture2D
