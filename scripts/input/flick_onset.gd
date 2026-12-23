class_name FlickOnset
extends RefCounted
## 튕기기 시작점 찾기 (순수 로직, TouchMoveInput이 쓴다): 손가락이 지금 가는 쪽으로 빨라지기 시작한 때.
## 0.1초 창만 보면 (1) 튕김이 0.1초보다 길 때 제 앞부분이 '걷던 속도'로 세어져 멈춤 기준 대신 이동 기준을 받고,
## (2) 천천히 끌리다 확 튕긴 짧은 튕김은 앞의 느린 끌기가 섞여 속도가 깎인다 (뻑뻑한 필름에서 둘 다 잦다).

## 한 이벤트 간격의 바닥(초): 같은 프레임에 온 두 자리의 속도가 터무니없이 커지지 않게.
const MIN_DT := 0.004


## samples = [[시각, 자리, 이어짐 간격], ...]. dir = 튕기는 쪽. now에서 lookback초 앞까지만 본다.
## 이어지는 구간의 dir 쪽 속도가 max(floor_speed, 꼭대기 × ratio)보다 느려지는 곳이 시작점. 반환: 시각.
static func find(samples: Array, dir: Vector2, now: float, lookback: float, ratio: float, floor_speed: float) -> float:
	var peak := 0.0
	var speeds: PackedFloat32Array = []
	for i in range(1, samples.size()):
		var dt := maxf(float(samples[i][0]) - float(samples[i - 1][0]), MIN_DT)
		var v := ((samples[i][1] as Vector2) - (samples[i - 1][1] as Vector2)).dot(dir) / minf(dt, samples[i][2])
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
			return t1 - float(samples[i][2])  # 이벤트가 없던 동안은 멈춰 있었다
	return maxf(float(samples[0][0]), now - lookback)
