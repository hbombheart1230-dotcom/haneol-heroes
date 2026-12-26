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
## 다 섰다고 보는 자리 오차 평균(px), 다 못 서도 이만큼(초) 지나면 선 만큼으로 들어간다 (길면 먼 데서 쏘는 세종에게 줄에서 죽는다: 4군 12-26).
@export var formed: float = 80.0
@export var wait_max: float = 1.2
## 난이도별 [보통, 어려움, 지옥]: 앞 무리에 안 친 졸병이 next_left 이하로 남거나 들어온 지 next_after(초)가 지나면 다음 무리가 들어온다.
## most = 한 번에 들어와 있는 무리 수, split = 함께 들어오는 두 무리 사이의 가장 작은 각(라디안, 0 = 한 무리씩).
@export var next_left: PackedFloat32Array = PackedFloat32Array([2.0, 3.0, 3.0])
@export var next_after: PackedFloat32Array = PackedFloat32Array([1.0, 0.8, 0.8])
@export var most: PackedFloat32Array = PackedFloat32Array([2.0, 3.0, 4.0])
@export var split: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 1.6])
## 졸병 하나가 예고를 시작하면 다른 졸병은 이만큼(초) 뒤에 시작한다 (한순간에 겹치지 않고 차례로).
@export var beat: PackedFloat32Array = PackedFloat32Array([0.05, 0.05, 0.05])
## 짝이 될 무리가 설 때까지 기다리는 가장 긴 초, 짝이 될 줄끼리 벌어지는 빠르기(px/초).
@export var pair_wait: float = 1.2
@export var spread: float = 90.0
@export var split_slack: float = 0.2  # 줄은 split보다 이만큼 더 벌어져 선다
## 앞 무리가 있을 때 새 무리는 들어가 설 자리의 이 몫이 비어야 들어온다 (구석에서 뒤엉키지 않게).
@export var room: float = 0.6
## 들어온 무리: 모두 한 번씩 치면 물러난다. 적어도·길어도 이만큼(초). 아무도 없을 때 다음 무리까지 사이(초).
@export var in_min: float = 0.6
@export var in_max: float = 2.6
@export var gap: float = 0.15
## 안전장치: 졸병이 far(px) 안에 quiet_men 이상인데 quiet초 동안 아무도 예고를 시작하지 않으면, 칠 수 있는 무리를 차례를 앞당겨 들인다 (0 = 끔).
## 그래도 조용하면 quiet_step초마다 하나 더. 함께 들어와 있는 무리는 most보다 하나까지만 더.
@export var quiet: float = 1.6
@export var quiet_men: int = 3
@export var quiet_step: float = 0.6
## 설 자리가 없으면 (구석) 자리를 기다리는 것이 먼저다: 이만큼(초) 조용할 때까지는 줄에 두고, 그 뒤에는 더 들이지 않고 앞 무리와 바꾼다.
@export var quiet_swap: float = 2.4
## 영웅이 기다리는 무리에 이만큼(px) 안으로 파고들면 그 무리가 바로 맞선다. 기다리기 시작한 지 settle초 뒤부터 (막 물러난 무리가 곧장 되돌아오지 않게).
@export var pressed: float = 125.0
@export var settle: float = 1.5
## 앞 무리가 파고든 무리보다 이만큼(px) 넘게 멀면 둘을 바꾼다.
@export var swap: float = 60.0
## 뒤로 빠지는 빠르기 몫.
@export var back_k: float = 0.6
## 맞은 지 이만큼(초) 안인 적은 자리로 빠지지 않고 예전처럼 다가선다 (연타가 이어지는 맛).
@export var hit_stay: float = 0.8
## 막 맞은 적은 이만큼(초) 뒤에나 칠 수 있는 것으로 친다 (차례가 그 적을 기다리지 않게). 진짜 쿨다운은 그대로.
@export var beaten: float = 9.0
## 소식이 끊긴 적을 빼는 초, 자리를 부탁한 적(ask_place)이 다시 안 부르면 놓는 초.
@export var silent: float = 3.0
@export var guest_hold: float = 0.5
## 떠돌이 졸병끼리 벌리는 간격 (px, 서로 밀어내는 반경의 바닥)과 기다릴 때 밀어내는 세기 (달리는 힘 = 1).
@export var body_gap: float = 60.0
@export var body_push: float = 2.0
## 영웅 둘레를 돌 때 바깥·안쪽으로 고쳐 가는 폭(px).
@export var band: float = 60.0
## 이만큼(초) 안에 칠 수 있으면 준비된 것으로 보고, 무리의 ready_part 몫이 준비되면 들어간다 (쿨다운이 긴 전장에서도 차례가 끊기지 않게). 가장 가까운 졸병이 이 거리(px) 안일 때만.
@export var lead: float = 0.5
@export var ready_part: float = 0.25
@export var reach: float = 420.0

## 지금 판의 고른 난이도 (0 보통, 1 어려움, 2 지옥). GruntSquads.report가 넣는다.
var mode := 0

const DEFAULT_PATH := "res://data/enemies/grunt_squads.tres"
static var _default: GruntSquadData


static func get_default() -> GruntSquadData:
	if _default == null:
		_default = load(DEFAULT_PATH)
	return _default


## 난이도별 값 하나 (표보다 높은 난이도는 마지막 값).
func at(by_mode: PackedFloat32Array) -> float:
	return by_mode[clampi(mode, 0, by_mode.size() - 1)]
