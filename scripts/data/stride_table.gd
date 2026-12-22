class_name StrideTable
extends Resource
## 구운 run 동작 한 바퀴 보폭 (시트 경로 → 칸 px). tools/art/measure_stride.py --write가 만든다 (디딘 발이 몸 뒤로 밀리는 거리, 좌우 평균).
## EnemyMotion.run_rate가 '실제 빠르기 ÷ (보폭 × 그림 배율)'로 걸음 재생 빠르기를 맞춘다 (12-13 사용자 '발이 미끄러져 다닌다').
## 3D 몸 적은 Live3DHeroData.run_px_per_sec가 같은 일을 한다.

const PATH := "res://data/feel/stride_table.tres"
static var _cache: StrideTable

@export var run_stride: Dictionary = {}
## 디딘 발 방식 보폭 (시트 경로 → 칸 px): 디딘 발이 한 칸에 뒤로 밀리는 거리(가운데 값) × 칸 수. 달리기·질주처럼 발이 뜨는 동작도 맞다.
## 지금은 기마·질주 적(EnemyMotionData.mount_ids)의 시트만 쓴다 (MountStride, 12-14).
@export var contact_stride: Dictionary = {}
## 발이 가장 높이 뜬 run 칸 (시트 경로 → 칸 번호): 다리가 그림으로 따라갈 수 없이 빠른 돌진 동안 이 칸으로 뛰어 나간다 (MountStride).
@export var air_frame: Dictionary = {}
## 기마 발굽 바닥선 (시트 경로 → 칸 가운데에서 아래로 칸 px): tools/art/measure_foot_line.py --write가 만든다 (12-22 발밑 도깨비불이 말 배 높이에 뜸).
@export var foot_line: Dictionary = {}


static func get_default() -> StrideTable:
	if _cache == null:
		_cache = load(PATH) as StrideTable if ResourceLoader.exists(PATH) else StrideTable.new()
	return _cache


## 이 시트의 run 한 바퀴 보폭(칸 px), 모르면 0.
func stride_of(sheet: SpriteSheetSet) -> float:
	return float(run_stride.get(sheet.resource_path, 0.0)) if sheet else 0.0


## 이 시트의 디딘 발 방식 보폭(칸 px), 모르면 0.
func contact_of(sheet: SpriteSheetSet) -> float:
	return float(contact_stride.get(sheet.resource_path, 0.0)) if sheet else 0.0


## 이 시트의 뜬 칸 번호, 모르면 -1.
func air_of(sheet: SpriteSheetSet) -> int:
	return int(air_frame.get(sheet.resource_path, -1)) if sheet else -1


## 이 시트의 발굽 바닥선(칸 가운데 기준 칸 px), 모르면 NAN.
func foot_of(sheet: SpriteSheetSet) -> float:
	return float(foot_line.get(sheet.resource_path, NAN)) if sheet else NAN
