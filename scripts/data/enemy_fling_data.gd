class_name EnemyFlingData
extends Resource
## 영웅의 센 타격(기술 명중: 마무리 타·반격·기 모으기 등)에 졸병이 가끔 날아간다 (메인 12-08 사용자 승인, 조각 4).
## 날아가는 졸병은 길의 다른 적을 치고, 전장 끝에 닿으면 벽에 박혀 먹이 튀고 잠깐 기절한다.
## 너무 잦지 않게: 확률 chance, 판 전체 간격 gap초, 기술 한 번에 하나. 졸병(정예·중간·우두머리 아님)만, 살아남은 적만.

const PATH := "res://data/feel/enemy_fling.tres"

## 기술 명중 한 번이 졸병을 날릴 확률 (0~1)과, 날린 뒤 다음 날리기까지 최소 간격 (판 시간 초).
@export var chance: float = 0.2
@export var gap: float = 1.2
## 이만큼 이상 피해를 준 명중만 (작은 장판·글자 틱은 빠짐 — stop 명중만 보기도 함).
@export var min_damage: int = 10
## 날아가는 거리(px)·시간(초)·멈춘 듯 머무는 앞 시간(초)·뜨는 높이(px, 그림만). EnemyLaunch 곡선.
@export var fling_px: float = 300.0
@export var fling_time: float = 0.5
@export var fling_hold: float = 0.04
@export var fling_lift: float = 26.0
## 살아남은 졸병 날림 거리 배율 (fling_px에 곱함, 처치·폭발 날림은 1): 멀리 날리면 평타가 다시 쫓아야 해 내닫기만 봇보다 느려짐 (12-13, test_dash_direction).
@export var alive_px_mult: float = 1.0
@export_group("처치 날림 (12-09 사용자 승인)")
## 센 타격(4타·기술·반격, hit_power가 가볍지 않음)으로 죽은 졸병 중 쓰러지는 동작(death_hold)이 있는 것(2·3장)은
## 눕지 않고 몸이 날아간다 (같은 곡선·길의 적 치기·벽 먹 튐, 끝나면 사라짐). 약한 타격 처치는 그대로 눕는다.
@export var kill_fling: bool = true
## 한꺼번에 날아가는 처치 몸 상한 (그리기·길 치기 비용). 넘으면 그대로 눕는다.
@export var kill_max_live: int = 3
## 날아가는 처치 몸의 그리기 층 (기술 효과 5~21 위, 처치 표시 30 아래).
@export var kill_z: int = 25
## 날아가는 처치 몸을 밝게·크게 (효과 사이에서 윤곽이 먼저 읽히게) 그리고 걸음마다 잔상 (힘·방향).
@export var kill_bright: float = 1.35
@export var kill_scale: float = 1.12
## 날아가는 몸 뒤 테두리 배율 (1이면 없음과 같음).
@export var kill_outline: float = 1.14
## 테두리·잔상 색 (12-13 사용자 '날아갈 때 몸이 시커멓다'): 참 = 반투명 먹 회색·잔상 절반 (기본), 거짓 = 12-09 검정 (시험 스위치 '날아가는 몸 테두리').
@export var kill_ink: bool = true
@export var kill_ink_outline: Color = Color(0.2, 0.19, 0.22, 0.42)
@export var kill_ink_ghost: Color = Color(0.2, 0.19, 0.22, 0.36)
@export var kill_ink_ghost_every: int = 6
@export var kill_black: Color = Color(0.03, 0.02, 0.05, 0.85)
@export var kill_ghost_every: int = 3


## 테두리 색 (kill_ink에 따라).
func outline_color() -> Color:
	return kill_ink_outline if kill_ink else kill_black


## 잔상 색과 몇 걸음마다 (0 = 없음).
func ghost_color() -> Color:
	return kill_ink_ghost if kill_ink else kill_black


func ghost_every() -> int:
	return kill_ink_ghost_every if kill_ink else kill_ghost_every
@export_group("길의 적")
## 날아가는 적 몸 둘레 이 거리(px, 서로의 몸 크기 더함) 안의 적을 한 번씩: 처음 명중 피해 × path_damage_mult, 옆으로 path_knock.
@export var path_pad: float = 8.0
@export var path_damage_mult: float = 0.5
@export var path_knock: float = 220.0
@export_group("벽")
## 날아가다 막히면 (진행 wall_from~wall_to 사이, 이번 프레임 곡선이 wall_min_px 넘게 가려 했는데 그 wall_ratio 미만만 갔으면) 벽에 박힘:
## 기절 stun초, 흔들림. 얼거나 기절해 곡선이 안 흐른 프레임·멈춤으로 느린 프레임은 '가려던 만큼'도 작아 벽으로 안 본다.
@export var wall_from: float = 0.15
@export var wall_to: float = 0.7
@export var wall_ratio: float = 0.3
@export var wall_min_px: float = 1.5
@export var wall_stun: float = 0.7
@export var wall_shake: float = 0.25
@export_group("그림 (붓 그림만, 빨강 없음)")
@export var trail_tex: Texture2D
@export var trail_gap: float = 30.0
@export var trail_width: float = 24.0
@export var trail_life: float = 0.4
@export var splat_tex: Texture2D
@export var splat_size: float = 96.0
@export var splat_life: float = 0.6
@export var ink: Color = Color(0.07, 0.06, 0.06, 0.75)

static var _cached: EnemyFlingData


static func get_default() -> EnemyFlingData:
	if _cached == null:
		_cached = load(PATH) as EnemyFlingData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = EnemyFlingData.new()
	return _cached
