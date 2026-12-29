class_name HintRuleData
extends Resource
## 난이도마다 안내의 양 (HintRule, 사용자 12-24). 순번 0 보통 · 1 어려움 · 2 지옥. 붉은 예고·묶인 모습·답 물건의 표시·소리는 여기 밖 (늘 그대로).

## 이 난이도부터 디버프의 글("내달려 끊어라")은 처음 보는 기술에만.
@export var word_first_from: int = 1
## 이 난이도부터 필살의 답 글("도장 곁에 가서 쳐라")은 처음 보는 필살에만, 그 뒤엔 상태(남은 수)만.
@export var answer_first_from: int = 2
## 이 대장들(EnemyData.id)의 필살 글은 풀 때까지만 (12-25 사용자 "매번 문제 답이 나오네"): 한 번 풀면 이 기기에서 다시 안 나온다.
## 지옥(answer_first_from부터)은 위 규칙 그대로 처음 한 번만. 열두 대장 공통으로 쓸 수 있는 자리 — 지금은 구루시마만.
@export var until_solved: PackedStringArray = PackedStringArray()
## 걸린 뒤 화살촉이 뜨는 초. 음수 = 안 나옴. 처음 보는 기술이면 어느 난이도든 바로 나온다.
@export var arrow_wait: PackedFloat32Array = PackedFloat32Array([0.0, 0.5, -1.0])
## 짧게 묶는 것(오이당 0.75초)에서도 보이게: 기다림은 묶이는 시간의 이 몫을 넘지 않는다.
@export var arrow_wait_part: float = 0.4
## 기다렸다 뜨는 화살촉이 짙어지는 초.
@export var arrow_in: float = 0.1
## 내닫기로 푸는 것(DashCue)에만: 화살촉 뒤 빠른 붓줄. 걸어서 푸는 올가미·방패 우리의 화살촉에는 없다 (12-27: 처음 보는 눈이 둘을 못 갈랐다).
## 한 줄에 하나: x = 옆 자리 (화살촉 크기의 몫), y = 꼬리 길이 (px), z = 굵기 (px). 비우면 붓줄 없음. 셋을 나란히 두면 붙이면 삼지창, 떼면 가시로 읽혀 굵은 꼬리 하나로 (12-28).
@export var dash_lines: PackedVector3Array = PackedVector3Array([Vector3(0.0, 92.0, 30.0)])
## 화살촉이 튀어 나가는 거리 (허리에서, px: 처음, 끝). 걷기 화살촉(84~112)보다 멀리 쏘아진다.
@export var dash_out: Vector2 = Vector2(74.0, 158.0)
## 한 번 쏘는 동안 나아가는 몫 (나머지는 그 자리에서 옅어진다).
@export var dash_shot: float = 0.35
## 날아가는 몸(오이당)에는 더 가까이: 멀면 화면 아래로 먼저 빠져나갔다 (12-28).
@export var fling_out: Vector2 = Vector2(40.0, 84.0)
## 제 손으로 풀어낸 순간의 답 (12-28 처음 보는 눈 넷 "됐는지 모르겠다"): 화살촉이 앞으로 쏘아져 나가고, 떠난 자리에서 영웅까지 붓결이 따라붙는다.
## 부챗살로 터지는 획 일곱은 가시·왕관으로 읽혀 뺐다. 0 = 없음 (초).
@export var win_time: float = 0.36
## 화살촉이 쏘아져 나가는 px.
@export var win_px: float = 230.0
## 풀어냈다는 글(BossDebuffData.win_word)이 떠 있는 시간(초).
@export var win_word_time: float = 0.9
