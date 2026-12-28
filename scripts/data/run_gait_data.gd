class_name RunGaitData
extends Resource
## 여덟 자세 달리기 (35 사용자 12-28 "이동할때 떠보이는거 다 바꿔"): 오른발 닿음·눌림·차고 오름·뜸, 왼발 닿음·눌림·차고 오름·뜸.
## 거리는 모두 크기 1로 그릴 때의 화면 px. 닿은 칸마다 발끝이 몸(칸의 foot)에서 앞으로 얼마나 있는지를 알면 땅에 박힌 발에서 몸이 얼마나 나갔는지 나온다.

@export var first: int = 0  ## 시트 줄 안에서 오른발 네 칸의 첫 칸
@export var second: int = 8  ## 왼발 네 칸의 첫 칸 (사이의 넷은 벰)
@export var toes: Vector3 = Vector3(36.4, 1.7, -26.9)  ## 닿음·눌림·차고 오름 칸의 발끝 (몸에서 앞으로 px)
@export var lead: float = 12.0  ## 발이 땅에 닿고 닿음 그림이 딱 맞을 때까지 나가는 거리
@export var push: float = 10.0  ## 차고 오름 그림이 딱 맞은 뒤 발이 떨어질 때까지
@export var flight: float = 48.0  ## 두 발이 다 뜬 거리
@export var lift: float = 3.0  ## 뜬 가운데에서 그림보다 더 오르는 높이
@export var hip: float = 0.58  ## 칸 안에서 다리가 시작하는 높이 (0~1): 아래만 비스듬히 펴서 발을 땅에 박는다
@export var reach: float = 32.0  ## 다리를 비스듬히 펴는 한계 (px). 넘으면 넘친 만큼만 발이 끌린다
@export var slope: float = 0.34  ## 옆모습이 위아래로 갈 수 있는 기울기 (옆으로 1px에 이만큼까지)
