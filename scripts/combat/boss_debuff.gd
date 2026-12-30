class_name BossDebuff
extends RefCounted
## 대장 디버프 기술 공용 틀 (BossDebuffData, EnemyAttackData.debuff): 난이도 입히기 → 예고 그림 → 걸기 → 매 틱 → 풀기.
## 열두 대장이 똑같이 지키는 규칙은 여기에만 있다:
##   · 영웅에게는 한 번에 하나만 (HELD), 끝나면 제어 버팀(CcGuard)이라 다른 묶기·끌기가 이어 안 걸린다.
##   · 필살·디버프 동안 대장은 다른 큰 수·디버프를 시작하지 않는다 (defers). 지옥만 자료가 정한 하나(hell_follow)가 겹친다.
##   · 디버프 동안 부하는 새로 덤비지 않고 쏘지 않는다 (quiet → BossHush·BossFairGate, QUIET_MAX초까지).
## 종류마다 실행 하나 (start · tick → 끝났으면 true · clear): BossTether · BossSwallow · BossFling · BossDragRun · BossCage · BossFuse · BossGrab. WET은 바닥(SlipField)이라 실행이 없다.

const META := &"boss_debuff"  # 우두머리 meta: 지금 도는 실행
const VIEW := &"boss_debuff_view"
const FIELD := &"boss_debuff_field"  # 우두머리 meta: 마지막에 깐 바닥
const HELD := &"boss_debuffed"  # 영웅 meta: 건 우두머리 (WeakRef)
const HINT := &"boss_debuff_hint"  # 마지막에 건 것의 안내 정도 (HintRule)
const LANDED := &"boss_debuff_landed"  # 기록 (시험·영상): 걸린 수 · 빠져나온 수
const BROKEN := &"boss_debuff_broken"
const SERIAL := &"boss_debuff_serial"
const QUIET := &"boss_debuff_quiet"
const QUIET_MAX := 1.6  # 바닥 위에 오래 서 있어도 싸움이 멈추지 않게


static func of(e: Enemy) -> RefCounted:
	return e.get_meta(META) as RefCounted if e != null and is_instance_valid(e) and e.has_meta(META) else null


## 이 영웅에게 지금 걸린 것이 있나 (바닥은 빼고).
static func held(p: Player) -> bool:
	if p == null or not p.has_meta(HELD):
		return false
	var e: Variant = (p.get_meta(HELD) as WeakRef).get_ref()
	return e is Enemy and of(e as Enemy) != null


# --- 난이도 (BossLevels.apply가 맨 앞에서 부른다: 게임·시뮬 같은 길) ---

## 띠 길이·폭과 지옥의 겹치는 수를 고른 난이도로 입힌 사본 (디버프가 없으면 그대로). 원본 .tres는 안 건드린다.
static func fit(e: EnemyData, mode: int) -> EnemyData:
	if e == null or not _any(e, mode):
		return e
	var c := e.duplicate() as EnemyData
	var done := {}
	c.patterns = _fit_list(e.patterns, mode, done)
	var phases: Array[BossPhaseData] = []
	for ph in e.phases:
		var pc := ph.duplicate() as BossPhaseData if ph else null
		if pc:
			pc.patterns = _fit_list(ph.patterns, mode, done)
		phases.append(pc)
	c.phases = phases
	if done.has(e.attack):
		c.attack = done[e.attack]
	return c


static func _any(e: EnemyData, mode: int) -> bool:
	var has := func(a: EnemyAttackData) -> bool: return _changes(a, mode)
	return e.patterns.any(has) or e.phases.any(func(ph: BossPhaseData) -> bool: return ph != null and ph.patterns.any(has))


## 이 공격이나 그 이어치기 안에 이 난이도에서 바뀌는 디버프가 있나.
static func _changes(a: EnemyAttackData, mode: int) -> bool:
	for i in 8:
		if a == null:
			return false
		var b := a.debuff
		if b and ((mode >= 2 and b.hell_follow) or not b.length.is_empty() or not b.width.is_empty()):
			return true
		a = a.follow_up
	return false


static func _fit_list(list: Array[EnemyAttackData], mode: int, done: Dictionary) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	for a in list:
		out.append(_fit_one(a, mode, done))
	return out


## 목록 밖에서 끼우는 기술(광폭 새 기술, BossFrenzySkill)의 사슬도 같은 길로 난이도를 입힌다.
static func fit_chain(a: EnemyAttackData, mode: int) -> EnemyAttackData:
	return _fit_one(a, mode, {}) if a else null


