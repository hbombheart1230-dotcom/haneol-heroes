class_name ShotTrailData
extends Resource
## 적 탄 보이기 (data/combat/shot_trail.tres, 사용자 12-08 "대포알도 안 보인다"): 탄마다 붓 자취·바닥 그림자·밝은 테두리,
## 포탄은 포물선. 색 기준 build/plan/color_benchmark_12-04.md '위험이 가장 튐' — 빨강은 예고에만 (여기는 먹·종이색).
## 모두 전장 한 층(ShotTrailLayer)의 InkBatch 하나로 (탄 수와 상관없이 그리기 호출 하나).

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


static func default() -> ShotTrailData:
	if _cached == null:
		_cached = load(PATH) as ShotTrailData
		if _cached == null:
			_cached = ShotTrailData.new()
	return _cached
