class_name AmbushSceneData
extends SetPieceSceneData
## 4군 1443 숲 매복 (33, 아군 지원 ㉡): 자작나무 숲에 숨은 조선 군사가 세 곳(왼쪽 아래·오른쪽 아래·가운데 아래)에서 거의 한꺼번에 튀어나온다. 왼쪽·오른쪽 무리는 화면 가장자리 3분의 1을 따라 위로 살짝 벌어지며, 가운데 무리는 둘로 갈라져 좌우로 합류한다.
## 나오기 직전 화면 아래 가장자리 나뭇잎이 먼저 흔들리고, 달리는 발마다 눈이 튄다. 군사 한 명씩 달리는 칸·빠르기·크기·간격이 다르다 (SetPieceCrowd, 한 장 시트, 그리기 한 번).
## 판정은 무리마다 획 하나(strokes[0..2]): 그 길 위의 졸병이 군사 머리가 닿는 때에 쓰러진다.

@export var crowd: SetPieceCrowdData  ## 달리기 시트 한 줄 (뒷모습)
@export var group_sizes: PackedInt32Array = PackedInt32Array([10, 5, 5, 10])  ## 획(무리)마다 군사 수: 왼쪽·가운데→왼쪽·가운데→오른쪽·오른쪽 (합 = crowd.count)
@export var cols: int = 3  ## 무리의 폭 (군사 수)
@export var lane_gap: float = 0.13  ## 옆 간격 (화면 폭 몫)
@export var row_gap: float = 0.09  ## 앞뒤 간격 (화면 높이 몫)
@export var strag: float = 0.7  ## 빠르기가 다른 만큼 앞뒤로 벌어지는 폭 (화면 높이 몫 / 빠르기 1.0 차이)
@export var hero_clear: float = 120.0  ## 영웅 둘레 이만큼(px)은 늘 비움 (가장 가까운 군사만 옆으로, 몸이 가리지 않게 넉넉히) (가장 가까운 군사만 옆으로)
@export var over_run: float = 0.5  ## 획 끝을 지난 뒤에도 더 달려 나가는 몫 (획 길이 대비)
@export var cycles: float = 14.0  ## 머리가 끝까지 가는 동안 달리는 걸음 바퀴 수
@export var body_tint: Color = Color(1.0, 0.9, 0.84, 1.0)  ## 군사 색을 조선풍 붉은 갈색 쪽으로 살짝 덧입힘 (쇠 갑옷 밝은 데는 남김)
@export var shadow: Texture2D
@export var shadow_color: Color = Color(0.06, 0.07, 0.1, 0.25)
@export var shadow_size: Vector2 = Vector2(140, 50)
@export var seed_value: int = 1443
@export var after: float = 0.8
@export var shake: float = 0.2  ## 무리가 튀어나올 때마다 한 번

@export_group("눈 튐")
@export var snow_tex: Texture2D  ## 부드러운 번짐 (ink_wash)
@export var snow_color: Color = Color(0.96, 0.97, 1.0, 0.3)
@export var snow_size: float = 34.0
@export var snow_back: float = 26.0  ## 발 뒤로 이만큼 간격의 눈 (px)
@export var snow_puffs: int = 1

@export_group("먼저 흔들리는 나뭇잎 (무리마다)")
@export var leaf_tex: Texture2D  ## 잎 한 획 (brush_stroke)
@export var leaf_color: Color = Color(0.5, 0.58, 0.28, 0.95)
@export var leaf_count: int = 12
@export var leaf_lead: float = 0.55  ## 무리가 나오기 이만큼(초) 전부터 흔들림
@export var leaf_size: Vector2 = Vector2(96.0, 30.0)
@export var leaf_spread: float = 0.18  ## 무리 시작 자리에서 좌우로 퍼지는 폭 (화면 폭 몫)


func painter() -> String:
	return "res://scripts/world/hazards/ambush_painter.gd"


func after_time() -> float:
	return after


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t in [snow_tex, leaf_tex]:
		if t:
			out.append(t)
	return out
