class_name TouchMoveInput
extends RefCounted
## 자유 영역 터치·드래그 이동 + 플릭 대시 판정 (순수 로직, 노드 의존 없음).
##
## - 화면 어디든 처음 닿은 손가락 하나가 "이동 손가락"이 된다. 다른 터치 ID는 이동에 영향을 주지 않는다.
## - 이동 방향 = 터치 시작점(앵커) 기준 상대 벡터. 고정 조이스틱 UI 없음.
## - 플릭 = 짧은 시간 창 안의 빠른 이동. 드래그 도중 또는 손을 뗄 때 판정한다.
## - 좌표 단위는 전화기 화면의 뷰포트 픽셀(720x1280, 11.1px/mm; 펼친 화면은 TouchUnit이 맞춘다), 시간 단위는 초.

signal flicked(direction: Vector2)

## 시작점부터 잰 빠르기는 튕김이 이만큼(초) 이어진 뒤에만 믿는다 (두 이벤트의 튐으로 재지 않게).
const MIN_BURST := 0.03
## 이은 닿음은 새로 이만큼(px, 톡의 흔들림 허용과 같음) 움직여야 튕김이 된다: 그 자리 톡이 앞 손짓의 거리로 내닫지 않게.
const BRIDGE_MIN_MOVE := 14.0

