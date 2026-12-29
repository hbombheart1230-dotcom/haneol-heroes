class_name StageFlareData
extends Resource
## 불화살·포탄이 떨어진 자리에서 위로 솟는 불길 (StageFlareFx, 33). 겹은 뒤에서 앞 차례. 그림만 — 자리·때·판정은 사건 자료.

@export var layers: Array[FlareTonguesData] = []
## 함께 튀는 흙과 돌 (없으면 비움).
@export var bits: FlowBurstData


func life() -> float:
	var t := 0.0
	for l in layers:
		t = maxf(t, l.late + l.leave.y + l.loose.w)
	return t