static func _fit_one(a: EnemyAttackData, mode: int, done: Dictionary) -> EnemyAttackData:
	if not _changes(a, mode):
		return a
	if not done.has(a):
		if a.debuff:
			done[a] = fit_attack(a, mode)
		else:  # 사슬 뒤쪽에 디버프가 있는 수
			var c := a.duplicate() as EnemyAttackData
			c.follow_up = _fit_one(a.follow_up, mode, done)
			done[a] = c
	return done[a]


static func fit_attack(a: EnemyAttackData, mode: int) -> EnemyAttackData:
	var b := a.debuff
	var c := a.duplicate() as EnemyAttackData
	var len := BossDebuffData.at(b.length, mode)
	if len > 0.0:
		c.trigger_range = a.trigger_range * len / maxf(a.length, 1.0)
		c.length = len
	if BossDebuffData.at(b.width, mode) > 0.0:
		c.width = BossDebuffData.at(b.width, mode)
	if mode >= 2 and b.hell_follow:
		c.follow_up = b.hell_follow
		c.follow_min_level = 0
	return c


# --- 겹치지 않는 규칙 ---

## 지금 디버프가 영웅을 붙들고 있나 (바닥은 영웅이 그 위에서 미끄러지는 동안).
static func busy(e: Enemy) -> bool:
	if of(e) != null:
		return true
	if not is_instance_valid(e) or MetaRef.live(e, FIELD) == null:
		return false
	if floor_of(e) is Whiteout:
		return true
	return floor_of(e).holds()


## 이 대장 때문에 다른 큰 수와 부하가 기다려야 하나.
static func quiet(e: Enemy) -> bool:
	return BossFairGate.capped(e, QUIET, busy(e), str(e.get_meta(SERIAL, 0)), QUIET_MAX)


## 대장 자신이 이 공격 예고를 미뤄야 하나 (EnemyAttack.big_defer, 이어치기 다음 타는 이 문을 안 지난다 = 지옥의 겹치는 수).
static func defers(e: Enemy) -> bool:
	var a := e.attack
	if a == null or a.data == null:
		return false
	if a.data.debuff and (BossBigBeat.active(e) or BossPilsalAnswer.answering(e) or held(MetaRef.valid(e.target) as Player) \
			or (a.data.debuff.alone_only and not BossTurns.others(e).is_empty())):
		for d in a.patterns:  # 필살 창 내내 기다리느라 대장이 멈춰 서지 않게 다른 수로 (와키는 20초 창 동안 싸운다)
			if d.debuff == null and AttackSwap.to(a, d):
				break
		return true
	if too_near(e, a.data) and _swap_near(e, a):  # 멀 때 고른 사슬을 걸어와 코앞에서 던지면 대장 몸이 영웅과 사슬을 가린다 → 다른 수로
		return true
	return (a.data.debuff != null or BigHit.is_big(a.data)) and quiet(e)


## 이 거리에서 쓸 수 있는 디버프 아닌 수로 바꾼다. 바꿨으면 true = 이 틱은 쉬고 다음 틱에 모든 문을 새 수로 다시 지난다.
## 다시 쓰기를 기다리는 수(군기 40초)는 안 고른다.
## 남은 것이 모두 바로 전과 같은 종류면 사슬에 딸린
## 이어치기(사슬 끝 베기)까지 넣어 방금 친 것이 아닌 쪽을 쓴다 — 같은 기술이 잇달아 나오지도, 서서 멈추지도 않게. 잠긴 수(필살 등)는 그대로 둔다 (false).
static func _swap_near(e: Enemy, a: EnemyAttack) -> bool:
	var dist := e.global_position.distance_to((MetaRef.valid(e.target) as Node2D).global_position)
	var fits := a.patterns.filter(func(d: EnemyAttackData) -> bool: return d.debuff == null and dist >= d.min_range and BossPatternPicker._ready(d, a.used_at, a.age))
	for d: EnemyAttackData in fits:
		if AttackSwap.to(a, d):
			return true
	if a.has_meta(BossBigBeat.LOCK):
		return false
	if a.data.follow_up and a.data.follow_up.debuff == null:
		fits.append(a.data.follow_up)
	var was: Variant = BossPatternPicker.key_of(a.last_struck) if a.last_struck else null
	fits.sort_custom(func(x: EnemyAttackData, y: EnemyAttackData) -> bool: return not is_same(BossPatternPicker.key_of(x), was) and is_same(BossPatternPicker.key_of(y), was))  # 열쇠는 이름(글) 또는 자료: 형이 달라 ==로 견주면 오류
	return not fits.is_empty() and AttackSwap.basic(a, fits[0])


