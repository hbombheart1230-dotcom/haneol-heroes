class_name FormPairUiData
extends Resource
## 변형 고르기 · 짝패 화면의 말과 크기 (32, 사용자 12-25 "짝패랑 변형은 넣자 특색있게"). 값: data/ui/form_pair_ui.tres.
## 크기는 그림 한 변에 대한 몫.

const PATH := "res://data/ui/form_pair_ui.tres"
const SWEEP := &"sweep"
const FOCUS := &"focus"

@export_group("말")
@export var head: String = "%s 완성! 하나를 고르세요"
@export var sweep_word: String = "쓸어버리기"
@export var focus_word: String = "몰아치기"

@export_group("제 그림")
## 패 id → 제 그림 (tools/art/make_form_art.py). 없는 패는 기술 그림에 붓 획을 얹는다.
@export var art: Dictionary = {}
## 획을 얹는 바탕: 기술 그림 이름 → 어둠을 누른 같은 그림 (기술 그림 그대로는 옆의 제 그림보다 뿌옇다). 없으면 기술 그림.
@export var base: Dictionary = {}

@export_group("변형 그림")
## 변형 손의 패 사이 (화면 px): 테 두른 두 장이 한 덩어리로 보이지 않게 평소(16)보다 넓게, 패 크기는 그대로.
@export var form_gap: float = 26.0
## 기술 그림의 금테를 잘라 내는 몫 (한쪽).
@export var icon_trim: float = 0.086
@export var stroke_color: Color = Color(1.0, 0.97, 0.89)
## 영웅 그림의 빛에 맞춘 획 빛깔 (영웅 id → 색). 없으면 stroke_color. 보라는 사임당만.
@export var tints: Dictionary = {&"yi_sun_sin": Color(0.8, 0.95, 1.0), &"gwanggaeto": Color(1.0, 0.9, 0.62),
	&"sejong": Color(1.0, 0.86, 0.6), &"shin_saimdang": Color(0.95, 0.84, 1.0)}
## 쓸어버리기: 그림 전체 + 아래로 퍼지는 넓은 붓 획들 (높이 몫, 너비 몫, 진하기).
@export var sweep_shade: float = 0.88
@export var sweep_strokes: Array[Vector3] = [Vector3(0.66, 0.9, 0.5), Vector3(0.80, 1.15, 0.75), Vector3(0.95, 1.4, 0.95)]
## 몰아치기: 바싹 당긴 그림 + 곧은 한 획.
@export var focus_shade: float = 1.0
@export var focus_zoom: float = 1.5
@export var focus_center: Vector2 = Vector2(0.58, 0.42)
@export var focus_from: Vector2 = Vector2(1.08, 0.47)
@export var focus_to: Vector2 = Vector2(-0.04, 0.98)
@export var focus_width: float = 0.135
@export var focus_alpha: float = 0.8

@export_group("짝 그림")
## 두 그림을 가르는 물결: 위 끝 x, 아래 끝 x, 휘는 폭.
@export var cut_top: float = 0.74
@export var cut_bottom: float = 0.26
@export var cut_bend: float = 0.10
@export var cut_px: float = 6.0
@export var pair_scale: float = 1.05
@export var pair_first: Vector2 = Vector2(-0.22, -0.05)
@export var pair_second: Vector2 = Vector2(0.18, 0.0)

## 변형·짝패 글 크기: 한 줄 더 있어도 평소 손과 같은 높이가 되게.
@export var pair_name_px: int = 38
@export var pair_line_px: int = 24
@export var pair_who_min_px: int = 20

@export_group("고른 뒤 붓글씨")
@export var name_px: int = 104
## 글자 아래쪽을 지나는 먹 획: 굵기, 가운데 자리, 글자 밖으로 나가는 폭 (글자 크기의 몫).
@export var name_ink: float = 1.9
@export var name_ink_y: float = 0.14
@export var name_ink_over: float = 1.0
## 획 = 등급 색 (변형 구릿빛 · 짝패 노랑) × 이 배율: 그림이 회색이라 그만큼 밝힌다.
@export var name_stroke_lift: float = 1.35
@export var name_y: float = 0.5
@export var name_write: float = 0.25
@export var name_hold: float = 0.22
@export var name_out: float = 0.12

static var _cached: FormPairUiData


static func get_default() -> FormPairUiData:
	if _cached == null:
		_cached = load(PATH) as FormPairUiData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = FormPairUiData.new()
	return _cached


func base_of(icon: Texture2D) -> Texture2D:
	return base.get(StringName(icon.resource_path.get_file().get_basename()), icon) as Texture2D


func tint(hero: HeroData) -> Color:
	return tints.get(hero.id, stroke_color) if hero else stroke_color


func side_word(side: StringName) -> String:
	return sweep_word if side == SWEEP else focus_word
