class_name StageHazardData
extends Resource
## 무대 장치 하나의 공통 수치 (연구: docs/research/stage_identity.md). 장치는 중립이다: 적과 영웅을 다 치되 적에게 훨씬 세게
## (하데스 함정은 적에게 20배). 종류마다 이 Resource를 이어받아 make()로 장치 노드를 만든다.
## StageTheme.hazards에 넣는다 (비면 장치 없음 = 예전 그대로).

## 판 시작 뒤 첫 예고까지(초), 예고와 예고 사이(초). 박자는 물결 싸움·우두머리전에만 흐른다
## (숨 고르기·강화 고르기·우두머리 등장 중엔 멈춤, 이미 시작한 예고는 끝까지 간다).
@export var first_delay: float = 6.0
@export var period: float = 12.0
## 우두머리전에서 간격 배율 (1.6 = 12초 → 19.2초). 0이면 우두머리전에는 쉰다.
@export var boss_period_mult: float = 1.6
## 예고 길이(초): 이만큼 앞서 바닥에 모양을 보이고 소리로 알린다.
@export var warn_time: float = 1.2
## 한 번 맞을 때 피해: 적 / 영웅 (영웅은 대시·피격 무적이면 안 맞는다).
@export var enemy_damage: int = 60
@export var hero_damage: int = 10
## 난이도 단계(0 보통·1 어려움·2 지옥)마다 박자 간격 배율 (0.7 = 12초 → 8.4초): 첫 예고까지와 예고 시작 → 다음 예고 시작이
## 짧아진다. 예고 길이(warn_time)·피해는 그대로라 읽기는 안 어려워지고, 장치는 중립이라 빨라진 만큼 적도 더 맞는다
## (난이도 원칙: 수치를 올리지 않는다). 표 끝을 넘으면 마지막 값. 우두머리전 배율(boss_period_mult)과 곱해진다.
## 값은 장치 .tres마다 적는다 (박자가 있는 장치: 한산 포격선·만주 들불 [1, 1, 0.7]). 비면 모든 단계 1.
@export var period_mult_by_level: PackedFloat32Array = PackedFloat32Array()
## 발동 뒤 다음 예고까지 최소 쉼(초): 배율이 아주 작아도 떨어진 다음 프레임에 새 예고가 뜨지 않게 (장치 난사 막기).
## 예고 시작 → 다음 예고 시작 = max(period × 배율, warn_time + min_rest).
@export var min_rest: float = 1.0


## 난이도 단계의 박자 간격 배율 (비면 1, 아주 작은 값은 0.05로 막는다).
func period_mult_at(level: int) -> float:
	if period_mult_by_level.is_empty():
		return 1.0
	return maxf(period_mult_by_level[clampi(level, 0, period_mult_by_level.size() - 1)], 0.05)


## 장치 노드 (종류마다 덮어쓴다). null이면 만들지 않는다.
func make() -> Node2D:
	return null


## 바닥에 놓이는 자리 (월드 x, y, 꼭 걸을 곳 안이어야 하는 반지름) — 걸을 곳 시험(tests/test_hazard_places.gd)이 읽는다.
## 반지름 0이면 가운데만. 자리가 없는 장치는 빈 값.
func places() -> PackedVector3Array:
	return PackedVector3Array()
