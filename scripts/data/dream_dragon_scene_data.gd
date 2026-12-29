class_name DreamDragonSceneData
extends SetPieceSceneData
## 오죽헌 꿈속 검은 용 (33, 아군 지원): 판정 획(SetPieceSweepData.strokes[0])을 머리가 따라 내려오고, 몸은 머리가 지난 길을 마디마다 늦게 따라온다.
## 갈기·수염이 저마다 흔들리고, 지나는 오죽이 한 무더기씩 휘었다 돌아온다. 큰 타 = 꼬리치기. 크기는 화면 px (폭 720 기준).

@export_group("용")
@export var body_tex: Texture2D
@export var head_tex: Texture2D
@export var hair_tex: Texture2D  ## 갈기·수염 (붓 획)
@export var body_len: float = 1750.0
@export var body_width: float = 205.0
@export var skin_px: float = 1200.0  ## 몸 그림 한 장이 덮는 길이: 몸이 더 길면 되짚어 이어 비늘이 늘어나지 않는다
@export var head_width: float = 400.0
@export var roll_rate: float = 12.0  ## 왼쪽·오른쪽을 볼 때 머리가 뒤집히는 빠르기 (1초에 이만큼, -1 ↔ 1)
@export var joints: int = 44
@export var wave: Vector2 = Vector2(6.0, 40.0)  ## 몸 흔들림 (목, 꼬리)
@export var hair_color: Color = Color(0.21, 0.21, 0.23, 0.85)
@export var mane: int = 7
@export var shadow_color: Color = Color(0.05, 0.05, 0.06, 0.2)
@export var shadow_drop: float = 52.0

@export_group("꼬리치기 (큰 타)")
@export var lash: float = 1.25  ## 꼬리 끝이 도는 각 (라디안)
@export var lash_rate: float = 20.0  ## 꼬리가 도는 가장 빠른 빠르기 (라디안/초)
@export var lash_from: float = 0.35  ## 몸의 이 몫부터 휜다
@export var lash_u: PackedFloat32Array = PackedFloat32Array([-0.35, -0.12, 0.02, 0.2, 0.5])
@export var lash_at: PackedFloat32Array = PackedFloat32Array([0.0, -1.0, 0.95, -0.2, 0.0])  ## 음수 = 위로 감음, 양수 = 내려침

@export_group("오죽")
@export var bamboo_tex: Texture2D
@export var bamboo_at: PackedVector2Array = PackedVector2Array([Vector2(0.08, 0.34), Vector2(0.9, 0.36), Vector2(0.93, 0.7), Vector2(0.1, 0.88)])  ## 뿌리 자리 (화면 몫)
@export var bamboo_tall: float = 340.0
@export var bamboo_bend: float = 1.45  ## 다 누웠을 때의 휨 (라디안)
@export var bamboo_reach: Vector2 = Vector2(110, 170)  ## 몸에서 이 안이면 다 눕고, 그 밖은 둘째 값에 걸쳐 덜

@export_group("둘레")
@export var hero_room: float = 100.0  ## 영웅 둘레를 비우는 반지름
@export var aside_time: float = 0.08  ## 비킴이 바뀔 때 따라가는 시간
@export var head_round: PackedVector2Array = PackedVector2Array([Vector2(-20, 95), Vector2(80, 95), Vector2(165, 45)])  ## 머리를 덮는 동그라미 (목에서 앞으로, 반지름)
@export var head_spare: float = 30.0
@export var head_joints: int = 12  ## 머리가 비킬 때 함께 밀리는 앞 마디 수
@export var hero_mid: float = 55.0  ## 발에서 몸 가운데까지 (둘레는 몸 가운데에서 잰다)
@export var fade: Vector2 = Vector2(0.5, 0.85)


func painter() -> String:
	return "res://scripts/world/hazards/dream_dragon_painter.gd"


func after_time() -> float:
	return fade.y


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t: Texture2D in [body_tex, head_tex, hair_tex, bamboo_tex]:
		if t:
			out.append(t)
	return out
