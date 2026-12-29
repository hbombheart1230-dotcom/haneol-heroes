class_name LateDodgeData
extends Resource
## 늦은 회피 봐주기 (LateDodge, 12-29): 근접 공격에 맞은 뒤 window초 안에 내닫으면 피한 것으로 친다. 네 영웅·모든 난이도 같음.

const PATH := "res://data/feel/late_dodge.tres"

## 맞은 뒤 봐주는 시간 (초). 0 = 끔.
@export var window: float = 0.06
## 누른 때는 한 칸(프레임) 안 어디인지 모르므로 그 칸의 처음으로 본다. 끊긴 긴 칸은 이만큼까지만 (초, 30fps 한 칸).
@export var frame_max: float = 0.034
## 누른 내닫기를 칼 박힘·큰 밀기가 쥐고 있으면 풀릴 때까지 기다리는 시간 (초).
@export var claim_max: float = 0.5
## 봐준 뒤 이만큼은 이어진 회피도 화면을 하얗게 번쩍이지 않는다 (초): 맞은 어두움이 걷히는 중이라 튀어 보인다.
@export var flash_quiet: float = 0.3

static var _cached: LateDodgeData


static func get_default() -> LateDodgeData:
	if _cached == null:
		_cached = load(PATH) as LateDodgeData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = LateDodgeData.new()
	return _cached
