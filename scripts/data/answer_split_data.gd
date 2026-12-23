class_name AnswerSplitData
extends Resource
## 답 물건 나눠 치기 (12-23 메인 "해룡참 완전 사기, 와키 깃발 그냥 다 쓸어버림"): 한 번의 넓은 베기가 답 물건(와키 군기·모용희 도장 …)을
## 여럿 함께 못 쓸게 — 겨눈 것 하나는 온 피해, 나머지 답 물건은 이 몫(share)만. 졸병·대장 몸엔 안 걸린다. 규칙은 AnswerSplit.

const PATH := "res://data/combat/answer_split.tres"
static var _default: AnswerSplitData

## 겨눈 것 말고 같은 베기에 맞은 답 물건이 받는 피해 몫 (1 = 나누지 않음).
@export_range(0.0, 1.0, 0.01) var share: float = 0.35


static func get_default() -> AnswerSplitData:
	if _default == null:
		_default = load(PATH) as AnswerSplitData
	return _default