## 사슬(TETHER)을 던지기엔 너무 가까운가 (EnemyAttackData.min_range — 고를 때만 보던 거리를 던지는 순간에도).
static func too_near(e: Enemy, d: EnemyAttackData) -> bool:
	var p := MetaRef.valid(e.target) as Node2D
	return d.debuff != null and d.debuff.kind == BossDebuffData.Kind.TETHER and d.min_range > 0.0 and p != null \
			and e.global_position.distance_to(p.global_position) < d.min_range


## 지금 예고가 디버프에 이어진 겹치는 수라 바닥 예고를 숨기지 않나 (EnemyArt).
static func keeps_tell(a: EnemyAttack) -> bool:
	var was := a.last_struck
	return was != null and was.debuff != null and was.debuff.follow_shown and a.data == was.follow_up


# --- 걸고 풀기 ---

## 예고 시작 (EnemyActions.on_windup): 제 예고 그림.
static func on_windup(e: Enemy) -> void:
	var b := e.attack.data.debuff
	if b == null or GameTime.clock.is_valid():
		return
	match b.kind:
		BossDebuffData.Kind.TETHER:
			e.set_meta(VIEW, BossChainView.make(e))
		BossDebuffData.Kind.SWALLOW:
			e.set_meta(VIEW, BossSwallowView.make(e))
		BossDebuffData.Kind.FLING:
			e.set_meta(VIEW, BossFlingView.make(e))
		BossDebuffData.Kind.DRAG:
			e.set_meta(VIEW, BossLassoView.make(e))
		BossDebuffData.Kind.CAGE:
			e.set_meta(VIEW, BossCageView.make(e))
		BossDebuffData.Kind.FUSE:
			e.set_meta(VIEW, BossFuseView.make(e))
		BossDebuffData.Kind.GRAB:
			e.set_meta(VIEW, BossGrabView.make(e))


## 치는 그림을 제가 그리는 디버프인가 (사슬·혀). 바닥은 대장의 치는 그림 그대로.
static func own_art(d: EnemyAttackData) -> bool:
	return d.debuff != null and not laid(d.debuff)


## 쳤다 (EnemyActions.on_attack_result, 맞든 안 맞든): 바닥을 깔고, 안 맞았으면 그림이 헛나간다.
static func on_result(e: Enemy, hit: bool) -> void:
	var a := e.attack
	var b := a.data.debuff
	if b == null:
		return
	if laid(b):
		if BossRun.laid:  # 물결이 떠날 때 이미 깔았다
			return
		e.set_meta(SERIAL, int(e.get_meta(SERIAL, 0)) + 1)
		if b.round_floor:
			e.set_meta(FIELD, SlipField.lay(e, b, a.target_point, a.aim_dir, a.data.radius, a.data.radius))
		else:
			e.set_meta(FIELD, SlipField.lay(e, b, a.aim_origin, a.aim_dir, a.data.length, a.data.width))
		return
	var v := MetaRef.live(e, VIEW)
	if v and not hit:
		v.call(&"miss", a.target_point if a.data.kind == EnemyAttackData.Kind.SLAM else a.charge_end())


## 맞았다 (EnemyActions.control): 걸면 true. 이미 걸린 것이 있거나 버팀 중이면 피해만.
static func land(e: Enemy, d: EnemyAttackData, p: Player) -> bool:
	var b := d.debuff
	if laid(b):
		return false  # 바닥은 on_result가 깐다
	var secs := BossDebuffData.at(b.seconds, e.difficulty_mode)
	if p.is_dead() or held(p) or of(e) != null or p.cc_guard.active() or not p.cc_guard.take(e, secs, Feedback.feel_data().cc_guard_time):
		on_result(e, false)
		return false
	var run := _runner(b.kind)
	e.set_meta(META, run)
	e.set_meta(SERIAL, int(e.get_meta(SERIAL, 0)) + 1)
	p.set_meta(HELD, weakref(e))
	e.set_meta(LANDED, int(e.get_meta(LANDED, 0)) + 1)
	var told := d.duplicate() as EnemyAttackData  # 공정함 문(BossFairGate)·먹 끌린 자국이 읽는 끌림 시간 = 진짜 걸린 시간
	told.pull_time = minf(secs, QUIET_MAX) if b.kind == BossDebuffData.Kind.FUSE else secs  # 심지는 손발이 자유라 부하가 오래 쉬지 않게
	BossPresence.on_control(e, told, p)
	say(e, b, secs)
	hold_boss(e, secs - BossDebuffData.at(b.overlap, e.difficulty_mode))
	run.call(&"start", e, b, p, secs)
	DashCue.attach(e, p, run, b)  # 내닫기로 푸는 것이면 화살촉 (난이도마다 HintRule)
	return true