## 이 거리(px) 미만 드래그는 이동 0.
var dead_zone: float = 12.0
## 이 거리(px)에서 이동 강도 1.0.
var full_speed_radius: float = 90.0
## 앵커가 손가락에서 이 거리 이상 멀어지면 손가락 쪽으로 끌려온다 (방향 전환을 빠르게).
var anchor_follow_radius: float = 140.0
## 밀기 → 빠르기 곡선 지수 (1 = 곧은 줄). TouchMoveData로 바꾼다.
var curve_exponent: float = 1.0
## 최고 속도 거리 밖에 멈춰 있던 손가락은 쉬운 기준을 쓰지 않는다 (걷는 중 방향 전환이 내닫기로 새지 않게, F2).
var rest_ignores_full_push: bool = false
## 앵커에서 이만큼(px) 넘게 밀고 있으면 걷는 중으로 본다 (rest_ignores_full_push). 0이면 full_speed_radius.
var walk_push_radius: float = 0.0
## 튕기기 시작점(FlickOnset)부터 잰 빠르기도 본다: 걷다가 짧고 빠르게 튕기면 앞의 느린 끌기를 빼고, 멈췄다 튕기면 멈춰 있던 앞부분을 뺀다.
## 끄면 예전 (창 0.1초 평균만).
var onset_judge: bool = false
var onset_ratio: float = 0.3
## 멈췄다 튕기기의 속도 기준은 이 배수 아래로 내리지 않는다 (아주 민감 0.65는 거리만). 튕김은 짧아도 빠르고, 천천히 밀기는 길어도 느리다:
## 시작점부터 잰 빠르기로 보므로 짧은 튕김(45px)은 그대로 되고, 느린 밀기(약 500px/s)가 내닫기로 새지 않는다. 0이면 끔.
var rest_speed_floor: float = 0.0
## 플릭 판정: 최근 flick_window 초 안의 이동 거리·속도. 손가락 상태에 따라 기준이 다르다
## (실기기 피드백: "처음 터치 후 튕기기는 잘 안 되고, 이동 중 방향 전환은 너무 쉽게 대시된다").
var flick_window: float = 0.10
## 직전 구간 속도가 이보다 느리면 "멈춰 있다가 튕김" → 쉬운 기준.
var rest_speed: float = 250.0
## 멈춰 있다가 튕길 때 (처음 터치, 잠깐 멈춤): 쉽게, 급가속 조건 없음.
var rest_min_distance: float = 70.0
var rest_min_speed: float = 700.0
## 이동 중에 튕길 때: 엄격하게 + 급가속 조건 (방향 전환은 대시가 아님). 실기기 피드백으로 110/1300/1.6 → 140/1600/1.8.
var move_min_distance: float = 140.0
var move_min_speed: float = 1600.0
## 급가속: 플릭 구간 속도가 직전 구간(실제 경로 길이 기준) 속도의 이 배수 이상.
var flick_burst_ratio: float = 1.8
## 연속 대시: 직전 플릭 후 이 시간(초) 안에 방향을 크게 꺾은(코사인 < chain_max_dot) 플릭은
## 더 쉬운 기준 (사이에 걷기가 끼지 않게, 실기기 피드백).
var chain_window: float = 0.4
var chain_max_dot: float = 0.5
var chain_min_distance: float = 40.0
var chain_min_speed: float = 500.0
## 기술을 모으며 조준하는 중의 튕기기 (모으기 버리고 내닫기): 손가락이 멈춰 있다가 움직이므로 쉬운 기준이면 조준을
## 휙 돌리는 손짓도 내닫기가 된다 (사용자 7ce32eb "각도를 돌리다가 취소"). 연속·다시 잡기 쉬운 기준도 쓰지 않는다.
var charge_min_distance: float = 140.0
var charge_min_speed: float = 1600.0
## 그 튕김은 누른 자리(앵커)에서 이만큼(px) 이상 바깥으로 멀어져야 한다: 조준을 반대쪽으로 넘기거나(180° 넘김)
## 둘레를 도는 손짓은 앵커에서 거리가 거의 그대로라 내닫기가 아니다 (사용자 단서 "돌리다가 180도가 넘었을 때쯤").
var charge_min_outward: float = 60.0
## 손 떼고 다시 튕기기: 직전 플릭 후 이 시간(초) 안에 새로 댄 손가락의 첫 플릭은 방향과 상관없이 연속 기준.
var retouch_chain_window: float = 0.5
## 그 첫 플릭의 기준 (다시 잡고 이동하려는 손짓과 구분되도록 꺾기 연속보다는 조금 높게).
var retouch_min_distance: float = 45.0
var retouch_min_speed: float = 600.0
## 손가락이 움직이는 동안 터치 이벤트 간격의 상한(초). 이보다 긴 공백은 "정지"로 본다.
## Android 터치 샘플링은 보통 60~240Hz(4~17ms).
var max_event_gap: float = 0.05
## 닿음 끊김 잇기 (필름 들뜸·얇은 닿음): 뗀 뒤 이 시간(초) 안에 손가락이 가던 자리 bridge_radius(px) 안을 다시 누르면 '튕김 거리·빠르기'만
## 앞 손짓에서 이어 잰다. 누름 자체는 늘 새 누름이다: 톡·모으기·걷기 자리는 처음부터 (진짜 다시 누름이었어도 잃는 것이 없다).
## 뗌은 늘 바로 처리한다 (기다리지 않음). 0이면 끔.
var bridge_time: float = 0.0
var bridge_radius: float = 40.0
## 이번 누름이 앞 튕김을 이은 것인지, 이은 자리.
var bridged := false
var _bridge_from := Vector2.ZERO
## 이 이벤트 앞 프레임의 길이(초, TouchController가 넣는다). Godot 안드로이드는 이벤트 시각을 주지 않아 우리가 재는 시각 = 프레임이 꺼낸 때:
## 느린 프레임 하나에 끌기 여러 개가 하나로 합쳐져 온다. 그 공백은 멈춤이 아니다. 0 = 모름 (예전과 같음).
var frame_gap: float = 0.0
## 느린 프레임 안에서 뗀 손짓을 더 앞까지 보는 것은, 그 프레임 앞에 움직이던 시간이 이보다(초) 짧을 때만 (튕김은 짧다).
var late_run: float = INF
## 다시 잡아 튕기기(retouch)의 속도 기준 배수 바닥, 시작점부터 잰 빠르기로 본다. 0이면 예전.
var regrip_floor: float = 0.0
## 한 손가락에서 연속 플릭 사이 최소 간격(초).
var flick_cooldown: float = 0.12
## 플릭 직후 앵커를 손가락 위치로 재설정해 대시 후 이동이 튀지 않게 한다.
var reanchor_after_flick: bool = true
## 설정 "내닫기 감도" (InputSensitivity, TouchController가 누를 때마다 넣는다). 1 = 보통.
## flick_scale: 멈췄다 튕기기 기준(거리·속도)에 곱한다.
var flick_scale: float = 1.0
## move_flick_scale: 그 밖의 기준(이동 중·꺾어 잇기·다시 잡기·조준, 조준 바깥 거리)에 곱한다.
## 아주 민감은 멈춤만 더 낮추고 이쪽은 민감 그대로 둬서 걷다 꺾기·대시 뒤 다시 잡아 걷기가 대시로 새지 않게 한다.
var move_flick_scale: float = 1.0
## 걷다가 튕기기: 가장 빠른 순간(0.03초)이 이 빠르기(px/초)를 넘으면 짧아도(sharp_dist px) 내닫기. 방향 전환은 길어도 순간 빠르기가 낮고,
## 튕김은 짧아도 뾰족하다. 0이면 끔.
var sharp_speed: float = 0.0
var sharp_dist: float = 60.0
var sharp_rise: float = 0.0

