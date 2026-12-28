extends PilsalWindowRig
## 광폭 새 기술 (BossFrenzySkill, 사용자 12-23 '추천'): 포효가 끝나면 첫 공격은 꼭 이것 — 곧장, 혼자, 이름과 함께. 그 뒤 몇 초마다.
## 필살 동안에는 시작하지 않고, 적힌 예고가 그대로 나온다. 시마즈만 어깨 밀어 돌진 자리에 바꿔 넣는다.

const SHIMAZU := "res://data/enemies/noryang_shimazu.tres"
const WAKI := "res://data/enemies/waegun_commander.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"


func before_test() -> void:
	super()
	FrenzyRoll.override = FrenzyRoll.legacy()  # 문턱 50%·채우기 없음 (시점 뽑기는 test_frenzy_roll)


func after_test() -> void:
	super()
	BossSim.reset_globals()


func _with_skill() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f) as EnemyData if f.ends_with(".tres") else null
		if d and d.is_boss and d.boss_feel and d.boss_feel.frenzy_skill:
			out.append(d)
	return out


## 광폭을 켜고 포효가 끝나는 틱까지. 필살은 치워 둔다 (걸린 필살은 따로 본다).
func _roar_out(b: Enemy) -> void:
	BossBigBeat.of(b).clock.pending = false
	_hurt_to(b, 0.5)
	for i in 700:
		_step(b)
		BossBigBeat.of(b).clock.pending = false
		if BossFrenzy.on(b) and b.has_meta(BossFrame.RETURNED):
			return


func _until(b: Enemy, secs: float, done: Callable) -> float:
	for i in ceili(secs / DT):
		if done.call():
			return i * DT
		_step(b)
		BossBigBeat.of(b).clock.pending = false
	return INF


func test_first_attack_after_the_roar_is_the_skill_with_its_name() -> void:
	var list := _with_skill()
	assert_int(list.size()).is_greater_equal(4)
	for d in list:
		for mode in 3:
			var b := _open(d, false, false)
			b.difficulty_mode = mode
			_roar_out(b)
			var at := _until(b, 2.0, func() -> bool: return b.attack.state == EnemyAttack.State.WINDUP)
			var a := b.attack
			var why := "%s 난이도%d" % [d.id, mode]
			print("[frenzy-skill] %s: 포효 뒤 %.2f초 '%s' 예고 %.2f" % [why, at, a.data.move_name, a._windup_total])
			assert_float(at).override_failure_message(why).is_less(0.3)
			assert_bool(BossFrenzySkill.is_move(a.data)).override_failure_message(why).is_true()
			assert_int(int(a.data.get_meta(BossFrenzySkill.MARK))).is_equal(0)
			var s := d.boss_feel.frenzy_skill
			assert_float(a._windup_total).override_failure_message(why).is_equal_approx(s.attack_for(mode).windup + s.first_extra, 0.02)
			assert_str(a.data.move_name).is_not_empty()
			assert_int(int(a.data.move_rank)).override_failure_message(why).is_equal(int(EnemyAttackData.MoveRank.SIGNATURE))
			assert_bool(BossFrenzySkill.alone(b)).is_true()
			var end := _until(b, 12.0, func() -> bool: return not BossFrenzySkill.of(b).first)
			assert_float(end).override_failure_message(why).is_less(12.0)
			assert_int(int(b.get_meta(BossFrenzySkill.COUNT, 0))).is_equal(1)
			assert_bool(BossFrenzySkill.alone(b)).is_false()
			assert_bool(a.has_meta(BossBigBeat.LOCK)).override_failure_message(why).is_false()
			_drop()


## 와키는 게임에서 결 셋 가운데 하나로 나오고, 그 필살은 셋 다 돌진으로 끝난다 (바탕 자료의 필살은 충격파).
func _waki_modes() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for m: String in ["normal", "fast", "vfast"]:
		out.append(BossModePick.with_mode(load(WAKI), load("res://data/enemies/waki/mode_%s.tres" % m)))
	return out


## 필살의 마지막 타를 막 친 것으로.
func _just_finished(b: Enemy) -> EnemyAttackData:
	var x := BossBigBeat.of(b).data.attack
	while x.follow_up:
		x = x.follow_up
	b.attack.last_struck = x
	b.attack.last_kind = BossPatternPicker.shape_of(x)
	return x


