class_name EnemyMotionData
extends Resource
## 적 몸 움직임 생기 (EnemyMotion, 그림만 · 판정·이동 그대로). 사용자 19.0: "적한테 생동감 움직임 주는 거 어떻게 됨?"
## 걸음 재생을 실제 이동에 맞춤(발 미끄럼·제자리 뜀 없게), 몸 돌림 무게(8방향 바로 휙 대신), 무리 박자 흩기(같이 나온 적이 똑같이 걷지 않게).

const PATH := "res://data/feel/enemy_motion.tres"
static var _cache: EnemyMotionData

@export var enabled: bool = true
@export_group("걸음 맞춤")
## 달리기 한 바퀴에 가는 거리 ÷ 몸 높이(칸 크기 × 배율 × body_fill)를 이 띠 안으로 재생 빠르기를 고친다.
## 띠 밖(미끄러짐·제자리 뜀)만 고치고 안쪽은 그대로 둔다 (구운 그림 박자 존중). 잰 것: 졸병 가운데 0.79, 0.2~2.2.
@export var stride_lo: float = 0.55
@export var stride_hi: float = 1.15
@export var body_fill: float = 0.8
## 재생 빠르기 한계 (너무 바쁘거나 멈춘 듯 보이지 않게).
@export var rate_min: float = 0.4
@export var rate_max: float = 2.6
@export_group("몸 돌림 무게")
## 보는 쪽 돌리는 빠르기 상한 (°/s): 걷는 중 / 공격 겨눔 중 (겨눔은 빨리, 예고 처음에만 돈다).
@export var turn_rate_deg: float = 420.0
@export var busy_turn_rate_deg: float = 900.0
## 8방향 칸 경계를 이만큼(°) 넘어야 그림 방향을 바꾼다 (경계에서 깜빡임 없게).
@export var sticky_deg: float = 10.0
@export_group("밀린 뒤 다시 서기")
## 밀려나는 동안 몸이 밀림 반대로 젖히고 낮아졌다가 밀림이 잦아들며 곧게 선다 (밀림 빠르기 recover_full_speed px/s에서 최대).
@export var recover_tilt_deg: float = 9.0
@export var recover_crouch: float = 0.09
@export var recover_full_speed: float = 320.0
@export_group("무리 박자 흩기")
## 걷기·쉬기 그림을 박자 무리 rhythm_groups개로 나눠 (시작 칸을 한 바퀴의 1/n씩, 빠르기를 무리마다 ±rate_jitter) 같이 나온 적이
## 발맞춰 걷지 않게. 정예·중간 우두머리(무리의 우두머리)는 반 박자 엇갈려 leader_rate로 (12-09 Codex: 우두머리 하나 엇박 + 2~3 박자 무리).
@export var desync: bool = true
@export var rate_jitter: float = 0.1
@export var rhythm_groups: int = 3
@export var leader_rate: float = 0.82


static func get_default() -> EnemyMotionData:
	if _cache == null:
		_cache = load(PATH) as EnemyMotionData if ResourceLoader.exists(PATH) else EnemyMotionData.new()
	return _cache
