class_name FriendlyFireData
extends Resource
## 적끼리 맞기 (전장 사건 12-08): 적의 화살·조총 탄(EnemyArrow)이 날아가다 다른 적 몸에 닿으면 그 적이 맞는다.
## 영웅이 졸병 사이로 빠지면 궁수·조총이 자기 편을 쏘게 되는 구조. 수치는 data/combat/friendly_fire.tres.

const PATH := "res://data/combat/friendly_fire.tres"

## 꺼짐 스위치가 아니라 데이터 값: 0이면 적끼리 안 맞는다.
@export_range(0.0, 2.0) var damage_mult: float = 0.5
## 쏜 자리에서 이만큼 날아가기 전엔 편을 안 맞힌다 (쏜 적 바로 옆에 붙은 졸병을 쏘자마자 맞히지 않게).
@export var arm_px: float = 70.0
## 같은 무리(FormationBrain) 안에서는 안 맞는다 (횡대 일제 사격은 자기 줄 너머로 쏜다).
@export var skip_same_formation: bool = true
## 우두머리도 맞는가.
@export var hit_bosses: bool = false
## 맞힌 탄은 거기서 멈춘다 (참) / 뚫고 간다 (거짓).
@export var stop_on_hit: bool = true
## 맞은 적을 탄 방향으로 미는 세기.
@export var push: float = 60.0
## 맞은 적 몸 판정 배율 (적 몸 반지름 × 이 값 + 탄 반지름).
@export var body_scale: float = 0.8

static var _cached: FriendlyFireData


static func get_default() -> FriendlyFireData:
	if _cached == null:
		_cached = load(PATH) as FriendlyFireData
		if _cached == null:
			_cached = FriendlyFireData.new()
	return _cached
