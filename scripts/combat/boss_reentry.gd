class_name BossReentry
extends RefCounted
## 빠졌다가 다시 들어오기 (BossReentryData, 메인 12-23): 틀 대장이 뒤로 훌쩍 빠져 (BossFrameStep 내닫기, 화면 안으로 꺾음)
## 서서 노려보다가 (공격 쉼) 제 돌진·도약으로 다시 들어온다 — 없으면 따라붙는 내닫기(BossChaseDash)로.
## 계기 둘: ① 연타를 마치고 쉬는 차례 (BossFrameStep.start, 옆걸음 대신) ② 영웅의 4타 신호·큰 기술을 읽었을 때 (tick).
## 물러나는 동안에도 맞는다 (무적 없음). 무력화·기절·필살·광폭 외침 등 BossFrameStep.can_step이 막는 때는 하지 않고, 하던 것도 그만둔다.
## 정해진 값만 (randf 없음): 적 씨앗 + 번째.

const PATH := "res://data/combat/boss_reentry.tres"
static var _data: BossReentryData = null
## 시험용 (null = PATH).
static var override: BossReentryData = null

## 진행 중 {until: 노려봄이 끝나는 판 시각}. 다음에 해도 되는 판 시각. 한 수 (시험·시뮬).
const META := &"boss_reentry"
const NEXT_AT := &"boss_reentry_next"
const LAST_END := &"boss_reentry_last_end"
const COUNT := &"boss_reentries"
const READ_KEY := &"boss_reentry_read"
## 다시 들어온 길 수: 제 기술 / 따라붙는 내닫기 (시뮬 기록).
const ENTER_SKILL := &"boss_reentry_skill"
const ENTER_DASH := &"boss_reentry_dash"


static func data() -> BossReentryData:
	if override:
		return override
	if _data == null:
		_data = load(PATH) as BossReentryData
		if OS.get_environment("HH_REENTRY") == "0" and _data:
			_data.enabled = false  # 시뮬 짝 '전'
	return _data


## 이 대장에게 걸리나: 틀 대장, 못 걷는 거인 아님, 뺀 id 아님.
static func handles(e: Enemy, d: BossReentryData = null) -> bool:
	d = d if d else data()
	if d == null or not d.enabled or e == null or e.data == null or not e.data.is_boss or BossFrame.of(e) == null:
		return false
	var giant := e.data.boss_feel != null and e.data.boss_feel.fixed_giant != null  # 자료로 본다 (붙이기 전에도 같게)
	return not giant and FixedGiant.of(e) == null and not (String(e.data.id) in d.skip_ids)


## 빠져서 노려보는 중 (물러나는 내닫기 포함).
static func active(e: Enemy) -> bool:
	return e.has_meta(META)


## 지금 시작해도 되나 (계기와 무관한 조건).
static func can_start(e: Enemy) -> bool:
	if active(e) or not BossFrameStep.can_step(e) or e.has_meta(BossFrameStep.STEP) or BossFallBack.active(e):
		return false
	if e.attack.hold_left > 0.0 or e.is_frozen() or BossChaseDash.velocity_of(e) != Vector2.INF:
		return false
	var c := MetaRef.live(e, BossChaseDash.META) as BossChaseDash
	return c == null or not c.busy()


## 주기가 찼나 (순수에 가깝게: 시각만 본다). 처음 물으면 첫 시각을 정한다.
static func due(e: Enemy, d: BossReentryData, now: float) -> bool:
	if not e.has_meta(NEXT_AT):
		e.set_meta(NEXT_AT, now + d.first_after)
		return false
	return now >= float(e.get_meta(NEXT_AT))


## 다음 주기까지 (초): 광폭이면 짧게. n번째.
static func gap(d: BossReentryData, frenzy: bool, k: float) -> float:
	return lerpf(d.frenzy_every_min, d.frenzy_every_max, k) if frenzy else lerpf(d.every_min, d.every_max, k)


## 노려보는 시간 (초).
static func glare(d: BossReentryData, frenzy: bool, k: float) -> float:
	var hi := minf(d.glare_max, d.frenzy_glare_max) if frenzy else d.glare_max
	return lerpf(minf(d.glare_min, hi), hi, k)


