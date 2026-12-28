class_name DealtBy
extends RefCounted
## 지금 적이 받는 피해가 영웅의 무엇에서 왔나 (놀이 기록의 '기술별로 준 피해' 줄용, 12-28). 때리는 쪽이 피해 바로 앞에 넣고 바로 되돌린다
## (HeroRally.from과 같은 방식). 읽는 곳은 기록(HitRecordMore)뿐이라 싸움은 같다. 기록이 붙은 판에서만 켜진다 (on) — 출시판·시뮬은 늘 꺼짐.

const BASIC := &"basic"
const DASH := &"dash"
const ALLY := &"ally"
const CARD := &"card"
## 날아간 몸(적·영웅)이 길에서 친 것.
const FLING := &"fling"
## 기술 탄에 붙이는 기술 이름 (SkillContext.spawn_projectile_configured).
const SHOT := &"dealt_by"

static var on := false
static var tag: StringName = &""


## 피해 바로 앞. id = 기술 이름 (SkillDef.id)·BASIC·DASH. 부른 동료가 친 것은 모두 ALLY. 반환: 앞 값 (leave에 그대로 돌려준다).
static func enter(p: Player, id: StringName) -> StringName:
	var was := tag
	if on:
		tag = ALLY if p != null and p.has_meta(&"ally_hero") else id
	return was


static func leave(was: StringName) -> void:
	tag = was


## 이름: 표시가 있으면 그것, 없는데 영웅이 준 피해면 card (패의 덤 타), 아니면 other (불·화약통·아군 장면·적끼리).
static func who() -> String:
	if tag != &"":
		return String(tag)
	return String(CARD) if HeroRally.from != null else "other"
