class_name MoveBody
extends RefCounted
## 달릴 때 몸무게 계산 (순수 로직, MoveBodyData): 출발 숙임·멈춤 젖힘·걸음 떠오름과 눌림. PlayerPose가 그림에 입힌다.
## 걸음 박자는 PlayerGroundFx(먼지·발소리)와 같은 셈 (step_rate, 같은 문턱) → 디딤과 소리가 맞는다.

var data: MoveBodyData
## 걸음 진행 0 → 1 (0 = 발이 닿는 순간), 지금까지 디딘 수.
var phase: float = 0.0
var steps: int = 0
var _start: float = 0.0
var _stop: float = 0.0
var _dir := Vector2.RIGHT
var _input := false
var _stepping := false


func _init(d: MoveBodyData) -> void:
	data = d


## 처음 상태로 (구역 건너뛰기 Player.halt): 숙임·젖힘·걸음이 새 자리로 이어지지 않게.
func reset() -> void:
	phase = 0.0
	_start = 0.0
	_stop = 0.0
	_input = false
	_stepping = false


## 달리기 한 바퀴(구운 시트 run 길이) × 지금 동작 배율로 초당 디딤 수.
static func step_rate(h: HeroData, anim_speed: float, steps_per_cycle: int) -> float:
	var sheet := h.sprite_sheet if h else null
	var i := sheet.anim_names.find("run") if sheet else -1
	var ok := i >= 0 and i < sheet.frame_counts.size() and i < sheet.fps.size()
	var cycle := sheet.frame_counts[i] / maxf(sheet.fps[i], 1.0) if ok else 0.5
	return anim_speed * maxf(steps_per_cycle, 1) / maxf(cycle, 0.05)


## has_input: 손가락이 이동을 누르고 있나, vel: 걷는 속도, top: 최고 속도, rate: 초당 디딤 수.
func tick(delta: float, has_input: bool, vel: Vector2, top: float, rate: float, dashing: bool) -> void:
	var ratio := vel.length() / maxf(top, 1.0)
	if has_input and not _input and not dashing:
		_start = data.start_time
		_stop = 0.0
	elif _input and not has_input and ratio > data.stop_min_ratio and not dashing:
		_stop = data.stop_time
		_start = 0.0
	_input = has_input
	if vel.length() > 1.0:
		_dir = vel.normalized()
	_start = maxf(_start - delta, 0.0)
	_stop = maxf(_stop - delta, 0.0)
	_stepping = not dashing and ratio >= data.min_ratio
	if not _stepping:
		phase = 0.0
		return
	phase += delta * rate
	if phase >= 1.0:
		phase -= 1.0
		steps += 1


func _env(left: float, total: float) -> float:
	return sin(PI * (1.0 - left / maxf(total, 0.001))) if left > 0.0 else 0.0


## 몸 기울기(라디안, 발 기준): 출발은 가는 쪽으로, 멈춤은 반대로. 화면 가로 성분만큼 (위아래로 갈 땐 앞뒤 밀림이 대신).
func lean() -> float:
	var deg := data.start_lean_deg * _env(_start, data.start_time) - data.stop_lean_deg * _env(_stop, data.stop_time)
	return deg_to_rad(deg) * _dir.x


## 몸 밀림(px): 출발 때 가는 쪽으로 + 걸음 사이 떠오름.
func offset() -> Vector2:
	var o := _dir * data.start_px * _env(_start, data.start_time)
	if _stepping:
		o.y -= data.bob_px * sin(PI * phase)
	return o


## 디딘 순간 눌림 배율.
func squash() -> Vector2:
	if not _stepping:
		return Vector2.ONE
	var k := clampf(1.0 - phase / maxf(data.squash_part, 0.01), 0.0, 1.0)
	var d := (1.0 - data.step_squash) * k * k
	return Vector2(1.0 + d * 0.5, 1.0 - d)