static func _runner(k: BossDebuffData.Kind) -> RefCounted:
	match k:
		BossDebuffData.Kind.SWALLOW:
			return BossSwallow.new()
		BossDebuffData.Kind.FLING:
			return BossFling.new()
		BossDebuffData.Kind.DRAG:
			return BossDragRun.new()
		BossDebuffData.Kind.CAGE:
			return BossCage.new()
		BossDebuffData.Kind.FUSE:
			return BossFuse.new()
		BossDebuffData.Kind.GRAB:
			return BossGrab.new()
	return BossTether.new()


## 위 띠에 벗어나는 법 한마디 (난이도와 처음인지에 따라, HintRule).
static func say(e: Enemy, b: BossDebuffData, secs: float) -> void:
	if not is_instance_valid(e):
		return
	var rule := HintRule.meet(e, HintRule.debuff_id(b), b.word != "")  # 글이 없는 것은 본 것으로 안 친다
	rule.secs = secs
	e.set_meta(HINT, rule)
	if b.word != "" and rule.word():
		if b.word_delay <= 0.0 or not e.is_inside_tree():
			BigBeatCueView.stagger(e, b.word, maxf(secs, 0.8), b.word_px, b.word_y)
			return
		var run := of(e)
		var ref: WeakRef = weakref(e)
		TickDelay.after(e, b.word_delay, func() -> void:  # 판 틱으로. 그 사이 풀렸으면 안 뜬다. 늦게 떠도 읽을 만큼은 (0.7초)
			var o := ref.get_ref() as Enemy
			if o and run != null and of(o) == run:
				BigBeatCueView.stagger(o, b.word, maxf(maxf(secs, 0.8) - b.word_delay, 0.7), b.word_px, b.word_y))


## 예고 때 미리 (word_lead): 글만 띄우고 본 것으로 적지 않는다 — 피하면 배운 것이 아니다. 맞으면 say가 같은 글을 잇는다.
static func warn(e: Enemy, b: BossDebuffData, secs: float) -> void:
	if HintRule.new(e.difficulty_mode, not GameSettings.hints_seen.has(HintRule.id_of(e, HintRule.debuff_id(b)))).word():
		BigBeatCueView.stagger(e, b.word, secs, b.word_px, b.word_y)


## 지금 걸린 것의 안내 정도 (화살촉을 그리는 쪽이 읽는다). 모르면 다 보인다.
static func hint(e: Enemy) -> HintRule:
	return e.get_meta(HINT) as HintRule if is_instance_valid(e) and e.has_meta(HINT) else HintRule.new()


## 영웅을 붙드는 것이 아니라 친 뒤 전장에 깔리는 디버프인가 (젖은 바닥 · 눈보라): 맞지 않아도 온다.
static func laid(b: BossDebuffData) -> bool:
	return b.kind == BossDebuffData.Kind.WET or b.kind == BossDebuffData.Kind.BLIND or b.kind == BossDebuffData.Kind.GRASS or b.kind == BossDebuffData.Kind.STICKY


## 지금 깔린 바닥 (없으면 null) — 봇·시험이 읽는 한 곳: covers(자리) · nearest_dry(자리) · left.
static func floor_of(e: Enemy) -> SlipField:
	return MetaRef.live(e, FIELD) as SlipField if is_instance_valid(e) else null


## 붙들고 있는 동안 대장은 버티고 선다: 다음 수의 예고는 secs초 뒤에.
static func hold_boss(e: Enemy, secs: float) -> void:
	var a := e.attack
	if a.state == EnemyAttack.State.RECOVER:
		a._timer = maxf(secs, 0.0)
		a._recover_total = a._timer
		a._cooldown = minf(a._cooldown, a._timer)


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


## 영웅이 제 힘으로 빠져나왔다: 이어지는 수 없이 대장이 reel초 비틀. 지옥의 겹치는 수가 이미 예고 중이면 그것도 끊긴다.
static func broke_free(e: Enemy, reel: float) -> void:
	e.set_meta(BROKEN, int(e.get_meta(BROKEN, 0)) + 1)
	var a := e.attack
	a._skip_follow = true
	if a.state == EnemyAttack.State.WINDUP:
		a.cancel()
		AttackSwap.restore(a, a.pick_next(INF))
	BossReel.reel(e, reel)
