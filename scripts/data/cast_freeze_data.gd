class_name CastFreezeData
extends Resource
## 타격 멈춤 = 맞은 적만 멈춤 (12-18 사용자 승인, 하데스·디아블로·무쌍 방식): 타마다·처치·강타의 화면 전체 멈춤(important 아님)은
## 걸지 않는다 — 맞은 적은 EnemyDamage에서 제 몸만 멈춘다 (CombatFeelData.hit_freeze). 영웅과 나머지는 그대로 움직인다.
## 화면 전체 멈춤은 이름 붙은 순간(important)만, 그리고 기술 한 번에 한 번 (아래).
## 기술 한 번 = 멈칫 한 번 (12-18 사용자 "끊기는 느낌이면 말짱 황": 무리에 기술을 넣으면 맞는 수만큼 멈춤이 이어졌다).
## 기술을 쓴 순간부터 그 기술이 끝날 때(+tail_s)까지 오는 멈춤 중 첫 번째만 걸고, 길이는 cap_s까지. 나머지(타마다·처치·강타)는 건너뛴다.
## 평타(근접·원거리 탄)와 기술 밖 일(맞음·우두머리·구역 넘기·피하기)은 그대로 (GameTime.stop_world, CastFreeze.basic_begin).
const PATH := "res://data/feel/cast_freeze.tres"

## 화면 전체 타격 멈춤 (important 아닌 멈춤). 끔 = 맞은 적만 멈춤.
@export var global_hit_stop: bool = false
## 한 기술의 멈춤 길이 최대 (실제 시간 초).
@export var cap_s: float = 0.08
## 기술이 끝났다는 알림이 없을 때의 안전 상한 (초).
@export var window_s: float = 2.5
## 기술이 끝났다고 알린 뒤에도 같은 기술 몫으로 보는 시간 (초). 박자로 늦게 치는 4타(광개토·사임당 마무리 칼 박힘)가 끝 알림 뒤에 와서 1초.
@export var tail_s: float = 1.0

static var _cached: CastFreezeData


static func get_default() -> CastFreezeData:
	if _cached == null:
		_cached = load(PATH) as CastFreezeData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = CastFreezeData.new()
	return _cached