## 필살의 마지막 타 바로 뒤에 광폭이 켜져도 같은 종류가 이어지지 않는다: 다른 공격 하나를 곧장 치고, 간판 기술은 그 뒤에 나온다.
func test_first_attack_after_the_finisher_is_another_kind() -> void:
	await get_tree().physics_frame  # 물리 걸음 안에서 굴린다: 밖에서는 move_and_slide가 기계의 실제 프레임 시간을 써서, 빠른 기계일수록 대장이 느리게 걸어 기다림이 달라졌다 (34)
	var gave_way := 0
	for d in _with_skill() + _waki_modes():
		for mode in 3:
			var b := _open(d, false, false)
			b.difficulty_mode = mode
			var a := b.attack
			var last := _just_finished(b)
			_roar_out(b)
			var why := "%s 난이도%d" % [d.id, mode]
			assert_object(a.last_struck).override_failure_message(why).is_same(last)
			var kinds: Array[int] = []
			var seen := {"n": a.strikes, "skill": -1}
			var began := _until(b, 2.0, func() -> bool: return a.state == EnemyAttack.State.WINDUP)
			_until(b, 14.0, func() -> bool:
				if a.strikes != seen.n:
					seen.n = a.strikes
					if BossFrenzySkill.is_move(a.last_struck):
						seen.skill = kinds.size()
					kinds.append(BossPatternPicker.kind_of(a.last_struck))
				return seen.skill >= 0)
			print("[frenzy-after-pilsal] %s: 필살 끝 %d → %s, 간판 기술 %d번째, 예고까지 %.2f초" % [why, BossPatternPicker.kind_of(last), kinds, seen.skill, began])
			assert_float(began).override_failure_message(why).is_less(1.0)
			assert_int(kinds[0]).override_failure_message(why).is_not_equal(BossPatternPicker.kind_of(last))
			assert_int(seen.skill).override_failure_message(why).is_greater_equal(0)
			gave_way += int(seen.skill > 0)
			_drop()
	assert_int(gave_way).is_greater_equal(7 * 3)  # 와키 결 셋(돌진) + 묵포공·4군·신라·대마도(내려치기), 난이도마다


## 먼저 치려던 평소 공격이 영웅에게 안 닿으면 1.5초만 기다리고, 간판 기술이 '첫 번째'의 긴 거리 그대로 나온다 (12-26).
func test_a_normal_attack_out_of_reach_holds_the_skill_only_briefly() -> void:
	for d in _waki_modes():
		var b := _open(d, false, false)
		var a := b.attack
		_just_finished(b)
		_roar_out(b)
		var short: Array[EnemyAttackData] = []
		for p in a.patterns:
			var c := p.duplicate() as EnemyAttackData
			c.trigger_range = 0.0
			short.append(c)
		a.patterns = short
		a.data = short[0]
		a.state = EnemyAttack.State.READY
		var r := BossFrenzySkill.of(b)
		var at := _until(b, 6.0, func() -> bool: return a.state == EnemyAttack.State.WINDUP)
		print("[frenzy-yield] %s: %.2f초 뒤 '%s'" % [d.id, at, a.data.move_name])
		assert_float(at).is_between(1.0, r.data.yield_max + 0.4)
		assert_object(a.data).is_same(r._first_head)
		assert_float(a.data.trigger_range).is_greater_equal(r.data.first_range)
		assert_bool(r.first).is_true()
		_drop()


## 다른 종류가 하나도 없으면 멍하니 서지 않고 간판 기술을 그대로 낸다.
func test_the_skill_still_comes_when_there_is_nothing_else() -> void:
	var b := _open(_waki_modes()[0], false, false)
	_roar_out(b)
	var r := BossFrenzySkill.of(b)
	b.attack.remove_meta(BossBigBeat.LOCK)
	b.attack.state = EnemyAttack.State.READY
	b.attack.patterns = [r._head, r._head.follow_up]
	_just_finished(b)
	r.state = BossFrenzySkill.State.WAIT
	assert_bool(AttackSwap.blocked(b.attack, r._head)).is_true()
	BossFrenzySkill.tick(b, DT)
	assert_int(r.state).is_equal(BossFrenzySkill.State.ARMED)
	assert_bool(BossFrenzySkill.is_move(b.attack.data)).is_true()
	_drop()


