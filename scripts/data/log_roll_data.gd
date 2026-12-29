class_name LogRollData
extends Resource
## 띠를 따라 구르는 통나무 수치 (LogRollFx, 37 4군 족장 통나무 굴리기): 크기·빠르기·색. 판정·예고(BossMarkData)는 건드리지 않는다.

## 통나무 길이 ÷ 띠 폭, 반지름(px).
@export var long_k: float = 0.98
@export var radius: float = 31.0
## 구르는 빠르기(px/초). 맞는 순간 띠 가운데(예고 자리)에 있다.
@export var speed: float = 1150.0
## 맞기 이만큼(초) 전부터 보이고, 맞은 뒤 이만큼(초) 더 구르다 fade초에 사라진다.
@export var lead: float = 0.42
@export var after: float = 0.4
@export var fade: float = 0.12
## 튀는 높이(px)와 한 번 튀는 거리(px).
@export var hop: float = 11.0
@export var hop_px: float = 190.0
@export_group("색")
@export var bark: Color = Color(0.43, 0.27, 0.15)
@export var wood: Color = Color(0.93, 0.75, 0.48)
@export var ink: Color = Color(0.07, 0.05, 0.035)


## 맞는 순간부터 잰 t초(전이면 음수)에 통나무가 간 거리 (순수): 0초에 0.
func at(t: float) -> float:
	return speed * t


## 그때의 진하기 (순수): 맞는 순간은 늘 꽉 찬다.
func alpha(t: float) -> float:
	if t < -lead or t > after + fade:
		return 0.0
	return minf(clampf((t + lead) / fade, 0.0, 1.0), clampf((after + fade - t) / fade, 0.0, 1.0))
