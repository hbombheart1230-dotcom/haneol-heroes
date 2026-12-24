class_name GroundHitData
extends Resource
## 바닥 종류마다 맞았을 때 튀는 것 (GroundHitKind) 과 공통 값. 전장의 바닥 종류는 StageTheme.floor_kind (비면 fallback).

const PATH := "res://data/feel/ground_hit.tres"

@export var kinds: Dictionary[StringName, GroundHitKind] = {}
@export var fallback: StringName = &"earth"
## 모두 이 시간 안에 사라진다 (초). 끝 fade 몫부터 바랜다.
@export var life: float = 0.35
@export_range(0.0, 1.0) var fade: float = 0.3
## 크게 (포격·낙석) 일 때 조각 크기·빠르기 배율.
@export var big_size: float = 1.45
@export var big_speed: float = 1.3
## 조각 칸 수 (넘으면 가장 오래된 칸을 덮는다).
@export var cap: int = 96

static var _cached: GroundHitData


static func get_default() -> GroundHitData:
	if _cached == null:
		_cached = load(PATH) as GroundHitData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = GroundHitData.new()
	return _cached


func kind(id: StringName) -> GroundHitKind:
	return kinds.get(id, kinds.get(fallback)) as GroundHitKind
