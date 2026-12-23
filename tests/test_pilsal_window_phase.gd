extends PilsalWindowRig
## 답 창이 열린 채 단계 문턱(66%)·광폭 문턱을 넘어도 필살이 끊기지 않는다 (12-23 봇 표: 모용희 창이 0.2초에 닫히고, 다시 걸린 필살은 답이 없었음).
## 필살 답이 있는 모든 우두머리를 게임 길(BossStaging 틱)로 훑는다.


func test_phase_line_waits_for_the_pilsal() -> void:
	var bad := PackedStringArray()
	var seen := 0
	for d in _bosses():
		if d.phases.is_empty():
			continue
		var b := _open(d)
		if not _waiting(b):
			bad.append("%s 창이 안 열림" % d.id)
			_drop()
			continue
		seen += 1
		_step(b, 12)  # 0.2초
		_hurt_to(b, (d.phases[0] as BossPhaseData).hp_frac - 0.02)
		_step(b, 6)
		if not _waiting(b) or b.phase_invuln > 0.0:
			bad.append("%s 문턱을 넘자 창이 끊김" % d.id)
			_drop()
			continue
		_solve(b)
		var groggy := false
		var entered := -1.0
		for i in 900:
			_step(b)
			groggy = groggy or b.has_meta(BossFrame.GROGGY)
			if b.phase_invuln > 0.0:
				entered = i * DT
				if b.has_meta(BossFrame.GROGGY):
					bad.append("%s 그로기 중에 단계가 넘어감" % d.id)
				break
		if not groggy:
			bad.append("%s 풀었는데 그로기가 없음" % d.id)
		if entered < 0.0:
			bad.append("%s 끝난 뒤 단계가 안 넘어감" % d.id)
		print("[window-phase] %s 답 %d: 창 유지, 풀림 %s, 단계는 %.1f초 뒤" % [d.id, d.boss_feel.frame.pilsal_answer.kind, groggy, entered])
		_drop()
	assert_int(seen).is_greater_equal(3)
	assert_array(bad).override_failure_message(", ".join(bad)).is_empty()


func test_frenzy_line_waits_for_the_pilsal() -> void:
	var bad := PackedStringArray()
	var seen := 0
	for d in _bosses():
		var b := _open(d)
		if not _waiting(b) or BossFrenzy.data_of(b) == null:
			_drop()
			continue
		seen += 1
		_step(b, 12)
		_hurt_to(b, 0.08)
		_step(b, 6)
		if not BossFrenzy.on(b):
			bad.append("%s 광폭 문턱을 안 넘음" % d.id)
		if not _waiting(b) or BossFrenzyRoar.roaring(b):
			bad.append("%s 광폭에 창이 끊김" % d.id)
			_drop()
			continue
		_solve(b)
		var groggy := false
		var roar := -1.0
		for i in 900:
			_step(b)
			groggy = groggy or b.has_meta(BossFrame.GROGGY)
			if BossFrenzyRoar.roaring(b):
				roar = i * DT
				break
		if not groggy or roar < 0.0:
			bad.append("%s 풀림 %s 외침 %.1f" % [d.id, groggy, roar])
		print("[window-frenzy] %s: 창 유지, 풀림 %s, 외침은 %.1f초 뒤" % [d.id, groggy, roar])
		_drop()
	assert_int(seen).is_greater_equal(8)
	assert_array(bad).override_failure_message(", ".join(bad)).is_empty()


## 그래도 접히면 (다른 까닭): 답을 못 본 칼은 안 떨어지고, 다시 걸린 필살에도 답이 있다.
func test_a_cut_window_comes_back_with_its_answer() -> void:
	var bad := PackedStringArray()
	var seen := 0
	for d in _bosses():
		var b := _open(d)
		if not _waiting(b):
			_drop()
			continue
		seen += 1
		var bb := BossBigBeat.of(b)
		bb._abort(b.attack, false)
		if b.has_meta(PilsalLateBlow.LATE):
			bad.append("%s 답을 못 본 늦은 타" % d.id)
		b.attack.cancel()
		b.attack._cooldown = 0.0
		b.attack.last_kind = -1
		_arm(b)
		if not _waiting(b):
			bad.append("%s 다시 걸린 필살에 답이 없음 (작은 필살 %s)" % [d.id, b.has_meta(BossPilsalAnswer.SMALL)])
		_drop()
	assert_int(seen).is_greater_equal(10)
	assert_array(bad).override_failure_message(", ".join(bad)).is_empty()


