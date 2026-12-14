class_name BreakableData
extends Resource
## 무대에 놓이는 부서지는 물건 (옹기·술통·수박...) 과 거기서 나오는 탕약. 수치는 여기서만 바꾼다.

@export var texture: Texture2D
## 화면에 그릴 높이(px). 폭은 그림 비율대로.
@export var display_height: float = 96.0
## 대시·공격이 닿는 반지름.
@export var radius: float = 44.0
## 한 번에 지도에 놓이는 개수, 깨진 뒤 다른 곳에 다시 생기기까지(초).
@export var count: int = 3
@export var respawn_time: float = 25.0
## 서로·시작 지점에서 떨어뜨릴 거리.
@export var min_gap: float = 420.0
@export var clear_radius: float = 260.0

@export_group("탕약")
## 깨졌을 때 탕약이 나올 확률 (0~1).
@export_range(0.0, 1.0) var drop_chance: float = 0.6
## 회복 등급 (12-14 사용자 '한약 회복은 확률로'): 떨어질 때 가중치대로 하나를 뽑는다. 세 배열은 같은 길이, 같은 차례.
## 등급마다 최대 체력 대비 회복 비율. 기본 작은 10% · 보통 25% · 큰 50% (평균 ≈ 23.5%, 예전 고정 25%와 비슷).
@export var heal_fractions: PackedFloat32Array = PackedFloat32Array([0.10, 0.25, 0.50])
## 등급마다 뽑힐 무게 (합이 100일 필요는 없다). 기본 35 · 50 · 15.
@export var heal_weights: PackedFloat32Array = PackedFloat32Array([35.0, 50.0, 15.0])
## 등급마다 바닥 사발 크기 배율: 먹기 전에 큰 약인지 알아보게. 기본 0.85 · 1.0 · 1.2.
@export var heal_scales: PackedFloat32Array = PackedFloat32Array([0.85, 1.0, 1.2])
## 이만큼 가까이 가면 마신다(px). 바닥에 남아 있는 시간(초).
@export var pickup_radius: float = 48.0
@export var potion_lifetime: float = 20.0


## 가중치대로 등급 하나 (0부터). 등급이 없거나 무게 합이 0이면 0 — 판 씨앗 RNG를 받아 같은 씨앗이면 같은 차례.
func pick_heal_tier(r: RandomNumberGenerator) -> int:
	var total := 0.0
	for w in heal_weights:
		total += maxf(w, 0.0)
	if total <= 0.0:
		return 0
	var x := r.randf() * total
	for i in heal_weights.size():
		x -= maxf(heal_weights[i], 0.0)
		if x < 0.0:
			return i
	return heal_weights.size() - 1


## 그 등급의 회복 비율 (등급 밖이면 마지막 것, 목록이 비면 0).
func heal_fraction_of(tier: int) -> float:
	if heal_fractions.is_empty():
		return 0.0
	return heal_fractions[clampi(tier, 0, heal_fractions.size() - 1)]


## 그 등급의 바닥 사발 크기 배율 (없으면 1).
func heal_scale_of(tier: int) -> float:
	if tier < 0 or tier >= heal_scales.size():
		return 1.0
	return heal_scales[tier]
