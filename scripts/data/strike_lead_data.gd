class_name StrikeLeadData
extends Resource
## 맞기 전부터 긋는 공통 박자(StrikeLead·SlamBeat, 35)에서 빼는 기술 (메인 12-28): 맞는 틀부터 12틀까지 획이 덮는 넓이 × 진하기가
## 예전의 95%에 못 미치는 것은 예전 그대로 둔다. 재는 법은 클라우드에서 같은 기술을 전/후로 찍어 적 그림 층만 셈.

const PATH := "res://data/vfx/strike_lead.tres"

static var _made: StrikeLeadData

## 뺄 기술: "적 이름/기술 이름", 이름 없는 기술은 "적 이름/종류/반지름/길이" (key).
@export var skip: PackedStringArray = PackedStringArray()


static func data() -> StrikeLeadData:
	if _made == null:
		_made = load(PATH) as StrikeLeadData
	return _made


## 판에서 난이도에 맞춰 복제한 적은 파일 이름이 없으므로 화면 이름으로 적는다.
static func key(e: Enemy, d: EnemyAttackData) -> String:
	var id := BossElementFx.move_id(d)
	return "%s/%s" % [e.data.display_name, id] if id != "" else "%s/%d/%d/%d" % [e.data.display_name, d.kind, int(d.radius), int(d.length)]


## 이 기술은 예전 그대로인가.
static func skips(e: Enemy, d: EnemyAttackData) -> bool:
	return e != null and e.data != null and d != null and data().skip.has(key(e, d))
