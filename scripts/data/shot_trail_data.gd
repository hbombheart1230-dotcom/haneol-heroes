class_name ShotTrailData
extends Resource
## 적 탄 보이기 (data/combat/shot_trail.tres, 사용자 12-08 "대포알도 안 보인다"): 탄마다 붓 자취·바닥 그림자·밝은 테두리,
## 포탄은 포물선. 색 기준 build/plan/color_benchmark_12-04.md '위험이 가장 튐' — 빨강은 예고에만 (여기는 먹·종이색, 정예·중장의 화살만 전장 원소색).
## 모두 전장 한 층(ShotTrailLayer)의 InkBatch 하나로 (탄 수와 상관없이 그림 한 장에 그리기 호출 하나, 최대 넷).

const PATH := "res://data/combat/shot_trail.tres"
static var _cached: ShotTrailData

## 끄면 예전 그대로 (층 없음, 탄 z 그대로).
@export var enabled: bool = true
## 탄 그림 z (기술 효과 5~7 위, 접점 섬광 20 아래 — 기술 연출에 탄이 묻히지 않게). 층은 탄 바로 밑 (shot_z - 1).
@export var shot_z: int = 18
@export_group("자취")
## 탄 뒤 먹 자취 길이(px)·굵기(px)·진하기.
@export var trail_len: float = 90.0
@export var trail_width: float = 14.0
@export var trail_color: Color = Color(0.06, 0.05, 0.07, 0.6)
@export_group("밝은 테두리")
## 탄 몸 뒤 종이빛 번짐 (어두운 바닥에서도 먹 탄이 읽히게): 길이(px, 탄 자리에서 뒤로)·굵기·색.
@export var halo_len: float = 46.0
@export var halo_width: float = 30.0
@export var halo_color: Color = Color(0.98, 0.95, 0.86, 0.55)
@export_group("그림자")
## 바닥 그림자: 탄 밑 drop px, 길이·굵기·색 (탄이 떠 있는 높이감 — 어디로 오는지 바닥에서 읽힘).
@export var shadow_drop: float = 22.0
@export var shadow_len: float = 30.0
@export var shadow_width: float = 14.0
@export var shadow_color: Color = Color(0.05, 0.04, 0.06, 0.35)

@export_group("예고 줄 위로 (39, ShotLine)")
## 그림이 무기 끝에서 예고 줄로 합류하는 거리 (px, 영웅까지 거리의 절반을 넘지 않는다) · 바짝 붙은 영웅 앞에서 태어나는 여유 (px).
@export var join_px: float = 100.0
@export var start_margin: float = 8.0
## 합류하는 동안 탄 그림이 가는 쪽으로 기우는 가장 큰 각 (도).
@export var join_tilt_deg: float = 25.0

@export_group("원소 꼬리 (정예·중장의 화살, 33)")
## 전장 원소 (BossElementSet.element) → 색. 보라·붉은색 없음 (사임당 것·예고 것). 불·화약은 주황·재.
@export var streak_tint: Dictionary[StringName, Color] = {}
## 깃 뒤로 끌리는 길이·굵기 (px, 화살 그림 배율을 따른다). 길이 0 = 끔. 화살(120 × 30px)이 먼저 보이게: 길이 1.5배 안, 굵기는 더 가늘게.
@export var streak_len: float = 130.0
@export var streak_width: float = 9.0
## 깃 끝 자리 (탄 자리에서 뒤로 px) · 곁가닥의 [옆으로 px, 길이 몫, 굵기 몫].
@export var streak_from: float = 74.0
@export var streak_side: Vector3 = Vector3(6.0, 0.62, 0.5)
## 화살 몸 밑에 깔리는 붓 한 획 (종이빛 타원 대신): 붓끝 자리(탄 앞 px) · 길이 · 굵기 · 종이색을 섞는 몫.
@export var under_tip: float = 32.0
@export var under_len: float = 118.0
@export var under_width: float = 12.0
@export_range(0.0, 1.0) var under_pale: float = 0.2
## 촉을 따라가는 짧은 종이빛 붓 획 (어두운 바닥에서 쇠 촉이 묻히지 않게): 촉 끝(탄 앞 24px)에서 앞으로 px · 뒤로 px · 굵기.
@export var head_glow: Vector3 = Vector3(16.0, 40.0, 20.0)


## 이 적이 지금 쏘는 화살의 꼬리 색 (활 쏘는 정예·중장이 전장 원소를 빌릴 때만, 아니면 알파 0).
static func streak_of(e: Enemy, d: EnemyAttackData) -> Color:
	if not WindPassFx.bowed(e, d):
		return Color(0, 0, 0, 0)
	var fx := EnemyAttackFx._fx_of(e)
	var el := fx.element_set() if fx else null
	return default().streak_tint.get(el.element, Color(0, 0, 0, 0)) if el else Color(0, 0, 0, 0)


static func default() -> ShotTrailData:
	if _cached == null:
		_cached = load(PATH) as ShotTrailData
		if _cached == null:
			_cached = ShotTrailData.new()
	return _cached