var _move_index: int = -1
var _anchor: Vector2 = Vector2.ZERO
var _current: Vector2 = Vector2.ZERO
var _last_flick_time: float = -INF
## 이번 손가락(스트로크)에서 마지막 플릭 시각. 플릭 간격 제한은 같은 손가락 안에서만.
var _stroke_flick_time: float = -INF
## 이번 손가락이 직전 플릭 직후에 새로 댄 것인지 (손 떼고 다시 튕기기).
var _retouch_chain: bool = false
## 진단용: 마지막으로 의미 있는 움직임(거리 40px 이상 또는 손 뗌)의 판정 결과.
## {"dist", "speed", "need", "prev", "result"} — 실기기에서 대시가 왜 안 나갔는지 보여주기 위함.
var last_check: Dictionary = {}
var _last_flick_dir: Vector2 = Vector2.ZERO
## 손가락이 최고 속도 거리 밖으로 나간 시각·마지막으로 밖에 있던 시각 (걷는 중이었는지, rest_ignores_full_push).
var _full_since: float = INF
var _full_push_time: float = -INF
var _was_full := false
## 마지막 뗌 때의 손짓 (bridge_time 안에 다시 누르면 되살린다).
var _lift: Dictionary = {}
## 마지막으로 튕김을 보지 않고 자리만 따라간 시각 (모으며 조준).
var _aimed_at := -INF
## 최근 샘플 [time, position, 앞 샘플과의 간격이 이 안이면 계속 움직이던 중] 목록 (판정에 쓰는 동안만 유지).
var _samples: Array = []
## 마지막 튕김 바로 앞 상태 (undo_flick이 되돌린다).
var _before_flick: Dictionary = {}


func is_active() -> bool:
	return _move_index != -1


func get_move_index() -> int:
	return _move_index


func get_anchor() -> Vector2:
	return _anchor


func get_current() -> Vector2:
	return _current


## 길이 0~1의 이동 벡터.
func get_move_vector() -> Vector2:
	if _move_index == -1:
		return Vector2.ZERO
	var offset := _current - _anchor
	var dist := offset.length()
	if dist < dead_zone:
		return Vector2.ZERO
	var strength := clampf((dist - dead_zone) / maxf(full_speed_radius - dead_zone, 0.001), 0.0, 1.0)
	return offset / dist * pow(strength, curve_exponent)


## 손가락 → 이동 값 넣기 (꺼져 있으면 그대로).
func apply(d: TouchMoveData) -> void:
	if d == null or not d.enabled:
		return
	dead_zone = d.dead_zone
	full_speed_radius = d.full_speed_radius
	curve_exponent = d.curve_exponent
	anchor_follow_radius = d.anchor_follow_radius
	rest_ignores_full_push = d.rest_ignores_full_push
	walk_push_radius = d.walk_push_radius
	onset_judge = d.onset_judge
	rest_speed_floor = d.rest_speed_floor
	bridge_time = d.bridge_time


## 반환: 이 터치가 이동 손가락으로 채택됐으면 true.
func touch_down(index: int, pos: Vector2, time: float) -> bool:
	if _move_index != -1:
		return false
	var before := _bridge(pos, time)
	bridged = not before.is_empty()
	_bridge_from = pos
	_stroke_flick_time = before.get("stroke", -INF)
	_full_push_time = -INF
	_full_since = INF
	_was_full = false
	_aimed_at = -INF
	_retouch_chain = time - _last_flick_time <= retouch_chain_window
	_move_index = index
	_anchor = pos
	_current = pos
	_samples = before.get("samples", [])
	_push_sample(time, pos)
	return true


