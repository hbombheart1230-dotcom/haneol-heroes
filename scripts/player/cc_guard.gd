class_name CcGuard
extends RefCounted
## 제어 뒤 버팀 (우두머리 기술 넓히기, docs/research/boss_skills_cc_and_random.md 1.1 규칙 5):
## 당기기·밀치기 같은 제어가 걸리면 그 제어가 끝나고 guard_time초 동안 다른 적의 제어는 안 걸린다.
## 같은 적의 이어치기(혀 두 번 등)는 설계한 박자라 그대로 걸린다. 단 묶기는 같은 적이라도 버팀 중엔 다시 안 걸린다
## (사용자 2026-11-29: 묶기 → 묶기 금지). 밟아야 걸리는 장판 느리게는 제어로 치지 않는다.

var _left := 0.0
var _source := 0
## 묶인 남은 시간 (걷기만 멈춤, 내닫기로 풀린다 — Player.compute_velocity).
var _root_left := 0.0


## src가 seconds초 동안 영웅을 제어하려 한다. 걸리면 true (그리고 버팀 시작), 버팀 중 다른 적이면 false.
## root: 묶기면 버팀 중엔 누구에게서든 안 걸린다.
func take(src: Object, seconds: float, guard_time: float, root: bool = false) -> bool:
	var id := src.get_instance_id() if src else 0
	if _left > 0.0 and (id != _source or root):
		return false
	_source = id
	_left = maxf(seconds, 0.0) + guard_time
	return true


## 묶기 (쇠사슬 올가미): 걸리면 seconds초 걷기가 멈춘다. 버팀 중엔 누구에게서든 안 걸린다 (take root).
func root(src: Object, seconds: float, guard_time: float) -> bool:
	if seconds <= 0.0 or not take(src, seconds, guard_time, true):
		return false
	_root_left = seconds
	return true


func rooted() -> bool:
	return _root_left > 0.0


## 내닫기로 풀기 (버팀 시간은 그대로 흐른다).
func free_root() -> void:
	_root_left = 0.0


func tick(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	_root_left = maxf(_root_left - delta, 0.0)


func active() -> bool:
	return _left > 0.0
