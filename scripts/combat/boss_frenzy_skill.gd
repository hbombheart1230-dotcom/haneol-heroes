class_name BossFrenzySkill
extends RefCounted
## 광폭 새 기술 진행 (BossFrenzySkillData, 사용자 12-23 '추천'): 광폭이 켜진 대장에 하나, BossStaging이 매 틱 tick.
##   첫 번째: 포효가 끝나는 순간 곧장, 혼자 (alone — 정예·중장 부르기·졸병 새 공격이 기다림), 이름과 함께.
##   그 뒤: every초마다 한 번 (swap_out이 있으면 광폭 목록에 들어 있어 고르기가 낸다).
## 끼운 동안은 큰 박자와 같은 잠금(BossBigBeat.LOCK)을 걸어 버릇 읽기·털기·밀고 당기기가 덮지 못한다.
## 필살(기 모으기·답 창·쓰러짐 창)이 돌거나 걸려 있으면 시작하지 않는다. 필살이 먼저 잠그면 물러났다 다시 본다.

const META := &"frenzy_skill_run"
## 이 기술의 타 표시 (사슬 차례, 0부터): 예고를 줄이거나 꺾지 않는다 (BossFrameRead·BossHell), 제 붓 획 (BossFrenzySkillFx).
const MARK := &"frenzy_skill_move"
## 지난 기록 (시험·시뮬): 끝까지 친 횟수.
## 바꿔 넣은 디버프 (trade_in): 예고는 그대로 지키지만 간판 기술의 차례·셈에는 안 든다.
const TRADE := &"frenzy_skill_trade"
const COUNT := &"frenzy_skill_count"

## 대장 디버프(BossDebuff, 다른 가지)가 도는 동안 우두머리에 붙는 표 — 이름만 본다.
const DEBUFF := &"boss_debuff"

enum State { WAIT, ARMED, RUN }

var boss: Enemy
var data: BossFrenzySkillData
var state: State = State.WAIT
## 아직 포효 뒤 첫 번째를 못 끝냈나.
var first := true
var left := 0.0
var _head: EnemyAttackData
var _first_head: EnemyAttackData
var _now: EnemyAttackData  # 지금 끼운 머리
var _serial := 0
var _strikes := 0
var _pulled := -1  # 바람을 당긴 예고 (windup_serial)
var _gave := -1.0  # 필살 뒤 평소 공격에 자리를 비켜 준 때 (_waited 값, 음수 = 아직)
var _waited := 0.0  # 포효가 끝난 뒤 (첫 번째) / 끼운 뒤 (그 다음)


static func data_of(e: Enemy) -> BossFrenzySkillData:
	var feel := e.data.boss_feel if e and is_instance_valid(e) and e.data else null
	return feel.frenzy_skill if feel and feel.frenzy_skill and feel.frenzy_skill.attack else null


static func of(e: Enemy) -> BossFrenzySkill:
	if e == null or not is_instance_valid(e) or not e.has_meta(META):
		return null
	return e.get_meta(META) as BossFrenzySkill


## 포효가 끝난 뒤 첫 번째가 끝날 때까지 (다른 적은 새로 치지도 나오지도 않는다). 사슬이 화면 밖 등으로 멎어도 alone_max초까지만.
static func alone(e: Enemy) -> bool:
	var r := of(e)
	return r != null and r.first and r._waited < r.data.alone_max and not BossFrenzyRoar.roaring(e) and e.health != null and not e.health.is_dead()


## 다른 적이 새로 겨누지 않는 동안: 포효가 끝나기 quiet_lead초 전부터 (그 전에 날린 화살이 첫 기술과 겹치지 않게) 첫 번째가 끝날 때까지.
static func quiet(e: Enemy) -> bool:
	if alone(e):
		return true
	if not BossFrenzyRoar.roaring(e) or not holds_first(e):
		return false
	var roar: Variant = e.get_meta(BossFrenzyRoar.ROAR, null)
	return roar is Dictionary and float((roar as Dictionary).get("left", INF)) <= data_of(e).quiet_lead