## 반환: 플릭이 발생하면 방향(단위벡터), 아니면 Vector2.ZERO. aiming: 기술을 모으며 조준 중 (charge_min_* 기준).
## judge = false: 자리만 따라가고 튕김은 보지 않는다 (손짓으로 모으는 중 = 떼기 전까지 조준만). 그동안의 빠른 끌기가 다음 내닫기 기준을
## 낮추거나 앵커를 손가락으로 옮겨 조준 방향이 뒤집히지 않게. 모으기가 풀린 직후(판정 두 구간)는 이동 중 기준으로 잰다.
func touch_move(index: int, pos: Vector2, time: float, aiming: bool = false, judge: bool = true) -> Vector2:
	if index != _move_index:
		return Vector2.ZERO
	_current = pos
	if not judge:
		_aimed_at = time
		_samples.clear()  # 조준한(또는 M1로 모으기를 푼) 움직임은 여기서 끝: 이어지는 끌기·뗌이 같은 거리로 내닫지 않게
		_push_sample(time, pos)
		var off := _current - _anchor
		if off.length() > anchor_follow_radius:
			_anchor = _current - off.normalized() * anchor_follow_radius
		return Vector2.ZERO
	_push_sample(time, pos)
	var held := _anchor  # 따라붙기 전 앵커 (바깥으로 멀어졌는지 재는 기준)
	var offset := _current - _anchor
	var prev_t := float(_samples[_samples.size() - 2][0])
	var full := (_samples[_samples.size() - 2][1] as Vector2).distance_to(_anchor) >= (walk_push_radius if walk_push_radius > 0.0 else full_speed_radius)
	if full and walk_push_radius > 0.0:
		if not _was_full and time - _full_push_time > flick_window * 2.0:  # 방향을 틀며 가운데를 지나는 동안은 걷기가 이어진다
			_full_since = prev_t
		_full_push_time = time  # 멈춘 손가락은 이벤트가 없다: 직전 자리에 지금까지 있었다
	elif full:
		if not _was_full:  # 안쪽에 있다가 다시 밀기 시작 (가운데로 돌아와 멈췄다가 튕김 = 새로 셈). 가만히 누르고 있는 동안은 이벤트가 없어도 이어진다
			_full_since = prev_t
		_full_push_time = prev_t  # 마지막으로 밀던 시각: 방향을 틀며 앵커 안쪽을 지나는 동안(두 구간 안)도 걷는 중으로 본다.
		# 다만 반대쪽으로 다시 나가면 _full_since가 새로 시작되므로, 멈췄다가 아주 빠르게(약 1100px/s 넘게) 뒤집으면 내닫기가 될 수 있다 (의도한 튕김으로 본다)
	_was_full = full
	if offset.length() > anchor_follow_radius:
		_anchor = _current - offset.normalized() * anchor_follow_radius
	var dir := _detect_flick(time, false, aiming, held)
	if dir != Vector2.ZERO:
		_before_flick.merge({"anchor": _anchor, "samples": _samples.duplicate(), "since": _full_since, "push": _full_push_time, "full": _was_full})
	if dir != Vector2.ZERO and reanchor_after_flick:
		_anchor = _current
		_full_since = INF  # 내닫은 뒤엔 걷던 기억도 새로
		_full_push_time = -INF
		_was_full = false
		_samples.clear()
		_push_sample(time, pos)
	return dir


## 반환: 손을 떼는 순간의 플릭 방향 또는 Vector2.ZERO. 이동은 멈춘다.
func touch_up(index: int, pos: Vector2, time: float, judge: bool = true) -> Vector2:
	if index != _move_index:
		return Vector2.ZERO
	_current = pos
	_push_sample(time, pos)
	var dir := _detect_flick(time, true) if judge else Vector2.ZERO
	var lift := {} if not judge or bridge_time <= 0.0 else {"time": time, "pos": pos, "vel": TouchTrail.velocity(_samples),
		"samples": _samples.duplicate() if dir == Vector2.ZERO else _samples.slice(-1), "stroke": _stroke_flick_time}
	reset()
	_lift = lift
	return dir


