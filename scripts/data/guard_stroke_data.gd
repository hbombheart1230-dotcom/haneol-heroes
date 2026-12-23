class_name GuardStrokeData
extends Resource
## 막기 그림 (12-23, PlayerGuard·GuardStroke·HeroBadge): 막은 쪽 붓 획 + 글, 체력 띠 옆 남은 수. 있는 그림만 (붓 획 InkPaint.STROKE, 붓 방패).

const PATH := "res://data/feel/guard_stroke.tres"

@export_group("막은 순간 (맞은 쪽 붓 획)")
## 획 길이·굵기(px), 영웅 몸 가운데에서 맞은 쪽으로 떨어진 거리, 몸 가운데 높이(발에서 위로 px).
@export var length: float = 132.0
@export var thick: float = 34.0
@export var out_px: float = 54.0
@export var body_up: float = 44.0
@export var ink: Color = Color(0.09, 0.08, 0.1, 0.96)
@export var edge: Color = Color(0.96, 0.92, 0.82, 0.95)
@export var edge_px: float = 6.0
## 그어지는 시간 · 머무는 시간 · 옅어지는 시간 (초).
@export var draw_time: float = 0.07
@export var hold_time: float = 0.2
@export var fade_time: float = 0.22
@export var word: String = "막았다"
@export var word_color: Color = Color(0.97, 0.94, 0.86)
@export_group("남은 수 (체력 띠 옆)")
@export var icon: Texture2D
## 방패 그림 칸 크기(px, 그림은 칸 너비의 절반쯤), 방패 사이, 띠 끝에서 첫 방패까지.
@export var icon_px: float = 40.0
@export var icon_gap: float = 24.0
@export var icon_from: float = 16.0
## 쓴 자리 (다음 숨 고르기에 다시 참): 이만큼만 보인다.
@export var spent_alpha: float = 0.25

static var _cached: GuardStrokeData


static func get_default() -> GuardStrokeData:
	if _cached == null:
		_cached = load(PATH) as GuardStrokeData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = GuardStrokeData.new()
	return _cached
