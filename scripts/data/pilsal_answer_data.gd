class_name PilsalAnswerData
extends Resource
## 우두머리마다 제 필살 답 (12-17 사용자 결정: 화면에 보이는 것을 하면 필살이 접히고 그로기, 못 하면 '무조건 맞는다').
## BossFrameData.pilsal_answer에 건다. 필살이 걸리면 (BossBigBeat._arm) 우두머리가 time초 기를 모으는 동안 답 물체를 세우고,
## 다 깨면 필살 접힘 + 그로기, 시간이 지나면 남은 물체가 걷히고 마지막 칼은 피할 수 없다 (BossPilsalAnswer).

enum Kind { NONE, SEALS, FAR, REFLECT, HOOK }
## BREAK 우두머리에게 먹히는 답 → 금빛 '기세를 꺾었다' + 그로기 · BLOCK 영웅만 살리는 답 (숨기) → 먹빛 '막아냈다', 필살 접힘, 그로기 없음 (12-17 '나').
enum Reward { BREAK, BLOCK }

## SEALS 몸 둘레 약점 도장 (모용희 얼음 燕) · FAR 멀리 있는 것 (시마즈 북 신호수)
## · HOOK 갈고리 걸기 (구루시마, PilsalHookAnswer): 영웅 곁 소용돌이를 사이에 두고 서면 던진 갈고리가 물살에 걸린다
## · REFLECT 되받아치기 (오시와케 신호 불화살, 12-17): 기 모으는 동안 큰 탄을 영웅에게 쏘고, 내달아 몸으로 받아 (ArrowDeflect) 우두머리를 맞히면 답.
@export var kind: Kind = Kind.NONE
## 세울 답 물체 (서 있기만 하는 적 자료). REFLECT는 비워도 된다.
@export var target: EnemyData
## REFLECT: 쏘는 탄 (EnemyAttackData의 탄 칸: projectile_speed·range·radius·damage·shot_look). count발까지, 첫 발 shot_first초, 그 뒤 shot_every초마다.
@export var shot: EnemyAttackData
@export var shot_first: float = 0.7
@export var shot_every: float = 1.7
## 탄 그림 크기 배 (느리고 크게 — 읽히게).
@export var shot_scale: float = 2.2
## HOOK: 창 열고 hook_at초에 갈고리를 던진다 · 소용돌이 반지름(px) · 영웅에게서 가로로 떨어진 거리(px). count = 소용돌이 수.
@export var hook_at: float = 3.4
@export var whirl_radius: float = 95.0
@export var whirl_px: float = 190.0
@export var count: int = 3
## SEALS: 몸 그림 반지름 × ring_mult + ring_px 둘레. FAR: 전장 가운데 둘레 far_px (첫째는 우두머리 반대쪽, BossFlagFar.points).
@export var ring_mult: float = 1.15
@export var ring_px: float = 46.0
@export var far_px: float = 330.0
## 답 창 (초) — 우두머리가 기를 모으며 서 있는 동안.
@export var time: float = 4.0
## 처음 hint_times번 크게 붓 글 (판마다).
@export var hint: String = ""
@export var hint_times: int = 2
@export var reward: Reward = Reward.BREAK
