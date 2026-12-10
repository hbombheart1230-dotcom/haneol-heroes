class_name CommanderSize
extends Resource
## 대장 크기 (시험 화면 '대장 크기: 지금 / 1배', 사용자 19.2b 12-11 일기토 느낌): 켜면 사람 대장(EnemyData.duel_scale > 0,
## 와키자카부터)의 그림을 졸병과 같은 키로 — 스프라이트·발밑 그림자·먹 고리·머리 위 표시 높이만. 몸 판정·공격 거리는 그대로.
## 시험판(TestToggles.enabled)에서만, 출시 빌드는 늘 '지금'.

const PATH := "res://data/feel/commander_size.tres"

@export var one_x: bool = true

static var _data: CommanderSize


## 그림 배율 (1 = 그대로).
static func art(d: EnemyData) -> float:
	if d == null or d.duel_scale <= 0.0 or not TestToggles.enabled():
		return 1.0
	if _data == null:
		_data = load(PATH) as CommanderSize
	return d.duel_scale if _data and _data.one_x else 1.0


static func of(e: Enemy) -> float:
	return art(e.data) if e else 1.0
