class_name HitLean
extends RefCounted
## 맞은 적장 한 몸의 기울기 (순수 계산, HitReaction이 들고 흐르게 한다): 지금 자세에서 새 쪽으로 휙 → 천천히 돌아옴.
## 연타는 처음부터 다시가 아니라 지금 자세에서 이어지고, 합쳐도 상한(HitLeanData.cap_deg)을 안 넘는다.

var _from := Vector2.ZERO
var _peak := Vector2.ZERO
var _from_step := Vector2.ZERO
var _peak_step := Vector2.ZERO
var _from_dip := 0.0
var _peak_dip := 0.0
var _in := 0.05
var _back := 0.3
var _sway := 0.0
var _t := INF
## 제 예고·치는 순간엔 줄여 보인다 (EnemyHitLean이 매번 정함): 기울기 배율, 반걸음 배율. 이미 넘어가 있던 몸도 예고가 시작되면 같이 준다.
var gate := 1.0
var feet := 1.0
## 온몸이 같이 기우는 몫 (이번 타의 줄).
var body := 0.0


## dir = 밀리는 쪽, k = 세기 배율 (거인·3타), down = 내려침, slow = 돌아오는 시간 배율.
func hit(dir: Vector2, row: HitLeanRow, big: bool, k: float, down: bool, d: HitLeanData, slow: float = 1.0) -> void:
	var a := deg_to_rad(minf((row.big_deg if big else row.basic_deg) * k, d.cap_deg))
	var peak := Vector2.ZERO if down else dir * a
	var dip := minf(a * d.dip_share, deg_to_rad(d.cap_deg)) if down else 0.0
	var step := dir * (row.big_step if big else row.basic_step) if not down else Vector2.ZERO
	var cur := _at(_from, _peak)
	if cur.dot(peak) > 0.0 and cur.length() > peak.length() * (1.0 - d.repeat_dip):  # 같은 쪽 거듭: 조금 되돌아왔다 다시
		_from = peak * (1.0 - d.repeat_dip)
	else:
		_from = cur.lerp(peak, d.snap)
	_from_step = _at(_from_step, _peak_step).lerp(step, d.snap)
	_from_dip = lerpf(_at(Vector2(_from_dip, 0.0), Vector2(_peak_dip, 0.0)).x, dip, d.snap)
	_peak = peak
	_peak_step = step
	_peak_dip = dip
	_in = maxf(d.in_time, 0.001)
	_back = maxf((row.big_back if big else row.basic_back) * slow, 0.01)
	_sway = row.sway if big else 0.0
	body = row.body_share
	_t = 0.0


## 네 발 몸: 온몸은 안 기운다. big이 아니면 발도 안 옮긴다 (이번 타에).
func plant(big: bool) -> void:
	body = 0.0
	if not big:
		_from_step = Vector2.ZERO
		_peak_step = Vector2.ZERO


func tick(delta: float) -> void:
	_t += delta


## 바쁘면 busy_mult로, 아니면 1로 — 한 걸음에 확 튀지 않게 옮긴다 (now면 바로).
func hush(on: bool, busy_mult: float, step: float, now: bool = false) -> void:
	var g := busy_mult if on else 1.0
	gate = g if now else move_toward(gate, g, step)
	feet = 0.0 if on else (1.0 if now else move_toward(feet, 1.0, step))


func active() -> bool:
	return _t < _in + _back


## 화면 쪽 × 라디안.
func value() -> Vector2:
	return _at(_from, _peak) * gate


## 몸 그림이 옮겨 간 px (자리·판정은 그대로).
func step() -> Vector2:
	return _at(_from_step, _peak_step) * feet


## 앞으로 숙인 각 (라디안, 내려침).
func dip() -> float:
	return _at(Vector2(_from_dip, 0.0), Vector2(_peak_dip, 0.0)).x * gate


func _at(from: Vector2, peak: Vector2) -> Vector2:
	if _t >= _in + _back:
		return Vector2.ZERO
	if _t < _in:
		return from.lerp(peak, _t / _in)
	var u := (_t - _in) / _back
	return peak * (1.0 - u * u * (3.0 - 2.0 * u)) * (cos(PI * _sway * u) if _sway > 0.0 else 1.0)