## ① 연타를 마치고 쉬는 차례 (BossFrameStep.start 맨 앞): 주기가 찼으면 옆걸음 대신 빠지고 true.
static func after_combo(e: Enemy) -> bool:
	var d := data()
	if not handles(e, d) or not can_start(e) or not due(e, d, FightSense.now()):
		return false
	return start(e, d)


## ② 매 물리 틱 (BossFrame.tick): 노려봄이 끝났으면 다시 들어오고, 영웅의 4타 신호·큰 기술을 읽으면 빠진다.
static func tick(e: Enemy) -> void:
	var d := data()
	if not handles(e, d):
		return
	var now := FightSense.now()
	if active(e):
		_advance(e, d, now)
		return
	due(e, d, now)  # 첫 시각 정하기
	if not d.read_on or now - float(e.get_meta(LAST_END, -INF)) < d.read_gap or not can_start(e):
		return
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.global_position.distance_to(e.global_position) > d.read_reach:
		return
	var cue := read_cue(p, d, now)
	if cue < 0.0 or not FightSense.once(e, READ_KEY, cue):
		return
	if FightSense.roll(e._seed_id(), roundi(cue * 60.0)) < d.read_share:
		start(e, d)


## 읽을 계기의 시각 (없으면 -1): 큰 기술을 쓴 지 read_window초 안이면 그 시각, 4타 신호가 떠 있으면 그 신호 (시각을 0.5초 칸으로).
static func read_cue(p: Player, d: BossReentryData, now: float) -> float:
	var big := FightSense.big_at(p)
	if big >= 0.0 and now - big <= d.read_window:
		return big
	var c := p.get_node_or_null("SkillCaster") as SkillCaster
	if c and c.finisher_cue and c.finisher_cue.shown:
		return floorf(now * 2.0) * 0.5 + 0.001
	return -1.0


## 빠지기 시작: 뒤로 내닫고 (화면 안으로 꺾음), 그동안 + 노려보는 동안 공격을 쉰다.
static func start(e: Enemy, d: BossReentryData = null) -> bool:
	d = d if d else data()
	var p := MetaRef.valid(e.target) as Player
	if p == null or e.attack == null:
		return false
	var n := int(e.get_meta(COUNT, 0))
	var frenzy := BossFrenzy.on(e)
	var px := lerpf(d.back_px_min, d.back_px_max, FightSense.roll(e._seed_id(), n * 3 + 1))
	var off := BossCheckWindows.backdash(e.global_position, p.global_position, px, BossCheckWindows.view_of(e))
	var walk := maxf(e.move_speed * e.speed_scale(), 1.0)
	BossChaseDash.interrupt(e)
	BossFrameStep.dash(e, off, off.length() / maxf(d.back_time, 0.05) / walk, false)
	var wait := d.back_time + glare(d, frenzy, FightSense.roll(e._seed_id(), n * 3 + 2))
	e.attack.hold(wait)
	var now := FightSense.now()
	e.set_meta(META, {"until": now + wait, "back_until": now + d.back_time + 0.1})
	e.set_meta(COUNT, n + 1)
	e.set_meta(NEXT_AT, now + wait + gap(d, frenzy, FightSense.roll(e._seed_id(), n * 3 + 3)))
	return true


## 걸음 (EnemyTraits.adjust 맨 앞): 물러나는 내닫기 중이면 그 속도 그대로 (EnemySteer가 BossFrameStep에서 가져온 chase), 다 물러났으면 서서 노려본다.
## (12-23 고침: 늘 0을 돌려줘 물러나는 내닫기까지 지워 대장이 제자리에 서 있던 것 — 모용희 영상 기록 거리 20 → 26.)
static func steer(e: Enemy, chase: Vector2) -> Vector2:
	return chase if e.has_meta(BossFrameStep.STEP) else Vector2.ZERO


static func _advance(e: Enemy, d: BossReentryData, now: float) -> void:
	var gone := BossBreak.broken(e) or e.is_stunned() or BossBigBeat.active(e) or BossFrenzyRoar.roaring(e) or e.phase_invuln > 0.0 \
		or BossBreakCheck.checking(e)
	if gone:  # 무력화·필살·외침이 끼어듦: 그만둔다 (다시 들어오기 없음)
		_cut(e, now)
		return
	var until := float((e.get_meta(META) as Dictionary)["until"])
	if now < until:
		return
	# 다시 들어오기: 그 틱에 못 하면 (공격 쉼이 조금 남음 등) enter_retry초까지 다시 해 본다
	if enter(e, d) or now >= until + d.enter_retry:
		_end(e, now)


