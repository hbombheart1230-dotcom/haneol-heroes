class_name TellShowData
extends Resource
## 바닥 예고 보이기 난이도별 (data/ui/tell_show.tres, 2026-12-02 시안 build/plan/tell_options.gif — 결정 2번, 아침에 사용자가 고른다):
## 0 지금 (예고 내내 바닥 원·부채·띠·조준선), 1 가 (바닥 예고 없음 — 몸짓·떨림·소리만), 2 나 (예고 시간을 short_mult배로 짧게, 바닥은 그대로),
## 3 다 (바닥 예고는 맞기 late_window초 전부터만). mode_by_level[0 보통, 1 어려움, 2 지옥], 비면(기본) 모두 지금 = 게임 그대로.
## 추천: 보통 지금, 어려움 다, 지옥 가 = [0, 3, 1]. 몸짓만으로 못 읽는 공격은 always_floor에 넣어 바닥 예고를 남긴다
## (목록 build/plan/tell_body_read_list.md). 우두머리 표시(BossMark)·따라붙는 내닫기 띠는 여기 밖.

const PATH := "res://data/ui/tell_show.tres"
enum Mode { NOW, NONE, SHORT, LATE }

@export var mode_by_level: PackedInt32Array = PackedInt32Array()
## (나) 예고 시간 배율과 바닥 (초, 이보다 짧게는 안 줄인다 — 예고 바닥 규칙 EnemyAIData.min_windup 0.6과 같게, 검토 aacdbaf5).
## 광폭 우두머리 바닥(BossFrenzyData.windup_min 0.8)보다 짧아질 수 있다 — 나를 고르면 함께 정할 것.
@export var short_mult: float = 0.6
@export var short_min: float = 0.6
## (다) 바닥 예고가 뜨는 마지막 구간(초).
@export var late_window: float = 0.4
## 늘 바닥 예고를 보이는 공격 (EnemyAttackData.resource_scene_unique_id 또는 resource_path) — 가·다에서도.
@export var always_floor: PackedStringArray = PackedStringArray()

static var _cached: TellShowData


static func get_default() -> TellShowData:
	if _cached == null:
		_cached = load(PATH) as TellShowData
		if _cached == null:
			_cached = TellShowData.new()
	return _cached


func mode_for(level: int) -> Mode:
	if level < 0 or level >= mode_by_level.size():
		return Mode.NOW
	return clampi(mode_by_level[level], 0, 3) as Mode


func keeps_floor(d: EnemyAttackData) -> bool:
	if d == null or always_floor.is_empty():
		return false
	return always_floor.has(d.resource_scene_unique_id) or always_floor.has(d.resource_path)


## 이 예고의 바닥 그림을 지금 그리나 (a: 예고 중인 공격, level: 그 적의 난이도).
func floor_visible(a: EnemyAttack, level: int) -> bool:
	match mode_for(level):
		Mode.NONE:
			return keeps_floor(a.data)
		Mode.LATE:
			return keeps_floor(a.data) or a.windup_left() <= late_window
	return true


## 예고 시간 (나에서만 줄임).
func windup_for(d: EnemyAttackData, level: int) -> float:
	if mode_for(level) != Mode.SHORT or keeps_floor(d):
		return d.windup
	return maxf(d.windup * short_mult, minf(short_min, d.windup))
