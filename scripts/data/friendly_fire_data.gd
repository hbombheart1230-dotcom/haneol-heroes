class_name FriendlyFireData
extends Resource
## 적끼리 맞기 (전장 사건 12-08): 적의 큰 탄(우두머리·두목의 큰 화살·탄, EnemyArrow.visual_scale ≥ min_shot_scale)이
## 날아가다 다른 적 몸에 닿으면 그 적이 맞는다 — 영웅이 유인했을 때의 보상 (메인 12-08: 일반 화살·총탄은 편을 안 맞힘,
## 판당 5~12번 목표). 포격·화살 비·폭발 같은 큰 공격은 전장 사건(hits=ALL)·화약통이 따로 적도 친다. 수치는 data/combat/friendly_fire.tres.

const PATH := "res://data/combat/friendly_fire.tres"

## 꺼짐 스위치가 아니라 데이터 값: 0이면 적끼리 안 맞는다.
@export_range(0.0, 2.0) var damage_mult: float = 0.5
## 이 그림 배율 이상인 탄만 편을 맞힌다 (EnemyData.shot_scale: 졸병 1.0 · 정예 1.3 · 우두머리·두목 1.6).
@export var min_shot_scale: float = 1.5
## 문턱 밑 일반 탄도 이 확률로 편을 맞힌다 (0 = 큰 탄만). 탄마다 한 번 굴림 — 쏜 적 씨앗 + 판 시계로 정해져 시뮬 씨앗마다 같다.
@export_range(0.0, 1.0) var ordinary_chance: float = 0.0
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
