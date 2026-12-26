class_name BossFrenzyRoar
extends RefCounted
## 광폭 채우기 (BossFrenzyData.heal_* · elite_*, 사용자 시험판 10 "광폭하고 피통 채워, 중간 보스도 소환하고"):
## 광폭 공격 목록을 갈아 끼우는 순간(BossFrenzy._swap) 외침 heal_time초 — 무적(막대 금빛 맥박)·기절 안 걸림, 체력을
## 최대의 heal_frac만큼 고르게 다시 채우고 큰 금빛 '광폭' 글. 외침이 끝나면 그 전장의 중간 우두머리를 공용 부르기 줄로
## (난이도마다 수, 둘째부터는 체력 elite_next_hp 아래). BossStaging이 매 프레임 tick — 광폭(boss_feel.frenzy)은 boss_feel이 있는
## 우두머리에만 있고 그런 우두머리는 늘 BossStaging이 붙는다 (spawn_boss·spawn_elite). 없으면 외침 표시가 안 풀리니 붙여야 한다.

const ROAR := &"frenzy_roar"
## 이미 부른 정예 수 / 이 우두머리가 부를 정예 수.
const CALLED := &"frenzy_elites_called"
const WANT := &"frenzy_elites_want"
## 광폭이 부른 정예 표시: 죽어도 중간 우두머리 처치 연출(다른 적 쓰러뜨리기·물결 끝)을 하지 않는다 (BossStaging._on_mid_killed).
const SUMMONED := &"frenzy_summoned_elite"
## 채우기 시작 {from: 그때 체력 비율, age: 지난 판 시간(초, tick이 늘린다 — 멈춤·느린 시간에 줄지 않게)} — 체력 막대가 채워지는 몫을 refill_show_time초 밝게 보인다.
const REFILL := &"frenzy_refill"
## 체력 문턱 중간 우두머리 더 (mid_next_by_level)를 이미 불렀는지.
const MID_NEXT := &"frenzy_mid_next"


static func roaring(e: Enemy) -> bool:
	return is_instance_valid(e) and e.has_meta(ROAR)


## 광폭 시작 (BossFrenzy._swap, READY에서): 외침·채우기 시작.
## 보스 틀(BossFrame)이면 frenzy_invuln초 무적 외침 (채우기 없음, 그동안만 FrenzySummons), 끝나면 BossFrame.on_frenzy_return + 정예·중간 우두머리
## (다른 장수처럼 elite_by_level·mid_by_level·elite_next_hp·mid_next, 12-11 되돌림).
static func start(e: Enemy, d: BossFrenzyData, level: int) -> void:
	var f := BossFrame.of(e)
	var want := 0
	if not d.elite_by_level.is_empty():
		want = d.elite_by_level[clampi(level, 0, d.elite_by_level.size() - 1)]
	e.set_meta(WANT, want)
	e.set_meta(CALLED, 0)
	var roll := FrenzyRoll.applies(e)  # 우두머리 뽑기 광폭 (12-20): 외침 동안 refill_to까지 고르게 채움, 틀 없으면 외침 unframed_roar초
	var heal_time := f.frenzy_invuln if f else (FrenzyRoll.data().unframed_roar if roll else d.heal_time)
	if not roll and f == null and (d.heal_frac <= 0.0 or d.heal_time <= 0.0):
		_call_elite(e, d)  # 채우기 없이 바로 첫 정예
		_call_mids(e, d)
		return
	if roll:
		e.set_meta(ROAR, {"left": heal_time, "per_s": FrenzyRoll.per_s(e.health.current, e.health.max, FrenzyRoll.data().refill_to, heal_time), "acc": 0.0})
		e.set_meta(REFILL, {"from": e.health.percent(), "age": 0.0})
	elif f:
		e.set_meta(ROAR, {"left": heal_time, "per_s": 0.0, "acc": 0.0})  # 보스 틀: 채우기 없음
	else:
		e.set_meta(ROAR, {"left": heal_time, "per_s": d.heal_frac * e.health.max / heal_time, "acc": 0.0})
		e.set_meta(REFILL, {"from": e.health.percent(), "age": 0.0})  # 체력 막대가 채워지는 몫을 밝게 (BossBarDrawer) — 나이는 판 시간 (tick)
	e.phase_invuln = maxf(e.phase_invuln, heal_time)
	e._stun_left = 0.0  # 외침은 기절을 털어 낸다
	if e.attack:
		e.attack.hold(heal_time + (f.frenzy_hold_extra if f and f.frenzy_hold_extra >= 0.0 else d.enter_hold))
	var feel := e.data.boss_feel if e.data else null
	if feel and feel.phase_anim != &"":
		EnemySprite.show_pose(e, feel.phase_anim, heal_time)
	var fb := Feedback.instance
	if fb:
		if d.roar_sfx.is_empty():
			fb.play(&"gugak_kill", 0.0)  # 북·징 (파일이 있을 때만)
		for k in d.roar_sfx:  # 큰 포효: 있는 소리를 낮게 겹친다 (사용자 시험판 11 "소리로도 알려 줘")
			var low := 1.0 if fb.bank and fb.bank.keeps_pitch(k) else d.roar_pitch  # 소리 묶음 '새로': 징·꽹과리는 제 음높이 (늘이면 탁함)
			fb.play(k, 0.0, low, low * 0.8)
		fb.duck_music(d.music_duck_db, d.music_duck_in, d.music_duck_hold, d.music_duck_out)
		BigMoment.fire(&"frenzy")  # 큰 순간 시험판: 얼리는 순간 진동 (예전 없음)
		fb.add_trauma(fb.feel.poise_trauma)
		if fb.fx and d.label != "" and d.roar_banner_time <= 0.0:  # 화면 띠(roar_banner_time)가 있으면 BossBarDrawer가 쓴다
			fb.fx.add_label(e.global_position + Vector2(0, -e.body_radius * e.size_mult * 2.6), d.label, Ink.GOLD, d.roar_label_size, 2.0)
	var aura := e.get_node_or_null(^"BossFrenzyAura") as BossFrenzyAura
	if aura:
		aura.flare(heal_time)


