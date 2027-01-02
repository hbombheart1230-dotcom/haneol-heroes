class_name FramePace
extends RefCounted
## 화면 박자에 맞춰 그림을 내보낼 때를 고르는 셈 (순수 계산, 40 성능 계획 4번 docs/research/perf_plan_40.md).
## Engine.max_fps = 60의 잠은 시계만 본다 → 화면이 그림을 가져가는 때(마감)와 어긋나게 흘러, 마감 언저리에 걸린 동안
## 그림 하나가 화면 1번·3번씩 보인다 (120Hz). 여기서는 마감보다 늘 margin만큼 앞에서 내보낸다. 시각은 모두 마이크로초(Time.get_ticks_usec).
## 늦은 틀은 기다리지 않고 바로 낸다, 그 뒤엔 예전 박자로 돌아간다 (엔진의 max_fps와 같은 규칙).

## 화면 한 번의 길이. 0 = 아직 모름.
var period := 0.0
## 그림 하나에 화면 몇 번 (120Hz 2, 60Hz 1).
var per_frame := 0
## 내보낼 자리의 기준 시각 (이 시각 + period의 배수가 모두 알맞은 자리).
var _base := 0.0
var _target := -1.0


## 화면 hz에서 cap을 고르게 나눌 수 있으면 화면 횟수, 아니면 0.
static func split(hz: float, cap: int) -> int:
	if hz <= 0.0 or cap <= 0:
		return 0
	var n := roundi(hz / cap)
	return n if n >= 1 and absf(hz / n - cap) <= cap * 0.03 else 0


## 화면 박자를 새로 안다: vsync = 화면이 바뀐 시각, lead = 그보다 얼마 앞이 마감인지, margin = 마감에서 더 띄울 여유.
func set_grid(vsync: float, hz: float, cap: int, lead: float, margin: float) -> bool:
	per_frame = split(hz, cap)
	if per_frame == 0:
		period = 0.0
		_target = -1.0
		return false
	period = 1000000.0 / hz
	_base = vsync - lead - minf(margin, period * 0.5)
	return true


## 지금(now) 그리기가 끝났다 → 몇 마이크로초 기다렸다 내보낼지.
func wait(now: float) -> int:
	if period <= 0.0:
		return 0
	var step := period * per_frame
	if _target >= 0.0:
		_target = _snap(_target + step)
	if _target < 0.0 or _target > now + step * 1.25:  # 처음이거나 시계가 튀었다
		_target = _base + ceilf((now - _base) / period) * period
	if now >= _target:
		if now - _target > step:  # 한 그림 넘게 늦음: 밀린 것을 몰아 내지 않는다
			_target = _base + floorf((now - _base) / period) * period
		return 0
	return int(_target - now)


func reset() -> void:
	period = 0.0
	_target = -1.0


## 가장 가까운 알맞은 자리 (박자가 조금씩 흘러도 따라간다).
func _snap(t: float) -> float:
	return _base + roundf((t - _base) / period) * period
