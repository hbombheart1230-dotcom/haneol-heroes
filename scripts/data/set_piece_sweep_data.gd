class_name SetPieceSweepData
extends Resource
## 화면을 쓰는 역사 장면의 판정 (33 사용자 12-26 "아군 지원도 잡몹은 다 쓸정도로"): 치는 순간의 화면 안 졸병은 모두 쓰러진다 (난이도와 상관없이).
## 예고 동안 왼쪽 끝 → 오른쪽 끝으로 차례로 (first_u → last_u), 가운데는 마지막 큰 타(u = 0)에. 정예·중장은 지금 몫(commander_scale), 우두머리 0.

@export var first_u: float = -0.85  ## 왼쪽 끝이 맞는 때
@export var last_u: float = -0.2  ## 오른쪽 끝이 맞는 때
@export_range(0.05, 0.5) var side_part: float = 0.333  ## 양옆에서 먼저 쓸리는 폭 (화면 폭 대비, 한쪽)
