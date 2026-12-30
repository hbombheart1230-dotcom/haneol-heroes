class_name SwingThrough
extends RefCounted
## 끝까지 휘두름 (BossFrameData.swing_through, 12-11 사용자 "공격하다 마는 게 많다"): 보스 틀 우두머리가 예고를 시작했으면
## 영웅이 만든 무력화·휘청은 그 공격을 친 뒤에 건다. 예고 중 끊기(attack.cancel)던 두 길:
##   BossBreak.open (피해·기절 몫으로 게이지가 예고 중에 참), BossReel.reel (받아치기 BossCounter 등).
## 미룬 것은 BossBreak.tick이 매 틱 보고, 예고가 끝나면(친 뒤 회복·쉬는 중) 차례대로 건다.

const PENDING := &"swing_pending"


## 지금 미뤄야 하나 (틀 우두머리 예고 중, 또는 예고가 끝난 돌진·물결이 아직 영웅에 닿기 전 — BossRun 38).
static func defers(e: Enemy) -> bool:
	if e != null and e.charge_run is BossRun:
		return true
	if e == null or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP:
		return false
	var f := BossFrame.of(e)
	return f != null and f.swing_through


## 친 뒤에 할 일을 둔다 (같은 key는 한 번만, 나중 것이 이김).
static func later(e: Enemy, key: StringName, c: Callable) -> void:
	var m: Dictionary = e.get_meta(PENDING, {})
	m[key] = c
	e.set_meta(PENDING, m)


static func pending(e: Enemy, key: StringName) -> bool:
	return e.has_meta(PENDING) and (e.get_meta(PENDING) as Dictionary).has(key)


## 매 틱 (BossBreak.tick): 예고가 끝났으면 미룬 것을 건다.
static func tick(e: Enemy) -> void:
	if not e.has_meta(PENDING) or defers(e):
		return
	var m: Dictionary = e.get_meta(PENDING)
	e.remove_meta(PENDING)
	if e.health.is_dead():
		return
	if m.has(&"break"):  # 무력화가 이긴다: 휘청은 버림 (그로기를 덮거나 곧장 끊지 않게)
		m.erase(&"reel")
	for c: Callable in m.values():
		c.call()
