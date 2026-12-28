class_name BossIntroFeel
extends Resource
## 등장 소개 박자·크기 (BossIntroCard). 시간은 실제 초 (느린 시간에도 제 속도).

const PATH := "res://data/combat/boss_intro_feel.tres"
static var _cached: BossIntroFeel

## 카드 박자 (실제 초, 사용자 12-08 "너무 짧아, 3초 이상"): 붓 띠 → 원화 펼침 → 칭호·이름·대사가 다 보이는 동안 → 접힘. 합 = total().
@export var band_time: float = 0.15
@export var unroll_time: float = 0.6
@export var read_time: float = 2.4
@export var fold_time: float = 0.15
## 대사가 한 글자씩 나오는 시간 (읽는 동안 앞쪽, 그 뒤 끝까지 보임).
@export var line_type_time: float = 0.8
## 카드 동안 적은 새 공격을 시작하지 않는다 (게임 초 여유, 카드 몫 위에 더함): 끝나자마자 한꺼번에 터지지 않게.
@export var hold_pad: float = 0.4
## 카드 동안 게임 시간 배율과 끝에서 1로 돌아오는 구간.
@export var slow_scale: float = 0.15
@export var ramp: float = 0.25
## 느린 시간으로 들어가는 구간 (실제 초, 0 = 뚝): 사용자 12-09 "서서히" — 뚝 느려지던 순간이 끊김처럼 보이던 것.
@export var slow_in: float = 0.15
## 영웅 무적 여유 (게임 초, 카드 동안 느린 시간 몫 위에 더한다): 끝나자마자 맞지 않게.
@export var invuln_pad: float = 0.35

@export_group("그리기")
## 혼자 나온 누끼 인물 폭 (화면 폭 비율, 1 넘으면 양옆이 잘림)과 세로 가운데 (화면 높이 비율).
@export var solo_width: float = 0.95
@export var solo_y: float = 0.36
## 무리(중간 둘~셋) 인물 하나 폭·세로 가운데·가운데 사이 간격 (화면 폭 비율). 옆 인물은 0.86배, 조금 어둡게.
@export var group_width: float = 0.62
@export var group_y: float = 0.36
@export var group_spread: float = 0.3
## 셋 무리 층 (Codex 12-09 "한 덩어리 — 가운데 먼저 크게, 양옆은 두 번째로"): 가운데 배율, 옆 배율·어둡기, 옆이 늦게 들어오는 초.
@export var front_scale: float = 1.18
@export var flank_scale: float = 0.8
@export var flank_shade: float = 0.72
@export var flank_delay: float = 0.3
## 양옆을 더 바깥(간격 배)·아래(화면 높이 비율)로, 가운데 이름 배율 (Codex 12-09 "이름표가 겹쳐 읽기 어렵다").
@export var flank_out: float = 1.2
@export var flank_drop: float = 0.04
@export var front_name_scale: float = 1.15
## 인물이 밀려 들어오는 거리 (화면 폭 비율).
@export var slide: float = 0.25
## 그림 끝에서 잘린 몸(BossIntroData.cut)이 먹 가닥으로 끊기는 깊이 (그림 폭 비율, 위아래는 InkTornEdge.TOP_K배).
@export var torn_depth: float = 0.18
## 먹 띠 높이 (화면 높이 비율)와 기울기 (라디안).
@export var band_height: float = 0.42
@export var band_tilt: float = -0.12
## 이름 줄 높이 (화면 높이 비율)와 혼자 나온 이름 크기 (BossBanner 이름 크기 배율).
@export var name_y: float = 0.68
@export var name_scale: float = 1.3
## 무리 카드 이름 크기 상한과 칸 양옆 여백(px) — 긴 이름 셋이 서로 겹치지 않게.
@export var group_name_px: int = 44
@export var group_name_margin: float = 36.0
## 칭호·대사 글 크기 (BossBanner 부제와 같은 32: 판 시작 예열이 같은 크기를 그린다).
@export var small_px: int = 32
## 붓 띠 (CombatFeelData.stroke_art) 진하기와 먹색 (적 쪽: 검은 먹 — 영웅 대사 컷인은 쪽빛, HeroLineLook.cutin_tint).
@export var band_alpha: float = 0.92
@export var band_tint: Color = Color(0.03, 0.03, 0.05)


## 카드 전체 길이 (실제 초).
func total() -> float:
	return band_time + unroll_time + read_time + fold_time


static func get_default() -> BossIntroFeel:
	if _cached == null:
		_cached = load(PATH) as BossIntroFeel if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = BossIntroFeel.new()
	return _cached
