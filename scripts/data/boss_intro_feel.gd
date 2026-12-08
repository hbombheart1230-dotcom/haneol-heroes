class_name BossIntroFeel
extends Resource
## 등장 소개 박자·크기 (BossIntroCard). 시간은 실제 초 (느린 시간에도 제 속도).

const PATH := "res://data/combat/boss_intro_feel.tres"
static var _cached: BossIntroFeel

## 처음 볼 때 카드 길이와, 이미 본 적이면 이름만 짧게.
@export var first_time: float = 1.5
@export var seen_time: float = 0.6
## 카드 동안 게임 시간 배율과 끝에서 1로 돌아오는 구간.
@export var slow_scale: float = 0.15
@export var ramp: float = 0.25
## 영웅 무적 여유 (게임 초, 카드 동안 느린 시간 몫 위에 더한다): 끝나자마자 맞지 않게.
@export var invuln_pad: float = 0.35

@export_group("그리기")
## 혼자 나온 우두머리 원화 폭 (화면 폭 비율)과 세로 가운데 (화면 높이 비율).
@export var solo_width: float = 0.66
@export var solo_y: float = 0.36
## 무리(중간 셋) 원화 하나 폭 (화면 폭 비율)과 세로 가운데.
@export var group_width: float = 0.31
@export var group_y: float = 0.3
## 무리 카드 이름 크기 상한과 칸 양옆 여백(px) — 긴 이름 셋이 서로 겹치지 않게.
@export var group_name_px: int = 44
@export var group_name_margin: float = 36.0
## 칭호·대사 글 크기 (BossBanner 부제와 같은 32: 판 시작 예열이 같은 크기를 그린다).
@export var small_px: int = 32
## 붓 띠 (CombatFeelData.stroke_art) 진하기.
@export var band_alpha: float = 0.85


static func get_default() -> BossIntroFeel:
	if _cached == null:
		_cached = load(PATH) as BossIntroFeel if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = BossIntroFeel.new()
	return _cached
