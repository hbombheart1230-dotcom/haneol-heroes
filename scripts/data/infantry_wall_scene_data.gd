class_name InfantryWallSceneData
extends SetPieceSceneData
## 신라 400 고구려 보병 벽 (33 → 35 "통째 한 판이 미끄러진다"): 화면 폭에 들쭉날쭉 늘어선 보병이 아래 → 위로 북 세 번 사이 쉬지 않고 달려 올라간다.
## 자세 셋(방패·찌르는 창·깃발 든 이, 창과 깃대는 그림 안에서 손에 쥐고 있다)을 섞고, 군사마다 발 떼는 때·걸음 칸·키가 다르다.
## 판정은 판정 획 하나(strokes[0]) 그대로: 수를 줄여도 쓸리는 자리·때·피해는 같다. 먼지·물보라는 있던 붓 그림.

@export var crowd: SetPieceCrowdData  ## 시트: 세로 줄 = 자세, 가로 = 걸음 칸
@export var line_counts: PackedInt32Array = PackedInt32Array([6, 5, 5])  ## 앞줄부터 줄마다 선 군사 수 (합 + 줄마다 spare = crowd.count)
@export var spare: int = 2  ## 줄마다 화면 옆 밖에 더 선 군사: 영웅이 옆으로 달리면 들어온다 (군사는 땅에 붙어 있다)
@export var poses: PackedInt32Array = PackedInt32Array([0, 2, 1, 0, 2, 0, 1, 0, 0, 1, 0, 0, 1, 0, 1, 0, 0, 0, 0, 1, 0, 0])  ## 군사마다 시트의 줄 (0 방패 · 1 창 · 2 깃발). 깃발은 앞줄에: 뒤에 서면 앞사람에 묻힌다. 화면 옆 밖에 바로 선 군사는 방패: 창과 깃발은 끝이 화면에 들어온다
@export var row_gap: float = 0.105  ## 줄 간격 (화면 높이 몫, 뒤쪽 = 아래)
@export var stagger: float = 0.5  ## 홀수 줄이 비켜 선 몫 (칸 폭 대비)
@export var margin: float = 0.02  ## 화면 양옆 밖으로 넘치는 폭 (화면 폭 몫)
@export var steps: int = 3  ## 북 박자 수 (북마다 흔들림)
@export var march_u: Vector2 = Vector2(-2.3, 0.6)  ## 앞줄이 판정 획의 처음·끝 자리에 있는 때 (초). 획(1.4초)보다 길어 사람이 뛸 만한 빠르기(초당 다섯 걸음)가 되고, 화면 위에서 넷째쯤에서 판정과 만난다 (0.25~0.6 높이에서 0.17초 안: 더 줄이면 초당 다섯 걸음을 넘는다). 피해·때는 획 그대로
@export_range(0.0, 0.2) var lag: float = 0.05  ## 군사마다 늦게 떼는 몫 (온 길 대비, 0~이만큼)
@export var dodge_from: float = 900.0  ## 영웅에게 이만큼(px) 다가왔을 때부터 조금씩 옆으로 비킨다 (여러 걸음에 나눠)
@export var dodge_step: float = 12.0  ## 한 틀에 비키는 한도 (px)
@export var shade: float = 0.16  ## 군사마다 밝기가 어두워지는 폭 (0~이만큼)
@export var shadow: Texture2D
@export var shadow_color: Color = Color(0.06, 0.05, 0.04, 0.5)
@export var shadow_size: Vector2 = Vector2(96, 30)  ## 디딘 발 바로 밑 (뜨면 8할 크기)
@export var shadow_gap: float = 4.0  ## 뜬 칸에서 발끝과 그림자 사이 px (멀면 떠다니는 듯 보인다)
@export var seed_value: int = 400
@export var after: float = 0.8
@export var shake: float = 0.25  ## 북마다 한 번
@export var hero_clear: float = 120.0  ## 영웅 둘레 이만큼은 비우고 지나감 (px)

@export_range(0.0, 1.0) var hero_fade: float = 0.4  ## 영웅이 달려들어 못 비킨 군사는 이만큼 옅게

@export_group("발밑 붓 먼지 (땅)")
@export var dust_tex: Texture2D  ## 마른 붓 흙먼지 (가로 그림, 왼쪽이 뭉침)
@export var dust_tint: Color = Color(1.0, 0.95, 0.85, 0.6)
@export var dust_life: float = 0.55
@export var dust_size: Vector2 = Vector2(190, 84)  ## 두 디딤에 한 번, 크고 옅게 (작고 잦으면 부스러기로 보인다)

@export_group("발밑 물보라 (물 위에서만)")
@export var splash_tex: Texture2D
@export var splash_tint: Color = Color(1.0, 1.0, 1.0, 0.95)
@export var splash_life: float = 0.34
@export var splash_size: float = 92.0
@export var wade: float = 14.0  ## 물에서는 이만큼 잠긴다 (px, 발목)
@export var water_floors: PackedStringArray = PackedStringArray()  ## 물이 그려진 바닥 그림 경로
@export var water_areas: Array[PackedVector2Array] = []  ## 바닥 그림마다 물 자리 (월드 px, water_floors와 같은 차례)
@export var stones: Array[PackedVector2Array] = []  ## 물 자리 안의 바위 (월드 px, 여기는 땅처럼)


func painter() -> String:
	return "res://scripts/world/hazards/infantry_wall_painter.gd"


func after_time() -> float:
	return after


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t in [crowd.tex if crowd else null, dust_tex, splash_tex, shadow]:
		if t:
			out.append(t)
	return out
