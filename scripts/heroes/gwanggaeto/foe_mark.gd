class_name FoeMark
extends RefCounted
## 거듭 꽂히는 벼락이 쫓는 적의 자리 (32): 살아 있고 보이면 지금 발밑, 쓰러졌거나 숨었으면 마지막으로 본 자리.
## 판정(물리 틱)이 읽는다 — 그림(StandBoltFx)은 따로 쫓아, 그림이 없어도 맞는 곳이 같다.

var foe: Enemy
var at: Vector2


static func on(en: Enemy) -> FoeMark:
	var m := FoeMark.new()
	m.foe = en
	m.at = en.global_position
	return m


func now() -> Vector2:
	if here(foe):
		at = foe.global_position
	return at


## 살아서 보이는 적인가 (땅굴·뛰어오른 적은 아니다).
static func here(en: Variant) -> bool:
	return is_instance_valid(en) and not en.is_queued_for_deletion() and en.health.is_alive() and not EnemyLeap.is_hidden(en)


## 기둥이 꽂힐 적 (targets는 가까운 순, 비지 않음). form = 변형: 공통 규칙대로 화면 안 340 안에서 가장 센 적.
static func pick(targets: Array[Enemy], from: Vector2, form: bool) -> Enemy:
	var seen := targets.filter(func(en: Enemy) -> bool: return here(en))
	var best := StrongestFoe.of(StrongestFoe.fair(seen, from)) if form else null
	return best if best else LightningSkill.strongest(seen if not seen.is_empty() else targets)
