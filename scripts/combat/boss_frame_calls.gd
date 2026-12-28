class_name BossFrameCalls
extends RefCounted
## 보스 틀 우두머리의 무리 부르기 (BossFrameData.calls → BossFrameCallsData, 12-11): 그로기 때 몰려오는 잡몹 + 철포 한 번,
## 체력 문턱(70%)에 중간 우두머리 + 근접 무리 + 철포 줄, 그동안 우두머리는 물러섰다가 다시 뛰어든다 (BossFallBack).
## 체력 문턱 대형(BossCalls)·주기 부르기·광폭 부르기와 따로, 같이 일어난다.

const ENTERED := &"frame_calls_entered"
## 그로기를 여는 동안만: 외침·무리를 늦출 초 (BossPilsalAnswer.break_now ← PilsalAnswerData.call_delay).
const DELAY := &"frame_calls_delay"
## 외친 수 (우두머리 메타, 시험·기록).
const SHOUTS := &"frame_calls_shouts"
## 먹 번짐 중인(아직 안 선) 근접 수 (생성기 메타, 상한에 같이 셈).
const PENDING := &"frame_rush_pending"
## 부른 철포 줄 (생성기 메타): 구성원이 다 사라질 때까지 센다 (흩어지는 중 겹침 막기).
const LINES := &"frame_gunner_lines"
## 먹 번짐이 끝날 때를 이만큼(초) 넘기면 안 선 것으로 본다 (판 끝·구역 넘김으로 예고가 사라져도 상한이 줄어든 채 남지 않게).
const PENDING_SLACK := 1.0
## 마지막 무리 물결이 선 판 시각 (생성기 메타, 시험·기록).
const WAVE_AT := &"frame_wave_at"


static func data_of(e: Enemy) -> BossFrameCallsData:
	var f := BossFrame.of(e)
	return f.calls if f else null


## 그로기가 열렸다 (BossBreak.open).
static func on_groggy(e: Enemy) -> void:
	var c := data_of(e)
	var sp := e.get_parent() as EnemySpawner if e else null
	if c == null or sp == null or not sp.active or FoeHunt.on():  # 적장 사냥: 기꺾 때 부를 졸병이 없다 (외침도 없음)
		return
	var wait := float(e.get_meta(DELAY, 0.0))
	if wait <= 0.0:
		_shout(e, c)
	wave(e, sp, c, func(b: Enemy) -> void:
		if wait > 0.0 and BossBreak.broken(b):  # 늦춘 부르기: 외침도 무리와 함께. 그새 일어섰으면 외침은 없이 무리만 (수는 그대로)
			_shout(b, c)
		rush(b, sp, c.groggy_melee, c.groggy_melee_count, c)
		if c.groggy_gunners and gunner_lines(sp, c.groggy_gunners) < c.groggy_gunner_lines_max:
			var line := _line(sp, c.groggy_gunners)
			if line:
				line.fired.connect(func(_m: Array) -> void: leave(sp, line, c.groggy_gunner_leave), CONNECT_ONE_SHOT)
				line.broken.connect(func() -> void: _ended(line, sp, c), CONNECT_ONE_SHOT), EnemyAttack.now_sec() + wait)


## 쏘기 전에 다 쓰러짐 (FormationBrain.broken): 쏜 뒤 물러남 연결을 풀고 생성기 대형 목록에서도 바로 뺀다 (상한에서 빠짐).
static func _ended(line: FormationBrain, sp: EnemySpawner, _c: BossFrameCallsData) -> void:
	for x in line.fired.get_connections():
		line.fired.disconnect(x["callable"])
	line.finish()
	if is_instance_valid(sp):
		sp.formations.erase(line)


## 한 번 쏜 철포 줄이 물러남: 대형을 끝내고 (상한에서 빠짐) 구성원은 secs초 뒤 군대 흩어짐 모양으로 사라진다 (Lifetime.dissolve).
static func leave(sp: EnemySpawner, line: FormationBrain, secs: float) -> void:
	for m: Enemy in line.alive():
		Lifetime.attach(sp, m, secs).dissolve = true
	line.late_life = secs  # 아직 먹 번짐 중인 구성원도 서자마자 같이 흩어짐
	line.finish()
	for x in line.broken.get_connections():
		line.broken.disconnect(x["callable"])
	sp.formations.erase(line)  # 생성기 대형 목록에서 바로 뺌 (구성원은 흩어질 때까지 대형 자리 — 혼자 겨누지 않음)


