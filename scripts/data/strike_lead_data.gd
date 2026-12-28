class_name StrikeLeadData
extends Resource
## 맞기 전부터 긋는 공통 박자(StrikeLead·SlamBeat, 35)에서 빼는 기술 (메인 12-28): 맞는 틀부터 12틀까지 획이 덮는 넓이 × 진하기가
## 예전의 95%에 못 미치는 것은 예전 그대로 둔다. 재는 법은 클라우드에서 같은 기술을 전/후로 찍어 적 그림 층만 셈.

const PATH := "res://data/vfx/strike_lead.tres"

static var _made: StrikeLeadData

## 뺄 기술: "적 자료 이름(없으면 그림 벌 이름)/기술 이름/종류/반지름/길이" (key).
@export var skip: PackedStringArray = PackedStringArray()


static func data() -> StrikeLeadData:
	if _made == null:
		_made = load(PATH) as StrikeLeadData
	return _made


static func key(e: Enemy, d: EnemyAttackData) -> String:
	var who := e.data.resource_path.get_file().get_basename()
	if who == "" and e.data.attack_fx:  # 판에서 지은 대장 (사임당 전장): 그림 벌 이름으로
		who = e.data.attack_fx.resource_path.get_file().get_basename()
	return "%s/%s/%d/%d/%d" % [who, BossElementFx.move_id(d), d.kind, int(d.radius), int(d.length)]


## 이 기술은 예전 그대로인가.
static func skips(e: Enemy, d: EnemyAttackData) -> bool:
	return e != null and e.data != null and d != null and data().skip.has(key(e, d))