## 광폭 첫 자리는 이 기술 몫인가 (BossFrenzyShove가 뒤로 미룬다).
static func holds_first(e: Enemy) -> bool:
	var r := of(e)
	return data_of(e) != null and BossFrenzy.on(e) and (r == null or r.first)


## 지금 이 기술을 쓰는 중인가 (예고 시작부터 마지막 타 회복까지 — 다른 적장의 새 공격을 막는다, 두 큰 수가 겹치지 않게).
static func running(e: Enemy) -> bool:
	var r := of(e)
	return r != null and r.state == State.RUN


static func is_move(d: EnemyAttackData) -> bool:
	return d != null and d.has_meta(MARK)


## 이름 글이 떠 있을 초 (BossMoveName): 이 기술의 머리면 자료 값, 아니면 secs 그대로.
static func name_secs(e: Enemy, d: EnemyAttackData, secs: float) -> float:
	var s := data_of(e)
	return s.name_time if s and is_move(d) else secs


## 매 물리 틱 (BossStaging, 광폭 밀고 당기기보다 먼저).
static func tick(e: Enemy, delta: float) -> void:
	var d := data_of(e)
	if d == null or e.attack == null or not BossFrenzy.on(e) or e.has_meta(BossFrenzy.PENDING) or e.health == null or e.health.is_dead():
		return
	var r := of(e)
	if r == null:
		r = BossFrenzySkill.new()
		r.boss = e
		r.data = d
		r._head = built(d, e)
		r._first_head = r._head.duplicate() as EnemyAttackData
		r._first_head.windup += d.first_extra
		r._first_head.trigger_range = maxf(r._head.trigger_range, d.first_range)
		e.set_meta(META, r)
	r._tick(delta)


func _tick(delta: float) -> void:
	var a := boss.attack
	if not BossFrenzyRoar.roaring(boss):
		_waited += delta
	match state:
		State.WAIT:
			if first and _waited > data.first_wait:
				_skip_first()
			elif first:
				if _may_arm(a):
					_arm(a)
			elif data.swap_out == "":
				left -= delta
				if left <= 0.0 and _may_arm(a):
					_arm(a)
			elif is_move(a.data) and not a.data.has_meta(TRADE) and a.state != EnemyAttack.State.READY:  # 목록에서 고른 것
				_begin(a)
		State.ARMED:
			if not _locked(a):  # 필살이 자리를 가져갔다
				state = State.WAIT
			elif a.windup_serial != _serial:
				_begin(a)
				return
			elif a.data != _now:  # 단계 넘김이 목록을 갈아 끼웠다: 다음 틱에 다시
				_unlock(a)
				state = State.WAIT
			elif _waited > (data.first_wait if first else data.give_up):
				_drop(a)
			elif first:
				a.hurry(0.0)
		State.RUN:
			if data.gale and a.data.kind == EnemyAttackData.Kind.CHARGE and _pulled != a.windup_serial and a.strike_left() <= data.gale_lead:
				_pulled = a.windup_serial
				GaleThrust.draw_in(boss, data)
			if a.state == EnemyAttack.State.READY and not a.is_chaining():
				_done(a)


