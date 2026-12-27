class_name RoadFxData
extends Resource
## 길을 따라 나는 효과 하나 (30, RoadFx): 돌진·당기기·옆 띠처럼 긴 네모가 맞는 기술. 그림 없이 셰이더로, 그리기 한 번.
## 거는 곳 = BossElementSet.roads {공격 종류: 이 자료} · BandPieceData.road (옆 띠).

enum Kind { CRACK, PULL }

const SHADERS: Array[Shader] = [preload("res://shaders/road_crack.gdshader"), preload("res://shaders/road_pull.gdshader")]

## 금 = 바닥이 조각난 얼음판이 된다 (이만주) · 당김 = 줄과 갈고리, 대장 손으로 모이는 바람결 (모용희).
@export var kind: Kind = Kind.CRACK
@export var palette: FlowPaletteData
## 길을 다 달리는 초, 온 수명 초.
@export var run: float = 0.2
@export var life: float = 0.62
## 둥근 판 하나 (필살의 끝, RoadFx.burst): 길이 아니라 맞는 자리를 덮는다.
@export var disc: bool = false
## 둥근 판의 반지름 ÷ 부르는 쪽이 준 거리 (맞는 반지름, 필살은 살 곳까지의 거리. 살 곳 줄은 그 1.15배부터라 1.1을 넘기지 않는다).
@export_range(0.5, 1.1) var cover: float = 1.0
## 이만큼(초)은 금 없는 온전한 얼음이다가 한꺼번에 깨진다 (0 = 생기며 깨짐).
@export var snap: float = 0.0
## 판의 몸이 제 색으로 차는 몫 (0 = 옅은 서리, 1 = 짙은 얼음).
@export_range(0.0, 1.0) var solid: float = 0.0
@export_group("양옆에서 솟았다 부서지는 조각")
## 조각 사이 px (0 = 없음), 높이 px (작은 것 ~ 큰 것).
@export var shard_gap: float = 0.0
@export var shard_px: Vector2 = Vector2(26, 54)
@export_group("당김")
## 눈송이 수.
@export var flakes: int = 0
## 줄·쇠의 색.
@export var rope: Color = Color(0.62, 0.53, 0.4)
@export var iron: Color = Color(0.34, 0.38, 0.45)


func shader() -> Shader:
	return SHADERS[kind]
