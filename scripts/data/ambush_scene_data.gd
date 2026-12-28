class_name AmbushSceneData
extends SetPieceSceneData
## 4군 1443 숲 매복 (33, 메인 12-28): 화면 양옆 숨는 곳(구역 바닥에 맞게, AmbushCoverData)이 먼저 흔들리고 → 숨 멈춤 → 양쪽에서 조선 군사가 튀어나와
## 저마다 한 적 앞에 멈춰 칼을 든 채 기다렸다 베고 → 겨눈 채 서 있다가 → 제가 나온 쪽으로 물러난다 (36). 달리기는 땅에 붙은 여덟 자세 (RunGaitData). 군사 한 명씩 나오는 때·빠르기·크기·치는 때가 다르다.
## 판정은 양옆에서 가운데로 가는 획 둘(strokes[0] 왼쪽, [1] 오른쪽): 졸병은 그 자리의 획이 닿는 때에 쓰러지고, 군사의 칼끝도 그때 닿는다.

@export var crowd: SetPieceCrowdData  ## 옆모습(오른쪽) 시트: 한 줄 = 군사 하나 (칼·창·큰 칼), 칸 = 오른발 달리기 4 · 벰 4 · 왼발 달리기 4. 왼쪽을 볼 때는 뒤집는다
@export var gait: RunGaitData
@export var cut_first: int = 4  ## 벰 첫 칸 (줄 안에서)
@export var cut_scale: PackedFloat32Array = PackedFloat32Array([0.84, 0.97, 0.955])  ## 군사(시트 줄)마다 벰 칸의 크기: 달리는 칸과 머리 크기가 같게 (멈추는 순간 커지지 않게)
@export var cut_frames: int = 4
@export var cut_strike: int = 2  ## 칼이 닿는 칸 (첫 칸 = 0)
@export var wind: float = 0.12  ## 멈춰 서며 한 발 미끄러지는 시간 (초)
@export var wait: Vector2 = Vector2(0.06, 0.4)  ## 멈춘 뒤 칼을 들고 기다리는 시간 (초, 군사마다 이 사이): 들어온 차례가 보이게
@export var swing: float = 0.07  ## 든 칼이 내려오기 시작해 닿을 때까지 (초)
@export var cut_hold: float = 0.17  ## 칼이 닿은 자세로 있는 시간, 그 뒤 겨눈 자세 (초)
@export var skid: float = 26.0  ## 멈출 때 한 발로 미끄러지는 거리 (px)
@export var rest: float = 0.5  ## 칼이 닿은 뒤 다시 차고 나갈 때까지 (초)
@export var step_in: float = 38.0  ## 벨 때 앞발을 내디디며 나가는 거리 (px, 한 칸에)
@export var crouch: float = 0.06  ## 튀어나오기 전 몸을 낮추는 시간 (초)
@export var top_speed: float = 950.0  ## 달려나오는 가장 빠른 걸음 (px/초): 멀리 있는 적은 그만큼 일찍 나선다
@export var stand_off: float = 104.0  ## 치는 순간 적에게서 떨어져 선 거리 (px)
@export var gap: Vector2 = Vector2(135, 100)  ## 군사끼리 비우는 폭·높이 (px): 몸이 위아래로 겹쳐 탑처럼 쌓이지 않게. 100이면 엇갈릴 때 셋이 겹쳤다 (35)
@export var burst_wait: float = 0.3  ## 저마다 튀어나오는 때가 어긋나는 폭 (초)
@export var hide_out: float = 74.0  ## 화면 옆 밖에서 출발하는 거리 (px)
@export var leave_speed: float = 820.0  ## 치고 나서 나온 쪽으로 물러나는 빠르기 (px/초)
@export var least: int = 4  ## 한쪽에 적어도 이만큼은 나온다: 적이 없는 군사는 가장자리에서 칼을 들고 받친다
@export var lane: Vector2 = Vector2(0.1, 0.96)  ## 군사가 서는 높이의 위·아래 끝 (화면 높이 몫)
@export var hero_clear: float = 138.0  ## 영웅 둘레 이만큼(px)은 비움 (위아래로 비켜 지나감)
@export var hero_fade: float = 0.35  ## 그래도 영웅과 겹친 군사의 짙기
@export var body_tint: Color = Color(1.2, 1.2, 1.2, 1.0)  ## 어두운 갑옷이 바닥에서 뜨게 조금 밝힘
@export var far_tint: Color = Color(0.94, 0.95, 0.98, 1.0)  ## 뒷줄(위쪽)은 조금 어둡게: 앞뒤가 갈려 보이게
@export var shadow: Texture2D
@export var shadow_color: Color = Color(0.05, 0.05, 0.07, 0.56)  ## 짙은 접지 그림자: 닿은 발에 붙고, 뜨면 작고 옅어진다
@export var shadow_size: Vector2 = Vector2(80, 19)
@export var seed_value: int = 1443
@export var after: float = 1.4
@export var shake: float = 0.22

@export_group("찌르는 붓획")
@export var cut_tex: Texture2D
@export var cut_size: Vector2 = Vector2(110, 13)  ## 창 획의 길이·굵기 (px). 칼은 cut_arc
@export var cut_arc: Vector4 = Vector4(100, -165, 38, 0.7)  ## 칼 획: 어깨에서의 반지름(px), 위에서 앞으로 내려오는 각 처음·끝(도), 끝날 때 남는 길이 몫
@export var cut_edge: Color = Color(0.1, 0.09, 0.1, 0.6)  ## 밝은 바닥에서도 보이게 획 밑에 번진 먹 (폭 1.7배)
@export var cut_pale: Color = Color(0.96, 0.96, 0.94, 0.95)
@export var cut_stay: float = 0.2
@export var fleck: Vector2 = Vector2(34, 7)  ## 맞은 자리의 짧은 흰 튐: 길이·폭 (px)

@export_group("숨는 곳")
@export var covers: Array[AmbushCoverData] = []  ## 구역마다 하나 (넘으면 마지막 것): 숲 = 풀, 공사장 = 목책·재목, 마을 = 가죽 틀
@export var cover_count: int = 4  ## 한쪽에 놓는 수
@export var cover_lead: float = 0.85  ## 튀어나오기 이만큼(초) 전에 들어온다
@export var cover_clear: float = 124.0  ## 적 몸에서 이만큼(px)은 비킨 높이에 놓는다 (숨는 곳이 적을 덮지 않게)
@export var ground_color: Color = Color(0.05, 0.045, 0.04, 0.5)  ## 밑동 아래 흙 그늘

@export_group("발밑 먼지")
@export var dust_tex: Texture2D
@export var dust_color: Color = Color(1.32, 1.26, 1.16, 0.72)  ## 밝은 바닥(공사장)에서도 보이게 바닥보다 밝다
@export var dust_size: Vector2 = Vector2(74, 30)  ## 발이 닿을 때마다 뒤로 흩어지는 붓 흙먼지 한 획
@export var dust_time: float = 0.26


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