## 걸어 멀리 도망가 못 시작한 필살은 예전처럼 벌한다 (시마즈: 걸리는 순간부터 반드시 맞음).
func test_running_away_is_still_punished() -> void:
	var b := _open(_bosses()[-1])
	assert_bool(PilsalCounterAnswer.on(b)).is_true()
	_step(b, 3)
	BossBigBeat.of(b)._abort(b.attack, true, true)
	assert_bool(b.has_meta(PilsalLateBlow.LATE)).is_true()
	_drop()


## 풀어서 얻은 그로기 중에 문턱을 넘어도 (세 배로 맞으니 흔함) 그로기는 끝까지 간다. 그 뒤에 단계·광폭 (독립 검토 12-23).
func test_lines_crossed_in_the_earned_groggy_wait_too() -> void:
	for to: float in [0.6, 0.45]:
		var bad := PackedStringArray()
		var seen := 0
		var slow := 0.0
		for d in _bosses():
			var b := _open(d)
			if not _waiting(b):
				_drop()
				continue
			_step(b, 6)
			_solve(b)
			for i in 400:
				if b.has_meta(BossFrame.GROGGY):
					break
				_step(b)
			if not b.has_meta(BossFrame.GROGGY):
				bad.append("%s 그로기가 안 열림" % d.id)
				_drop()
				continue
			seen += 1
			var t0 := now
			_step(b, 10)
			_hurt_to(b, to)
			_step(b, 10)
			if not b.has_meta(BossFrame.GROGGY) or b.phase_invuln > 0.0 or BossFrenzyRoar.roaring(b):
				bad.append("%s 그로기가 끊김" % d.id)
			while b.has_meta(BossFrame.GROGGY) and now - t0 < 8.0:
				_step(b)
			if now - t0 < d.boss_feel.frame.groggy_time - 0.2:
				bad.append("%s 그로기 %.1f초 (제 길이 %.1f)" % [d.id, now - t0, d.boss_feel.frame.groggy_time])
			var went := false
			var end := now
			for i in 600:  # 하던 공격 사슬은 끝까지 치고 넘어간다 (구루시마가 가장 길다)
				_step(b)
				if (to < 0.5 and BossFrenzyRoar.roaring(b)) or (to >= 0.5 and b.phase_invuln > 0.0):
					went = true
					slow = maxf(slow, now - end)
					break
			var crossed := not d.phases.is_empty() and to <= (d.phases[0] as BossPhaseData).hp_frac  # 구루시마는 50%에 한 번뿐
			if not went and (to < 0.5 or crossed):
				bad.append("%s 그로기 뒤에도 안 넘어감 (공격 상태 %d 이어치기 %s 필살 %d)" % [d.id, b.attack.state, b.attack.is_chaining(), BossBigBeat.of(b).state])
			_drop()
		print("[window-groggy] %.2f까지: %d 대장, 그로기 뒤 가장 늦게 %.1f초" % [to, seen, slow])
		assert_int(seen).is_greater_equal(10)
		assert_array(bad).override_failure_message("%.2f: %s" % [to, ", ".join(bad)]).is_empty()


## 와키 (군기 창 20초, 싸우며 기다림): 광폭이 기다리지 않고 창을 접는다. 접힌 필살은 외침 뒤 조금 있다가 다시 걸린다 (12-23). 게임 길로.
func test_waki_fight_window_closes_at_frenzy() -> void:
	var b := _open(BossModePick.apply(load("res://data/enemies/waegun_commander.tres")), true)
	var bb := BossBigBeat.of(b)
	assert_int(bb.state).is_equal(BossBigBeat.State.FIGHT)
	assert_bool(BossPilsalAnswer.answering(b)).is_true()
	b.attack.hold(30.0)  # 평소 공격은 빼고 창만 본다
	_step(b, 12)
	_hurt_to(b, 0.45)
	var roared := false
	for i in 60:
		_step(b)
		roared = roared or BossFrenzyRoar.roaring(b)
	assert_bool(roared).is_true()
	assert_bool(BossPilsalAnswer.answering(b)).is_false()
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)
	assert_bool(bb.clock.pending).is_true()  # 12-23 '필살 늘려': 접힌 창은 사라지지 않고 다시 걸린다 (답이 있는 큰 것으로)
	assert_bool(bb.clock.ready()).is_false()  # 다만 외침 뒤 곧장은 아님
	assert_bool(b.has_meta(PilsalLateBlow.LATE)).is_false()
	_drop()


