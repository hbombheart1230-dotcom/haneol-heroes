class_name BossFrameCallsData
extends Resource
## 보스 틀 우두머리가 부르는 무리 (BossFrameCalls, 12-11 무력화 중심 '가' — 사용자 "북적이는 싸움"). 모두 데이터.
##   그로기: 외침 + 근접 잡몹 groggy_melee_count가 한꺼번에 몰려와 몸으로 막고 괴롭힘 (피해 harass_damage_mult배, 묶기·끌기 없음)
##     + 철포 groggy_gunners 한 줄 (한 번 쏨: 장전이 끝나지 않는 사본).
##   체력 entrance_hp: 그 전장 중간 우두머리 하나(광폭이 부르는 것과 다른 것) + 근접 entrance_melee_count + 철포 entrance_gunners 한 줄,
##     우두머리는 fall_back_px 물러나 그 뒤에 섰다가 fall_back_time초 뒤 따라붙는 내닫기로 다시 뛰어든다.
## 근접 잡몹은 살아 있는 적(우두머리 포함, 대형 구성원 빼고)이 melee_cap 아래일 때만 그만큼 나온다. 대형(철포 줄)은 상한 밖.

## 이 대장의 약점을 메우는 호위 (BossEscort, 12-25). 광폭이 부르는 정예나 중장 가운데 하나.
@export var escort: BossEscortData

@export_group("그로기")
@export var groggy_melee: EnemyData
@export var groggy_melee_count: int = 10
@export var groggy_gunners: FormationData
## 그로기 철포 줄이 이 수만큼 살아 있으면 다음 그로기엔 더 안 부름 (기세 그로기로 쌓이지 않게, 검토 12-11).
@export var groggy_gunner_lines_max: int = 1
## 그로기 철포 줄은 한 번 쏜 뒤 이 초에 흩어져 사라진다 (대형은 쏜 순간 끝나 상한에서 빠짐).
@export var groggy_gunner_leave: float = 0.8
## 외침 글 (한지빛, 붉은빛 아님).
@export var shout_label: String = "막아라!"

@export_group("체력 문턱 등장")
@export var entrance_hp: float = 0.7
@export var entrance_melee: EnemyData
@export var entrance_melee_count: int = 12
@export var entrance_gunners: FormationData
## 중장 차례 번호는 둘 다 정예(무대 elite)를 뺀 무리 BossFrenzyRoar.mid_pool에서 0부터 센다 — 물결 elite_group의 자리가 아니다 (12-24).
## 그 전장 중간 우두머리 몇째를 부를지 (광폭 외침은 0째부터 — 다르면 이 차례, 하나뿐이면 그것).
@export var entrance_mid_slot: int = 1
## 켜면 체력 문턱에 중장 대신 그 전장의 정예(무대 elite)가 온다 (이만주 기병·갈다합 용사·모용희 기병·오이당 버마재비 — 처음부터 그렇게 적었는데 정예를 뺀 무리에서 골라 다른 중장이 오던 것, 12-24).
@export var entrance_elite: bool = false
## 광폭·단계 넘김이 부르는 중간 우두머리를 이 차례부터 (BossFrenzyRoar.queue_mids, 0 = 0째부터 — 예전). 와키자카: 등장 = 북잡이, 광폭 = 호위 조총 명수 (12-25).
@export var frenzy_mid_slot: int = 0
@export var fall_back_px: float = 270.0
@export var fall_back_time: float = 4.0
## 물러나는 빠르기 = 이동 속도 × 이 배율.
@export var fall_back_speed_mult: float = 1.6

@export_group("근접 잡몹")
@export var harass_damage_mult: float = 0.5
@export var melee_cap: int = 24
## 근접 무리에 섞는 적 (비면 없음): melee_mix_every째마다 하나 (와키자카 waegun_heavy — 슈퍼아머 무사가 몸으로 연타 길을 막음, 표 2).
@export var melee_mix: EnemyData
@export var melee_mix_every: int = 0
## 우두머리 뒤(영웅 반대쪽) 부채꼴 반각(도)·거리(px)·하나씩 나오는 틈(초).
@export var rush_spread_deg: float = 150.0
@export var rush_dist: Vector2 = Vector2(150.0, 280.0)
@export var rush_gap: float = 0.04
## 거리 줄 수 (rush_dist 안에서 앞뒤로 나눔).
@export var rush_rows: int = 3

@export_group("물결 간격")
## 무리 물결(그로기·체력 문턱 등장)은 공용 부르기 줄에서 앞 묶음(대형·광폭 부르기)과 적어도 이 초 띄고, 선 뒤 이 초 줄을 쉰다.
@export var wave_gap: float = 3.0
