class_name AmbushSceneData
extends SetPieceSceneData
## 4군 1443 숲 매복 (33, 메인 12-28): 화면 양옆 숨는 곳(구역 바닥에 맞게, AmbushCoverData)이 먼저 흔들리고 → 숨 멈춤 → 양쪽에서 조선 군사가 튀어나와
## 저마다 한 적을 골라 베고 → 칼을 메고 반대쪽으로 사라진다. 군사 한 명씩 나오는 때·빠르기·크기·치는 때가 다르다.
## 판정은 양옆에서 가운데로 가는 획 둘(strokes[0] 왼쪽, [1] 오른쪽): 졸병은 그 자리의 획이 닿는 때에 쓰러지고, 군사의 칼끝도 그때 닿는다.

@export var crowd: SetPieceCrowdData  ## 옆모습(오른쪽) 시트: 한 줄 = 군사 하나 (칼·창·큰 칼), 칸 = 달려나옴 → 벰 → 돌아감. 왼쪽을 볼 때는 뒤집는다
@export var cut_first: int = 4  ## 벰 첫 칸 (줄 안에서)
@export var cut_frames: int = 4
@export var cut_strike: int = 2  ## 칼이 닿는 칸 (첫 칸 = 0)
@export var back_first: int = 8  ## 돌아감 첫 칸 (어깨에 메고 뒤를 보며)
@export var back_frames: int = 4
@export var cut_time: float = 0.42  ## 찌르기 한 번 (초)
@export var stand_off: float = 104.0  ## 치는 순간 적에게서 떨어져 선 거리 (px)
@export var through: float = 118.0  ## 찌른 뒤 거두는 동안 적을 지나쳐 나아가는 거리 (px): 서지 않고 달리며 찌른다
@export var gap: Vector2 = Vector2(116, 120)  ## 군사끼리 비우는 폭·높이 (px): 몸이 위아래로 겹쳐 탑처럼 쌓이지 않게. 100이면 엇갈릴 때 셋이 겹쳤다 (35)
@export var burst_wait: float = 0.3  ## 저마다 튀어나오는 때가 어긋나는 폭 (초)
@export var hide_out: float = 110.0  ## 화면 옆 밖에서 출발하는 거리 (px)
@export var leave_speed: float = 820.0  ## 치고 나서 반대쪽으로 빠지는 빠르기 (px/초)
@export var lane: Vector2 = Vector2(0.1, 0.96)  ## 군사가 서는 높이의 위·아래 끝 (화면 높이 몫)
@export var hero_clear: float = 138.0  ## 영웅 둘레 이만큼(px)은 비움 (위아래로 비켜 지나감)
@export var body_tint: Color = Color(1.2, 1.2, 1.2, 1.0)  ## 어두운 갑옷이 바닥에서 뜨게 조금 밝힘
@export var far_tint: Color = Color(0.94, 0.95, 0.98, 1.0)  ## 뒷줄(위쪽)은 조금 어둡게: 앞뒤가 갈려 보이게
@export var shadow: Texture2D
@export var shadow_color: Color = Color(0.06, 0.07, 0.1, 0.34)
@export var shadow_size: Vector2 = Vector2(82, 24)
@export var seed_value: int = 1443
@export var after: float = 1.15
@export var shake: float = 0.22

@export_group("찌르는 붓획")
@export var cut_tex: Texture2D
@export var cut_size: Vector2 = Vector2(84, 20)
@export var cut_ink: Color = Color(0.07, 0.08, 0.12, 0.9)
@export var cut_hair: float = 0.3  ## 곁가지·흰 결의 굵기 (몸통의 몫)
@export var cut_pale: Color = Color(0.97, 0.95, 0.88, 0.92)
@export var cut_stay: float = 0.11

@export_group("숨는 곳")
@export var covers: Array[AmbushCoverData] = []  ## 구역마다 하나 (넘으면 마지막 것): 숲 = 풀, 공사장 = 목책·재목, 마을 = 가죽 틀
@export var cover_count: int = 4  ## 한쪽에 놓는 수
@export var cover_lead: float = 0.85  ## 튀어나오기 이만큼(초) 전에 들어온다
@export var cover_clear: float = 124.0  ## 적 몸에서 이만큼(px)은 비킨 높이에 놓는다 (숨는 곳이 적을 덮지 않게)
@export var ground_color: Color = Color(0.05, 0.045, 0.04, 0.5)  ## 밑동 아래 흙 그늘

@export_group("발밑 먼지")
@export var dust_tex: Texture2D
@export var dust_color: Color = Color(0.95, 0.92, 0.86, 0.75)
@export var dust_size: Vector2 = Vector2(74, 24)  ## 뒤로 흩어지는 붓 흙먼지 한 획


func painter() -> String:
	return "res://scripts/world/hazards/ambush_painter.gd"


func after_time() -> float:
	return after


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t in [crowd.tex if crowd else null, cut_tex, dust_tex]:
		if t:
			out.append(t)
	for c in covers:
		out.append_array(c.pics)
	return out
