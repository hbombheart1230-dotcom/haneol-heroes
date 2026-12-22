class_name CommanderBrainData
extends Resource
## 적장 머리 (메인 12-10, 19.2): 정예·중간 우두머리가 영웅을 읽는 수. 값은 data/combat/commander_brain.tres.
## 보통부터: 꼴에 맞는 읽기 성질(끝 자리 내려치기·기 모으기 노리기·뒤잡기/길막기·앞질러 쏘기) + 큰 기술 뒤 빈 칸 노리기.
## 공정함 상한: 적의 읽기도 사람 한계 안 (tests/sim_human.gd와 같은 수: 반응 0.25~0.45초, 겨눔 ±20°, 예고 많으면 놓침).
## 쓰는 곳: CommanderBrain·GrowthCounters·SmartMoves. 우두머리는 아직 아님 (우두머리 세션과 맞춘 뒤).

@export_group("켜기 (측정 짝을 같은 SHA로 돌리려고 나눔)")
@export var reads_on: bool = true  ## 보통부터 꼴에 맞는 읽기 성질 + 큰 기술 뒤 노리기

@export_group("꼴별 읽기 성질 (EnemyTraits.active가 자료 성질 뒤에 붙인다, 같은 종류가 이미 있으면 건너뜀)")
## 쏘는 적장 (주 공격 SHOOT).
@export var shooter_traits: Array[EnemyTraitData] = []
## 달려드는 적장 (공격 목록에 CHARGE·THRUST·PULL).
@export var charger_traits: Array[EnemyTraitData] = []
## 그 밖 근접 적장.
@export var melee_traits: Array[EnemyTraitData] = []
## 움직임을 바꾸는 성질(뒤잡기·길막기)은 쫓는 꼴(EnemyBehaviourData.Style.CHASE)에만 (뛰기·매복 꼴은 제 움직임대로).
@export var steer_chase_only: bool = true

@export_group("큰 기술 뒤 노리기 (HeroCues big)")
## 영웅이 큰 기술(counter_tags "big")을 쓴 뒤 이 초 안이면 다음 공격 대기를 big_wait초로 줄인다 (기술 한 번에 한 번).
@export var big_fresh: float = 1.5
@export var big_wait: float = 0.2

@export_group("공정함 상한 (tests/sim_human.gd SimHuman과 같은 수)")
@export var react_min: float = 0.25
@export var react_max: float = 0.45
## 앞질러 쏘기 겨눔 오차 (±도).
@export var aim_err_deg: float = 20.0
## 보이는 예고가 하나 늘 때마다 읽기를 놓칠 몫, 상한.
@export var load_miss: float = 0.08
@export var load_miss_cap: float = 0.8
