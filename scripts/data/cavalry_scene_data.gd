class_name CavalrySceneData
extends SetPieceSceneData
## 만주 395 고구려 기병 돌격 (33, 아군 지원 ㉡): 구운 달리기 한 줄(말 세 빛깔, 기수는 붉은 옷감만 쪽빛)에서 말마다 제 칸·박자·크기·자리로 찍는 쐐기.
## 길과 때는 판정(SetPieceSweepData.strokes[0])과 같다: 쐐기 끝이 획의 머리, 말은 그 뒤에 줄줄이. 자리는 화면 몫.
## 앞 셋은 바짝 붙은 뾰족한 머리, 뒤로 갈수록 넓고 빽빽하게 (줄마다 옆 간격이 lane_grow씩 늘고, 말끼리 겹침 차례는 발 y). 흙먼지(발굽 튐 + 뒤로 남는 두 줄)와 쪽빛 깃발·창은 붓 획 그림.

@export var crowd: SetPieceCrowdData  ## 시트 한 장: 세로 세 줄 = 잿빛·흰빛·검은 잿빛 말 (낱낱의 들쭉날쭉한 몫도 여기)
@export var horse_rows: PackedInt32Array = PackedInt32Array([0, 1, 0, 2, 1, 0, 2, 0, 1, 2, 0, 1, 0])  ## 말마다 시트의 줄 (잿빛이 많이)
@export var rows: PackedInt32Array = PackedInt32Array([1, 2, 3, 3, 4])  ## 쐐기: 맨 앞 하나 → 뒤로 갈수록 넓어짐 (말 수 = 합)
@export var row_gap: float = 0.09  ## 줄 간격 (화면 폭 몫)
@export var lane_gap: float = 0.055  ## 맨 앞 줄의 옆 간격 (화면 높이 몫)
@export var lane_grow: float = 0.035  ## 줄마다 옆 간격이 이만큼씩 늘어난다
@export var tip_back: float = 0.4  ## 옆 말일수록 뒤로 (쐐기 모양, 옆 간격 비)
@export var drift: float = 0.05  ## 나아간 거리가 말마다 다른 폭 (화면 폭 몫)
@export var hop: float = 6.0  ## 달릴 때 위아래로 뜨는 px
@export var shadow: Texture2D  ## 발밑 먹 번짐 (말마다 제 크기)
@export var shadow_color: Color = Color(0.06, 0.05, 0.04, 0.34)
@export var shadow_size: Vector2 = Vector2(230, 80)
@export var seed_value: int = 395
@export var after: float = 0.8

@export_group("흙먼지 (만주 흙 붓 획)")
@export var dust_tex: Texture2D  ## 흙먼지 덩이 (earth_dust)
@export var trail_tex: Texture2D  ## 길게 남는 흙 획 (earth_stroke_c)
@export var dust_tint: Color = Color(0.86, 0.74, 0.52, 0.8)
@export var dust_per_horse: int = 5  ## 말마다 한꺼번에 떠 있는 먼지 덩이 수
@export var dust_life: float = 0.75
@export var dust_size: float = 120.0
@export var trail_len: float = 0.7  ## 뒤로 남는 두 줄의 길이 (화면 폭 몫)
@export var trail_side: float = 0.16  ## 두 줄의 높이 간격 (화면 높이 몫, 가운데 기준 ±)
@export var trail_width: float = 70.0

@export_group("쪽빛 깃발과 창")
@export var flag_tex: Texture2D  ## 붓 획 한 줄 (brush_stroke)을 펄럭이는 띠로
@export var lance_tex: Texture2D  ## 창끝 먹 획 (brush_line)
@export var flag_color: Color = Color(0.16, 0.33, 0.72, 0.95)
@export var flag_len: float = 190.0
@export var flag_width: float = 50.0
@export var flag_wave: float = 22.0
@export var flag_horses: PackedInt32Array = PackedInt32Array([0, 1, 2, 11, 12])  ## 머리 셋과 뒤쪽 둘
@export var lance_len: float = 110.0  ## 머리 셋의 창끝 먹 획 길이 (앞으로 겨눔)
@export var lance_color: Color = Color(0.08, 0.08, 0.1, 0.9)
@export var shake: float = 0.3  ## 쐐기 머리가 화면 가운데에 닿을 때 흔들림 한 번


func painter() -> String:
	return "res://scripts/world/hazards/cavalry_painter.gd"


func after_time() -> float:
	return after


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t in [crowd.tex if crowd else null, dust_tex, trail_tex, flag_tex, lance_tex]:
		if t:
			out.append(t)
	return out