## 끼워도 되는 틈인가. 첫 번째는 포효 동안 미리 끼워 두어 풀리는 순간 나간다.
func _may_arm(a: EnemyAttack) -> bool:
	if a.state != EnemyAttack.State.READY or a.is_chaining() or a.has_meta(BossBigBeat.LOCK) or boss.has_meta(BossPhases.PENDING):
		return false
	var b := BossBigBeat.of(boss)
	# 필살 > 새 기술: 필살이 돌거나, 걸린 필살을 지금 열 수 있으면 (BossPilsalClock.ready — 외침 뒤 6초 미룸·필살 사이 15초 동안은 아직 아님) 비킨다.
	# 와키: 군기가 없어 막힌 필살은 군기 꽂기로 이어지니 (BossFlag.plant_for_pilsal) 그 꽂기를 덮지 않는다.
	if b and (b.state != BossBigBeat.State.WAIT or (b.clock and b.clock.ready() and not BossFlag.pilsal_blocked(boss)) or BossFlag.planting_for_pilsal(boss)):
		return false
	if not first and FoeHuntControl.was_control(a) and FoeHuntControl.is_control(_head):  # 적장 사냥: 제어가 잇따르지 않게
		return false
	if BossFrenzyRoar.roaring(boss):
		return first
	if BossFarWind.blowing(boss) or boss.has_meta(DEBUFF) or EnemyAttack.now_sec() < float(boss.get_meta(BossFairGate.GRACE, -INF)):  # 디버프·끌기·묶기가 영웅을 붙든 동안
		return false
	return not BossBreak.broken(boss) and not boss.is_stunned() and not boss.has_meta(Brace.BEFORE) and (first or not mate_telling(boss))


## 정예·중장이 지금 겨누는 중인가 (두 큰 수가 겹치지 않게, 시계로 나오는 것만 기다린다).
static func mate_telling(e: Enemy) -> bool:
	for c in e.get_parent().get_children() if e.get_parent() else []:
		var o := c as Enemy
		if o and o != e and o.data and (o.data.boss_feel or o.data.is_elite) and o.attack and o.attack.state == EnemyAttack.State.WINDUP:
			return true
	return false


func _arm(a: EnemyAttack) -> void:
	var next := _first_head if first else _head
	if _yields(a, next):
		return
	if not first and not AttackSwap.to(a, next):  # 바로 전과 같은 종류: 다음 공격 뒤에 다시 (첫 번째만은 꼭 나온다)
		return
	AttackSwap.relock(a, next)
	if first:
		a.hurry(0.0)
		BossChaseDash.interrupt(boss)
		BossFrameStep.stop(boss)
	else:
		_waited = 0.0
	_now = next
	_serial = a.windup_serial
	state = State.ARMED


## 바로 앞에 친 것이 필살의 마지막 타이고 첫 번째가 그것과 같은 종류인가 (와키 돌진 → '바람 타고 세 번', 묵포공·4군·신라·대마도 내려치기):
## 첫 번째는 같은 종류 연속 금지를 건너뛰므로, 다른 종류의 평소 공격 하나를 먼저 곧장 치고 그 뒤에 낸다 (12-26). 고를 것이 없으면 그대로 낸다.
func _yields(a: EnemyAttack, next: EnemyAttackData) -> bool:
	var b := BossBigBeat.of(boss)
	if not first or b == null or a.last_struck == null or not b.in_chain(a.last_struck) or not AttackSwap.blocked(a, next):
		return false
	if not a.patterns.any(func(p: EnemyAttackData) -> bool: return not AttackSwap.blocked(a, p)):
		return false
	if _gave < 0.0:
		_gave = _waited
	if _waited - _gave >= data.yield_max:  # 고른 것이 영웅에게 안 닿는다: 더 미루지 않고 긴 거리의 첫 번째를 낸다
		return false
	if AttackSwap.blocked(a, a.data):
		AttackSwap.restore(a, a.data)
	a.hurry(0.0)
	return true


func _begin(a: EnemyAttack) -> void:
	state = State.RUN
	_strikes = a.strikes


## 사슬이 끝났다. 한 타도 못 치고 끊겼으면 (기절 등) 첫 번째는 다시 건다.
func _done(a: EnemyAttack) -> void:
	_unlock(a)
	if data.swap_out != "" and a.last_struck and is_move(a.last_struck):
		_vary(a)
	if a.data == _now or is_move(a.data):  # 끊긴 채 끝났으면 이 기술이 평소 공격으로 남지 않게 · 바꿔 넣은 것이 잇달아 뽑히지 않게
		AttackSwap.restore(a, a.pick_next(INF))
	state = State.WAIT
	if first and a.strikes == _strikes:
		return
	boss.set_meta(COUNT, int(boss.get_meta(COUNT, 0)) + 1)
	first = false
	left = data.every


