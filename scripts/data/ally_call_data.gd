class_name AllyCallData
extends Resource
## 아군 장면 부르기 단추 (사용자 20.10 "아군 효과는 함께 싸우기 처럼 버튼으로 하자", 12-17): 판마다 한 번 오는 역사 장면
## (BattleEventData.trigger ≠ CLOCK)을 때가 되면 저절로 여는 대신, 시간으로 찬 단추를 눌러 연다 (AllyCallButton·AllyCallRules).
## button = false면 예전처럼 저절로 (SetPieceTrigger 조건). 시험판 스위치 '아군 장면: 단추 / 자동'.

const PATH := "res://data/combat/ally_call.tres"

@export var button: bool = true
## 다 차는 싸움 시간(초): 판이 흐르는 동안만 (패 고르기·조작 안내·멈춤 동안 멈춤). 지금 저절로 열리던 때(마지막 물결 약 130~165초) 조금 앞.
@export var charge_time: float = 120.0
## 판마다 쓸 수 있는 횟수 (다 쓰면 단추가 사라진다). 찬 단추는 물결·구역을 넘어 쓸 때까지 남는다.
@export var uses: int = 1
## 쓴 뒤 다시 차는 시간 (uses > 1일 때만).
@export var recharge_time: float = 90.0
@export_group("단추")
## 가운데 = 화면 오른쪽 아래 끝 - from_corner: 함께 싸우기 단추(329, 91, 반지름 42 + 테 7) 바로 위, 테 사이 20px (91 + 49 + 20 + 49).
## 사용자 20.11 순신 "아군 지원 버튼 … 내닫기랑 겹쳐" (12-17): 예전 자리(447, 91 = 왼쪽 옆)는 순신 내닫기 칸 넷(왼쪽 아래 48 + 56×3,
## 반지름 20 + 걸음 고리)에 12px 겹쳤다. 누르는 단추는 오른쪽 아래 무리 안 (한 손 규칙) — 기술 표시 줄 이름 글자 위 30px.
## 함께 싸우기가 없는 판도 같은 자리 (손이 외우게).
@export var from_corner: Vector2 = Vector2(329, 209)
## 큰 기술 단추를 켰을 때 (함께 싸우기 170, 91의 왼쪽, 사이 20px).
@export var from_corner_big: Vector2 = Vector2(288, 91)
@export var radius: float = 42.0
@export var tap_slop: float = 18.0
@export var tap_max_time: float = 0.45
## 다 찼을 때 단추 위 한 줄 (장면 이름은 BattleEventData.call_name).
@export var ready_text: String = "%s · 눌러 부르기"
@export var hint_time: float = 4.0
@export var font_px: int = 24
@export var ready_sfx: StringName = &"confirm_kill"

static var _default: AllyCallData


static func get_default() -> AllyCallData:
	if _default == null:
		_default = load(PATH) as AllyCallData if ResourceLoader.exists(PATH) else AllyCallData.new()
	return _default


func center(vp: Vector2, big_skill_button: bool = false) -> Vector2:
	return vp - (from_corner_big if big_skill_button else from_corner)
