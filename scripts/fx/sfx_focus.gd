class_name SfxFocus
extends RefCounted
## 중요한 순간에 떼 소리만 잠깐 낮춘다 (소리 점검 12-24): 필살 예고·답 성공·크게 맞음이 졸병 칼·명중 소리에 묻히지 않게.
## 떼 소리(SoundBank.crowd)는 'Crowd' 버스로 나가고 그 버스는 'SFX'로 보낸다 → 설정의 효과음 크기는 둘 다에 먹는다.
## 누가 언제 얼마나는 BigMomentData의 "focus": [dB, 초]. 겹치면 더 깊고 더 긴 쪽. 시간은 실제 초 (Feedback._process가 센다).

const BUS := &"Crowd"
## 초당 dB: 낮아질 때 바로(약 0.03초), 돌아올 때 천천히(약 0.3초).
const DOWN := 300.0
const UP := 30.0

static var depth := 0.0
static var left := 0.0
static var now_db := 0.0
## 정예·대장 예고음 뒤 남은 초 (낮춤은 없음, 심장 소리만 비켜 준다).
static var tell_left := 0.0


static func has_bus() -> bool:
	return AudioServer.get_bus_index(BUS) >= 0


static func hold(db: float, secs: float) -> void:
	if db <= 0.0 or secs <= 0.0:
		return
	depth = maxf(depth, db) if left > 0.0 else db
	left = maxf(left, secs)


static func told(secs: float) -> void:
	tell_left = maxf(tell_left, secs)


## 지금 중요한 소리(정예·대장 예고, 필살·크게 맞음 같은 큰 순간)가 나는 중인가.
static func speaking() -> bool:
	return tell_left > 0.0 or left > 0.0


static func tick(real_delta: float) -> void:
	tell_left = maxf(tell_left - real_delta, 0.0)
	if left <= 0.0 and now_db == 0.0:
		return
	left = maxf(left - real_delta, 0.0)
	var goal := -depth if left > 0.0 else 0.0
	now_db = move_toward(now_db, goal, (DOWN if goal < now_db else UP) * real_delta)
	_apply()


static func reset() -> void:
	left = 0.0
	tell_left = 0.0
	depth = 0.0
	now_db = 0.0
	_apply()


static func _apply() -> void:
	var i := AudioServer.get_bus_index(BUS)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, now_db)
