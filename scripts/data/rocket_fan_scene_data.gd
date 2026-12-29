class_name RocketFanSceneData
extends SetPieceSceneData
## 경복궁 1433 주화 일제 발사 (33 → 36): 아래 가장자리에 군기감 군사와 땅에 세운 화살통 셋. 심지를 대면 통마다 왼쪽부터 주화가 솟고, 마지막엔 셋이 한꺼번에.
## 발사틀(신기전기) 화차는 1451년이라 쓰지 않는다: 주화는 속이 빈 화살통 같은 데서 쏘았다 (한국민족문화대백과 '주화' E0053467).
## 닿는 때는 판정 부채 그대로 (RocketFanPlan): 졸병마다 굵은 주화가 하나씩, 그 졸병이 쓰러지는 때에 터진다.

@export_group("군사와 화살통")
@export var crowd: SetPieceCrowdData  ## 시트 4 x 3: 군사 둘 (나옴·불붙임·숙임·올려다봄), 찬 통·빈 통·주화·굵은 주화
@export var cases: PackedVector2Array = PackedVector2Array([Vector2(0.27, 0.83), Vector2(0.55, 0.89), Vector2(0.84, 0.8)])  ## 통의 밑동 (화면 몫, 쏘는 차례)
@export var man_at: Vector2 = Vector2(-104.0, 4.0)  ## 통에서 군사의 자리 (px)
@export var mouth: Vector2 = Vector2(34.0, -112.0)  ## 통 밑동에서 주둥이까지 (px)
@export var step_time: float = 0.2  ## 나오고 물러나는 한 걸음
@export var step_far: float = 110.0
@export var ready: float = 0.24  ## 첫 발 앞서 심지를 대고 있는 시간
@export var brace: float = 0.2  ## 쏜 뒤 몸을 숙이고 있는 시간
@export var linger: float = 0.8  ## 마지막 발 뒤 올려다보는 시간
@export var case_kick: Vector2 = Vector2(9.0, 5.0)  ## 쏠 때 통이 밀리는 거리(px)·기우는 각도
@export var ground_shadow: Vector2 = Vector2(150.0, 40.0)
@export_group("주화")
@export var rockets: int = 27  ## 왼쪽 → 오른쪽으로 쓸어 가는 주화 수 (졸병마다 하나씩은 따로 더)
@export var finale: int = 15  ## 마지막에 한꺼번에 닿는 주화 수
@export var finale_land: Vector2 = Vector2(-0.1, 0.05)  ## 그때 (큰 타 = 0)
@export var speed: float = 2.3  ## 날아가는 빠르기 (화면 폭 / 초)
@export var land_from: Vector2 = Vector2(0.04, 0.05)  ## 닿는 자리 (화면 몫, 왼쪽 위)
@export var land_to: Vector2 = Vector2(0.96, 0.7)  ## (오른쪽 아래)
@export var hero_clear: float = 140.0
@export var rocket_len: Vector2 = Vector2(118.0, 158.0)  ## 보통 · 굵은 주화
@export var rocket_part: Rect2 = Rect2(0.0, 0.3, 1.0, 0.4)  ## 칸 안에서 주화가 든 자리 (촉이 오른쪽 끝)
@export var wobble: float = 15.0  ## 길이 좌우로 흔들리는 크기 (px)
@export var flame_tex: Texture2D  ## 붓 불꽃 (powder_stroke: 왼쪽이 굵은 머리, 오른쪽으로 흩어짐)
@export var tail: Vector2 = Vector2(150.0, 46.0)  ## 화약통에서 뒤로 뿜는 불 (길이·폭 px)
@export_group("연기 (뭉게뭉게 큰 덩이, 금방 걷힌다)")
@export var smoke_core: Rect2 = Rect2(512, 544, 128, 128)  ## 연기 속 흰 덩이 (아군 그림판의 칸)
@export var smoke_color: Color = Color(0.95, 0.94, 0.9, 0.82)
@export var mouth_smoke: Vector2 = Vector2(150.0, 0.62)  ## 주둥이에서 터지는 덩이 (크기 px, 걷히는 시간 초)
@export var trail_smoke: Vector2 = Vector2(84.0, 0.42)  ## 지나간 자리의 덩이
@export var trail_puffs: int = 5
@export_group("닿은 자리")
@export var burst: Vector2 = Vector2(150.0, 215.0)  ## 터짐 크기 (보통 · 굵은 주화, px)
@export var fire_life: float = 0.2  ## 불이 터지는 시간 (그 뒤 연기)
@export var fire_fan: PackedFloat32Array = PackedFloat32Array([-168.0, -128.0, -92.0, -54.0, -14.0])  ## 불이 튀는 쪽 (도)
@export var burst_smoke: Color = Color(0.62, 0.55, 0.48, 0.72)  ## 터진 뒤 오르는 흙빛 연기 (까맣지 않게)
@export var burst_smoke_life: float = 0.5
@export var chip_tex: Texture2D  ## 튀는 널조각 낱장 (3 x 2칸)
@export var chip_frame: float = 0.07
@export var soot_tex: Texture2D  ## 튄 먹 (brush_splat)
@export var soot_color: Color = Color(0.1, 0.07, 0.05, 0.5)
@export var soot_flat: float = 0.42
@export var soot_life: float = 1.1
@export_group("그 밖")
@export var shake: float = 0.2  ## 통마다 첫 발에 한 번, 한꺼번에 닿을 때 두 배
@export var seed_value: int = 1433
@export var after: float = 1.25  ## 마지막 그을음까지 걷힌 뒤 끝난다


func painter() -> String:
	return "res://scripts/world/hazards/rocket_fan_painter.gd"


func after_time() -> float:
	return after


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t: Texture2D in [crowd.tex if crowd else null, flame_tex, chip_tex, soot_tex]:
		if t:
			out.append(t)
	return out