## 미루는 동안 깊이 깎여도 (메인 12-23): 외침은 한 번, 마지막 절정은 외침 전에 안 걸리고 끝 무렵에 한 번만.
## 지금 게임(50% 고정, 채우기 없음)과 '무작위 광폭' 스위치(채우기 50%까지, 광폭 전엔 안 죽음) 둘 다.
func test_deep_damage_while_frenzy_waits() -> void:
	for roll: bool in [false, true]:
		var o := (load(FrenzyRoll.PATH) as FrenzyRollData).duplicate() as FrenzyRollData
		o.on = roll
		FrenzyRoll.override = o
		for low: float in [0.3, 0.1]:
			_deep(roll, low)
	FrenzyRoll.override = null


func _deep(roll: bool, low: float) -> void:
	var bad := PackedStringArray()
	var seen := 0
	for d in _bosses():
		var b := _open(d)
		var bb := BossBigBeat.of(b)
		if not _waiting(b) or bb.clock.frenzy_line <= 0.0:
			_drop()
			continue
		seen += 1
		if roll:
			b.set_meta(FrenzyRoll.LINE, 0.5)
		_step(b, 12)
		_hurt_to(b, 0.4)
		_step(b, 6)
		_hurt_to(b, low)
		_step(b, 6)
		if roll:
			b.health.damage(9999999)
			if b.health.is_dead():
				bad.append("%s 광폭 전에 죽음" % d.id)
				_drop()
				continue
		if bb.clock.climax_done or bb.clock.in_frenzy:
			bad.append("%s 외침 전에 절정이 걸림" % d.id)
		if not _waiting(b):
			bad.append("%s 깎이다 창이 끊김" % d.id)
		_solve(b)
		var roars := 0
		var was := false
		for i in 1500:
			_step(b)
			var is_now := BossFrenzyRoar.roaring(b)
			roars += 1 if is_now and not was else 0
			if was and not is_now:
				break
			was = is_now
		var left := float(b.health.current) / b.health.max
		if roars != 1 or (roll and left < FrenzyRoll.data().refill_to - 0.03):
			bad.append("%s 외침 %d번 남은 체력 %.2f" % [d.id, roars, left])
		if bb.clock.climax_done or bb.clock.ready():  # 걸려 있던 줄 필살은 남지만 (12-23) 외침 뒤 곧장 열리지는 않는다
			bad.append("%s 외침 뒤 바로 절정" % d.id)
		bb.clock.pending = false
		bb.clock.owed = 0
		bb.clock.frenzy_repeat = 0.0  # 아래는 절정 한 번만 본다 (되풀이는 test_frenzy_onslaught)
		var line := bb.clock.frenzy_line
		bb.clock.tick(left, DT)  # 외침이 끝난 뒤의 틱 (외침 무적 동안엔 시계가 안 감)
		bb.clock.tick(line - 0.02, DT)
		if bb.clock.climax_done != (left > line):  # 외침 때 이미 15% 아래면 절정 없이 끝까지 (예전과 같음)
			bad.append("%s 끝 무렵 절정 %s (남은 %.2f)" % [d.id, bb.clock.climax_done, left])
		bb.clock.pending = false
		bb.clock.tick(line - 0.05, DT)
		if bb.clock.pending:
			bad.append("%s 절정이 두 번" % d.id)
		_drop()
	print("[window-deep] 무작위 %s 깎임 %.1f: %d 대장" % [roll, low, seen])
	assert_int(seen).is_greater_equal(8)
	assert_array(bad).override_failure_message("무작위 %s 깎임 %.1f: %s" % [roll, low, ", ".join(bad)]).is_empty()


