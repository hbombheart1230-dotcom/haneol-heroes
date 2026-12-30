class_name LeapFeelData
extends Resource
## 뛰기·땅굴 공격(EnemyAttackData.leap, EnemyLeap) 공통 값 (data/combat/leap_feel.tres, 사용자 12-08 "땅굴파기와 점프 공격").
## 공격마다 다른 값(따라가는 빠르기·멈춤·빈틈 recovery)은 그 공격 자료에, 모두 같은 값은 여기.

const PATH := "res://data/combat/leap_feel.tres"
static var _cached: LeapFeelData

## 뛰기·땅굴 예고는 동시에 이 수까지 (위험한 예고 2개 이하 규칙). 0 = 제한 없음. 우두머리도 같이 센다.
@export var max_at_once: int = 2
@export_group("땅굴 예고")
## 땅굴: 따라가는 동안은 예고 채움·테두리를 숨기고 (흙 둔덕 자취만), 내려치기 이 초 전부터 빨강 테두리가 뜬다.
## leap_lock보다 짧으면 leap_lock으로 (멈춘 뒤에는 언제나 보임). 0 이하 = 처음부터 보임 (예전).
@export var burrow_tell_show: float = 0.8
## 끄면 우두머리 땅굴(초충도 개구리·사마귀)은 예전처럼 처음부터 예고가 보인다.
@export var burrow_tell_late_boss: bool = false
@export_group("뛰기 몸")
## 켜면 뛰기(JUMP) 동안 몸을 숨기지 않고 높이 띄운다 (사용자 12-08 '뛰어 들어오는 애들이 안 보임'). 끄면 예전처럼 그림자만.
@export var jump_show_body: bool = true
## 가장 높이 뜨는 높이(px), 따라가는 시간 가운데 꼭대기까지 오르는 몫 (0~1).
@export var jump_height: float = 150.0
@export var jump_rise: float = 0.3
## 착지 때 먹 먼지 (비면 없음).
@export var land_vfx: SkillVfxData
@export_group("뜬 몸 (JumpLook)")
## 이 높이(px)부터 다 뜬 것으로 본다. 다 떴을 때 땅 그림자 크기·진하기 몫과 몸이 커지는 몫.
@export var air_full_px: float = 85.0
@export var air_shadow_scale: float = 0.5
@export var air_shadow_alpha: float = 0.65
## 내려앉는 순간 땅 그림자 진하기 (서 있을 때 옅은 졸병도 뜬 동안은 이 진하기에서 옅어진다: 더 옅게만 하면 밝은 바닥에서 사라졌다).
@export var air_ink: float = 0.55
@export var air_body_grow: float = 0.1
## 뛰기 직전 눌림·내려앉은 뒤 눌림 시간(초)과 가장 눌린 모양.
@export var press_time: float = 0.034
@export var land_time: float = 0.1
@export var press_squash: Vector2 = Vector2(1.1, 0.86)
@export_group("바닥 예고 없는 판(지옥)의 뛰기 그림자")
## 뛰는 몸은 땅 그림자 하나로 떨어질 자리를 말한다 (12-30, 과녁 점 대신): 따라오는 동안 [크기 몫, 진하기], 굳는 순간부터 진하기,
## 굳자마자 크기 몫 → 땅에 닿을 때 크기 몫. 크기 1 = 보통의 땅 그림자.
@export var hell_air_scale: float = 0.6
@export var hell_air_alpha: float = 0.45
## 가장 작은 반지름(px): 영웅 제 그림자에 묻히지 않게. 굳은 뒤 둘레의 옅은 한지빛 번짐 (어두운 노량 바닥, 밝은 땅에서는 묻힌다).
@export var hell_min_radius: float = 54.0
@export var hell_rim_alpha: float = 0.45
@export var hell_rim_scale: float = 1.35
@export var hell_lock_alpha: float = 0.95
@export var hell_lock_scale: float = 1.05
@export var hell_land_scale: float = 1.35
## 굳는 순간 떨어질 자리 둘레 이 거리(px) 안에 선 다른 적이 이 수 이상이면 그림자가 몸들에 가려진다 → 맨 위 층 붓 획 넷도.
@export var hell_crowd_px: float = 100.0
@export var hell_crowd_n: int = 3
@export_group("땅굴 자취")
## 지나온 자리에 흙 둔덕 획을 이 간격(px)마다 하나 남긴다.
@export var trail_every_px: float = 22.0
## 획 하나가 옅어져 사라지는 시간(초).
@export var trail_life: float = 0.9
## 획 길이·굵기(px, 몸 크기 1 기준).
@export var trail_len: float = 26.0
@export var trail_width: float = 9.0
## 획 진하기 (처음 값, 시간이 갈수록 0으로).
@export var trail_alpha: float = 0.75
## 한 적이 남기는 획 수 상한 (그리기 비용).
@export var trail_max: int = 14


static func default() -> LeapFeelData:
	if _cached == null:
		_cached = load(PATH) as LeapFeelData
		if _cached == null:
			_cached = LeapFeelData.new()
	return _cached
