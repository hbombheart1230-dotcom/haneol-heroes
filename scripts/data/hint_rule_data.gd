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
## 한 줄에 하나: x = 옆 자리 (화살촉 크기의 몫), y = 꼬리 길이 (px), z = 굵기 (px). 비우면 붓줄 없음.
@export var dash_lines: PackedVector3Array = PackedVector3Array([Vector3(0.0, 120.0, 20.0), Vector3(-0.3, 78.0, 13.0), Vector3(0.3, 92.0, 13.0)])
## 화살촉이 튀어 나가는 거리 (허리에서, px: 처음, 끝). 걷기 화살촉(84~112)보다 멀리 쏘아진다.
@export var dash_out: Vector2 = Vector2(58.0, 138.0)
## 한 번 쏘는 동안 나아가는 몫 (나머지는 그 자리에서 옅어진다).
@export var dash_shot: float = 0.35
## 쏠 때마다 그 길에 스쳐 가는 제 내닫기 잔상 (진짜 내닫기 잔상과 같은 그림): x = 영웅에게서 px, y = 진하기. 비우면 없음 (33: "걷기인지 내닫기인지는 짐작").
@export var dash_ghosts: PackedVector2Array = PackedVector2Array([Vector2(56.0, 0.5), Vector2(118.0, 0.85)])
@export var dash_ghost_life: float = 0.45
