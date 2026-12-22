class_name BossDebuff
extends RefCounted
## 대장 디버프 기술 공용 틀 (BossDebuffData, EnemyAttackData.debuff): 예고 그림 → 맞으면 걸기 → 매 틱 → 풀기. 종류마다 실행 하나
## (start · tick → 끝났으면 true · clear). 영웅에게는 한 번에 하나만 걸린다 (HELD), 다른 제어 뒤 버팀(CcGuard) 중엔 안 걸린다.

const META := &"boss_debuff"  # 우두머리 meta: 지금 도는 실행
const VIEW := &"boss_debuff_view"
const HELD := &"boss_debuffed"  # 영웅 meta: 건 우두머리 (WeakRef)
const TIMES := &"boss_debuff_words"
const LANDED := &"boss_debuff_landed"  # 기록 (시험·영상): 걸린 수 · 빠져나온 수
const BROKEN := &"boss_debuff_broken"


static func of(e: Enemy) -> RefCounted:
	return e.get_meta(META) as RefCounted if e != null and e.has_meta(META) else null


## 이 영웅에게 지금 걸린 것이 있나.
static func held(p: Player) -> bool:
	if p == null or not p.has_meta(HELD):
		return false
	var e: Variant = (p.get_meta(HELD) as WeakRef).get_ref()
	return e is Enemy and of(e as Enemy) != null


## 예고 시작 (EnemyActions.on_windup): 제 예고 그림.
static func on_windup(e: Enemy) -> void:
	if e.attack.data.debuff and not GameTime.clock.is_valid():
		e.set_meta(VIEW, BossChainView.make(e))


## 친 뒤 (EnemyActions.on_attack_result): 안 맞았으면 그림만 헛나간다.
static func on_result(e: Enemy, hit: bool) -> void:
	if e.attack.data.debuff and not hit:
		var v := MetaRef.live(e, VIEW) as BossChainView
		if v:
			v.miss(e.attack.charge_end())


## 맞았다 (EnemyActions.control): 걸면 true. 이미 걸린 것이 있거나 버팀 중이면 피해만.
static func land(e: Enemy, d: EnemyAttackData, p: Player) -> bool:
	var b := d.debuff
	var secs := BossDebuffData.at(b.seconds, e.difficulty_mode)
	if p.is_dead() or held(p) or of(e) != null or not p.cc_guard.take(e, secs, Feedback.feel_data().cc_guard_time):
		on_result(e, false)
		return false
	var run := BossTether.new()
	e.set_meta(META, run)
	p.set_meta(HELD, weakref(e))
	e.set_meta(LANDED, int(e.get_meta(LANDED, 0)) + 1)
	var told := d.duplicate() as EnemyAttackData  # 공정함 문(BossFairGate)·먹 끌린 자국이 읽는 끌림 시간 = 진짜 걸린 시간
	told.pull_time = secs
	BossPresence.on_control(e, told, p)
	var n := int(e.get_meta(TIMES, 0))
	if b.word != "" and n < b.word_times:
		e.set_meta(TIMES, n + 1)
		BigBeatCueView.stagger(e, b.word, secs, b.word_px, 0.2)
	run.start(e, b, p, secs)
	return true


## 매 물리 틱 (BossFrame.tick).
static func tick(e: Enemy) -> void:
	var run := of(e)
	if run == null:
		return
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead() or e.health == null or e.health.is_dead() or e.is_stunned() or bool(run.call(&"tick", e, p)):
		clear(e)


static func clear(e: Enemy) -> void:
	var run := of(e)
	if run == null:
		return
	e.remove_meta(META)
	var p := MetaRef.valid(e.target) as Player
	if p:
		p.remove_meta(HELD)
	run.call(&"clear", e, p)
