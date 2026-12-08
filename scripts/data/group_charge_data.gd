class_name GroupChargeData
extends Resource
## 떼 함성 돌격 (EnemyData.group_charge, GroupCharge — 신라 왜병 고참, 적 다양화 3묶음 12-08): 영웅이 가까우면 고참이 외치고
## shout_time초 뒤 둘레 졸병 count명(고참 포함)이 한꺼번에 영웅 쪽으로 곧게 돌격한다 (돌진 띠 넷 — 띠 사이로 빠지고 돌격 뒤 쓸기).
## 졸병 피해·능력치는 그대로, 공격만 그 한 번 돌진으로 바꿔 끼운다 (AttackSwap). 보통부터 (개성 장치).

## 영웅이 이 거리(px) 안이면 외친다.
@export var trigger_px: float = 460.0
## 처음 외치기까지·다음 외치기까지(초).
@export var first: float = 6.0
@export var every: float = 14.0
## 외침 뒤 돌격 예고 시작까지(초) — 고참 외치는 몸짓 (shout 칸).
@export var shout_time: float = 0.7
## 같이 돌격할 수 (고참 포함)·고참 둘레 반지름(px)·같이 뛸 적 id.
@export var count: int = 4
@export var ally_radius: float = 300.0
@export var ally_ids: PackedStringArray = PackedStringArray(["silla_wae_soldier", "silla_wae_jumper", "silla_wae_veteran"])
## 켜면 모두 고참→영웅 방향으로 나란히 돌격 (띠 사이로 빠질 틈, 사용자 계획 '띠 사이로'). 끄면 각자 영웅 쪽 (V자로 모임).
@export var parallel: bool = true
## 켜면 전장 하나에 박자 하나 (같은 자료를 가진 여럿 가운데 먼저 영웅 곁에 온 이가 무리를 이끔 — 이끄는 이가 따로 없는 졸병 무리).
@export var shared: bool = false
## 바꿔 끼운 공격이 뛰기면 떨어질 자리를 영웅 둘레 이 반지름(px) 고리에 나눠 둠 (0 = 각자 영웅을 따라감).
@export var spread_px: float = 0.0
## 물결이 바뀐 뒤 첫 박자에 가까운 구역 표지(왜구 배)에서 새로 나와 같이 뛰는 수, 표지가 영웅에게서 이 거리(px) 안일 때만.
@export var entry_count: int = 0
@export var entry_range: float = 900.0
## 표지 밑 가운데에서 이만큼(px) 앞(아래)에서 나온다 (배 몸통 막는 원 밖).
@export var entry_ahead_px: float = 110.0
## 돌격 한 번 (돌진 띠). 피해는 졸병 공격 피해 그대로 쓴다.
@export var charge: EnemyAttackData
