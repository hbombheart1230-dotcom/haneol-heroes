class_name LogRollData
extends Resource
## 띠를 따라 구르는 통나무 수치 (LogRollMark 판정 · LogRollFx 그림, 37 4군 족장 통나무 굴리기): 크기·빠르기·색.

## 통나무 길이 ÷ 띠 폭, 반지름(px).
@export var long_k: float = 0.98
@export var radius: float = 31.0
## 구르는 빠르기(px/초). 치는 순간 띠의 시작에 있다. 몸을 지나는 때가 곧 맞는 때라, 바꾸면 피할 틈도 바뀐다.
@export var speed: float = 1150.0
## 치기 이만큼(초) 전부터 띠 밖에서 굴러 오고, 띠를 다 지난 뒤 이만큼(초) 더 구르다 fade초에 사라진다.
@export var lead: float = 0.42
@export var after: float = 0.1
@export var fade: float = 0.12
## 튀는 높이(px)와 한 번 튀는 거리(px).
@export var hop: float = 11.0
@export var hop_px: float = 190.0
@export_group("색")
@export var bark: Color = Color(0.43, 0.27, 0.15)
@export var wood: Color = Color(0.93, 0.75, 0.48)
@export var ink: Color = Color(0.07, 0.05, 0.035)


## 치는 순간부터 잰 t초(전이면 음수)에 통나무가 있는 곳 (순수): 띠 가운데에서 구르는 쪽으로 잰 px. 0초 = 띠의 시작.
func at(t: float, band: float) -> float:
	return speed * t - band * 0.5


## 띠를 처음부터 끝까지 구르는 초 (순수).
func span(band: float) -> float:
	return band / maxf(speed, 1.0)


## 그때의 진하기 (순수): 띠 안에서는 늘 꽉 찬다.
func alpha(t: float, band: float) -> float:
	var gone := span(band) + after + fade
	if t < -lead or t > gone:
		return 0.0
	return minf(clampf((t + lead) / fade, 0.0, 1.0), clampf((gone - t) / fade, 0.0, 1.0))