## 매 프레임: 외침 중이면 채우고, 끝나면 첫 정예. 그 뒤 둘째부터는 체력 문턱 아래에서.
static func tick(e: Enemy, delta: float) -> void:
	if not is_instance_valid(e) or e.health == null:
		return
	var d := BossFrenzy.data_of(e)
	if d == null:
		return
	if e.health.is_dead():
		if e.has_meta(ROAR):
			e.remove_meta(ROAR)
		return
	if e.has_meta(REFILL):
		var rf: Dictionary = e.get_meta(REFILL)
		rf["age"] = float(rf["age"]) + delta
	if e.has_meta(ROAR):
		FrenzyRing.ensure(e)  # 외침 먹 고리: 그림·닿으면 피해 (사용자 12-17)
		var r: Dictionary = e.get_meta(ROAR)
		var step := minf(delta, float(r["left"]))
		r["acc"] = float(r["acc"]) + float(r["per_s"]) * step
		var whole := int(r["acc"])
		if whole > 0:
			r["acc"] = float(r["acc"]) - whole
			e.health.heal(whole, 0, 1.0, HealthActionType.Enum.MEDICINE)  # NONE·KINETIC에는 받는 피해 배율(무적이면 ×0, EnemyDamage.update_mult)이 걸려 채우기가 0이 된다
		r["left"] = float(r["left"]) - delta
		if float(r["left"]) <= 0.0:
			e.remove_meta(ROAR)
			var f := BossFrame.of(e)
			if f:
				BossFrame.on_frenzy_return(e, f)  # 보스 틀: 빨라지고 밀고 당기기
			_call_elite(e, d)
			_call_mids(e, d)
		return
	var called: int = e.get_meta(CALLED, -1)
	if called >= 1 and called < int(e.get_meta(WANT, 0)) and e.health.percent() <= d.elite_next_hp:
		_call_elite(e, d)
	if called >= 0 and not d.mid_next_by_level.is_empty() and not e.has_meta(MID_NEXT) and e.health.percent() <= d.mid_next_hp:
		e.set_meta(MID_NEXT, true)  # 외침 뒤 체력 문턱에서 중간 우두머리 더 (한 번)
		var sp := e.get_parent() as EnemySpawner
		if sp:
			queue_mids(e, d.mid_next_by_level[clampi(sp.difficulty_mode, 0, d.mid_next_by_level.size() - 1)])


## 정예 하나를 공용 부르기 줄에 (BossCalls·광폭 부르기와 같은 줄, 차례에 다시 본다).
static func _call_elite(e: Enemy, d: BossFrenzyData) -> void:
	var called: int = e.get_meta(CALLED, 0)
	if called >= int(e.get_meta(WANT, 0)):
		return
	e.set_meta(CALLED, called + 1)
	var sp := e.get_parent() as EnemySpawner
	if sp == null or sp.elite_data == null:
		return
	var gen := sp.zone_gen
	var who: WeakRef = weakref(e)
	CallQueue.of(sp).push(func() -> bool: return _turn(who.get_ref() as Enemy, sp, gen, null, 0))


