class_name RallyData
extends Resource
## 되찾기 (광개토 G안, 사용자 12-13 '묶음으로', 연구 docs/research/ggt_tank_12-13.md B):
## 맞은 피해의 ratio만큼이 체력 띠에 옅은 몫으로 남고, window초 안에 적을 때리면 준 피해 × per_hit만큼 그 몫에서 되찾는다.
## window가 지나면 옅은 몫은 fade초에 걸쳐 사라진다. 다시 맞으면 시간이 처음부터. HeroRally가 이 값을 읽는다.

## 맞은 피해 중 되찾을 수 있게 남는 몫 (0.5 = 절반).
@export_range(0.0, 1.0) var ratio: float = 0.5
## 맞은 뒤 되찾을 수 있는 시간(초).
@export var window: float = 2.5
## 준 피해 1당 되찾는 체력.
@export var per_hit: float = 0.3
## window가 지난 뒤 옅은 몫이 다 사라지는 시간(초).
@export var fade: float = 1.0
## 우두머리·중간 우두머리를 때려 되찾을 때 곱 (우두머리 앞에서 맞고 버티기만 하는 것을 막는다).
@export_range(0.0, 1.0) var boss_mult: float = 0.5
## 이 원인으로 맞은 피해는 남기지 않는다 (HitLog 원인 이름, 예: 대장 큰 한 방). 비면 모두 남김.
@export var skip_causes: Array[StringName] = []
## 체력 띠 위 옅은 몫 색 (빨강·금색 아님: 옅은 옥빛 한지).
@export var color: Color = Color(0.78, 0.9, 0.84, 0.55)
