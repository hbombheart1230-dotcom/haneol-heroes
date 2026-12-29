class_name InfantryWallSceneData
extends SetPieceSceneData
## 신라 400 고구려 원군 (33 → 36 "통으로 훑고 지나간다"): 창 든 보병 세 무리가 차례로 아래에서 뛰어들어, 첫 무리는 가까운 적 앞에, 다음 무리는 그 사이를 지나 더 앞에 멈춰 딛고 창을 내지른다.
## 판정 획(아래 → 위)이 졸병에 닿는 때가 곧 그 앞에 선 군사가 내지르는 때 (InfantryWallPlan). 피해·범위·때는 획 그대로.
## 시트 8 x 5: 위 세 줄은 달리기 (방패·긴 창·깃발, SetPieceGait), 아래 두 줄은 자세 넷씩 (방패 · 긴 창 / 깃발).

@export var crowd: SetPieceCrowdData
@export_group("세 무리")
@export var kinds: PackedInt32Array = PackedInt32Array([1, 0, 1, 0, 1, 2, 0, 1, 1, 0, 1, 2, 1, 0, 1, 1, 0, 2])  ## 군사마다 0 방패 · 1 긴 창 · 2 깃발 (무리마다 여섯, 깃발은 끝)
@export var rests: PackedFloat32Array = PackedFloat32Array([0.74, 0.48, 0.22])  ## 화면에 졸병이 없을 때 무리마다 겨누는 높이 (화면 몫)
@export var first_u: float = -2.2  ## 가장 이르게 뛰어드는 때
@export var start_late: float = 0.12  ## 무리 안에서 서로 어긋나는 폭 (초)
@export var early: PackedFloat32Array = PackedFloat32Array([0.48, 0.3, 0.13])  ## 무리마다 내지르기 이만큼 앞서 멈춰 웅크린다 (들어온 차례가 보이게)
@export var speed: Vector2 = Vector2(840.0, 1080.0)  ## 달리는 빠르기, 늦었을 때의 한도 (px/초: 초당 다섯 걸음)
@export var side_speed: float = 240.0  ## 옆으로 비키는 한도 (px/초: 디딘 발이 안 끌리는 만큼)
@export var hero_room: Vector3 = Vector3(105.0, 90.0, 160.0)  ## 영웅 곁 멈춰 서지 않는 자리: 옆 · 위 · 아래 (px, 발 자리끼리). 아래쪽에 서면 영웅이 그 어깨에 올라선 것처럼 보인다
@export var hero_clear: float = 105.0  ## 영웅 둘레 이만큼은 비운다 (px)
@export var apart: float = 95.0  ## 나란히 선 군사 사이 (px)
@export var behind: Vector2 = Vector2(70.0, 190.0)  ## 맡을 적이 없는 군사와 깃발이 앞줄보다 물러서는 px (가장 적게·많이)
@export_group("내지르기")
@export var fight_first: int = 24  ## 자세의 첫 칸 (군사 종류 x 4 + 겨눔·당김·내지름·세움)
@export var tips: PackedVector2Array = PackedVector2Array()  ## 내지른 창끝의 칸 안 자리 (방패·긴 창, pack_goguryeo_spear.py가 잰다)
@export var target_high: float = 52.0  ## 적의 발에서 창끝이 닿는 몸 높이 (px)
@export var ready: float = 0.16  ## 적어도 이만큼 앞서 멈춰 딛는다 (초)
@export var back: float = 0.13  ## 내지르기 앞서 창을 당기는 시간
@export var crouch: float = 0.07  ## 창을 당길 때 몸을 낮추는 몫
@export var hold_out: float = 0.2  ## 내지른 채 있는 시간
@export var stay: Vector2 = Vector2(0.12, 0.24)  ## 그 뒤 창을 세우고 서 있는 시간 (군사마다 이 사이)
@export var fade: Vector2 = Vector2(0.18, 0.4)  ## 달려 나가며 옅어지기 시작·끝 (초)
@export var streak_tex: Texture2D  ## 창끝에서 뻗는 붓 획 (ink_streak)
@export var streak: Vector3 = Vector3(140.0, 14.0, 0.2)  ## 길이·가장 굵은 폭(px)·시간(초)
@export var streak_color: Color = Color(0.96, 0.96, 0.94, 0.95)
@export var streak_edge: Color = Color(0.1, 0.09, 0.1, 0.6)  ## 밝은 바닥에서도 보이게 획 밑에 번진 먹 (폭 1.7배)
@export var fleck: Vector3 = Vector3(38.0, 8.0, 0.16)  ## 맞은 자리의 짧은 흰 튐: 길이·폭(px)·시간(초)
@export var hit_dust: Vector2 = Vector2(150.0, 0.32)  ## 맞은 자리에서 앞으로 튀는 흙먼지 (길이 px, 초)
@export_group("그 밖")
@export var shade: float = 0.16  ## 군사마다 밝기가 어두워지는 폭 (0~이만큼)
@export var shadow: Texture2D
@export var shadow_color: Color = Color(0.06, 0.05, 0.04, 0.5)
@export var shadow_size: Vector2 = Vector2(96, 30)  ## 디딘 발 바로 밑
@export var stand_shadow: Vector2 = Vector2(150, 44)  ## 멈춰 선 군사 밑
@export var shadow_gap: float = 4.0  ## 뜬 칸에서 발끝과 그림자 사이 px (멀면 떠다니는 듯 보인다)
@export var seed_value: int = 400
@export var after: float = 1.2
@export var shake: float = 0.25  ## 무리마다 한 번

@export_group("발밑 붓 먼지 (땅)")
@export var dust_tex: Texture2D  ## 마른 붓 흙먼지 (가로 그림, 왼쪽이 뭉침)
@export var dust_tint: Color = Color(1.0, 0.95, 0.85, 0.6)
@export var dust_life: float = 0.55
@export var dust_size: Vector2 = Vector2(190, 84)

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
	for t in [crowd.tex if crowd else null, dust_tex, splash_tex, shadow, streak_tex]:
		if t:
			out.append(t)
	return out
