class_name BossFrenzy
extends RefCounted
## 우두머리 광폭 (BossFrenzyData, BossFeelData.frenzy): 체력이 문턱 아래로 내려가면 한 번 켠다.
## 지금 공격 목록을 빠르게·이어치기로 바꾼 사본으로 갈아 끼우고 (공유 리소스는 그대로), 그 뒤 단계(BossPhases.enter)가
## 새 목록을 걸 때도 tune을 거친다. 체력·피해 수치는 건드리지 않는다.

const META := &"frenzy"
## 켜질 때 예고 중이라 공격 목록 갈아 끼우기를 미뤘다 (tick이 예고가 끝나면 한다).
const PENDING := &"frenzy_pending"


static func data_of(e: Enemy) -> BossFrenzyData:
	var feel := e.data.boss_feel if e and e.data else null
	return feel.frenzy if feel else null


static func on(e: Enemy) -> bool:
	return e != null and e.has_meta(META)


## 맞은 뒤 (BossPhases.on_damaged): 문턱을 넘었으면 켠다. 켰으면 true.
static func check(e: Enemy, hp_frac: float) -> bool:
	var d := data_of(e)
	var f := BossFrame.of(e)
	if d == null or on(e):
		return false
	if FrenzyRoll.applies(e):  # 우두머리: 싸움마다 뽑은 문턱 (10~50%, 사용자 12-20·12-22), 그 이하에서
		if hp_frac > FrenzyRoll.line(e):
			return false
	elif hp_frac > f.frenzy_at if f else hp_frac >= d.hp_frac:  # 문턱 "아래" (정확히 25%는 아직), 보스 틀은 frenzy_at 이하 (단계 넘김과 같은 타)
		return false
	e.set_meta(META, true)
	if e.attack == null:
		FrenzyRoll.on_frenzy(e)  # 공격이 없는 우두머리: 외침이 없으니 바로 죽을 수 있다 (그 밖엔 _roar에서, 12-22)
	if not waits(e):  # 필살 답 창·그로기 중이면 외침과 같이 (_roar)
		FuseBlast.start(e)  # 광폭 도화선 폭발 (자료가 있는 우두머리만, 소다 12-21): 등 화약통에 불 → 다 타면 둘레 폭발, 되풀이
	GiantForm.start(e)  # 거인 변신 (BossFeelData.giant_form, 외침과 같이 조짐 → 변신 → 충격파): 공격 목록 갈아 끼우기보다 먼저 (거인 넓이)
	if e.attack:
		if e.attack.state != EnemyAttack.State.READY or e.attack.is_chaining() or waits(e):  # 필살(답 창부터) · 예고·회복 중인 공격은 끊지 않고 끝까지 (만주 멈춤, 메인 결정 가): READY에서 갈아 끼운다
			e.set_meta(PENDING, true)
		else:
			_swap(e, d)
	_chase(e, d)
	if e.attack == null:
		_announce(e, d)
	return true


## 켜진 광폭의 외침을 미루나: 기 모으는 필살이 끝날 때까지, 풀어서 얻은 그로기가 끝날 때까지 (미룬 것을 부를 BossStaging이 있을 때만).
static func waits(e: Enemy) -> bool:
	return BossStaging.of(e) != null and (BossBigBeat.gathering(e) or e.has_meta(BossFrame.GROGGY))


## 광폭으로 보이는 것 (기운·글): 외침과 같은 순간에 — 미룬 동안 외침도 없이 광폭으로 보이지 않게.
static func _announce(e: Enemy, d: BossFrenzyData) -> void:
	BossFrenzyAura.attach(e, d)
	var fb := Feedback.instance
	if fb and fb.fx and d.label != "":
		fb.fx.add_label(e.global_position + Vector2(0, -e.body_radius * 2.0), d.label, Ink.INK)


## 공격 목록을 광폭 사본으로 갈아 끼우고 enter_hold초 쉰다. READY에서만 (회복 중에 바꾸면 회복 그림이 다른 공격 것으로 튀고
## 쉼이 회복 시간에 묻힌다 — 독립 검토).
static func _swap(e: Enemy, d: BossFrenzyData) -> void:
	e.remove_meta(PENDING)
	var now: Array = e.attack.patterns if not e.attack.patterns.is_empty() else [e.attack.data]
	e.attack.set_patterns(tuned_for(e, now))
	if d.enter_hold > 0.0:
		e.attack.hold(d.enter_hold)
	_roar(e, d)


