class_name VineSceneData
extends SetPieceSceneData
## 묵포도 넝쿨과 먹비 (33, 아군 지원): 줄기 셋(VineSweepData)이 적 떼 쪽으로 자라 적을 감고, 송이가 하나씩 터져 먹비가 된다. 큰 타 = 큰 송이.
## 크기는 화면 px (폭 720 기준). 자리·때는 VinePlan, 그리기는 vine_painter.gd.

@export_group("그림")
@export var parts_tex: Texture2D  ## 잎 둘·송이·알·덩굴손 한 장 (tools/art/make_vine_parts.py)
@export var stem_tex: Texture2D  ## 줄기 붓 획
@export var splat_tex: Texture2D
@export var dot_tex: Texture2D
@export var ink_color: Color = Color(0.15, 0.15, 0.16, 1.0)
@export var splat_color: Color = Color(0.13, 0.12, 0.15, 0.85)

@export_group("뻗는 길")
@export var pull_range: float = 0.28  ## 이만큼(화면 폭 몫) 안의 적 떼가 줄기를 당긴다
@export var pull_most: float = 0.2  ## 줄기의 한 점이 끌려가는 가장 먼 거리 (화면 폭 몫)
@export var hero_room: float = 100.0  ## 영웅 둘레를 비우는 반지름 (몸 가운데에서)
@export var aside: float = 2.6  ## 비켜 휘는 폭 (비우는 반지름의 몇 배)
@export var hero_mid: float = 55.0  ## 발에서 몸 가운데까지
@export var stem_width: Vector2 = Vector2(28, 11)

@export_group("잎과 송이")
@export var gap: Vector2 = Vector2(88, 138)  ## 마디 사이 (가장 좁게, 넓게)
@export var leaf: Vector2 = Vector2(84, 176)
@export var bunch: Vector2 = Vector2(118, 158)
@export var big_bunch: float = 338.0
@export var big_at: float = 0.47  ## 큰 송이가 달리는 가로 자리 (화면 폭 몫)
@export var big_from: float = -0.6

@export_group("감기")
@export var coil_most: int = 24
@export var coil_time: float = 0.16
@export var coil_wide: float = 1.5  ## 몸 반지름의 몇 배로 두르나
@export var coil_tall: float = 2.2
@export var twig_wait: float = 0.05  ## 줄기 머리가 지나고 잔가지가 돋기까지
@export var twig_least: float = 0.08  ## 잔가지가 발까지 뻗는 가장 짧은 시간

@export_group("먹비")
@export var burst_life: float = 0.55
@export var burst_size: Vector2 = Vector2(110, 250)
@export var grains: int = 9
@export var seed_value: int = 11

@export_group("뒤끝")
@export var fall_from: float = 0.15  ## 잎이 지기 시작하는 때
@export var fall_time: float = 0.5
@export var fall_drop: float = 170.0
@export var fade: Vector2 = Vector2(0.3, 1.05)
@export var dry_step: float = 0.13  ## 갈래가 걷히기 시작하고 이만큼 뒤에 그 어미 줄기가 걷힌다


func painter() -> String:
	return "res://scripts/world/hazards/vine_painter.gd"


func after_time() -> float:
	return fade.y


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t: Texture2D in [parts_tex, stem_tex, splat_tex, dot_tex]:
		if t:
			out.append(t)
	return out
