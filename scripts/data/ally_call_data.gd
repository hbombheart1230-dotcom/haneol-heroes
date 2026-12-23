class_name AllyCallData
extends Resource
## 아군 장면 부르기 단추 (사용자 20.10 "아군 효과는 함께 싸우기 처럼 버튼으로 하자", 12-17): 판마다 한 번 오는 역사 장면
## (BattleEventData.trigger ≠ CLOCK)을 때가 되면 저절로 여는 대신, 시간으로 찬 단추를 눌러 연다 (AllyCallButton·AllyCallRules).
## 판에 단추가 없으면 (화면 없는 시험) 예전처럼 저절로 (SetPieceTrigger 조건).

const PATH := "res://data/combat/ally_call.tres"

## 첫 충전에 드는 싸움 시간(초). 0 = 판 시작부터 찬 채 (사용자 12-21 "처음부터 충전되서 시작", 값 한 칸으로 — 규칙 코드는 그대로).
## 예전 120초 (판이 흐르는 동안만: 패 고르기·조작 안내·멈춤 동안 멈춤).
@export var charge_time: float = 0.0
## 판마다 쓸 수 있는 횟수 (다 쓰면 단추가 사라진다). 찬 단추는 물결·구역을 넘어 쓸 때까지 남는다.
@export var uses: int = 1
## 쓴 뒤 다시 차는 시간 (uses > 1일 때만).
@export var recharge_time: float = 90.0
@export_group("단추")
## 가운데 = 화면 오른쪽 아래 끝 - from_corner. 사용자 12-18 "우리편 지원 버튼 위치 바꿔 거슬려 원래 같이싸우기 자리에 넣고 크기를 좀 줄이자":
## 함께 싸우기의 예전 자리 = 기술 표시 원 셋 바로 왼쪽, 아래 끝 맞춤 (테 아래 끝 = 기술 원 아래 끝: 42 + 36 + 7 = 85),
## 가장 왼쪽 기술 원(228, 반지름 32)과 테 사이 16px (228 + 32 + 16 + 43). 함께 싸우기는 그 왼쪽 (HomeSummonData 419, 85).
## 예전: 12-17 (329, 209) 함께 싸우기 위, 그 전 (447, 91) 왼쪽 옆 (순신 내닫기 칸과 겹침).
## 함께 싸우기가 없는 판도 같은 자리 (손이 외우게).
@export var from_corner: Vector2 = Vector2(319, 85)
## 큰 기술 단추를 켰을 때: 큰 단추(170, 300) 바로 아래 같은 세로줄 (예전 함께 싸우기 자리), 함께 싸우기는 왼쪽 (270, 85).
@export var from_corner_big: Vector2 = Vector2(170, 85)
## 예전 42 → 36 (사용자 12-18 "크기를 좀 줄이자", 함께 싸우기와 같음).
@export var radius: float = 36.0
@export var tap_slop: float = 18.0
@export var tap_max_time: float = 0.45
## 다 찼을 때 단추 위 한 줄 (장면 이름은 BattleEventData.call_name).
@export var ready_text: String = "%s · 눌러 부르기"
## 대장이 나타나 다시 찼을 때 단추 위 한 줄 (대장 등장 띠·카드와 겹치지 않게 refill_delay초 뒤).
@export var refill_text: String = "아군이 다시 왔다"
@export var refill_delay: float = 2.8
## 다 쓴 단추의 흐림 (1 = 그대로).
@export var spent_alpha: float = 0.35
## 누르거나 다시 찼을 때 번쩍임 시간(초).
@export var flash_time: float = 0.35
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