## 광폭 뒤엔 죽을 피해면 바로 죽는다: 답 창 중이어도, 미룬 단계 넘김이 있어도.
func test_dying_in_the_window_is_immediate() -> void:
	var bad := PackedStringArray()
	var seen := 0
	for d in _bosses():
		var b := _open(d)
		if not _waiting(b):
			_drop()
			continue
		seen += 1
		b.health.killable = true  # 광폭을 지난 대장
		b.set_meta(BossFrenzy.META, true)
		_step(b, 6)
		if not d.phases.is_empty():
			_hurt_to(b, (d.phases[0] as BossPhaseData).hp_frac - 0.02)
		for i in 90:  # 뛰어오른 동안(오이당)은 안 맞는다: 내려오면
			if b.health.damageable:
				break
			_step(b)
		b.health.damage(9999999)
		if not b.health.is_dead():
			bad.append("%s 안 죽음 (맞을 수 있음 %s 배율 %.2f 무적 %.1f 체력 %d 죽을 수 있음 %s)" % [d.id, b.health.damageable, b._damage_mult, b.phase_invuln, b.health.current, b.health.killable])
		for i in 6:
			BossStaging.of(b)._physics_process(DT)
			now += DT
		if b.has_meta(BossPhases.PENDING) or BossPilsalAnswer.answering(b) or b.has_meta(PilsalLateBlow.LATE) \
				or b.has_meta(BossPilsalAnswer.MUST_HIT) or PilsalCounterAnswer.on(b) or PilsalRange.active(b):
			bad.append("%s 죽은 뒤 단계 %s 창 %s 늦은 타 %s" % [d.id, b.has_meta(BossPhases.PENDING), BossPilsalAnswer.answering(b), b.has_meta(PilsalLateBlow.LATE)])
		_drop()
	assert_int(seen).is_greater_equal(10)
	assert_array(bad).override_failure_message(", ".join(bad)).is_empty()


## 소다 (12-23): 광폭 전 첫 필살은 화약통 없는 작은 것. 광폭의 절정은 화약통이 서고, 접혀도 다시 화약통이 선다 (첫 필살로 센 때도).
func test_soda_keg_stands_only_at_the_climax_and_comes_back() -> void:
	var b := _open(load("res://data/enemies/tsushima_pirate_chief.tres"), false, false)
	var bb := BossBigBeat.of(b)
	_arm(b)
	assert_bool(b.has_meta(BossPilsalAnswer.SMALL)).is_true()
	assert_array(b.get_meta(BossPilsalAnswer.TARGETS, [])).is_empty()
	bb._abort(b.attack, false)
	b.set_meta(BossBigBeat.COUNT, 0)
	b.set_meta(BossFrenzy.META, true)
	bb.clock.enter_frenzy()
	for i in 2:
		b.attack.cancel()
		b.attack._cooldown = 0.0
		b.attack.last_kind = -1
		_arm(b)
		bb.clock._took_climax = true
		assert_bool(_waiting(b)).override_failure_message("%d번째" % i).is_true()
		assert_int((b.get_meta(BossPilsalAnswer.TARGETS, []) as Array).size()).is_equal(1)
		if i == 0:
			bb._abort(b.attack, false)
	_drop()


## 큰 필살의 범위 예고는 답 창 끝 무렵(range_lead)에만 뜨고, 못 풀면 그대로 마지막 타까지 간다 (메인 12-23: 답을 가리지 않게).
func test_range_shows_only_near_the_end_of_the_window() -> void:
	var bad := PackedStringArray()
	var seen := 0
	for d in _bosses():
		var b := _open(d)
		var ad := BossPilsalAnswer.data_of(b)
		if not BossPilsalAnswer.answering(b) or b.has_meta(BossPilsalAnswer.SMALL) or PilsalRange.kind_of(b) == PilsalRange.Kind.NONE \
				or ad.no_escape:  # 못 나가는 필살은 범위를 아예 안 띄운다 (test_pilsal_no_escape)
			_drop()
			continue
		seen += 1
		var end := float(b.get_meta(BossPilsalAnswer.UNTIL))
		if PilsalRange.active(b) != (end - now <= ad.range_lead):
			bad.append("%s 열자마자 %s" % [d.id, PilsalRange.active(b)])
		for i in 60 * 25:
			if not BossPilsalAnswer.answering(b) or end - now <= ad.range_lead - 0.1:
				break
			if PilsalRange.active(b) and end - now > ad.range_lead + 0.05:
				bad.append("%s %.1f초 남았는데 떴다" % [d.id, end - now])
				break
			_step(b)
			b.health.current = b.health.max
		if BossPilsalAnswer.answering(b) and float(b.get_meta(BossPilsalAnswer.UNTIL)) == end and not PilsalRange.active(b):
			bad.append("%s 끝 무렵에도 안 떴다" % d.id)
		if BossPilsalAnswer.answering(b) and PilsalRange.active(b):  # 다 풀고 마무리 장면을 기다리느라 창 끝이 늘었다: 예고를 걷는다
			b.set_meta(BossPilsalAnswer.UNTIL, end + 1.0)
			BossPilsalAnswer._show_range(b, ad)
			if PilsalRange.active(b):
				bad.append("%s 풀었는데 예고가 남음" % d.id)
		_drop()
	assert_int(seen).is_greater_equal(8)
	assert_array(bad).override_failure_message(", ".join(bad)).is_empty()