## 광폭 채우기 외침 시작 (광폭 공격 목록이 걸리는 순간 한 번 — _swap이나 단계 넘김이 대신 건 phase_swapped).
static func _roar(e: Enemy, d: BossFrenzyData) -> void:
	_announce(e, d)
	FuseBlast.start(e)  # 필살 때문에 미뤘던 도화선 (이미 있으면 아무 일 없음)
	FrenzyRoll.on_frenzy(e)  # 전환이 실제로 시작됐다: 이제 죽을 수 있다 (미룬 동안엔 아직 — 외침·채움 전에 죽지 않게, 12-22)
	if e.data and e.data.voice:  # 우두머리 기합: 광폭
		e.data.voice.say(e, &"frenzy")
	var sp := e.get_parent() as EnemySpawner
	BossFrenzyRoar.start(e, d, sp.boss_level if sp else 0)  # 우두머리 고유 수단 단계 (보통에서도 장)
	FrenzyCry.start(e, d)  # 졸개 따라 외침·포효 몸짓·공격 사이 외침 시계 (게임 장면에서만, 멈춤보다 먼저: 멈춤이 첫 자세를 그릴 때 몸짓이 들어가게)
	FrenzyFreeze.start(e, d)  # 판 전체 멈춤 + 우두머리로 확대 (시험판 12, 게임 장면에서만)


## 매 프레임 (BossStaging._physics_process): 켜질 때 예고·회복 중이라 미룬 갈아 끼우기를 READY가 되면 한다.
static func tick(e: Enemy) -> void:
	if not is_instance_valid(e):
		return
	if not e.has_meta(PENDING) or e.attack == null:
		if on(e):
			FrenzyRoll.on_frenzy(e)  # 안전: 미룸이 외침 없이 사라졌어도 (다른 연출이 끼어든 길) 영영 못 죽는 대장이 없게
		return
	if e.health == null or e.health.is_dead():  # 죽음 연출 동안 (공격이 끊겨 READY): 미룬 갈아 끼우기를 시체에 걸지 않는다
		e.remove_meta(PENDING)
		return
	if e.attack.state != EnemyAttack.State.READY or e.attack.is_chaining() or waits(e):  # 필살이 끝날 때까지 · 이어치기 중이면 그 조합이 끝날 때까지 (진행 중인 공격 = 조합 전체)
		return
	var d := data_of(e)
	if d:
		_swap(e, d)
	else:
		e.remove_meta(PENDING)


## 단계가 새 공격 목록을 걸었다 (BossPhases.enter, 이미 광폭 사본으로): 미룬 갈아 끼우기는 버린다 (두 번 줄이지 않게).
static func phase_swapped(e: Enemy) -> void:
	if e.has_meta(PENDING):
		e.remove_meta(PENDING)
		var d := data_of(e)
		if d:
			_roar(e, d)  # 단계가 광폭 사본을 걸었다: 외침·채우기는 여기서


## 광폭 공격 목록 사본. 12-22 사용자 '광폭 뒤 빠르기' (곱해지지 않게): 대장 빠르기 묶음이 있으면 빠르기는 오직
## BossSpeedAfter (본디 × 맞추기 × 뒤 단계)로 옮기고, 틀 frenzy_cooldown_mult·광폭 자료 쿨·회복·예고 곱(능력치 띠 광폭 공속 포함)은 1.
## 이어치기·새 기술·피해·거인 넓이처럼 빠르기가 아닌 광폭 변화는 그대로. 묶음이 없으면 (시험) 예전 길.
static func tuned_for(e: Enemy, list: Array) -> Array:
	var f := BossFrame.of(e)
	var after := BossSpeedAfter.active()
	if after:
		list = BossSpeedAfter.list_for(list, e.difficulty_mode)
	if f:
		var m := 1.0 if after else f.frenzy_cooldown_mult
		return BossFrenzySkill.swapped(GiantForm.reach_list(e, AttackWaits.list(list, m, m) if m != 1.0 else list), e.data, e.difficulty_mode)
	var d := data_of(e)
	return GiantForm.reach_list(e, tune(with_skill(list, e), BossSpeedAfter.speed_free(d) if after else d, e.difficulty_mode))


