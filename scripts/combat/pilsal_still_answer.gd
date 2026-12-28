class_name PilsalStillAnswer
extends RefCounted
## 필살 답 STILL (갈다합 '숨죽이기', 12-22 사용자): 사냥꾼 갈다합의 눈길이 움직이는 것을 쫓는다. 손을 떼고 가만히 있으면 눈길이 헤매다
## 영웅을 놓치고 헛친다. 손가락 하나를 떼는 것으로 끝나야 하므로, 가만히 있는 동안 자동 평타·자동 4타도 쉰다 (HeroHinder.hush).
## 주변은 PilsalQuiet가 조용하게: 떠 있던 예고가 끝난 뒤 창이 열리고, 창 동안 졸병·전장 사건이 새로 치지 않는다.

const META := &"pilsal_still"
const MOVED := 0.1  # 이동 막대가 이만큼 넘으면 움직인 것
const HUSH := 0.12

var rule: PilsalAnswerData
var open_at := 0.0
var calm := 0.0  # 이어서 가만히 있은 초
var broken := 0  # 들킨 수 (기록)
var _last := 0.0
var _view: PilsalStillView
var _snow: PilsalSnowView
var shouts := 0  # 이번에 이어서 가만히 있는 동안 고함 수
var fall_at := INF  # 눈이 대장에게 닿는 때 (다 가만히 있은 뒤)


static func of(e: Enemy) -> PilsalStillAnswer:
	return e.get_meta(META) as PilsalStillAnswer if e != null and e.has_meta(META) else null


static func start(e: Enemy, d: PilsalAnswerData) -> void:
	var a := PilsalStillAnswer.new()
	a.rule = d
	a.open_at = EnemyAttack.now_sec()
	a._last = a.open_at
	e.set_meta(META, a)
	a._view = PilsalStillView.make(e, a)
	a._snow = PilsalSnowView.make(e, a)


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
	return clampf(calm / maxf(rule.still_sec, 0.01), 0.0, 1.0)


## 다 가만히 있었나 (눈이 무너지기 시작).
func settled() -> bool:
	return calm >= rule.still_sec


## 풀렸나: 무너진 눈이 대장에게 닿았다.
func done() -> bool:
	return settled() and EnemyAttack.now_sec() >= fall_at


## 순수: 이어서 가만히 있은 초에 고함을 몇 번 질렀어야 하나.
static func shouts_by(at: float, when: PackedFloat32Array) -> int:
	var n := 0
	for w in when:
		n += int(at >= w)
	return n


func tick(e: Enemy) -> void:
	var p := MetaRef.valid(e.target) as Player
	if p == null or done():
		return
	if settled():  # 눈이 떨어지는 동안: 답은 끝났으니 움직여도 된다. 주변은 아직 조용히
		PilsalQuiet.calm(e)
		return
	var now := EnemyAttack.now_sec()
	var dt := now - _last
	_last = now
	PilsalQuiet.calm(e)
	var busy := acting(p)
	if not busy:
		p.hinder.hush(HUSH)
	if now - open_at < rule.still_from:
		return
	if busy and calm > 0.25:
		broken += 1
		if is_instance_valid(_view):
			_view.spotted()
	calm = settle(calm, dt, busy)
	_shout(e)
	if settled():
		fall_at = now + rule.still_fall
		BigBeatCueView.dismiss(e)  # 다 참았다: 할 일 글은 끝
		if rule.still_fall > 0.0:
			e.set_meta(BossPilsalAnswer.UNTIL, fall_at + 1.0)
			BossPilsalAnswer.hold_back(e, rule.still_fall + 0.3)
			if is_instance_valid(_snow):
				_snow.fall(rule.still_fall)


## 놓친 사냥감을 찾아 두리번거리며 고함: 이어서 가만히 있을수록 커진다. 들키면 처음부터.
func _shout(e: Enemy) -> void:
	var n := shouts_by(calm, rule.still_shouts)
	if n > shouts:
		if e.data and e.data.boss_feel:
			EnemySprite.show_pose(e, e.data.boss_feel.phase_anim, 0.4)
		if is_instance_valid(_snow):
			_snow.shout(n)
	shouts = n


static func clear(e: Enemy) -> void:
	var a := of(e)
	if a and is_instance_valid(a._view):
		a._view.release(a.settled())
	if a and is_instance_valid(a._snow):
		a._snow.release(a.done())
	e.remove_meta(META)
