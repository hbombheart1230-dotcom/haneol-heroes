class_name HeroLineLook
extends Resource
## 영웅 머리 위 한 줄 대사 겉모습·시간 (HeroLineView). 사용자 "대사는 아직 잘 안 보이네" (폰): 글자를 키우고 먹 바탕 띠를 깔고
## 더 오래 띄운다. 붉은색은 쓰지 않는다 (적 위험 예고 전용).

const PATH := "res://data/ui/hero_line.tres"

## 떠 있는 시간(초)과 끝에 흐려지는 시간(초).
@export var show_time: float = 3.0
@export var fade_time: float = 0.6
## 글자 크기(px). 연타 글씨(ComboCounter)와는 avoid_combo가 위아래로 비킨다.
@export var font_px: int = 44
@export var outline_px: int = 9
## 영웅 발밑에서 글 줄까지 높이(화면 px), 화면 위쪽 여백(우두머리 체력 띠 아래로만).
@export var head_offset: float = 200.0
@export var top_margin: float = 150.0
## 연타 글씨와 띄울 위아래 간격, 옆으로 이만큼 안이면 "가깝다" (화면 px).
@export var combo_gap: float = 24.0
@export var combo_reach: float = 140.0
## 다른 문구가 사라지고 더 기다리는 시간(초).
@export var settle_time: float = 0.6
## 우두머리 등장 대사: 소개 카드가 접힌 뒤 이만큼만 비우고 컷인 (Codex 12-09 "카드 뒤 0.2초 빈 박자, 컷인은 따로 한 박자"). 컷인 동안 적은 새 공격을 시작하지 않는다.
@export var boss_settle: float = 0.2
## 글 뒤 먹 바탕 띠 (양 끝이 가는 붓 획 두 겹: 바깥 옅게, 안쪽 진하게). 글 폭 + pad_x, 높이 = 글자 × band_height.
@export var band_color: Color = Color(0.06, 0.05, 0.05, 0.55)
@export var band_soft_alpha: float = 0.28
@export var band_pad_x: float = 70.0
@export var band_height: float = 1.55

static var _default: HeroLineLook


static func default() -> HeroLineLook:
	if _default == null:
		_default = load(PATH) as HeroLineLook if ResourceLoader.exists(PATH) else HeroLineLook.new()
	return _default

@export_group("대사 컷인 (싸우는 중, 사용자 12-09 '컷인은 영웅 대사할 때 조금 길게 1.5~2초')")
## 적 등장(BossIntroDraw)과 짝: 영웅은 왼쪽에서 들어오고 띠는 반대로 기울고 쪽빛 먹. 판을 멈추지 않고 입력도 막지 않는다.
@export var cutin_time: float = 1.8
## 띠 가운데 높이·두께 (화면 높이 비율)와 기울기 (라디안, 적 쪽 반대).
@export var cutin_y: float = 0.3
@export var cutin_band: float = 0.2
@export var cutin_tilt: float = 0.1
@export var cutin_tint: Color = Color(0.04, 0.08, 0.2, 0.9)
## 누끼 인물 폭 (화면 폭 비율)과 밀려 들어오는 거리.
@export var cutin_art_w: float = 0.58
@export var cutin_slide: float = 0.25
## 대사 글 크기 (붓글씨, 두 줄까지 감싼다)와 글이 들어갈 오른쪽 칸 (화면 폭 비율).
@export var cutin_font_px: int = 54
@export var cutin_text_x: float = 0.42
@export var cutin_text_w: float = 0.56
## 띠가 그어지는·사라지는 시간 (초).
@export var cutin_in: float = 0.18
@export var cutin_out: float = 0.25
