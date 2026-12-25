class_name GruntSquadData
extends Resource
## 떠돌이 졸병의 작은 대형 (GruntSquads, 사용자 12-25 "규칙없이 다 달려들어서"): 몇씩 모여 둘레에 활꼴로 서서 돌고, 한 무리씩 들어와 친 뒤
## 물러난다. 이 난이도 단계부터 (-1 = 끔, 예전처럼 저마다 곧장).
@export var level: int = -1
## 기다리는 활꼴(count = 한 무리 최대)과 들어왔을 때의 활꼴. 쓰는 값: count·shape·spacing·radius.
@export var wait: FormationData
@export var inside: FormationData
## 기다리는 줄은 영웅이 far(px)보다 멀면 다가오고 near보다 가까우면 물러난다. 그 사이면 버티고 선다. 빠르기 (px/초).
@export var near: float = 215.0
@export var far: float = 330.0
@export var advance: float = 180.0
@export var retreat: float = 110.0
## 기다리며 옆으로 옮기는 걸음 (px/초). 줄끼리 겹치면 비켜서는 빠르기 (px/초), 생성기 대형 줄의 반 너비로 보는 값 (px).
@export var drift: float = 26.0
@export var aside: float = 260.0
@export var line_half: float = 170.0
## 들어온 무리가 영웅을 따라가는 늦음(초).
@export var lag: float = 0.15
## 이만큼(px) 안이면 자리에 가까워 느려지고, 이 각(라디안) 넘게 옆이면 영웅을 가로지르지 않고 둘레로 돈다.
@export var arrive: float = 40.0
@export var around: float = 0.7
## 다 섰다고 보는 자리 오차 평균(px), 못 서도 이만큼(초) 지나면 들어간다.
@export var formed: float = 80.0
@export var wait_max: float = 2.5
## 들어온 무리: 모두 한 번씩 치면 물러난다. 적어도·길어도 이만큼(초). 다음 무리까지 사이(초).
@export var in_min: float = 0.6
@export var in_max: float = 2.6
@export var gap: float = 0.15
## 영웅이 기다리는 무리에 이만큼(px) 안으로 파고들면 그 무리가 바로 맞선다.
@export var pressed: float = 125.0
## 뒤로 빠지는 빠르기 몫.
@export var back_k: float = 0.6
## 맞은 지 이만큼(초) 안인 적은 자리로 빠지지 않고 예전처럼 다가선다 (연타가 이어지는 맛).
@export var hit_stay: float = 0.8
## 떠돌이 졸병끼리 벌리는 간격 (px, 서로 밀어내는 반경의 바닥)과 기다릴 때 밀어내는 세기 (달리는 힘 = 1).
@export var body_gap: float = 60.0
@export var body_push: float = 2.0
## 영웅 둘레를 돌 때 바깥·안쪽으로 고쳐 가는 폭(px).
@export var band: float = 60.0
## 이만큼(초) 안에 칠 수 있으면 준비된 것으로 보고, 무리의 절반이 준비되면 들어간다. 가장 가까운 졸병이 이 거리(px) 안일 때만.
@export var lead: float = 0.5
@export var reach: float = 420.0

const DEFAULT_PATH := "res://data/enemies/grunt_squads.tres"
static var _default: GruntSquadData


static func get_default() -> GruntSquadData:
	if _default == null:
		_default = load(DEFAULT_PATH)
	return _default
