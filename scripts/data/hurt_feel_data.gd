class_name HurtFeelData
extends Resource
## 영웅이 맞는 순간의 무게 (작은 피격, 메인 12-08 사용자 승인): 맞을 때 때릴 때보다 약하던 것 (멈춤 없음·움찔 없음)을 채운다.
## 맞는 순간 잠깐 멈추고, 맞은 반대쪽으로 몸이 움찔하며 살짝 밀린다. 연속으로 맞으면 gap초 안에는 다시 걸지 않는다.
## 피해·무적은 그대로 (PlayerHurt.take). 멈춤은 멈춤 끈 쪽(시뮬·도우미)에선 안 건다. 밀림은 판정에도 들어간다.

const PATH := "res://data/feel/hurt_feel.tres"

## 맞는 순간 멈춤 (실제 시간 초)과 그동안 게임 시간 배율. 0 = 멈춤 없음.
@export var stop: float = 0.06
@export var stop_scale: float = 0.05
## 연속 피격 간격: 지난 반응에서 이만큼(실제 시간 초) 안 지났으면 멈춤·밀림·움찔을 다시 걸지 않는다.
@export var gap: float = 0.35
## 맞은 반대쪽으로 밀리는 거리(px)와 시간(초). 0 = 안 밀림. 이미 끌리거나 밀리는 중이면 안 밀린다.
@export var push_px: float = 22.0
@export var push_time: float = 0.1
## 움찔 (그림만): 맞은 반대쪽으로 몸(발 축)이 기우는 각도(도)·그림이 물러나는 거리(px)·나갔다 돌아오는 시간(초).
@export var flinch_deg: float = 9.0
@export var flinch_px: float = 7.0
@export var flinch_time: float = 0.14

@export_group("적장 타의 몸 (HeroBlow.Style, 그림만 — 못 움직이는 시간 없음)")
## 나갔다 돌아오는 시간(초). 맞은 순간의 흰 번쩍·먹 튐이 걷힌 뒤에도 보이게 길다.
@export var blow_time: float = 0.42
## 쓸기: 윗몸이 칼 가는 쪽으로 돌아가는 각(도)·온몸이 그쪽으로 기우는 각(도)·물러나는 px.
@export var sweep_twist: float = 98.0
@export var sweep_tilt: float = 30.0
@export var sweep_px: float = 18.0
## 찌르기: 허리가 접히는 각(도)·뒤로 기우는 각(도)·물러나는 px.
@export var thrust_bend: float = 63.0
@export var thrust_tilt: float = 24.0
@export var thrust_px: float = 24.0
## 내려찍기: 무릎이 꺾이는 각(도)·숙이는 각(도).
@export var slam_knee: float = 70.0
@export var slam_bend: float = 39.0
## 충격파: 발이 뜨는 px·뒤로 기우는 각(도).
@export var rise_px: float = 18.0
@export var rise_tilt: float = 21.0
## 적장에게 맞은 첫 이만큼(초) 동안 영웅을 이 층에 그린다: 번쩍 먹 튐·원소 획(FxLayer 5 + 획 5) 위로 몸이 보이게 (효과 크기·자리는 그대로).
## 친 적이 영웅보다 앞(화면 아래)에 서 있으면 안 올린다 — 적 몸에 가리는 규칙 그대로.
@export var over_fx_time: float = 0.15
@export var over_fx_z: int = 11

static var _cached: HurtFeelData


static func get_default() -> HurtFeelData:
	if _cached == null:
		_cached = load(PATH) as HurtFeelData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = HurtFeelData.new()
	return _cached
