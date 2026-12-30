class_name GuardStrokeData
extends Resource
## 막기 그림 (PlayerGuard·GuardStroke·HeroBadge): 막은 순간 맞은 쪽에 서는 붓 방패 + 글, 초상 옆 남은 수. 셋 다 같은 방패 그림 하나 (icon).
## 12-30 사용자 "막았는지 딱 보이게": 검은 휜 획은 떼 속에서 적의 공격 획과 섞여 방패로 바꿈.

const PATH := "res://data/feel/guard_stroke.tres"

@export_group("막은 순간 (맞은 쪽 붓 방패)")
## 방패 키(px, 영웅 키의 0.9배쯤). 자리 = 몸 가운데(발에서 body_up 위)에서 맞은 쪽으로 옆 out_side · 위 out_up · 아래 out_down (얼굴을 안 가리게 아래는 짧게).
@export var height: float = 100.0
@export var body_up: float = 46.0
@export var out_side: float = 50.0
@export var out_up: float = 26.0
@export var out_down: float = 24.0
## 맞은 쪽으로 기우는 각(라디안, 옆에서 맞을 때), 받은 쪽에서 밀리는 거리(px).
@export var tilt: float = 0.14
@export var recoil: float = 9.0
## 나타날 때 크기 → 1 (pop초). 금은 crack_from~crack_to초에 가고, 조각은 break_at초부터 벌어지며 life초에 다 사라진다 (멈춤 stop까지 더해 0.5초).
@export var start_scale: float = 1.3
@export var pop: float = 0.05
@export var crack_from: float = 0.1
@export var crack_to: float = 0.2
@export var break_at: float = 0.2
@export var life: float = 0.45
## 조각이 벌어지는 거리 · 내려앉는 거리(px) · 도는 각(라디안), 방패 둘레의 먹 테(px), 금 굵기(px)와 먹색.
@export var spread: float = 22.0
@export var sink: float = 12.0
@export var turn: float = 0.22
@export var rim_px: float = 4.0
@export var crack_px: float = 5.0
@export var crack_ink: Color = Color(0.1, 0.09, 0.11, 0.95)
## 그리는 층 (몸·적 위, 맞음 섬광 20 아래).
@export var draw_z: int = 6
## 막은 순간의 멈춤(초).
@export var stop: float = 0.05
@export var sfx: StringName = &"guard_block"
@export var trauma: float = 0.25
@export_group("막았다 글")
@export var word: String = "막았다"
@export var word_color: Color = Color(1.0, 0.97, 0.88)
@export var word_px: int = 46
@export var word_rim: int = 14
@export var word_rim_color: Color = Color(0.1, 0.09, 0.11)
## 글 밑줄 높이 (발에서 위로 px), 층 (적 이름·막대 위), 또렷이 머무는 시간 (그 뒤 life까지 옅어짐).
@export var word_up: float = 150.0
@export var word_z: int = 21
@export var word_hold: float = 0.32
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
## 하나 쓴 순간 그 방패가 커지는 배 · 옅어지기까지의 시간(초).
@export var spent_pop: float = 1.9
@export var spent_time: float = 0.45

static var _cached: GuardStrokeData


static func get_default() -> GuardStrokeData:
	if _cached == null:
		_cached = load(PATH) as GuardStrokeData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = GuardStrokeData.new()
	return _cached
