class_name BossFrenzyShove
extends RefCounted
## 광폭 밀고 당기기 (사용자 12-08 "광폭에서 순신 광개토는 붙어있으면 확 밀어내고, 세종 사임당은 확 땡기고.
## 밀고 당기는 게 좀 자주 있어야 될 거 같아. 그냥 붙거나 멀리서 뚜까팸."): 광폭 동안 BossFrenzyData.shove_every초마다
## 영웅이 shove_near 안에 붙어 있으면 우두머리 밀기(BossFeelData.frenzy_push), shove_far 밖에서 치고 있으면 당기기(frenzy_pull)를
## 다음 공격으로 건다. 그 사이 거리면 걸지 않고 다음 틱에 다시 본다. 기절 없음 — 밀기·당기기만 (제어 규칙: 버팀 CcGuard 그대로).
## 밀리거나 끌려간 뒤 shove_settle초 동안은 다음 공격 예고를 시작하지 않는다 (영웅이 다시 자리 잡을 틈).
## 예고는 기술 값 그대로 (광폭 줄이기를 거치지 않음, 읽힘 선 0.8초 이상), 처음 쓸 때 이름 외침 + 예고 더 길게.

const META := &"frenzy_shove_at"
const SWAPPED := &"frenzy_shove_swapped"  # 끼운 밀기·당기기 사본 (쓰러짐·기절이면 되돌림)
const BEFORE := &"frenzy_shove_before"  # 끼우기 전 공격
const NAMED := &"frenzy_shove_named"  # 처음 쓴 뽑기 이름 사전 (첫 예고 덤은 한 번만)


## 매 프레임 (BossStaging): 광폭이고, 준비(READY)고, 이어치기 중이 아니면 —
## 광폭에 든 뒤 첫 준비 때 shove_enter_mult > 0이면 크게 한 번 (사용자 12-08 "광폭하는 순간에도 크게 밀거나 당기고": 외침·멈춤의
## 붙잡기가 끝나면 바로 예고, 가까우면 크게 밀기·멀면 크게 당기기, 그 사이면 가까운 쪽 문턱으로), 그 뒤로는 shove_every초마다.
static func tick(e: Enemy, target: Node2D) -> void:
	var d := BossFrenzy.data_of(e)
	if d == null or (d.shove_every <= 0.0 and d.shove_enter_mult <= 0.0) or not BossFrenzy.on(e) or e.has_meta(BossFrenzy.PENDING) or e.attack == null:
		return
	if e.health == null or e.health.is_dead() or target == null or BossFrenzySkill.holds_first(e):  # 포효 뒤 첫 자리는 광폭 새 기술 (12-23)
		return
	var pl := MetaRef.valid(target) as Player
	if BossBreak.broken(e) or e.is_stunned() or (pl and pl.health and pl.health.is_dead()):
		drop(e)  # 이미 끼워 둔 것도 되돌린다: 쓰러짐이 끝나자마자 나가지 않게 (Codex 192c3)
		return  # 쓰러짐·기절 중이나 영웅이 쓰러진 끝 장면엔 걸지 않는다 (19.2c 합치기, Codex 192c high)
	var a := e.attack
	_watch(e)
	if a.state != EnemyAttack.State.READY or a.is_chaining():
		return
	if FoeHuntControl.wind_waits(e):  # 적장 사냥: 제어 바로 뒤나 다른 대장과 겹칠 때는 끼우지 않고 기다린다 (차례는 그대로)
		return
	var now := EnemyAttack.now_sec()
	var feel := e.data.boss_feel
	var dist := e.global_position.distance_to(target.global_position)
	var s: EnemyAttackData = null
	var f := BossFrame.of(e)
	if f:  # 보스 틀: 광폭 무적에서 돌아온 뒤 한 번 (frenzy_shove_repeat면 그 뒤로 shove_every초마다)
		if not e.has_meta(BossFrame.RETURNED) or BossFrenzyRoar.roaring(e):
			return
		if not e.has_meta(META):
			var half := (d.shove_near + d.shove_far) * 0.5
			s = pick(dist, feel.frenzy_push, feel.frenzy_pull, half, half)
			if d.shove_enter_mult > 0.0:
				s = big(s, d.shove_enter_mult)
		elif f.frenzy_shove_repeat and d.shove_every > 0.0 and now - float(e.get_meta(META)) >= d.shove_every:
			s = pick(dist, feel.frenzy_push, feel.frenzy_pull, d.shove_near, d.shove_far)
		else:
			return
	elif not e.has_meta(META):  # 광폭이 켜진 뒤 첫 준비
		if d.shove_enter_mult <= 0.0:
			e.set_meta(META, now)
			return  # 첫 걸기도 shove_every초 뒤
		var mid := (d.shove_near + d.shove_far) * 0.5
		s = big(pick(dist, feel.frenzy_push, feel.frenzy_pull, mid, mid), d.shove_enter_mult)  # 같은 종류로 건너뛰면 META가 없어 다음 준비 때 크게 다시 (독립 검토 12-07)
	elif d.shove_every > 0.0 and now - float(e.get_meta(META)) >= d.shove_every:
		s = pick(dist, feel.frenzy_push, feel.frenzy_pull, d.shove_near, d.shove_far)
	if s == null or same_kind(s, a.last_kind):
		return  # 바로 전과 같은 종류면 이번 준비는 건너뜀 (같은 공격 연속 금지, BossPatternPicker 규칙 — 다음 준비 때 다시 봄)
	if a.has_meta(BossBigBeat.LOCK):
		return  # 필살·광폭 새 기술이 자리를 쥔 동안은 끼울 수 없다: 한 번뿐인 차례를 쓰지 않고 다음 준비 때 다시 (33)
	var named: Dictionary = e.get_meta(NAMED, {})  # 처음 쓴 뽑기 이름 (한글 이름은 메타 키가 못 됨 — 사전 한 칸에, 12-13)
	if s.draw_name != "" and not named.has(s.draw_name):
		named[s.draw_name] = true
		e.set_meta(NAMED, named)
		var pool := feel.draw_pool
		a.first_use[s.draw_name] = pool.first_windup_extra if pool else 0.3
	var before := a.data
	var c := settled(BossFrenzySwap.live(e, s), d.shove_settle)  # 광폭 빠르기 (목록 밖 공격, 12-22)
	if c.push_distance > 0.0:
		c.set_meta(HeroKnockRun.PUSH_BOUNCE, true)  # 광폭 밀기: 막히면 벽 튕김 (메인 12-14)
	if AttackSwap.to(a, c):  # 같은 종류는 위에서 이미 걸렀다 (문은 하나)
		e.set_meta(META, now)  # 정말 끼웠을 때만 차례를 쓴다
		e.set_meta(SWAPPED, c)
		e.set_meta(BEFORE, before)


