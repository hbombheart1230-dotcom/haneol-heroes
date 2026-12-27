class_name AllyWakeData
extends Resource
## 배 물길 (33): 배가 지나며 떨구는 흰 거품 획의 값 (AllyWake). 폭·길이는 화면 폭 몫, 시간은 초.

@export var foam_tex: Texture2D  ## 왼쪽이 굵고 오른쪽으로 끊겨 사라지는 흰 물마루 획
@export var every: float = 0.07  ## 거품 획을 떨구는 사이 (양옆 하나씩)
@export var life: Vector2 = Vector2(0.45, 0.8)  ## 거품이 마르기까지 (짧게는, 길게는)
@export var dash: Vector2 = Vector2(0.13, 0.042)  ## 획의 길이·굵기
@export var piece: float = 0.5  ## 그림에서 한 획이 쓰는 길이 몫 (획마다 다른 데서 잘라, 물마루가 가늘게 늘어나지 않게)
@export var start: float = 0.03  ## 처음 갈라진 자리 (배 가운데에서 옆으로)
@export var drift: float = 0.13  ## 마를 때까지 옆으로 밀려나는 거리
@export var splay: float = 1.15  ## 획이 배 쪽에서 밖으로 누운 각도 (라디안): 크게 누워야 이어진 줄이 아니라 갈라진 물결로 보인다
@export var idle: float = 0.45  ## 서서 노만 저을 때의 거품 크기 (달릴 때 1)
@export var full_speed: float = 1.0  ## 이 빠르기(화면 폭/초)부터 거품이 다 크다
@export var foam_color: Color = Color(1, 1, 1, 0.95)

@export_group("배 바로 뒤 짙은 물 (짧게만)")
@export var deep_tex: Texture2D
@export var deep_part: float = 0.78  ## 그림의 꼬리부터 이만큼만 (흰 머리는 뺌)
@export var deep: Vector2 = Vector2(0.27, 0.1)  ## 길이·굵기 (배 폭 0.38일 때)
@export var deep_color: Color = Color(1, 1, 1, 0.75)
