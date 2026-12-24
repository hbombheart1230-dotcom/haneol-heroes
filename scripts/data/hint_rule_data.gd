class_name HintRuleData
extends Resource
## 난이도마다 안내의 양 (HintRule, 사용자 12-24). 순번 0 보통 · 1 어려움 · 2 지옥. 붉은 예고·묶인 모습·답 물건의 표시·소리는 여기 밖 (늘 그대로).

## 이 난이도부터 디버프의 글("내달려 끊어라")은 처음 보는 기술에만.
@export var word_first_from: int = 1
## 이 난이도부터 필살의 답 글("도장 곁에 가서 쳐라")은 처음 보는 필살에만, 그 뒤엔 상태(남은 수)만.
@export var answer_first_from: int = 2
## 걸린 뒤 화살촉이 뜨는 초. 음수 = 안 나옴 (처음 보는 기술이면 바로 나옴).
@export var arrow_wait: PackedFloat32Array = PackedFloat32Array([0.0, 1.0, -1.0])
## 기다렸다 뜨는 화살촉이 짙어지는 초.
@export var arrow_in: float = 0.1
