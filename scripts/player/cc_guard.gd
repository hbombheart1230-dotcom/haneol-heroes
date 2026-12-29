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
## 끌기·밀치기 움직임 (px/s)과 남은 시간: 영웅 공격의 앞당김·반동(Player.apply_recoil)과 따로 둔다
## (시험판 9 "끌려가다 때리면 캔슬되네 개구리": 같은 칸을 써서 영웅 공격이 남은 끌림을 덮어썼다).
var _pull_vel := Vector2.ZERO
var _pull_left := 0.0
## 이번 끌림이 큰 한 방 밀림이라 내닫기로 끊기는지 (HeroCcFeelData.big_push_px).
var _pull_breakable := false
## 걸린 제어 수 (그림 HeroCcReact가 늘어난 것을 보고 움찔 — 판정과 무관).
var taken := 0
## 지금 걸린 제어가 쇠사슬·밧줄·방패인가 (걸림·풀려남 소리만, EnemyActions.control이 적는다 — 판정과 무관).
var chained := false


## src가 seconds초 동안 영웅을 제어하려 한다. 걸리면 true (그리고 버팀 시작), 버팀 중 다른 적이면 false.
## root: 묶기면 버팀 중엔 누구에게서든 안 걸린다.
func take(src: Object, seconds: float, guard_time: float, root: bool = false) -> bool:
	var id := src.get_instance_id() if src else 0
	if _left > 0.0 and (id != _source or root):
		return false
	_source = id
	_left = maxf(seconds, 0.0) + guard_time
	taken += 1
	return true


## src의 제어가 버팀에 막힐 것인가 (읽기만, 그림이 끌림을 미리 그릴지 고른다).
func blocks(src: Object) -> bool:
	return _left > 0.0 and (src.get_instance_id() if src else 0) != _source


## 묶기 (쇠사슬 올가미): 걸리면 seconds초 걷기가 멈춘다. 버팀 중엔 누구에게서든 안 걸린다 (take root).
func root(src: Object, seconds: float, guard_time: float) -> bool:
	if seconds <= 0.0 or not take(src, seconds, guard_time, true):
		return false
	_root_left = seconds
	return true


## 같은 제어의 마무리 묶기 (만주 밀어내기 → 벽에 꽝): 방금 그 적의 밀치기로 버팀이 걸려 있으면 묶기 금지에 막히지 않고
## 이어 묶는다 (한 동작의 끝이라 '묶기 → 묶기'가 아님, 독립 검토: root는 늘 버팀에 막혀 안 묶이던 것). 그 밖엔 root와 같다.
func finish_root(src: Object, seconds: float, guard_time: float) -> bool:
	var id := src.get_instance_id() if src else 0
	if seconds <= 0.0:
		return false
	if _left > 0.0 and id == _source:
		_root_left = seconds
		_left = maxf(_left, seconds + guard_time)
		return true
	return root(src, seconds, guard_time)


func rooted() -> bool:
	return _root_left > 0.0


## 이 적이 건 묶기인가 (그림이 제 줄인지 가를 때. 읽기만).
func rooted_by(src: Object) -> bool:
	return rooted() and src != null and src.get_instance_id() == _source


## 내닫기로 풀기 (버팀 시간은 그대로 흐른다).
func free_root() -> void:
	_root_left = 0.0


func tick(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	_root_left = maxf(_root_left - delta, 0.0)


func active() -> bool:
	return _left > 0.0


## 끌기·밀치기 움직임 시작 (offset px를 seconds초에).
## breakable: 큰 한 방 밀림 — 내닫기가 끊는다 (break_push).
func pull(offset: Vector2, seconds: float, breakable: bool = false) -> void:
	_pull_left = maxf(seconds, 0.001)
	_pull_vel = offset / _pull_left
	_pull_breakable = breakable


## 큰 한 방 밀림 (영웅 제어 B1): 버팀을 새로 걸지 않는다 — 밀렸다고 뒤 제어(묶기·끌기)를 막지 않게 (독립 검토 12-08:
## take를 쓰면 3.25초 제어 무시가 생겼다). 이미 버팀 중이면 안 밀린다 (끌림을 덮어쓰지 않게). 걸리면 true.
func push(offset: Vector2, seconds: float) -> bool:
	if _left > 0.0:
		return false
	pull(offset, seconds, true)
	taken += 1
	return true


## 지금 끌림이 큰 한 방 밀림인지 (맞은 기록 칸 pushed).
func pushing() -> bool:
	return _pull_left > 0.0 and _pull_breakable


## 내닫기 시작: 큰 한 방 밀림이면 남은 밀림을 버린다 (혀 끌기·밀치기 기술은 그대로).
func break_push() -> void:
	if _pull_breakable:
		_pull_left = 0.0


## 지금 끌리는 쪽 (단위 벡터, 끌리지 않으면 0).
func pull_dir() -> Vector2:
	return _pull_vel.normalized() if _pull_left > 0.0 else Vector2.ZERO


## 이번 프레임 끌림 속도 (Player.compute_velocity가 걷기에 더한다). 남은 시간을 줄인다.
func pull_step(delta: float) -> Vector2:
	if _pull_left <= 0.0 or delta <= 0.0:
		return Vector2.ZERO
	var v := _pull_vel * (minf(delta, _pull_left) / delta)
	_pull_left = maxf(_pull_left - delta, 0.0)
	return v


func pulling() -> bool:
	return _pull_left > 0.0


## 구역 넘기 착지 (Player.halt): 남은 끌림을 버린다.
func stop_pull() -> void:
	_pull_left = 0.0


## 늦은 회피 봐주기 (LateDodge): 맞기 전 상태를 적어 두고 되돌린다.
func snap() -> Array:
	return [_left, _source, _root_left, _pull_vel, _pull_left, _pull_breakable]


func restore(s: Array) -> void:
	_left = s[0]
	_source = s[1]
	_root_left = s[2]
	_pull_vel = s[3]
	_pull_left = s[4]
	_pull_breakable = s[5]