## 무리 한 물결을 공용 부르기 줄에 (BossCalls 대형·광폭 부르기와 같은 줄): 앞 묶음에서 wave_gap초가 지나야 서고, 선 뒤 wave_gap초 줄을 쉰다. from_sec = 이 시각 앞엔 안 선다.
static func wave(e: Enemy, sp: EnemySpawner, c: BossFrameCallsData, run: Callable, from_sec: float = -INF) -> void:
	var who: WeakRef = weakref(e)
	var q := CallQueue.of(sp)
	q.push(func() -> bool:
		var b := who.get_ref() as Enemy
		if b == null or b.health.is_dead() or not sp.active:
			return true
		if sp.finale_playing() or BossCalls.choosing(sp) or q.since() < c.wave_gap or EnemyAttack.now_sec() < from_sec:
			return false
		run.call(b)
		sp.set_meta(WAVE_AT, EnemyAttack.now_sec())
		q.rest_after(c.wave_gap)
		return true)


## 살아 있는 d 대형 수 (그로기 철포 줄 상한).
static func gunner_lines(sp: EnemySpawner, d: FormationData) -> int:
	var list: Array = sp.get_meta(LINES, []).filter(func(b: FormationBrain) -> bool: return not b.is_over() or not b.alive().is_empty())
	sp.set_meta(LINES, list)
	return list.filter(func(b: FormationBrain) -> bool: return b.data == d).size()


## 먹 번짐 중인(아직 안 선) 근접 수 (시각이 지난 것은 뺌).
static func pending(sp: EnemySpawner) -> int:
	var now := EnemyAttack.now_sec()
	var list: Array = sp.get_meta(PENDING, []).filter(func(t: float) -> bool: return t > now)
	sp.set_meta(PENDING, list)
	return list.size()


## 철포 줄 하나를 세우고 센다.
static func _line(sp: EnemySpawner, d: FormationData) -> FormationBrain:
	var b := FormationSpawn.spawn(sp, d)
	if b:
		var list: Array = sp.get_meta(LINES, [])
		list.append(b)
		sp.set_meta(LINES, list)
	return b


## 맞은 뒤 (EnemyDamage): 체력 문턱 등장 (한 번).
static func on_damaged(e: Enemy) -> void:
	var c := data_of(e)
	if c == null or c.entrance_hp <= 0.0 or e.has_meta(ENTERED) or e.health.percent() > c.entrance_hp:
		return
	var sp := e.get_parent() as EnemySpawner
	if sp == null or not sp.active:
		return
	e.set_meta(ENTERED, true)
	if not FoeHunt.on() or entrance_mid(sp, c):  # 적장 사냥 어려움·지옥은 호위가 먼저 와 있어 올 이가 없다: 부르는 말도 없다 (12-28)
		_shout(e, c)
	wave(e, sp, c, func(b: Enemy) -> void:
		var md := entrance_mid(sp, c)
		if md:
			BossFrenzyRoar.queue_mid(b, md, 1)  # 줄 끝 (물결 쉼 뒤에 선다)
		if FoeHunt.on():  # 적장 사냥: 중장만 온다 — 졸병 무리가 없으니 물러서지 않고 그대로 싸운다
			return
		rush(b, sp, c.entrance_melee, c.entrance_melee_count, c)
		if c.entrance_gunners:
			_line(sp, c.entrance_gunners)
		BossFallBack.start(b, c))


## 호위(BossFrameCallsData.escort)가 싸움 초반에 먼저 오나 (BossEscort.tick): 어려움부터.
static func escort_first(sp: EnemySpawner, c: BossFrameCallsData) -> bool:
	return sp != null and sp.difficulty_mode >= 1 and c.escort != null


## 등장 중간 우두머리 (entrance_elite면 그 전장 정예): 광폭 외침이 부르는 것(중간 우두머리 차례 0째)과 다른 것.
static func entrance_mid(sp: EnemySpawner, c: BossFrameCallsData) -> EnemyData:
	if escort_first(sp, c):  # 어려움·지옥: 문턱 중장 몫은 호위가 이미 앞당겨 왔다 — 광폭에야 오면 끝 십몇 초만 함께 싸운다 (12-25)
		return null
	if c.entrance_elite:
		var e := BossFrenzyRoar.stage_elite(sp)
		if e:
			return e
	return pick_mid(BossFrenzyRoar.mid_pool(sp), c.entrance_mid_slot)


## 순수 로직: 차례 slot의 중간 우두머리 (광폭 queue_mids는 0째부터 — slot ≥ 1이면 둘 이상일 때 다른 것).
static func pick_mid(pool: Array[EnemyData], slot: int) -> EnemyData:
	return pool[slot % pool.size()] if not pool.is_empty() else null


