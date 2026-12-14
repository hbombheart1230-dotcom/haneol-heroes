class_name StrideTable
extends Resource
## 구운 run 동작 한 바퀴 보폭 (시트 경로 → 칸 px). tools/art/measure_stride.py --write가 만든다 (디딘 발이 몸 뒤로 밀리는 거리, 좌우 평균).
## EnemyMotion.run_rate가 '실제 빠르기 ÷ (보폭 × 그림 배율)'로 걸음 재생 빠르기를 맞춘다 (12-13 사용자 '발이 미끄러져 다닌다').
## 3D 몸 적은 Live3DHeroData.run_px_per_sec가 같은 일을 한다.

const PATH := "res://data/feel/stride_table.tres"
static var _cache: StrideTable

@export var run_stride: Dictionary = {}


static func get_default() -> StrideTable:
	if _cache == null:
		_cache = load(PATH) as StrideTable if ResourceLoader.exists(PATH) else StrideTable.new()
	return _cache


## 이 시트의 run 한 바퀴 보폭(칸 px), 모르면 0.
func stride_of(sheet: SpriteSheetSet) -> float:
	return float(run_stride.get(sheet.resource_path, 0.0)) if sheet else 0.0
