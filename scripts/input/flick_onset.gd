class_name FlickOnset
extends RefCounted
## 튕기기 시작점 찾기 (순수 로직, TouchMoveInput이 쓴다): 손가락이 지금 가는 쪽으로 빨라지기 시작한 때.
## 0.1초 창 평균만 보면 천천히 끌리다 확 튕긴 짧은 튕김은 앞의 느린 끌기가 섞여 속도가 깎인다.

## 한 이벤트 간격의 바닥(초): 같은 프레임에 온 두 자리의 속도가 터무니없이 커지지 않게.
const MIN_DT := 0.004
## 멈춘 손가락은 이벤트가 없다: 쉰 뒤 첫 이벤트는 한 프레임(약 20ms) 안에 움직이기 시작한 것.
const FIRST_MOVE := 0.02


## samples = [[시각, 자리, 이어짐 간격], ...]. dir = 튕기는 쪽. now에서 lookback초 앞까지만 본다.
## 이어지는 구간의 dir 쪽 속도가 max(floor_speed, 꼭대기 × ratio)보다 느려지는 곳이 시작점. 반환: 시각.
static func find(samples: Array, dir: Vector2, now: float, lookback: float, ratio: float, floor_speed: float) -> float:
	var peak := 0.0
	var speeds: PackedFloat32Array = []
	for i in range(1, samples.size()):
		var dt := maxf(_moving_time(samples, i), MIN_DT)
		var v := ((samples[i][1] as Vector2) - (samples[i - 1][1] as Vector2)).dot(dir) / dt
		speeds.append(v)
		if float(samples[i][0]) > now - lookback:
			peak = maxf(peak, v)
	var limit := maxf(floor_speed, peak * ratio)
	for i in range(samples.size() - 1, 0, -1):
		var t1 := float(samples[i][0])
		if t1 <= now - lookback:
			return now - lookback
		if speeds[i - 1] < limit:
			return t1
		if t1 - float(samples[i - 1][0]) > float(samples[i][2]):
			return t1 - _moving_time(samples, i)  # 이벤트가 없던 동안은 멈춰 있었다
	return maxf(float(samples[0][0]), now - lookback)


## 느린 프레임에 합쳐진 끌기(간격 min_gap 넘음) 앞에서 손가락이 이미 움직이던 시간(초). 그런 끌기가 없으면 0.
static func run_before_gap(samples: Array, min_gap: float, floor_speed: float) -> float:
	for i in range(samples.size() - 1, 1, -1):
		if float(samples[i][0]) - float(samples[i - 1][0]) > min_gap:
			var before := samples.slice(0, i)
			var end := float(before[-1][0])
			var dir := ((before[-1][1] as Vector2) - (before[0][1] as Vector2)).normalized()
			return end - find(before, dir, end, 0.2, 0.0, floor_speed)
	return 0.0


## i번째 샘플 앞에서 손가락이 움직인 시간: 이어진 끌기면 두 샘플 사이, 쉬다 움직였으면 한 프레임 (느린 프레임이면 그 길이까지).
static func _moving_time(samples: Array, i: int) -> float:
	var dt := float(samples[i][0]) - float(samples[i - 1][0])
	var gap := float(samples[i][2])
	if dt <= gap:
		return dt
	return FIRST_MOVE if gap <= 0.0501 else gap
