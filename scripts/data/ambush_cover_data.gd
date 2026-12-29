class_name AmbushCoverData
extends Resource
## 4군 매복의 숨는 곳 하나 (35): 구역 바닥에 있을 만한 것 (숲 = 풀, 공사장 = 목책·재목, 마을 = 가죽 틀).
## 풀은 제자리에서 밑동부터 자라고, 나무로 짠 것은 군사가 화면 옆에서 밀고 들어왔다 끌고 나간다.

@export var pics: Array[Texture2D] = []  ## 돌아가며 쓴다 (그림마다 그리기 한 번)
@export var tall: PackedFloat32Array = PackedFloat32Array([120.0])  ## 그림마다 그리는 키 (px)
@export var sink: PackedFloat32Array = PackedFloat32Array([0.0])  ## 그림 아래 빈 몫 (0~1): 밑동이 바닥에 닿게 내린다
@export var tint: Color = Color.WHITE
@export var mirror: bool = true  ## 거짓 = 그림을 뒤집지 않는다 (빛과 그림자 쪽이 그려진 것)
@export var own_shadow: PackedInt32Array = PackedInt32Array()  ## 그림에 바닥 그림자가 이미 있는 것 (pics 차례): 밑에 또 깔지 않는다
@export var grows: bool = false  ## 참 = 풀처럼 자란다, 거짓 = 옆에서 밀고 들어온다
@export var sway: float = 0.03  ## 흔들리는 각 (라디안)
@export var kick: float = 0.05  ## 군사가 뛰쳐나올 때 젖혀지는 각
@export var inset: float = 40.0  ## 화면 끝에서 안으로 들어온 거리 (px, 가운데 자리)
