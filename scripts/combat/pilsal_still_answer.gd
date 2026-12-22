class_name PilsalStillAnswer
extends RefCounted
## 필살 답 STILL (갈다합 '숨죽이기', 12-22 사용자): 사냥꾼 갈다합이 활을 겨누고 움직이는 것을 쫓는다. 손을 떼고 가만히 있으면 겨냥이 헤매다
## 활시위가 끊어진다. 손가락 하나를 떼는 것으로 끝나야 하므로, 가만히 있는 동안 자동 평타·자동 4타도 쉰다 (HeroHinder.hush).
## 그동안 다른 적은 새 공격을 시작하지 않는다 (움직일 수밖에 없는 예고가 겹치지 않게).

const META := &"pilsal_still"
const MOVED := 0.1  # 이동 막대가 이만큼 넘으면 움직인 것
const HUSH := 0.12

var data: PilsalAnswerData
var open_at := 0.0
var calm := 0.0  # 이어서 가만히 있은 초
var broken := 0  # 들킨 수 (기록)
var _last := 0.0
var _view: PilsalStillView


static func of(e: Enemy) -> PilsalStillAnswer:
	return e.get_meta(META) as PilsalStillAnswer if e != null and e.has_meta(META) else null


static func start(e: Enemy, d: PilsalAnswerData) -> void:
	var a := PilsalStillAnswer.new()
	a.data = d
	a.open_at = EnemyAttack.now_sec()
	a._last = a.open_at
	e.set_meta(META, a)
	a._view = PilsalStillView.make(e, a)


## 손이 무엇을 하고 있나: 걷기 · 내닫기 · 손 평타 · 기술 단추·제스처 누름. 밀림·날아감·저절로 나간 공격은 아니다.
static func acting(p: Player) -> bool:
	if p.move_input.length() > MOVED or p.is_dashing():
		return true
	var aa := p.get_node_or_null("AutoAttack") as AutoAttack
	if aa and aa._since_manual < 0.1:
		return true
	var c := p.get_node_or_null("SkillCaster") as SkillCaster
	return c != null and (c.input.state == SkillInput.State.PRESSED or c.input.state == SkillInput.State.CHARGING)


## 순수: 한 틱 뒤 가만히 있은 초.
static func settle(now: float, delta: float, is_acting: bool) -> float:
	return 0.0 if is_acting else now + maxf(delta, 0.0)


func share() -> float:
	return clampf(calm / maxf(data.still_sec, 0.01), 0.0, 1.0)


func done() -> bool:
	return calm >= data.still_sec


func tick(e: Enemy) -> void:
	var p := MetaRef.valid(e.target) as Player
	if p == null or done():
		return
	var now := EnemyAttack.now_sec()
	var dt := now - _last
	_last = now
	_quiet_others(e)
	var busy := acting(p)
	if not busy:
		p.hinder.hush(HUSH)
	if now - open_at < data.still_from:
		return
	if busy and calm > 0.25:
		broken += 1
		if is_instance_valid(_view):
			_view.spotted()
	calm = settle(calm, dt, busy)


## 다른 적은 새 공격을 시작하지 않는다 (이미 시작한 예고는 그대로 끝난다 — still_from 동안 지나감).
func _quiet_others(e: Enemy) -> void:
	var sp := e.get_parent()
	if sp == null:
		return
	for c in sp.get_children():
		var en := c as Enemy
		if en and en != e and en.attack and en.attack.state == EnemyAttack.State.READY:
			en.attack.hold(0.25)


static func clear(e: Enemy) -> void:
	var a := of(e)
	if a and is_instance_valid(a._view):
		a._view.release(a.done())
	e.remove_meta(META)
