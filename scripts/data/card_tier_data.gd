class_name CardTierData
extends Resource
## 강화 패 등급 (사용자 2026-12-02 "짝패가 티가 안 난다, 등급이 보였으면"): 테두리 색·바깥 빛·아래 이름 띠.
## 칸 차례 = CardTier.Tier (보통 · 솜씨 · 짝 · 큰 변형 · 비움). 붉은색은 적 예고 전용이라 쓰지 않는다.
## 위 종류 띠(튼튼히·많이·빠르게)는 등급 색과 섞이지 않게 옅은 회색 + 글만 종류 색 (band_grey).

const PATH := "res://data/ui/card_tier.tres"

@export var names: PackedStringArray = PackedStringArray(["보통", "솜씨", "짝", "큰 변형", "비움"])
@export var colors: Array[Color] = [Color(0.92, 0.91, 0.86), Color(0.43, 0.67, 1.0), Color(1.0, 0.84, 0.25),
	Color(0.78, 0.55, 0.32), Color(0.7, 0.47, 0.9)]
## 등급마다 바깥 빛 (0이면 없음: 보통).
@export var glow: PackedFloat32Array = PackedFloat32Array([0.0, 0.55, 0.6, 0.55, 0.55])
## 빛 두께(px), 테두리 굵기(px).
@export var glow_px: float = 14.0
@export var edge_px: float = 5.0
## 아래 이름 띠 높이(px)와 글 크기.
@export var name_band_px: float = 40.0
@export var name_px: int = 26
## 위 종류 띠 바탕 (옅은 회색).
@export var band_grey: Color = Color(0.42, 0.41, 0.4)

@export_group("패 바탕 (12-27 사용자 '짝패랑 변환 카드 티가 안나는데 색이')")
## 등급마다 패 바탕 (알파 0 = 검은 옻칠 그대로): 변형 = 짙은 구리, 짝 = 밝은 노란 금. 금색 계열은 이 둘만 쓴다.
@export var fills: Array[Color] = [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.93, 0.73, 0.2), Color(0.55, 0.3, 0.14), Color(0, 0, 0, 0)]
## 바탕 위 글씨: 이름, 나머지 줄, 글자 둘레.
@export var name_colors: Array[Color] = [Color(0.95, 0.91, 0.82), Color(0.95, 0.91, 0.82), Color(0.13, 0.08, 0.03), Color(1, 0.93, 0.8), Color(0.95, 0.91, 0.82)]
@export var body_colors: Array[Color] = [Color(0.95, 0.91, 0.82), Color(0.95, 0.91, 0.82), Color(0.05, 0.02, 0), Color(1, 0.95, 0.87), Color(0.95, 0.91, 0.82)]
@export var halos: Array[Color] = [Color(0, 0, 0, 0.9), Color(0, 0, 0, 0.9), Color(1, 0.86, 0.42, 0.75), Color(0.2, 0.09, 0.03, 0.9), Color(0, 0, 0, 0.9)]
## 바탕 안쪽 가는 선과 그림 테 (알파 0 = 등급 색 그대로).
@export var inner_edges: Array[Color] = [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.28, 0.17, 0.05), Color(0.95, 0.7, 0.45), Color(0, 0, 0, 0)]
## 바탕 붓결: 획 수, 획 굵기(px), 진하기, 가장자리를 눌러 어둡게 하는 정도.
@export var grain_strokes: int = 26
@export var grain_px: float = 15.0
@export var grain_alpha: float = 0.14
@export var grain_edge: float = 0.3
@export_group("평소 패")
## 그림 테 (가라앉은 색), 다 모으는 여섯째 장의 테 (밝은 상아), 이번에 켜질 점 (옥색).
@export var plain_edge: Color = Color(0.42, 0.4, 0.37)
@export var complete_edge: Color = Color(1, 0.98, 0.92)
@export var next_dot: Color = Color(0.5, 0.82, 0.74)
## 평소 그림에서 새겨진 금테를 잘라 내는 몫(한쪽), 오른쪽 아래 동그란 표시의 가운데 · 반지름 · 덮을 금 고리까지의 반지름 (원래 그림 한 변의 몫), 그림 테에서 들이는 폭 (그려진 그림 한 변의 몫, 패에서 7px).
@export var art_trim: float = 0.098
@export var badge_at: Vector2 = Vector2(0.803, 0.803)
@export var badge_r: float = 0.128
@export var badge_cover: float = 0.178
@export var badge_inset: float = 0.038

static var _cached: CardTierData


static func get_default() -> CardTierData:
	if _cached == null:
		_cached = load(PATH) as CardTierData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = CardTierData.new()
	return _cached


func name_of(t: int) -> String:
	return names[t] if t >= 0 and t < names.size() else ""


func color_of(t: int) -> Color:
	return colors[t] if t >= 0 and t < colors.size() else Color.WHITE


## 바탕이 칠해지는 등급인가 (변형 · 짝).
func filled(t: int) -> bool:
	return _at(fills, t).a > 0.0


func fill_of(t: int) -> Color:
	return _at(fills, t) if filled(t) else UiStyle.LACQUER


func name_color(t: int) -> Color:
	return _at(name_colors, t)


func body_color(t: int) -> Color:
	return _at(body_colors, t)


func halo_of(t: int) -> Color:
	return _at(halos, t)


func inner_edge(t: int) -> Color:
	return _at(inner_edges, t) if _at(inner_edges, t).a > 0.0 else color_of(t)


static func _at(list: Array[Color], t: int) -> Color:
	return list[t] if t >= 0 and t < list.size() else Color.TRANSPARENT


func glow_of(t: int) -> float:
	return glow[t] if t >= 0 and t < glow.size() else 0.0
