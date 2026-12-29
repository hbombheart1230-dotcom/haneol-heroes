class_name BossHitData
extends Resource
## 대장 기술이 맞는 순간 한 벌 (30, BossHitFx): 멈춘 그림 없이 그물 + 셰이더로. 낙뢰의 겹 구조를 다른 재질로 옮긴 것 —
## 바닥이 잠깐 어두워지고, 재질 줄기가 포물선으로 솟아 떨어지며 짧아지고, 조각이 튄다. 둥글게 치는 소리·바람은 물결.
## EnemyFxSet.hits에 기술 이름이나 바꿀 그림을 열쇠로 건다. 판정·피해·때는 건드리지 않는다 (판정 반지름을 읽기만).

@export var palette: FlowPaletteData
## 사는 초 (3.5 아래, GwStormLayer.WRAP).
@export var life: float = 0.75
## 켜면 같은 기술에 떨어지는 추(SlamWeight)의 바닥 얼룩·튐을 이것이 대신한다 (흔들림은 그대로).
@export var own_floor: bool = false
## 겹마다 한꺼번에 살아 있는 자리 수. 달리는 발굽처럼 잇달아 많이 디디는 것만 늘린다.
@export var slots: int = 16
## 0보다 크면 이 층에 올린다 (FxLayer는 5): 맞는 그림이 제 조각을 덮을 때만. 0 = 첫 적 아래.
@export var z: int = 0
## 켜면 띠 표시에서 물 면 하나가 띠를 가로질러 밀고 간다 (TideBandFx). 다른 겹은 그리지 않는다.
@export var surge: bool = false
## 물이 맞는 틀에 이미 들어와 있는 만큼(초, TideBandFx 시계). 크면 처음부터 굵다.
@export var surge_from: float = 0.03
## 세우는 기술(깃발·방패, EnemyAttackData.spawn_toward_px)이 터지는 자리. 세운 것이 맞는 원 밖에 서면 (모용희 방패 성벽: 반지름 70, 90 비껴 섬)
## 꼭 "맞는 원"으로 — 아니면 그림 없는 곳에서 맞는다. 세우지 않는 기술은 늘 맞는 원.
@export_enum("꽂힌 점", "맞는 원") var at: int = 0
@export_group("봉우리와 식음 (30)")
## 맞는 틀에 가운데가 한 번 가장 밝고 크다 (반지름의 몫, 0 = 없음). 대장 1 안팎, 거인 1.3~1.5 (몸 밖으로), 중장 0.7, 졸병은 0.
@export var peak: float = 0.0
## 밝은 심이 차지하는 몫. 큰 몸이 가운데를 가리는 거인만 크게.
@export_range(0.1, 0.7) var fill: float = 0.35
## 봉우리가 떠 있는 초. 영웅의 흰 번쩍(약 0.1초)에 가리는 작은 판정만 조금 길게.
@export_range(0.1, 0.3) var peak_time: float = 0.14
## 봉우리 뒤 조각·막이 어두워지는 몫 — 밝은 것은 가운데 심 하나만 남게.
@export_range(0.0, 0.8) var cool: float = 0.35
@export_group("솟는 줄기 (물·진흙·눈·흙)")
@export var jets: bool = true
## 솟는 높이 (판정 반지름의 몫), 나는 초, 줄기가 끄는 초, 굵기 (반지름의 몫).
@export var rise: float = 0.8
@export var fly: float = 0.42
@export var trail: float = 0.14
@export var thick: float = 0.1
## 솟기 시작하는 자리 (반지름의 몫): 제 몸이 떨어진 자리는 몸 밖에서.
@export var from: float = 0.1
## 떨어지는 자리의 배율 (1 = 판정 끝). 제 큰 몸이 자리를 가리는 착지만 조금 넘긴다.
@export var reach: float = 1.0
## 떨어지는 자리의 세로 비율. 1 = 판정과 같은 온전한 원 — 누르면 원 위아래에 선 사람이 그림 없는 곳에서 맞는다 (12-25).
@export var squash: float = 1.0
## 끈적함 0~1: 줄기가 끊기지 않고 방울 끝이 굵다 (침·꿀). 0 = 부서지는 가루.
@export_range(0.0, 1.0) var sticky: float = 0.0
@export_group("밀려 솟는 막 (진흙·물·눈처럼 이어진 것만)")
## 둘러 솟는 왕관 하나. 높이·때·시작 자리·눕힘은 줄기와 같은 값. 단단한 바닥(널·흙·얼음)은 끄고 조각으로.
@export var crown: bool = false
## 막의 밑이 밀려 나가는 자리 (반지름 × reach의 몫).
@export var crown_to: float = 0.72
## 끝이 갈라지는 수, 부서짐 (0 = 매끈한 물, 1 = 푸석한 가루).
@export var fingers: float = 9.0
@export_range(0.0, 1.0) var crumble: float = 0.0
@export_group("바닥 그늘")
@export var shade: bool = true
@export var shade_life: float = 0.45
## 켜면 그늘 대신 바닥이 잠깐 밝아진다 (불·조명 화살).
@export var shade_lit: bool = false
## 0보다 크면 짧게 갈라지는 가는 금 (반지름의 몫). life 안에 끝부터 아문다.
@export var crack: float = 0.0
@export var crack_life: float = 0.5
## 금이 이만큼(초) 먼저 벌어져 있다: 0.04면 맞는 틀에 이미 다 갈라져 보인다 (0 = 맞은 뒤부터 벌어짐).
@export var crack_early: float = 0.0
## 먹 금의 색 (비면 색 벌에서). 풀·이끼 바닥은 어두운 땅빛으로 — 초록 금에 잎이 튀면 덩굴처럼 보였다 (36).
@export var crack_color: Color = Color(0, 0, 0, 0)
## 켜면 굵은 금의 틈이 달아올랐다 끝부터 식는다 (낙뢰의 큰 금, 별·불). 끄면 먹 금만.
@export var crack_hot: bool = false
@export_group("튀는 조각 (돌·널·얼음)")
## 켜면 조각 아홉이 맞은 자리 둘레에서 솟는다 (한가운데 뭉치지 않게 chip_from부터).
@export var chips: bool = false
## 크기·솟는 높이·솟는 자리 (반지름의 몫), 길쭉함 (1 = 돌, 3 = 널).
@export var chip_size: float = 0.17
@export var chip_long: float = 1.0
@export var chip_rise: float = 0.55
@export var chip_from: float = 0.28
@export var chip_fly: float = 0.42
## 조각이 떨어지는 자리 배율 (1 = 가운데가 판정 끝까지): 긴 잎은 줄여 끝이 맞는 원을 넘지 않게.
@export var chip_reach: float = 1.0
## 0 = 모난 돌·널 (구르고 튄다), 1 = 젖은 진흙 (둥글고, 날 때 꼬리가 늘어지고, 떨어지면 납작하게 붙어 잠깐 남는다).
@export_range(0.0, 1.0) var chip_soft: float = 0.0
## 켜면 뾰족한 파편: 앞이 날카롭고 테가 얇다. 날아가는 쪽을 보고 늘어나며 옅어진다 (정예·중장 창끝 터짐 33).
@export var chip_shard: bool = false
## 조각의 테 색. 비면(투명) 색 벌의 먹.
@export var chip_edge: Color = Color(0, 0, 0, 0)
## 조각이 남는 시간 (초).
@export var chip_life: float = 1.0
@export var chip_dark: Color = Color(0.5, 0.33, 0.17)
@export var chip_light: Color = Color(1.0, 0.78, 0.42)
@export_group("밀려나는 먼지·연기")
## 부드러운 먼지 뭉치 수 (0 = 없음): from에서 reach까지 낮게 밀려나며 옅어진다. 크기는 반지름의 몫.
@export var dust: int = 0
@export var dust_size: float = 0.5
@export var dust_time: float = 0.6
@export var dust_rise: float = 0.16
@export var dust_alpha: float = 0.8
## 먼지 덩이 전체의 바깥을 두르는 짙은 먹 테 (0 = 예전의 옅은 그늘, 1 = 짙고 또렷이): 누런 바닥에서도 흙이 읽히게.
@export_range(0.0, 1.0) var dust_rim: float = 0.0
@export_group("길을 따라 잇달아 (돌진)")
## 있으면 달린 길 전체를 맞는 틀부터 붓 한 획으로 긋는다 (띠 폭, 37 갈로한 말 돌진: 발굽 흙은 몸을 따라 늦게 온다).
@export var road: ElementStrokeData
## 돌진·띠에 걸면: 이 간격(px)마다 디디며 run_time초에 끝까지 간다. 넓은 띠는 줄을 나눠 채운다 (줄마다 반 걸음 어긋남).
## step_r = 한 번의 반지름 (px, 줄 폭 안으로 줄임).
@export var step_px: float = 74.0
@export var run_time: float = 0.26
@export var step_r: float = 58.0
@export_group("바닥 전체가 맞음 (원 안이 다 맞는 것)")
## 켜면 가운데에서 맞는 넓이 끝까지 굵은 금 일곱 줄이 뻗는다 (면으로 채우지 않고 테두리도 없음). 사이로 솟는 먼지는 jets. 그늘(shade)은 끈다.
@export var press: bool = false
@export var press_run: float = 0.17
## 가운데에서의 금 굵기의 반 (반지름의 몫), 진하기.
@export var press_wide: float = 0.07
@export var press_cracks: float = 0.9
## 금 길이의 배율: 끝으로 갈수록 가늘어 눈에는 짧게 읽힌다 — 판정 끝까지 또렷이 닿아야 하면 조금 넘긴다.
@export var press_reach: float = 1.0
## 무른 골 0~1 (모래·진흙: 넓고 풀어진 가장자리), 떠서 흩어지는 흰 가루 0~1 (눈).
@export_range(0.0, 1.0) var press_soft: float = 0.0
@export_range(0.0, 1.0) var press_fleck: float = 0.0
@export_group("떨어져 꽂히는 것 (살·창·철환의 비)")
## 없음 / 살 (깃이 있고 박힘) / 창 (굵은 자루, 박힘) / 줄기 (철환·먹비: 박히지 않고 땅에서 끝남). 겹 하나, 일곱이 차례로 꽂힌다.
@export_enum("없음", "살", "창", "줄기") var shots: int = 0
## 길이, 굵기의 반 (반지름의 몫), 기움 (0 = 곧게), 첫 발과 끝 발의 틈(초), 박혀 있는 초.
@export var shot_tall: float = 0.95
@export var shot_wide: float = 0.085
@export var shot_lean: float = 0.35
@export var shot_scatter: float = 0.12
@export var shot_life: float = 0.95
## 0보다 크면 맞기 0.12초 전부터 가운데(줄은 영웅 곁)부터 떨어져 맞는 틀에 꽂혀 있다 (BossHitExtra.LEAD, 36). 0 = 맞는 순간부터.
@export_range(0.0, 1.0) var shot_lead: float = 0.0
@export var shot_dark: Color = Color(0.3, 0.2, 0.12)
@export var shot_light: Color = Color(0.95, 0.85, 0.65)
@export_group("내려찍은 쪽으로 갈라지는 땅 (33)")
## 친 적 → 맞은 자리 방향으로 맞는 원을 가로지르는 금과 돌 (AxeSplitFx). 없으면 없음.
@export var split: AxeSplitData
@export_group("퍼지는 물결 (판정이 고리일 때만)")
@export var waves: int = 0
@export var wave_gap: float = 0.09
@export var wave_time: float = 0.34
## 물결 굵기 (반지름의 몫).
@export var wave_thick: float = 0.05
## 켜면 도넛 판정(ring_inner)의 안쪽 끝에서 시작한다.
@export var wave_from_inner: bool = true
