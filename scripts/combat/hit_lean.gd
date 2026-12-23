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


## dir = 밀리는 쪽, k = 세기 배율 (거인·바쁨), down = 내려침, feet = 반걸음도 (예고 중이면 false), slow = 돌아오는 시간 배율.
func hit(dir: Vector2, row: HitLeanRow, big: bool, k: float, down: bool, feet: bool, d: HitLeanData, slow: float = 1.0) -> void:
	var a := deg_to_rad(minf((row.big_deg if big else row.basic_deg) * k, d.cap_deg))
	var peak := Vector2.ZERO if down else dir * a
	var dip := a * d.dip_share if down else 0.0
	var step := dir * (row.big_step if big else row.basic_step) if feet and not down else Vector2.ZERO
	_from = value().lerp(peak, d.snap)
	_from_step = self.step().lerp(step, d.snap)
	_from_dip = lerpf(self.dip(), dip, d.snap)
	_peak = peak
	_peak_step = step
	_peak_dip = dip
	_in = maxf(d.in_time, 0.001)
	_back = maxf((row.big_back if big else row.basic_back) * slow, 0.01)
	_sway = row.sway if big else 0.0
	_t = 0.0


func tick(delta: float) -> void:
	_t += delta


func active() -> bool:
	return _t < _in + _back


## 화면 쪽 × 라디안.
func value() -> Vector2:
	return _at(_from, _peak)


## 몸 그림이 옮겨 간 px (자리·판정은 그대로).
func step() -> Vector2:
	return _at(_from_step, _peak_step)


## 앞으로 숙인 각 (라디안, 내려침).
func dip() -> float:
	return _at(Vector2(_from_dip, 0.0), Vector2(_peak_dip, 0.0)).x


func _at(from: Vector2, peak: Vector2) -> Vector2:
	if _t >= _in + _back:
		return Vector2.ZERO
	if _t < _in:
		return from.lerp(peak, _t / _in)
	var u := (_t - _in) / _back
	return peak * (1.0 - u * u * (3.0 - 2.0 * u)) * (cos(PI * _sway * u) if _sway > 0.0 else 1.0)