## 혼자: 졸병은 새로 치지 않고 부르기 줄도 기다린다. 끝나면 풀린다.
func test_others_wait_until_the_first_one_is_done() -> void:
	for path: String in [WAKI, SHIMAZU]:  # 시마즈는 광폭에 졸병이 풀리는 대장
		var b := _open(load(path), false, false)
		var g := sp.spawn_at(load(SOLDIER), Vector2(150, 0))
		g.set_physics_process(false)
		var called := [0]
		_roar_out(b)
		_step(b)
		CallQueue.of(sp).push(func() -> bool:
			called[0] += 1
			return true)
		_until(b, 12.0, func() -> bool:
			CallQueue.of(sp).tick(DT)
			if BossFrenzySkill.of(b).first:
				assert_bool(BossHush.holds(g)).is_true()
				assert_int(called[0]).is_equal(0)
			return not BossFrenzySkill.of(b).first)
		b.attack.state = EnemyAttack.State.READY
		CallQueue.of(sp).tick(5.0)
		assert_bool(BossFrenzySkill.alone(b)).is_false()
		assert_int(called[0]).is_equal(1)
		_drop()


## 그 뒤로는 every초마다, 필살이 걸려 있거나 도는 동안에는 아니다.
func test_later_ones_come_by_the_clock_but_never_with_the_finisher() -> void:
	var b := _open(load(WAKI), false, false)
	_roar_out(b)
	_until(b, 12.0, func() -> bool: return not BossFrenzySkill.of(b).first)
	var r := BossFrenzySkill.of(b)
	assert_float(r.left).is_equal_approx(r.data.every, 0.02)
	b.attack.state = EnemyAttack.State.READY
	b.attack._chained = false
	r.left = 0.0
	var bb := BossBigBeat.of(b)
	b.set_meta(BossFrame.PLANTS, [weakref(sp.spawn_at(load(SOLDIER), Vector2(200, 0)))])  # 와키 필살은 군기가 서 있어야
	bb.clock.pending = true
	BossFrenzySkill.tick(b, DT)
	assert_int(r.state).is_equal(BossFrenzySkill.State.WAIT)
	bb.clock.pending = false
	for st in [BossBigBeat.State.RUN, BossBigBeat.State.FIGHT, BossBigBeat.State.DOWN]:
		bb.state = st
		BossFrenzySkill.tick(b, DT)
		assert_int(r.state).override_failure_message("필살 상태 %d" % st).is_equal(BossFrenzySkill.State.WAIT)
	bb.state = BossBigBeat.State.WAIT
	b.set_meta(BossFrenzySkill.DEBUFF, true)  # 대장 디버프가 영웅을 붙든 동안도
	BossFrenzySkill.tick(b, DT)
	assert_int(r.state).is_equal(BossFrenzySkill.State.WAIT)
	b.remove_meta(BossFrenzySkill.DEBUFF)
	b.attack.last_kind = -1
	var mate := sp.spawn_at(load("res://data/enemies/waegun_elite.tres"), Vector2(300, 0))
	mate.set_physics_process(false)
	mate.attack.state = EnemyAttack.State.WINDUP  # 정예가 겨누는 동안도
	BossFrenzySkill.tick(b, DT)
	assert_int(r.state).is_equal(BossFrenzySkill.State.WAIT)
	mate.attack.state = EnemyAttack.State.READY
	BossFrenzySkill.tick(b, DT)
	assert_int(r.state).is_equal(BossFrenzySkill.State.ARMED)
	var other: EnemyAttackData = b.attack.patterns[1]
	assert_bool(AttackSwap.to(b.attack, other)).is_false()  # 끼운 동안 버릇 읽기·털기가 덮지 못한다
	assert_bool(BossFrenzySkill.is_move(b.attack.data)).is_true()
	bb.clock.pending = true
	bb.clock.gap_left = 0.0  # 외침 뒤 미룸·필살 사이 쉼이 지나 열 수 있는 때
	bb.left = 0.0
	b.attack._cooldown = 9.0
	b.attack.last_kind = -1
	bb.tick(DT)
	assert_int(bb.state).is_not_equal(BossBigBeat.State.WAIT)  # 필살이 먼저
	BossFrenzySkill.tick(b, DT)
	assert_int(r.state).is_equal(BossFrenzySkill.State.WAIT)
	assert_bool(bb.in_chain(b.attack.data) or bb.state == BossBigBeat.State.FIGHT).is_true()
	_drop()