## 바꿔 넣은 기술 뒤에는 그 머리의 꼴을 '바로 전 종류'로 (끝 타 꼴로 두면 같은 꼴인 칼 베기가 막혀 십자 베기만 되풀이됐다, 12-23).
func _vary(a: EnemyAttack) -> void:
	a.last_kind = BossPatternPicker.shape_of(_head)
	if a.basic:
		a.basic._kind = a.last_kind


func _drop(a: EnemyAttack) -> void:
	_unlock(a)
	if a.data == _now:
		AttackSwap.restore(a, a.pick_next(INF))
	state = State.WAIT
	if first:
		_skip_first()
	else:
		left = data.retry


func _skip_first() -> void:
	first = false
	left = data.retry


func _locked(a: EnemyAttack) -> bool:
	return a.has_meta(BossBigBeat.LOCK) and a.get_meta(BossBigBeat.LOCK) == _now


func _unlock(a: EnemyAttack) -> void:
	if _locked(a):
		a.remove_meta(BossBigBeat.LOCK)


## 이 대장·난이도의 기술 사본: 타마다 표시, 피해는 그 대장 공격이 받은 단계·띠 배율 그대로.
static func built(d: BossFrenzySkillData, e: Enemy) -> EnemyAttackData:
	return _copy(BossDebuff.fit_chain(d.attack_for(e.difficulty_mode), e.difficulty_mode), scale_of(e.data), 0)


## 이 우두머리 데이터에 입혀진 피해 배율 (단계 곱 × 띠, 띠) — 목록의 첫 공격에서 읽는다.
static func scale_of(e: EnemyData) -> Vector2:
	var p: EnemyAttackData = e.patterns[0] if e and not e.patterns.is_empty() else null
	if p == null:
		return Vector2.ONE
	return Vector2(float(p.damage) / maxf(float(p.get_meta(&"damage_base", p.damage)), 1.0), float(p.get_meta(StatBands.BAND, 1.0)))


static func _copy(src: EnemyAttackData, k: Vector2, i: int) -> EnemyAttackData:
	if src == null:
		return null
	var c := src.duplicate() as EnemyAttackData
	c.set_meta(MARK, i)
	c.set_meta(&"damage_base", src.damage)
	c.set_meta(StatBands.BAND, k.y)
	c.damage = roundi(src.damage * k.x)
	c.follow_up = _copy(src.follow_up, k, i + 1)
	return c


## 광폭 목록 (BossFrenzy.tuned_for 끝): swap_out 이름의 기술을 빼고 그 자리에 넣은 사본. 바꿀 것이 없으면 그대로.
## 하나짜리 목록은 목록 밖에서 끼우는 수(버릇 읽기 등, BossFrenzySwap.live)라 바꾸지 않는다.
static func swapped(list: Array, data: EnemyData, mode: int) -> Array:
	var d := data.boss_feel.frenzy_skill if data and data.boss_feel else null
	if d == null or list.size() < 2:
		return list
	if d.swap_out != "" and d.attack:
		list = _put(list, d.swap_out, _copy(BossDebuff.fit_chain(d.attack_for(mode), mode), scale_of(data), 0))
	if d.trade_out != "" and d.trade_in:
		var t := _copy(BossDebuff.fit_chain(d.trade_in, mode), scale_of(data), 0)
		var link := t
		while link:  # 지옥의 겹치는 수까지 (간판 기술로 세지 않게)
			link.set_meta(TRADE, true)
			link = link.follow_up
		list = _put(list, d.trade_out, t)
	return list


## 이 이름의 기술들을 빼고 첫 자리에 put을 넣은 사본. 없으면 그대로.
static func _put(list: Array, move: String, put: EnemyAttackData) -> Array:
	var out: Array = []
	var hit := false
	for p: EnemyAttackData in list:
		if p == null or p.move_name != move:
			out.append(p)
		elif not hit:
			hit = true
			out.append(put)
	return out if hit else list
