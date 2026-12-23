class_name TouchTrail
extends RefCounted
## 손가락 샘플 [시각, 자리, 이어짐 간격] 목록에서 자리·경로·빠르기를 어림한다 (순수 로직, TouchMoveInput에서 나눔).


## 시각 t의 손가락 [시간, 위치]를 샘플에서 추정한다. (시간은 추정에 쓴 유효 시각)
## - t가 첫 샘플보다 이르면 첫 샘플 그대로.
## - t 전후 샘플 간격이 max_event_gap 이하이면 손가락이 계속 움직이던 중이므로 선형 보간
##   (연속 이동의 속도를 부풀리지 않음).
## - 간격이 그보다 크면 그 사이에 이벤트가 없었다 = 손가락이 정지해 있었다.
##   다음 샘플 직전 max_event_gap 동안만 움직였다고 본다 (정지 후 첫 플릭을 놓치지 않음).
static func point_at(samples: Array, t: float) -> Array:
	var first: Array = samples[0]
	if t <= float(first[0]):
		return first
	for i in range(samples.size() - 2, -1, -1):
		var s0: Array = samples[i]
		var t0 := float(s0[0])
		if t0 > t:
			continue
		var s1: Array = samples[i + 1]
		var t1 := float(s1[0])
		var gap := float(s1[2])
		if t1 - t0 <= gap:
			var w := clampf((t - t0) / maxf(t1 - t0, 0.000001), 0.0, 1.0)
			return [t, (s0[1] as Vector2).lerp(s1[1] as Vector2, w)]
		return [maxf(t, t1 - gap), s0[1]]
	return samples[samples.size() - 1]


## 두 추정점 [시간, 위치] 사이 손가락이 실제로 지나간 경로 길이.
static func path_length(samples: Array, from: Array, to: Array) -> float:
	var t0 := float(from[0])
	var t1 := float(to[0])
	var last: Vector2 = from[1]
	var total := 0.0
	for smp in samples:
		var t := float(smp[0])
		if t > t0 and t < t1:
			total += last.distance_to(smp[1] as Vector2)
			last = smp[1]
	return total + last.distance_to(to[1] as Vector2)


## 마지막 0.03초의 빠르기 (px/초).
static func velocity(samples: Array) -> Vector2:
	var last: Array = samples[-1]
	var from := point_at(samples, float(last[0]) - 0.03)
	var dt := float(last[0]) - float(from[0])
	return ((last[1] as Vector2) - (from[1] as Vector2)) / dt if dt > 0.004 else Vector2.ZERO


## 마지막 span초 안에서 가장 빨랐던 win초의 빠르기 (px/초).
static func peak_speed(samples: Array, now: float, span: float, win: float) -> float:
	var best := 0.0
	for i in range(samples.size() - 1, 0, -1):
		var t := float(samples[i][0])
		if t < now - span:
			break
		var from := point_at(samples, t - win)
		var dt := t - float(from[0])
		if dt >= win * 0.9:
			best = maxf(best, (samples[i][1] as Vector2).distance_to(from[1]) / dt)
	return best


## 마지막 span초 안에서 가장 가파르게 빨라진 정도 (px/초²): 이어진 두 win초의 빠르기(벡터) 차이. 튕김은 짧아도 가파르고, 방향 전환은 길어도 완만하다.
static func peak_rise(samples: Array, now: float, span: float, win: float) -> float:
	var best := 0.0
	for i in range(samples.size() - 1, 0, -1):
		var t := float(samples[i][0])
		if t < now - span:
			break
		var mid: Vector2 = _at(samples, t - win)
		best = maxf(best, ((samples[i][1] as Vector2) - mid * 2.0 + _at(samples, t - win * 2.0)).length() / (win * win))
	return best


static func _at(samples: Array, t: float) -> Vector2:
	return point_at(samples, t)[1]
