class_name CavalrySceneData
extends SetPieceSceneData
## 만주 395 고구려 기병 돌격 (33, 아군 지원 ㉡): 구운 달리기 한 줄(말 세 빛깔, 기수는 붉은 옷감만 쪽빛)에서 말마다 제 칸·박자·크기·자리로 찍는 쐐기.
## 길과 때는 판정(SetPieceSweepData.strokes[0])과 같다: 쐐기 끝이 획의 머리, 말은 그 뒤에 줄줄이. 자리는 화면 몫.
## 앞 셋은 바짝 붙은 뾰족한 머리, 뒤로 갈수록 넓고 빽빽하게 (줄마다 옆 간격이 lane_grow씩 늘고, 말끼리 겹침 차례는 발 y). 흙먼지(발굽 튐 + 뒤로 남는 두 줄)와 쪽빛 깃발·창은 붓 획 그림.

@export var crowd: SetPieceCrowdData  ## 시트 한 장: 세로 세 줄 = 잿빛·흰빛·검은 잿빛 말 (낱낱의 들쭉날쭉한 몫도 여기)
@export var horse_rows: PackedInt32Array = PackedInt32Array([0, 1, 0, 2, 1, 0, 2, 0, 1, 2, 0, 1, 0])  ## 말마다 시트의 줄 (잿빛이 많이)
@export var rows: PackedInt32Array = PackedInt32Array([1, 2, 3, 3, 4])  ## 쐐기: 맨 앞 하나 → 뒤로 갈수록 넓어짐 (말 수 = 합)
@export var row_gap: float = 0.15  ## 줄 간격 (화면 폭 몫)
@export var lane_gap: float = 0.058  ## 맨 앞 줄의 옆 간격 (화면 높이 몫)
@export var lane_grow: float = 0.03  ## 줄마다 옆 간격이 이만큼씩 늘어난다
@export var tip_back: float = 1.6  ## 옆 말일수록 뒤로 (쐐기 모양, 옆 간격 비)
@export var nose_back: float = 100.0  ## 그림을 판정 머리보다 이만큼(px) 뒤로 물림 → 말 코·창끝이 닿을 때 졸병이 쓰러짐
@export var drift: float = 0.05  ## 나아간 거리가 말마다 다른 폭 (화면 폭 몫)
@export var hero_clear: float = 100.0  ## 영웅 둘레 이만큼(px)은 비우고: 안에 든 말은 위·아래로 비켜 지나간다 (그림만, 쐐기·판정·때 그대로)
@export_range(0.0, 1.0) var hero_fade: float = 0.4  ## 영웅이 달려들어 못 비킨 말은 이만큼 옅게
@export var dodge_from: float = 1100.0  ## 영웅에게 이만큼(px) 다가왔을 때부터 조금씩 위·아래로 비킨다 (여러 걸음에 나눠)
@export var dodge_step: float = 12.0  ## 한 틀에 비키는 한도 (px)
@export var lead_time: float = 1.1  ## 영웅이 위아래로 달리면, 화면 밖 말은 이 시간에 달릴 거리까지 졸병이 모인 높이로 줄을 옮겨 들어온다 (초)
@export_range(0.0, 0.5) var lead_most: float = 0.35  ## 그 한도 (화면 높이 몫)
@export var shadow: Texture2D  ## 발밑 먹 번짐 (말마다 제 크기)
@export var shadow_color: Color = Color(0.06, 0.05, 0.04, 0.34)
@export var shadow_size: Vector2 = Vector2(220, 62)
@export var hoof_color: Color = Color(0.04, 0.03, 0.03, 0.62)  ## 디딘 발굽 바로 밑의 짙은 그림자 (땅에 닿아 보이게)
@export var hoof_size: Vector2 = Vector2(84, 24)
@export var hoof_gap: float = 4.0  ## 네 발이 다 뜬 칸에서 발굽과 땅 사이 px (멀면 떠다니는 듯 보인다)
@export var seed_value: int = 395
@export var after: float = 1.5  ## 맨 뒤 바깥 말까지 화면을 나갈 때까지

@export_group("흙먼지 (만주 흙 붓 획)")
@export var dust_tex: Texture2D  ## 마른 붓 흙먼지 (가로 그림, 왼쪽이 뭉침 → 뒤집어 꼬리가 뒤로)
@export var dust_tint: Color = Color(0.93, 0.85, 0.7, 0.9)
@export var dust_per_horse: int = 4  ## 말마다 한꺼번에 떠 있는 먼지 덩이 수
@export var dust_life: float = 0.5
@export var dust_size: Vector2 = Vector2(190, 58)
@export var trail_tex: Texture2D  ## 바깥 말 뒤로 길게 끌리는 마른 붓 먼지
@export var trail_tint: Color = Color(0.94, 0.87, 0.72, 0.6)  ## 바닥보다 밝은 흙빛 흰색
@export var trail_puffs: int = 5  ## 바깥 말 하나 뒤에 한꺼번에 떠 있는 덩이 수
@export var trail_life: float = 0.6  ## 부풀었다 걷히는 시간
@export var trail_size: Vector2 = Vector2(300, 74)

@export_group("앞으로 겨눈 창")
@export var lance_tex: Texture2D  ## 창끝 먹 획 (brush_line)
@export var lance_len: float = 110.0  ## 머리 셋의 창끝 먹 획 길이 (앞으로 겨눔)
@export var lance_color: Color = Color(0.08, 0.08, 0.1, 0.9)
@export var shake: float = 0.3  ## 쐐기 머리가 화면 가운데에 닿을 때 흔들림 한 번


func painter() -> String:
	return "res://scripts/world/hazards/cavalry_painter.gd"


func after_time() -> float:
	return after


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t in [crowd.tex if crowd else null, dust_tex, trail_tex, lance_tex, shadow]:
		if t:
			out.append(t)
	return out