## 단계 넘김이 목록을 갈아 끼워도 첫 번째는 다시 걸린다.
func test_a_phase_change_does_not_lose_the_first_one() -> void:
	var b := _open(load(SHIMAZU), false, false)
	_roar_out(b)
	assert_bool(BossFrenzySkill.is_move(b.attack.data)).is_true()
	b.attack.state = EnemyAttack.State.READY
	b.attack.set_patterns(b.attack.patterns)
	b.attack.data = b.attack.patterns[0]
	BossFrenzySkill.of(b).state = BossFrenzySkill.State.ARMED
	BossFrenzySkill.of(b)._serial = b.attack.windup_serial
	BossFrenzySkill.tick(b, DT)
	BossFrenzySkill.tick(b, DT)
	assert_bool(BossFrenzySkill.is_move(b.attack.data)).is_true()
	assert_bool(BossFrenzySkill.of(b).first).is_true()
	_drop()


## 영웅이 끝내 멀리 있으면 기다리던 적을 풀어 준다.
func test_gives_up_the_first_one_when_the_hero_stays_away() -> void:
	var b := _open(load(SHIMAZU), false, false)
	player.global_position = Vector2(0, 2500)
	b.move_speed = 0.0  # 포효 동안에도 걸어온다
	_roar_out(b)
	assert_bool(BossFrenzySkill.alone(b)).is_true()
	var wait := b.data.boss_feel.frenzy_skill.first_wait
	for i in ceili((wait + 0.5) / DT):
		BossFrenzySkill.tick(b, DT)
	assert_bool(BossFrenzySkill.alone(b)).is_false()
	assert_bool(b.attack.has_meta(BossBigBeat.LOCK)).is_false()
	_drop()


## 시마즈: 광폭 전 어느 단계에도 십자 베기가 없고, 광폭 목록에서는 어깨 밀어 돌진 자리에. 기술 수·피해는 그대로.
func test_shimazu_swaps_the_shoulder_charge_for_the_cross() -> void:
	var d := load(SHIMAZU) as EnemyData
	var lists: Array = [d.patterns, d.boss_feel.extra_phase.patterns]
	for ph in d.phases:
		lists.append(ph.patterns)
	for l: Array in lists:
		assert_array(l.map(_name)).contains_exactly_in_any_order(["칼 베기", "어깨 밀어 돌진", "불판자 길"])
		var t := BossFrenzySkill.swapped(l, d, 0)
		assert_array(t.map(_name)).contains_exactly_in_any_order(["칼 베기", "십자 베기", "화약 연기"])
	assert_array(BossFrenzySkill.swapped([lists[0][1]], d, 0)).is_equal([lists[0][1]])  # 버릇 읽기 하나짜리는 그대로
	var cross := d.boss_feel.frenzy_skill.attack
	assert_int(cross.damage).is_equal(20)
	assert_int(cross.follow_up.damage).is_equal(16)
	assert_object(cross.follow_up.follow_up).is_null()


## 십자 베기가 잇달아 되풀이되지 않는다 (끝 타가 부채꼴이라 칼 베기가 막히던 것).
func test_shimazu_does_not_repeat_the_cross() -> void:
	var b := _open(load(SHIMAZU), false, false)
	_roar_out(b)
	var heads: Array[String] = []
	var serial := b.attack.windup_serial - 1
	for i in 1500:
		var a := b.attack
		if a.windup_serial != serial and a.state == EnemyAttack.State.WINDUP:
			serial = a.windup_serial
			if not a.is_chain_hit() and not CommanderBasic.is_basic(a.data):
				heads.append(a.data.move_name)
		_step(b)
		BossBigBeat.of(b).clock.pending = false
	print("[frenzy-skill] 시마즈 차례 ", heads)
	assert_int(heads.size()).is_greater(4)
	assert_int(heads.count("십자 베기")).is_greater(1)
	for i in range(1, heads.size()):
		assert_bool(heads[i] == "십자 베기" and heads[i - 1] == "십자 베기").override_failure_message(str(heads)).is_false()
	_drop()


