class_name PilsalSweepData
extends Resource
## 필살 마지막 타 = 칼에 불을 붙여 치켜들고 한 번 크게 휘두름 (12-24 사용자 "소다 필살기는 뭐가 때리는 거야?", PilsalFireSweep).
## 범위(PilsalShape FAN: 등 뒤만 산다)는 그대로 — 여기는 그림만. 불길은 칼이 지나가는 차례로 번지고, 칠 때 불 머리가 영웅 자리를 지난다.

## 휘두르는 불길 (판정 부채 그대로의 각). draw = 한쪽 끝에서 다른 쪽 끝까지 가는 초 (절반이 치기 앞).
@export var ribbon: FlowRibbonData
## 불길의 바깥 끝 (꼭짓점에서 px): 화면을 채우게.
@export var radius: float = 560.0
## 칼이 지나가는 차례로 터지는 폭발: 하나의 꼴, 수, 꼭짓점에서의 거리·크기 (px).
@export var pop: FlowBurstData
@export var pops: int = 5
@export var pop_at: float = 255.0
@export var pop_px: float = 86.0
## 칼에 붙는 불: 색, 높이 (칼 길이의 몫). 칼끝 자리는 칼끝 띠 자료(BladeTrailData.enemies)의 뼈·끝을 같이 쓴다.
@export var blade: FlowPaletteData
@export var blade_h: float = 0.55
## 쓸고 가는 쪽 (겨눈 쪽 기준, -1 = 오른손에서 왼쪽으로).
@export var side: float = -1.0
## 불이 붙는 소리, 휘두르는 소리.
@export var light_sfx: StringName = &"mat_fire"
@export var swing_sfx: StringName = &"w_heavy"
