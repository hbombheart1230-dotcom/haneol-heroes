class_name ButterflySceneData
extends SetPieceSceneData
## 초충도 나비 떼 (33, 아군 지원): 나비 세 빛깔에서 한 마리씩 제 날갯짓·크기·오르내림·도는 쪽으로 난다. 왼날개·오른날개가 따로 접힌다.
## 같이 쓰는 것은 떼의 길뿐 = 판정 획(SetPieceSweepData.strokes[0]). 앞 나비가 획의 머리, 나머지는 뒤에 줄줄이. 자리·크기는 화면 px (폭 720 기준).

@export var crowd: SetPieceCrowdData  ## 칸마다 한 빛깔 (옥빛·흰빛·호랑나비), count = 마릿수
@export var kinds: PackedFloat32Array = PackedFloat32Array([0.6, 0.25, 0.15])  ## 빛깔마다의 몫 (옥빛이 많은 떼는 사용자가 고른 것, 12-16)
@export var tones: PackedColorArray = PackedColorArray([Color(1.05, 1.05, 1.0), Color(1.3, 1.29, 1.22), Color(1.42, 1.24, 0.84)])  ## 빛깔마다 밝히기 (누런 종이 위에서 흰 나비는 희게, 호랑나비는 노랗게)
@export_range(0.0, 0.4) var uneven_light: float = 0.14  ## 저마다 다른 밝기
@export var seed_value: int = 1504
@export var after: float = 0.85

@export_group("떼")
@export var tail_time: float = 0.36  ## 맨 뒤 나비가 머리보다 늦는 시간
@export var tail_pow: float = 1.25  ## 클수록 앞이 빽빽하고 꼬리가 성기다
@export var lane: float = 135.0  ## 길에서 옆으로 벌어지는 폭
@export var sway: Vector2 = Vector2(20, 26)  ## 저마다 떠다니는 거리 (길 쪽, 옆)
@export var small: Vector2 = Vector2(58, 96)  ## 작은 나비의 폭
@export var big: Vector2 = Vector2(125, 165)  ## 큰 나비의 폭
@export_range(0.0, 1.0) var big_part: float = 0.065  ## 큰 나비의 몫 (모두 떼의 앞쪽)
@export var big_gap: float = 0.06  ## 큰 나비끼리 앞뒤로 떨어지는 시간 (길에서 130px쯤 = 몸 하나)
@export var big_lane: float = 0.5  ## 큰 나비가 좌우로 갈라서는 몫 (lane의)
@export var big_calm: float = 0.4  ## 큰 나비가 제 줄에서 흔들리는 몫
@export var hero_room: float = 100.0  ## 영웅 둘레를 비우는 반지름
@export var foe_room: float = 62.0  ## 살아 있는 적의 몸 가운데 둘레에서 비켜 나는 반지름
@export var foe_push: float = 90.0  ## 적 무리를 비켜 가는 가장 먼 거리
@export_range(0.0, 1.0) var over_foes: float = 0.25  ## 비키지 않고 적 위로 지나가는 몫

@export_group("날갯짓")
@export var flap_hz: float = 5.2  ## 폭 80px 나비의 빠르기 (큰 나비는 느리다)
@export_range(0.1, 1.0) var fold: float = 0.2  ## 다 접었을 때 남는 날개 폭
@export_range(0.0, 0.6) var fold_shade: float = 0.18  ## 접힌 날개가 어두워지는 몫
@export var body_part: float = 0.06  ## 날개가 접혀도 제 폭으로 남는 몸통 (그림 폭 몫)
@export_range(0.2, 1.0) var open_long: float = 0.55  ## 작을수록 편 채로 오래 있고 짧게 접는다
@export var lift: float = 0.32  ## 접을 때 날개 끝이 뒤로 처지는 몫

@export_group("흩어짐")
@export var part_u: Vector2 = Vector2(-0.12, 0.16)  ## 저마다 떠나는 때 (큰 타 = 0)
@export var part_speed: float = 330.0
@export var part_push: float = 1500.0
@export var fade: Vector2 = Vector2(0.35, 0.8)

@export_group("그림자·먹")
@export var shadow_color: Color = Color(0.1, 0.12, 0.1, 0.16)
@export var shadow_drop: float = 46.0
@export var ink_tex: Texture2D  ## 쓰러진 벌레 자리에 튀는 붓 획 (뾰족한 끝 = 오른쪽)
@export var ink_colors: PackedColorArray = PackedColorArray([Color(0.1, 0.34, 0.27, 0.9), Color(0.2, 0.48, 0.36, 0.85), Color(0.08, 0.24, 0.22, 0.9)])  ## 옥빛 먹
@export var ink_size: Vector2 = Vector2(190, 84)  ## 길이, 폭
@export var ink_life: float = 0.5


func painter() -> String:
	return "res://scripts/world/hazards/butterfly_painter.gd"


func after_time() -> float:
	return after


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t: Texture2D in [crowd.tex if crowd else null, ink_tex]:
		if t:
			out.append(t)
	return out