func _name(a: EnemyAttackData) -> String:
	return a.move_name


## 피해는 그 대장 공격이 받은 단계·난이도 배율 그대로, 여러 타는 한 대 체력 10~15%.
func test_damage_follows_the_bosses_own_scale() -> void:
	for d in _with_skill():
		var c := StatBands.scaled((load(DodgeBuild.CURVE) as DifficultyCurve).scaled(d, 2), &"noryang_1598", 2)
		var k := BossFrenzySkill.scale_of(c)
		var p: EnemyAttackData = c.patterns[0]
		assert_float(k.x).is_equal_approx(float(p.damage) / float(d.patterns[0].damage), 0.001)
		assert_float(k.y).is_equal_approx(float(p.get_meta(StatBands.BAND, 1.0)), 0.001)
		if d.boss_feel.frenzy_skill.swap_out != "":
			continue
		for mode in 3:
			var x := d.boss_feel.frenzy_skill.attack_for(mode)
			while x:
				var light := x.debuff != null and x.debuff.kind in [BossDebuffData.Kind.FLING, BossDebuffData.Kind.FUSE, BossDebuffData.Kind.DRAG, BossDebuffData.Kind.CAGE]  # 붙드는 수는 붙들리는 것이 벌: 거는 타는 8% 안 (메인 12-24)
				assert_float(x.frame_hp_frac).override_failure_message(String(d.id)).is_between(0.04 if light else 0.1, 0.08 if light else 0.15)
				assert_bool(BigHit.is_big(x)).is_false()
				x = x.follow_up


## 예고 그대로: 내닫기를 읽어도 줄지 않는다 (표시가 없는 같은 공격은 줄어든다).
func test_dash_reading_does_not_shorten_the_tell() -> void:
	var b := _open(load(WAKI), false, false)
	var d := b.data.boss_feel.frenzy_skill.attack.follow_up
	player.request_dash(Vector2.RIGHT)
	assert_bool(player.dashed_within(1.0)).is_true()
	for marked in [false, true]:
		var c := d.duplicate() as EnemyAttackData
		if marked:
			c.set_meta(BossFrenzySkill.MARK, 1)
		b.attack.state = EnemyAttack.State.WINDUP
		b.attack.data = c
		b.attack._chain_hit = true
		b.attack._timer = d.windup
		BossFrameRead.aim(b)
		if marked:
			assert_float(b.attack._timer).is_equal(d.windup)
		else:
			assert_float(b.attack._timer).is_less(d.windup)
	b.attack.state = EnemyAttack.State.READY
	_drop()


## 옆 띠가 저절로 깔리지 않고, 갈다합 목책은 보통에서 돌아올 때만.
func test_no_side_lanes_and_walls_only_on_the_way_back() -> void:
	for d in _with_skill():
		for mode in 3:
			var x := d.boss_feel.frenzy_skill.attack_for(mode)
			while x:
				assert_object(BossMark.flanks_for(d.boss_feel, x)).override_failure_message(String(d.id)).is_null()
				x = x.follow_up
	var go := (load("res://data/enemies/jurchen_chieftain.tres") as EnemyData).boss_feel.frenzy_skill.attack
	assert_object(go.path_walls).is_null()
	assert_object(go.follow_up.path_walls).is_not_null()


## 원을 채우는 획과 띠 획은 판정 밖으로 나가지 않는다.
func test_strokes_stay_inside_the_hit() -> void:
	for off: float in BossFrenzySkillFx.CLAWS:
		var half := BossFrenzySkillFx.chord(absf(off) + BossFrenzySkillFx.CLAW_W * 0.25)
		assert_float(Vector2(absf(off) + BossFrenzySkillFx.CLAW_W * 0.25, half).length()).is_less_equal(1.001)
	assert_float(BossFrenzySkillFx.SIDE_OFF + BossFrenzySkillFx.SIDE_W * 0.5).is_less_equal(0.54)