## 끊김 (휘청·기꺾·기절·필살·외침·단계 전환·셈): 제가 건 것을 푼다 — 남은 공격 쉼과 물러나는 내닫기. 안 풀면 풀려난 대장이
## 남은 쉼 동안 멍하니 서거나 뒤로 더 물러났다 (검토 12-23). 쉼은 제가 건 길이보다 길면 남의 것(그로기 등)이라 두고,
## 내닫기는 제가 건 동안(back_until)의 것만 멈춘다.
static func _cut(e: Enemy, now: float) -> void:
	var st: Dictionary = e.get_meta(META)
	if e.attack and e.attack.hold_left <= float(st["until"]) - now + 0.05:
		e.attack.hold_left = 0.0
	if e.has_meta(BossFrameStep.STEP) and now <= float(st.get("back_until", -INF)):
		BossFrameStep.stop(e)
	_end(e, now)


static func _end(e: Enemy, now: float) -> void:
	e.remove_meta(META)
	e.set_meta(LAST_END, now)


## 다시 들어오기: 제 돌진·도약 가운데 닿는 것을 끼우고 (예고 그대로), 없으면 따라붙는 내닫기를 바로.
## 들어오는 길을 잡았으면 (또는 영웅이 이미 코앞이라 들어올 것이 없으면) true.
static func enter(e: Enemy, d: BossReentryData) -> bool:
	var a := e.attack
	var p := MetaRef.valid(e.target) as Player
	if a == null or p == null:
		return true
	if a.state != EnemyAttack.State.READY or a.is_chaining():
		return a.state != EnemyAttack.State.READY  # 이미 무언가 치기 시작함 = 끝
	if a.hold_left > 0.0:
		return false
	var list := a.patterns.filter(func(x: EnemyAttackData) -> bool:  # 난이도별로 쉬게 한 기술은 들어올 때도 쉰다 (12-28 오시와케 칼)
		return x == null or x.reuse_by_level.is_empty() or BossPatternPicker._ready(x, a.used_at, a.age))
	var pick := entry_of(list, p.global_position.distance_to(e.global_position), d,
		FightSense.roll(e._seed_id(), int(e.get_meta(COUNT, 0)) * 3), BossBigBeat.of(e))
	if pick and (a.data == pick or AttackSwap.to(a, pick)):
		e.set_meta(ENTER_SKILL, int(e.get_meta(ENTER_SKILL, 0)) + 1)
		return true
	var c := MetaRef.live(e, BossChaseDash.META) as BossChaseDash
	if c == null:
		return true
	if c.go_now(d.enter_dash_stop):
		e.set_meta(ENTER_DASH, int(e.get_meta(ENTER_DASH, 0)) + 1)
		return true
	return p.global_position.distance_to(e.global_position) <= d.enter_dash_stop + c.data.min_dist  # 영웅이 따라와 코앞: 들어올 것 없음


## 들어올 기술 고르기 (순수): 목록에서 돌진·찌르기 종류나 도약이고, 닿는 거리가 (dist - enter_slack) 이상이며, 필살 사슬이 아닌 것 가운데 k(0~1)번째.
static func entry_of(list: Array, dist: float, d: BossReentryData, k: float, beat: BossBigBeat = null) -> EnemyAttackData:
	var ok: Array[EnemyAttackData] = []
	for x in list:
		var q := x as EnemyAttackData
		if q == null or not (int(q.kind) in d.enter_kinds or q.leap) or q.trigger_range < dist - d.enter_slack:
			continue
		if q.band_tilt_deg != 0.0 and not q.leap and not q.band_enters:  # 제자리에서 가로로 베는 띠: 들어오는 기술이 아니다
			continue
		if beat and beat.in_chain(q):
			continue
		ok.append(q)
	return ok[mini(int(k * ok.size()), ok.size() - 1)] if not ok.is_empty() else null