## 줄 차례: 부른 우두머리·판·구역이 그대로면 정예를 우두머리 곁(영웅 반대쪽)에 세운다. 무적·처치 연출·강화 고르기 중이면 미룸.
static func _turn(boss: Enemy, sp: EnemySpawner, gen: int, who: EnemyData, slot: int) -> bool:
	if not is_instance_valid(sp) or not sp.is_inside_tree():
		return true
	if boss == null or not is_instance_valid(boss) or boss.health.is_dead() or not sp.active \
			or BossCalls._player_down(sp) or sp.zone_gen != gen:
		return true
	if boss.phase_invuln > 0.0 or sp.finale_playing() or BossCalls._choosing(sp):
		return false
	var hero := sp.target.global_position if sp.target else boss.global_position + Vector2.DOWN
	var back := (boss.global_position - hero).normalized()
	if back == Vector2.ZERO:
		back = Vector2.UP
	back = back.rotated(0.7 * (1 if slot % 2 == 1 else -1) * ceili(slot / 2.0))  # 둘째부터 옆으로 비껴 (겹치지 않게)
	var at := sp.safe_point(boss.global_position + back * 180.0, boss.global_position, 120.0, 300.0)
	var m := sp.spawn_elite(at, (sp.elite_scaler.call(who) if sp.elite_scaler.is_valid() else who) if who else null)  # 중간 우두머리는 물결처럼 영웅·단계 배율
	if m:
		m.set_meta(SUMMONED, true)
	return true


## 외침 끝: 그 전장의 다른 중간 우두머리를 mid_by_level[난이도]만큼 공용 줄에 (정예 곁에 비껴 선다).
static func _call_mids(e: Enemy, d: BossFrenzyData) -> void:
	var sp := e.get_parent() as EnemySpawner
	if sp == null or d.mid_by_level.is_empty():
		return
	queue_mids(e, d.mid_by_level[clampi(sp.difficulty_mode, 0, d.mid_by_level.size() - 1)] - BossFrameCalls.mid_paid(e))


## 그 전장의 중간 우두머리 n을 공용 부르기 줄에 (광폭 외침·체력 문턱·단계 넘김이 함께 쓴다).
static func queue_mids(e: Enemy, n: int) -> void:
	var sp := e.get_parent() as EnemySpawner if e else null
	if sp == null or n <= 0:
		return
	var pool := mid_pool(sp)
	if pool.is_empty():
		return
	var off := BossFrameCalls.mid_offset(e)  # 틀 우두머리: 체력 문턱 등장과 다른 차례부터 (데이터)
	for i in n:
		queue_mid(e, pool[(i + off) % pool.size()], i + 1)


## 중간 우두머리 md 하나를 공용 부르기 줄에 (slot: 우두머리 뒤에서 비껴 설 차례). BossFrameCalls 체력 문턱 등장도 쓴다.
static func queue_mid(e: Enemy, md: EnemyData, slot: int) -> void:
	var sp := e.get_parent() as EnemySpawner if e else null
	if sp == null or md == null:
		return
	var gen := sp.zone_gen
	var who: WeakRef = weakref(e)
	CallQueue.of(sp).push(func() -> bool: return _turn(who.get_ref() as Enemy, sp, gen, md, slot))


## 그 전장 물결의 중간 우두머리 무리(elite_group) 가운데 정예(생성기 elite_data)가 아닌 것, 나온 차례대로.
static func mid_pool(sp: EnemySpawner) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	var ws := FrenzySummons.pool_of(sp)
	if ws == null:
		return out
	var skip := sp.elite_data.id if sp.elite_data else &""
	for w: WaveData in ws.waves:
		for m: EnemyData in w.elite_group:
			if m and m.boss_feel and m.id != skip and not out.any(func(o: EnemyData) -> bool: return o.id == m.id):
				out.append(m)
	return out


## 그 전장 정예의 물결 자료 (배율 전 — _turn이 elite_scaler로 입힌다). 물결 무리에 없으면 null.
static func stage_elite(sp: EnemySpawner) -> EnemyData:
	var ws := FrenzySummons.pool_of(sp)
	if ws == null or sp.elite_data == null:
		return null
	for w: WaveData in ws.waves:
		for m: EnemyData in w.elite_group:
			if m and m.id == sp.elite_data.id:
				return m
	return null