## 근접 잡몹 n (상한 안에서): 우두머리 뒤 부채꼴에서 먹 번짐 뒤 나와 영웅에게 몰려온다. 나온 수.
static func rush(e: Enemy, sp: EnemySpawner, d: EnemyData, n: int, c: BossFrameCallsData) -> int:
	if d == null or n <= 0:
		return 0
	n = mini(n, maxi(c.melee_cap - melee_alive(sp) - pending(sp), 0))  # 먹 번짐 중인 것도 셈
	var warn := sp.waves.data.warn_time if sp.waves else 0.6
	var list: Array = sp.get_meta(PENDING, [])
	var weak := harass(d, c.harass_damage_mult)
	var p := MetaRef.valid(sp.target) as Node2D
	var back := (e.global_position - p.global_position).normalized() if p else Vector2.UP
	if back == Vector2.ZERO:
		back = Vector2.UP
	var spread := deg_to_rad(c.rush_spread_deg)
	for i in n:
		var t := 0.5 if n == 1 else float(i) / (n - 1)
		var rows := maxi(c.rush_rows, 1)
		var at := e.global_position + back.rotated(lerpf(-spread * 0.5, spread * 0.5, t)) * lerpf(c.rush_dist.x, c.rush_dist.y, float(i % rows) / maxf(rows - 1, 1))
		var due := EnemyAttack.now_sec() + warn + i * c.rush_gap + PENDING_SLACK
		list.append(due)  # 설 때 제 것(due)을 빼고, 이 시각이 지나면 저절로 빠짐
		sp.warn_spawn(mix_at(c, i, weak), sp.bounded(at), false, i * c.rush_gap, func(_x: Enemy) -> void:
			(sp.get_meta(PENDING, []) as Array).erase(due))  # 앞에서부터가 아니라 그 예고 것 (이미 시각이 지나 빠졌으면 그대로)
	sp.set_meta(PENDING, list)
	return n


## 순수 로직: 근접 무리 i째 (0부터) — melee_mix_every째마다 섞는 적 (같은 괴롭히는 피해), 아니면 d.
static func mix_at(c: BossFrameCallsData, i: int, d: EnemyData) -> EnemyData:
	if c.melee_mix == null or c.melee_mix_every <= 0 or (i + 1) % c.melee_mix_every != 0:
		return d
	return harass(c.melee_mix, c.harass_damage_mult)


## 광폭·단계 넘김 중간 우두머리 차례의 시작 (어려움부터: 먼저 온 호위가 살아 있으면 다른 중장, 쓰러졌으면 다시 호위) (틀 무리 부르기 frenzy_mid_slot, 없으면 0).
static func mid_offset(e: Enemy) -> int:
	var c := data_of(e)
	var sp := e.get_parent() as EnemySpawner if e else null
	if c and escort_first(sp, c):
		var pool := BossFrenzyRoar.mid_pool(sp)
		var gone := BossEscort.find(sp, c.escort) == null and pool.any(func(m: EnemyData) -> bool: return m.id == c.escort.id)  # 쓰러졌으면 다시 호위가
		for i in pool.size():
			if (pool[(c.frenzy_mid_slot + i) % pool.size()].id == c.escort.id) == gone:
				return c.frenzy_mid_slot + i
	return c.frenzy_mid_slot if c else 0


## 광폭 중장 가운데 이미 앞당겨 온 몫 (문턱에 아무도 안 부르는 대장: 호위가 광폭 중장을 앞당긴 것).
static func mid_paid(e: Enemy) -> int:
	var c := data_of(e)
	return int(c != null and c.entrance_hp <= 0.0 and e.has_meta(BossEscort.CAME))


## 살아 있는 적 (우두머리 포함, 대형 구성원 빼고).
static func melee_alive(sp: EnemySpawner) -> int:
	var n := 0
	for x in sp.get_children():
		var en := x as Enemy
		if en and not en.is_queued_for_deletion() and not en.has_meta(EnemyDeathPose.META) and en.formation == null:
			n += 1
	return n


## 괴롭히는 사본: 피해만 줄임 (같은 사본을 다시 씀).
static func harass(d: EnemyData, k: float) -> EnemyData:
	if is_equal_approx(k, 1.0):
		return d
	if d.has_meta(&"harass") and d.get_meta(&"harass_k") == k:
		return d.get_meta(&"harass")
	var c := d.duplicate() as EnemyData
	c.contact_damage = roundi(d.contact_damage * k)
	if d.attack:
		c.attack = d.attack.duplicate() as EnemyAttackData
		c.attack.damage = maxi(roundi(d.attack.damage * k), 1)
	d.set_meta(&"harass", c)
	d.set_meta(&"harass_k", k)
	return c


static func _shout(e: Enemy, c: BossFrameCallsData) -> void:
	e.set_meta(SHOUTS, int(e.get_meta(SHOUTS, 0)) + 1)
	if e.data and e.data.voice:
		e.data.voice.say(e, &"call")
	var fb := Feedback.instance
	if fb == null or GameTime.clock.is_valid():
		return
	if not BigMoment.fire(&"call"):
		fb.play(&"gugak_kill", 0.0)
	if fb.fx and c.shout_label != "":
		fb.fx.add_label(e.global_position + Vector2(0, -e.body_radius * e.size_mult * 2.4), c.shout_label, Ink.PAPER)