## 방금 뗀 손짓을 잇는 누름이면 그 손짓, 아니면 빈 것.
func _bridge(pos: Vector2, time: float) -> Dictionary:
	var l := _lift
	_lift = {}
	var gap := time - float(l.get("time", -INF))
	if gap > bridge_time or gap + frame_gap > bridge_time + 0.018:  # 느린 프레임에선 진짜 틈이 더 길 수 있다
		return {}
	var from: Vector2 = l["pos"]
	var ahead: Vector2 = from + (l["vel"] as Vector2) * bridge_time * 1.5
	return l if pos.distance_to(Geometry2D.get_closest_point_to_segment(pos, from, ahead)) <= bridge_radius else {}


## 방금 튕김이 내닫기로 이어지지 않았다 (충전 없음 등): 없던 일로 한다. 연속·다시 잡기의 쉬운 기준이 열리지 않고,
## 앵커도 그대로라 손가락을 민 쪽으로 걷는다. 같은 손가락의 튕김 사이 간격(flick_cooldown)만 남긴다 (한 튕김이 매 이벤트 다시 부탁하지 않게).
func undo_flick() -> void:
	if _before_flick.is_empty():
		return
	_last_flick_time = _before_flick["time"]
	_last_flick_dir = _before_flick["dir"]
	_retouch_chain = _before_flick["retouch"]
	if is_active() and _before_flick.has("anchor"):
		_anchor = _before_flick["anchor"]
		_samples = _before_flick["samples"]
		_full_since = _before_flick["since"]
		_full_push_time = _before_flick["push"]
		_was_full = _before_flick["full"]
	_before_flick = {}


## 앱 포커스 상실 등으로 터치가 취소될 때.
func reset() -> void:
	_move_index = -1
	_lift = {}
	_samples = []
	_anchor = Vector2.ZERO
	_current = Vector2.ZERO


## 추정점 at 앞 flick_window초 동안 손가락이 지나간 빠르기 (px/초).
func _speed_before(at: Array) -> float:
	var prev := TouchTrail.point_at(_samples, float(at[0]) - flick_window)
	var dt := float(at[0]) - float(prev[0])
	return TouchTrail.path_length(_samples, prev, at) / dt if dt > 0.0 else 0.0


## 판정 구간 2개(현재 + 직전) 분량의 샘플과, 그 이전 기준점 1개를 남긴다.
## 터치 이벤트는 손가락이 움직일 때만 오므로, 정지 후 첫 이동 이벤트도 기준점과 비교할 수 있어야 한다.
func _push_sample(time: float, pos: Vector2) -> void:
	_samples.append([time, pos, maxf(max_event_gap, frame_gap + 0.02 if frame_gap > 0.0 else 0.0)])
	while _samples.size() >= 2 and float(_samples[1][0]) <= time - flick_window * 2.0 - frame_gap:
		_samples.pop_front()