## 끼운 뒤 (33): 나갔으면 표를 지우고, 예고도 못 하고 필살에 자리를 빼앗겼으면 차례를 돌려준다 (필살이 끝난 뒤 다시).
static func _watch(e: Enemy) -> void:
	if not e.has_meta(SWAPPED):
		return
	var hunted := FoeHunt.on() and e.attack.state == EnemyAttack.State.READY  # 적장 사냥: 제어 미루기 (FoeHuntControl.defers)가 다른 기술로 바꿨다
	var lost: bool = e.attack.data != e.get_meta(SWAPPED) and (hunted or e.attack.has_meta(BossBigBeat.LOCK))
	if not lost and e.attack.state == EnemyAttack.State.READY:
		return
	e.remove_meta(SWAPPED)
	e.remove_meta(BEFORE)
	if lost:
		e.remove_meta(META)


## 끼워 둔 밀기·당기기가 아직 안 나갔으면 원래 공격으로 되돌린다 (나갔거나 다른 것으로 바뀌었으면 표만 지움).
static func drop(e: Enemy) -> void:
	if e == null or not e.has_meta(SWAPPED):
		return
	if e.attack and e.attack.data == e.get_meta(SWAPPED) and e.attack.state == EnemyAttack.State.READY:
		AttackSwap.restore(e.attack, e.get_meta(BEFORE))
	e.remove_meta(SWAPPED)
	e.remove_meta(BEFORE)


## 순수 로직: 밀기·당기기 s가 바로 전 공격(last_kind = BossPatternPicker.shape_of, -1 = 없음)과 같은 종류인가.
## 같은 종류 연속 금지 (test_boss_sim "same attack twice"): 1장 밀기는 충격파·당기기는 끌기 종류 — 바로 전이 같은 종류면 안 됨.
static func same_kind(s: EnemyAttackData, last_kind: int) -> bool:
	return BossPatternPicker.repeats(s, last_kind)  # 버릇 읽기와 같은 규칙 하나


## 크게 (광폭 시작 한 번): 밀고 당기는 거리 × k, 닿는 넓이 × (1 + (k − 1) / 2). 피해·예고는 그대로. 사본.
static func big(s: EnemyAttackData, k: float) -> EnemyAttackData:
	if s == null or k <= 0.0:
		return s
	var c := s.duplicate() as EnemyAttackData
	var w := 1.0 + (k - 1.0) * 0.5
	c.push_distance = s.push_distance * k
	c.pull_distance = s.pull_distance * k
	c.radius = s.radius * w
	c.width = s.width * w
	c.length = s.length * w
	c.trigger_range = s.trigger_range * w
	return c


## 순수 로직: 거리 dist가 near 안이면 밀기, far 밖이면 당기기, 그 사이나 기술이 없으면 null.
static func pick(dist: float, push: EnemyAttackData, pull: EnemyAttackData, near: float, far: float) -> EnemyAttackData:
	if dist <= near:
		return push
	if dist >= far:
		return pull
	return null


## 밀기·당기기 사본: 친 뒤 다음 예고까지 적어도 settle초 (쿨타임이 이보다 길면 그대로).
static func settled(s: EnemyAttackData, settle: float) -> EnemyAttackData:
	if s == null:
		return null
	var c := s.duplicate() as EnemyAttackData
	c.cooldown = maxf(settle, 0.0) if settle > 0.0 else s.cooldown
	return c