## 광폭 새 기술 (BossFrenzyData.add_tag): 목록에 뽑기 묶음의 그 꼴 기술을 더한 사본 (없거나 이미 있으면 그대로).
## 처음 더할 때 이름 외침·예고 더 길게 (EnemyAttack.first_use, 뽑기 기술과 같은 길).
static func with_skill(list: Array, e: Enemy) -> Array:
	var d := data_of(e)
	var pool: BossDrawPool = e.data.boss_feel.draw_pool if d and d.add_tag != "" else null
	var s := added_skill(list, pool, d.add_tag if d else "")
	if s == null:
		return list
	if e.attack and not e.has_meta(&"frenzy_skill"):
		e.set_meta(&"frenzy_skill", true)
		e.attack.first_use[s.draw_name] = pool.first_windup_extra
	var out := list.duplicate()
	out.append(s)
	return out


## 순수 로직: 묶음에서 tag 꼴인 첫 기술, 목록에 같은 이름이 이미 있으면 null.
static func added_skill(list: Array, pool: BossDrawPool, tag: String) -> EnemyAttackData:
	if pool == null or tag == "":
		return null
	for s in pool.skills:
		if s is EnemyAttackData and tag in s.draw_tags:
			for a in list:
				if a is EnemyAttackData and a.draw_name != "" and a.draw_name == s.draw_name:
					return null
			return s
	return null


## 공격 목록 사본: 쿨타임·회복·예고를 줄이고 (예고는 windup_min까지), chain_once면 근접 공격에 같은 공격 한 번 더.
## mode = 고른 난이도 (Enemy.difficulty_mode): 이어치기는 chain_min_mode 이상만, 보통 쿨타임은 cooldown_mult_normal·바닥 gap_min_normal.
static func tune(list: Array, d: BossFrenzyData, mode: int = 2) -> Array:
	var out: Array = []
	var cd := d.cooldown_mult_normal if mode <= 0 and d.cooldown_mult_normal >= 0.0 else d.cooldown_mult
	var gap := d.gap_for(mode)
	for p in list:
		out.append(_tuned(p as EnemyAttackData, d, d.chain_once and mode >= d.chain_min_mode, cd, gap))
	return out


static func _tuned(src: EnemyAttackData, d: BossFrenzyData, chain: bool, cd_mult: float = -1.0, gap: float = -1.0) -> EnemyAttackData:
	if src == null:
		return null
	var a := src.duplicate() as EnemyAttackData
	a.cooldown = _floor(src.cooldown, d.cooldown_mult if cd_mult < 0.0 else cd_mult, d.gap_min if gap < 0.0 else gap)
	a.windup = _floor(src.windup, d.windup_mult, d.windup_min)
	if d.damage_mult != 1.0:  # 능력치 배율 광폭 줄 (StatBands)
		a.set_meta(&"damage_base", src.get_meta(&"damage_base", src.damage))
		a.damage = roundi(src.damage * d.damage_mult)
		a.set_meta(&"band_damage", float(src.get_meta(&"band_damage", 1.0)) * d.damage_mult)
	if a.follow_up:
		a.follow_up = _tuned(a.follow_up, d, false, cd_mult, gap)
		a.recovery *= d.recovery_mult  # 조합 가운데 (끝 틈은 마지막 공격이 지킨다)
	elif chain and _chains(src):
		a.follow_up = _tuned(src, d, false, cd_mult, gap)  # 같은 공격 한 번 더 (다시 겨눔)
		a.follow_gap = d.chain_gap
		a.chain_repeat = true
		a.recovery *= d.recovery_mult
	else:
		a.recovery = _floor(src.recovery, d.recovery_mult, d.end_recovery_min)
	return a


## v × mult, 단 floor_v 밑으로는 줄이지 않는다 (원래 그보다 짧으면 원래 값).
static func _floor(v: float, mult: float, floor_v: float) -> float:
	return minf(v, maxf(v * mult, floor_v))


## 이어 붙여도 되는 공격: 근접 (쏘기·부르기·끌기 아님).
static func _chains(a: EnemyAttackData) -> bool:
	return a.kind != EnemyAttackData.Kind.SHOOT and a.kind != EnemyAttackData.Kind.PULL and a.spawn_on_strike == null \
		and not a.chain_repeat


static func _chase(e: Enemy, d: BossFrenzyData) -> void:
	if d.chase_cooldown_mult == 1.0 or BossFrame.of(e):  # 보스 틀: 돌아온 뒤 바뀌는 것은 쿨타임·이동뿐
		return
	var c := MetaRef.live(e, BossChaseDash.META) as BossChaseDash
	if c and c.data:
		var cd := c.data.duplicate() as ChaseDashData
		cd.cooldown *= d.chase_cooldown_mult
		c.data = cd