func _detect_flick(time: float, releasing: bool = false, aiming: bool = false, held := Vector2.ZERO) -> Vector2:
	if time - _stroke_flick_time < flick_cooldown:
		return Vector2.ZERO
	if _samples.size() < 2 or (bridged and _current.distance_to(_bridge_from) < BRIDGE_MIN_MOVE):
		return Vector2.ZERO
	# 느린 프레임 안에서 튕기고 뗐다: 손은 이미 멎어 창 끝이 비었으니 그만큼 앞까지 본다.
	var late := frame_gap if releasing and frame_gap > max_event_gap else 0.0
	if late > 0.0 and FlickOnset.run_before_gap(_samples, max_event_gap, rest_speed) > late_run:
		late = 0.0  # 느린 프레임 앞부터 오래 밀고 있었다: 튕김이 아니라 밀던 손가락
	var base := TouchTrail.point_at(_samples, time - flick_window - late)
	var dt := time - float(base[0])
	if late > 0.0:
		dt = minf(dt, flick_window)
	if dt <= 0.0:
		return Vector2.ZERO
	var delta: Vector2 = _current - (base[1] as Vector2)
	var dist := delta.length()
	if dist < 1.0:
		return Vector2.ZERO
	var speed := dist / dt
	# 직전 구간 속도 (실제 이동 경로 길이 기준: 방향을 꺾어도 작아지지 않음).
	var prev_speed := _speed_before(base)
	var rest_pace := speed
	if onset_judge:  # 멈춰 있던 앞부분을 뺀 빠르기 (멈췄다 튕기기의 속도 기준에)
		var began := TouchTrail.point_at(_samples, FlickOnset.find(_samples, delta / dist, time, flick_window, 0.0, rest_speed))
		if time - float(began[0]) >= MIN_BURST:
			rest_pace = maxf(speed, _current.distance_to(began[1]) / (time - float(began[0])))
	var turned := time - _last_flick_time <= chain_window and (delta / dist).dot(_last_flick_dir) < chain_max_dot
	var retouch := _retouch_chain and time - _last_flick_time <= retouch_chain_window + 0.3
	var chained := (turned or retouch) and not aiming
	# 걷는 중(판정 두 구간 안에 손가락이 최고 속도 거리 밖에 있었다)이면 멈춰 있었어도 쉬운 기준을 쓰지 않는다 (F2)
	# 이번 튕김 안에서 처음 최고 속도 거리를 넘은 것(멈춰 있다가 바로 튕김)은 걷기가 아니다: 판정 두 구간보다 먼저부터 밀고 있었어야.
	var walking := rest_ignores_full_push and time - _full_push_time <= flick_window * 2.0
	walking = walking and _full_since <= time - flick_window * 2.0
	walking = walking or time - _aimed_at <= flick_window * 2.0
	var easy := ((prev_speed < rest_speed and not walking) or chained) and not aiming
	if onset_judge and not easy:  # 걷다가 짧고 빠르게 튕김: 앞의 느린 끌기를 뺀 빠르기
		var start := TouchTrail.point_at(_samples, FlickOnset.find(_samples, delta / dist, time, flick_window, onset_ratio, rest_speed))
		var burst: Vector2 = _current - (start[1] as Vector2)
		var burst_dt := time - float(start[0])
		if burst_dt >= MIN_BURST and burst.length() / burst_dt > speed:
			delta = burst
			dist = burst.length()
			speed = dist / burst_dt
			prev_speed = _speed_before(start)
	var need_dist := rest_min_distance if easy else move_min_distance
	var need_speed := rest_min_speed if easy else move_min_speed
	if aiming:  # 급가속 조건도 함께 (아래 not easy): 조준을 돌리던 속도에서 확 빨라져야 내닫기
		need_dist = charge_min_distance
		need_speed = charge_min_speed
	elif retouch and not turned:
		need_dist = retouch_min_distance
		need_speed = retouch_min_speed
	elif chained:
		need_dist = chain_min_distance
		need_speed = chain_min_speed
	var scale := flick_scale if easy and not chained else move_flick_scale  # 멈췄다 튕기기만 flick_scale (easy는 조준 중 아님)
	need_dist *= scale
	need_speed *= maxf(scale, rest_speed_floor) if easy and not chained else scale
	if not easy and not aiming and time - _aimed_at > flick_window * 2.0:
		if sharp_speed > 0.0 and dist >= sharp_dist and TouchTrail.peak_speed(_samples, time, flick_window, MIN_BURST) >= sharp_speed \
				and (sharp_rise <= 0.0 or TouchTrail.peak_rise(_samples, time, flick_window, 0.033) >= sharp_rise):
			need_dist = sharp_dist
			need_speed = 0.0
	elif easy and not chained:
		speed = rest_pace
	elif retouch and regrip_floor > 0.0:
		speed = rest_pace
		need_speed *= maxf(regrip_floor / scale, 1.0)
	var check := {"dist": dist, "speed": speed, "need": need_speed, "prev": prev_speed, "result": ""}
	var reason := ""
	if dist < need_dist:
		reason = "거리 부족"
	elif speed < need_speed:
		reason = "속도 부족"
	elif not easy and flick_burst_ratio > 0.0 and speed < prev_speed * flick_burst_ratio:
		reason = "급가속 부족"
	elif aiming and _current.distance_to(held) - (base[1] as Vector2).distance_to(held) < charge_min_outward * move_flick_scale:
		reason = "조준 돌리기"
	if reason != "":
		if dist >= need_dist * 0.5 or (releasing and dist >= 20.0):
			check["result"] = reason + ("" if easy else " (이동 중)")
			last_check = check
		return Vector2.ZERO
	_before_flick = {"time": _last_flick_time, "dir": _last_flick_dir, "retouch": _retouch_chain}
	_last_flick_time = time
	_stroke_flick_time = time
	_retouch_chain = false
	var dir := delta / dist
	_last_flick_dir = dir
	check["result"] = "플릭"
	last_check = check
	flicked.emit(dir)
	return dir
