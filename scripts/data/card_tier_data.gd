class_name CardTierData
extends Resource
## 강화 패 등급 (사용자 2026-12-02 "짝패가 티가 안 난다, 등급이 보였으면"): 테두리 색·바깥 빛·아래 이름 띠.
## 칸 차례 = CardTier.Tier (일반 · 기술 · 짝패 · 변형 · 비움). 붉은색은 적 예고 전용이라 쓰지 않는다.
## 위 종류 띠(튼튼히·많이·빠르게)는 등급 색과 섞이지 않게 옅은 회색 + 글만 종류 색 (band_grey).

const PATH := "res://data/ui/card_tier.tres"

@export var names: PackedStringArray = PackedStringArray(["일반", "기술", "짝패", "변형", "비움"])
@export var colors: Array[Color] = [Color(0.92, 0.91, 0.86), Color(0.43, 0.67, 1.0), Color(1.0, 0.84, 0.25),
	Color(0.69, 0.47, 0.27), Color(0.7, 0.47, 0.9)]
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
## 이번에 골라 찰 점 (옥색).
@export var next_dot: Color = Color(0.5, 0.82, 0.74)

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


func glow_of(t: int) -> float:
	return glow[t] if t >= 0 and t < glow.size() else 0.0
