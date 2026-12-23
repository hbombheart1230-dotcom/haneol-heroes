class_name GuardStrokeData
extends Resource
## 막기 그림 (12-23, PlayerGuard·GuardStroke·HeroBadge): 막은 쪽 붓 획 + 글, 체력 띠 옆 남은 수. 있는 그림만 (휜 붓 획 InkPaint.CRESCENT, 붓 방패).

const PATH := "res://data/feel/guard_stroke.tres"

@export_group("막은 순간 (맞은 쪽 붓 획)")
## 맞은 쪽으로 부푼 휜 획 하나: 길이(맞은 쪽을 가로지름)·깊이(px), 영웅 몸 가운데에서 맞은 쪽으로 떨어진 거리, 몸 가운데 높이(발에서 위로 px).
@export var length: float = 138.0
@export var thick: float = 92.0
@export var out_px: float = 44.0
@export var body_up: float = 44.0
@export var ink: Color = Color(0.17, 0.17, 0.22, 0.97)
@export var edge: Color = Color(0.96, 0.92, 0.82, 0.95)
@export var edge_px: float = 6.0
## 그어지는 시간 · 머무는 시간 · 옅어지는 시간 (초).
@export var draw_time: float = 0.07
@export var hold_time: float = 0.2
@export var fade_time: float = 0.22
## 글 높이 (발에서 위로 px): 머리 위.
@export var word_up: float = 118.0
## 획이 처음 나타나는 크기 (1까지 커짐), 그리는 층 (몸·적 위, 맞음 섬광 20 아래).
@export var start_scale: float = 0.55
@export var draw_z: int = 6
@export var sfx: StringName = &"confirm_big"
@export var trauma: float = 0.25
@export var word: String = "막았다"
@export var word_color: Color = Color(0.97, 0.94, 0.86)
@export_group("남은 수 (초상 옆, 체력 띠 바로 위)")
@export var icon: Texture2D
## 방패 그림 칸 크기(px, 그림은 칸 너비의 절반쯤), 방패 사이, 첫 방패 자리 (초상 오른쪽·체력 띠 바로 위: 물결 글·우두머리 띠와 안 겹침).
@export var icon_px: float = 40.0
@export var icon_gap: float = 22.0
@export var icon_at: Vector2 = Vector2(144.0, 108.0)
## 한 줄에 이만큼, 넘으면 (덧막기) 윗줄로.
@export var icon_row: int = 3
## 쓴 자리 (다음 숨 고르기에 다시 참): 이만큼만 보인다.
@export var spent_alpha: float = 0.25

static var _cached: GuardStrokeData


static func get_default() -> GuardStrokeData:
	if _cached == null:
		_cached = load(PATH) as GuardStrokeData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = GuardStrokeData.new()
	return _cached
