class_name PalisadeLineData
extends SetPieceSceneData
## 대마도 (33 → 37): 새끼줄로 엮은 통나무 목책 토막이 졸병 발밑에서 먼저 솟고, 옆으로 이어져 울타리 세 줄이 된다. 튕긴 졸병이 떨어지는 때에 목책 틈의 조선 군사가 찌르고 벤다.
## 줄의 때는 판정과 같은 획 (BattleEventData.sweep.strokes, 획 하나 = 줄 하나). 때 u는 AllyShow와 같다 (큰 타 = 0). 모두 적·영웅 몸 아래 층.

@export var wood: SetPieceCrowdData  ## 목책 토막 시트 (칸 = 다른 토막). size = 한 칸의 크기, foot = 밑동
@export var wood_color: Color = Color(1.0, 0.98, 0.95)  ## 무대 바닥 색 보정을 받은 위에 곱하는 빛
@export var wood_mean: Color = Color(0.48, 0.342, 0.205)  ## 시트의 평균 색 (tools/art로 잼): 바닥 보정(FloorGrade)이 이 색을 바꾸는 만큼 나무도 바꾼다
@export_range(0.0, 1.0) var graded: float = 0.5  ## 바닥 보정을 받는 몫: 다 받으면 나무가 풀빛으로 탁해진다
@export var cuts: Array[PackedVector2Array] = []  ## 칸마다 말뚝 사이를 가르는 금 (x = 칸 맨 위에서, y = 땅에서의 가로 몫): 말뚝이 저마다 솟는다
@export var stagger: float = 0.035  ## 말뚝마다 어긋나 솟는 시간
@export var crack: float = 0.09  ## 땅이 먼저 갈라져 부푸는 시간
@export var shade: Vector3 = Vector3(1.0, 0.21, 0.6)  ## 밑동 그림자: 폭·높이 (토막의 몫), 진하기
@export var shade_at: Vector2 = Vector2(6.0, -9.0)  ## 그림자 가운데: 흙 밑으로 처지지 않고 빛 반대쪽(오른쪽)으로 조금 (12-29)
@export var low_cell: int = 4  ## 말뚝 셋짜리 낮은 토막 (뒤에서 받치는 군사 앞, 줄에서 떨어진 졸병 밑)
@export var low_size: float = 1.25  ## 낮은 토막을 이만큼 키워 다른 토막과 말뚝 굵기·키를 맞춘다
@export var prop_room: Vector2 = Vector2(58, 96)  ## 큰 소품(부서진 배 등) 그림에 걸치면 안 세운다: 토막의 반폭과 키 (px). 소품 밑동보다 앞이면 선다
@export_range(0.0, 1.0) var ground: float = 0.87  ## 칸에서 통나무가 땅에 박히는 높이: 위 = 솟는 나무, 아래 = 갈라진 흙과 돌
@export_range(0.0, 1.0) var mound: float = 0.8  ## 흙무더기 조각이 시작하는 높이
@export var step: float = 112.0  ## 한 줄에서 토막 사이 (px)
@export var bend: float = 58.0  ## 줄에서 이만큼(px) 안에 선 졸병은 줄이 휘어 그 발밑으로 지나간다. 더 멀면 따로 낮은 토막
@export var ripple: float = 0.04  ## 졸병 밑 토막에서 옆 토막으로 번지는 시간 (토막 하나에)
@export var rise: float = 0.075  ## 솟는 시간
@export var overshoot: float = 0.14  ## 솟을 때 넘치는 몫 (튀었다 멈춤)
@export var settle: float = 0.16
@export var kick: float = 13.0  ## 솟는 동안 뒤로 누웠다 서는 각도 (도)
@export var lunge: Vector2 = Vector2(0.1, 0.22)  ## 큰 타에 다 같이 들썩이는 몫, 가라앉는 시간(초)
@export var sink: Vector3 = Vector3(0.66, 0.09, 0.12)  ## 스러지기: 아랫줄이 시작하는 때, 줄마다 늦은 몫, 한 줄 안에서 끝까지 번지는 시간
@export var sink_time: float = 0.2
@export var hero_room: Vector3 = Vector3(118.0, 60.0, 150.0)  ## 영웅 곁 토막을 세우지 않는 자리: 옆 · 위 · 아래 (px, 발 자리끼리)
@export var most: int = 44  ## 토막 수의 끝

@export_group("틈의 군사")
@export var guard: AmbushSceneData  ## 4군 매복의 군사와 걸음 그대로 (AmbushPlan·RunGait)
@export var blades: int = 4  ## 적을 맡아 찌르는 군사
@export var backs: int = 1  ## 목책 뒤에서 받치는 군사. 맡을 적이 모자라면 그만큼 는다
@export var late: float = 0.45  ## 졸병이 튕긴 뒤 칼이 닿기까지: 떨어지는 몸을 친다 (sweep.fell_toss.y보다 조금 짧게)
@export var behind: float = 20.0  ## 받치는 군사가 목책 뒤로 물러선 거리 (px)

@export_group("밑동에서 튀는 흙")
@export var soil: SetPieceCrowdData  ## 튀는 흙덩이 (여섯 칸: 솟음 → 떨어짐)
@export var soil_life: float = 0.42
@export var soil_color: Color = Color(1.0, 0.86, 0.68, 1.0)

@export_group("흙먼지")
@export var dust_tex: Texture2D
@export var dust: Vector2 = Vector2(150, 62)
@export var dust_life: float = 0.45
@export var dust_color: Color = Color(1.3, 1.2, 1.04, 0.7)


func painter() -> String:
	return "res://scripts/world/hazards/palisade_line_painter.gd"


func after_time() -> float:
	return maxf(sink.x + sink.y * 2.0 + sink.z + sink_time + stagger * 4.0, guard.after)


func warm_textures() -> Array[Texture2D]:
	return [wood.tex, soil.tex, guard.crowd.tex, guard.cut_tex, dust_tex]
