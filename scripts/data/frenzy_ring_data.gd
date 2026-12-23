class_name FrenzyRingData
extends Resource
## 광폭 외침 먹 고리 (FrenzyRing, 사용자 12-17 "대장들 광폭화 할때 먹 고리 생기는거에 닿으면 데미지 먹게"):
## 외침 동안 every초마다 우두머리 둘레에 먹 고리가 퍼지고, 퍼지는 고리 띠에 닿은 영웅이 작게 다친다 (고리 하나에 한 번, grace초 틈).
## 빨강은 예고 전용이라 쓰지 않는다 — 짙은 먹 고리, 닿으면 작은 먹 튐.

## 끄면 그림만 (예전처럼), 피해 없음.
@export var enabled: bool = true
## 고리 사이 (판 시간 초)·고리 하나 보이는 시간.
@export var every: float = 0.6
@export var life: float = 0.9
## 그림만의 수명(초): 피해가 끝나는 때(life × hit_until)에 그림도 사라진다 — 그려도 안 맞는 시간이 없고, every보다 짧아 고리끼리
## 겹치지 않는다 (12-22 메인). 0 = life 그대로.
@export var art_life: float = 0.0
## 고리 바깥 반지름 = 몸 반지름 × 크기 × scale, 적어도 min_radius px (사용자 12-23 "작은 대장들 고리 범위도 넓히고"). 처음 grow초에 grow_from 몫에서 다 퍼진다 (FxLayer 고리와 같게).
@export var scale: float = 2.6
@export var min_radius: float = 300.0
## 반지름 상한 (사용자 12-23 "초대형은 줄이고 보통은 키우고 중간쯤에서 만나": 거인 셋 650~730px이던 것). 0 = 없음.
@export var max_radius: float = 420.0
@export var grow: float = 0.12
@export var grow_from: float = 0.35
## 다치는 자리 (바깥 반지름 몫, 안쪽~바깥쪽). 0 = 안쪽 전부 (사용자 12-23 "안에 있어도 들어가야 하는데").
@export var band_in: float = 0.0
@export var band_out: float = 1.0
## 고리가 이 몫의 삶까지만 다치게 한다 (옅어진 고리는 안 다침).
@export var hit_until: float = 0.6
## 외침이 시작되고 이만큼은 그림만 (초): 바로 곁에 있어도 보고 나갈 틈. 그 뒤 퍼지는 고리부터 다친다.
@export var first_hit: float = 0.6
## 큰 고리는 나갈 길이 머니 그만큼 늦게: min_radius를 넘는 1px마다 더할 초 (거인 셋 420px은 0.84초).
@export var first_hit_per_px: float = 0.002
## 영웅 피해 (최대 체력 100 기준 점수)·다시 다칠 틈.
@export var hero_damage: int = 5
@export var grace: float = 0.6
@export var color: Color = Color(0.04, 0.04, 0.07, 0.85)
## 원소 대장 고리 (BossElementSet.frenzy_ring): 가는 먹 테 위에 원소색 붓 고리를 두 번 겹쳐 굵게. 테가 색 고리보다 이만큼 크다.
@export var rim_scale: float = 1.025
## 안쪽이 위험하다는 옅은 원소색 번짐의 진하기 (예고의 붉은 채움과 다르게, 고리와 함께 옅어진다). 0 = 없음.
@export var inner_alpha: float = 0.3
## 먹 고리 밖 옅은 테 (한지빛): 색·크기 (먹 고리 반지름 몫). 알파 0 = 없음 — 기본 없음 (Codex 12-17 2회 '회색 번짐', 먹 고리만으로 바닥에서 읽힘).
@export var edge_color: Color = Color(0.95, 0.92, 0.84, 0.0)
@export var edge_scale: float = 1.16
## 닿을 때 먹 튐 (크기 px, 보이는 초, 먹색).
@export var splash_size: float = 110.0
@export var splash_time: float = 0.45
@export var splash_color: Color = Color(0.02, 0.02, 0.04, 0.85)


## 반지름 r인 고리의 첫 피해까지 (초).
func first_hit_for(r: float) -> float:
	return first_hit + maxf(r - min_radius, 0.0) * first_hit_per_px


func art_time() -> float:
	return art_life if art_life > 0.0 else life
