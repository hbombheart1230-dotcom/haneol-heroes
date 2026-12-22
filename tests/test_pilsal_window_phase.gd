extends GdUnitTestSuite
## 답 창이 열린 채 단계 문턱(66%)·광폭 문턱을 넘어도 필살이 끊기지 않는다 (12-23 봇 표: 모용희 창이 0.2초에 닫히고, 다시 걸린 필살은 답이 없었음).
## 필살 답이 있는 모든 우두머리를 게임 길(BossStaging 틱)로 훑는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0

var player: Player
var sp: EnemySpawner
var now := 100.0


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(player)
	player.set_physics_process(false)
	player.health.max = 100000
	player.health.current = 100000
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	FrenzyRoll.override = null
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _bosses() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f) as EnemyData if f.ends_with(".tres") else null
		if d and d.is_boss and d.boss_feel and d.boss_feel.big_beat and d.boss_feel.frame and d.boss_feel.frame.pilsal_answer:
			out.append(d)
	out.append(BossModePick.with_mode(load("res://data/enemies/noryang_shimazu.tres"), load("res://data/enemies/boss_modes/noryang_shimazu_counter.tres")))
	return out


## 게임처럼 세운다 (BossStaging까지). 필살을 걸어 답을 기다리는 데까지.
func _open(d: EnemyData, flag := false) -> Enemy:
	sp = EnemySpawner.new()
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	sp.boss_data = d
	var b := sp.spawn_boss()
	b.set_physics_process(false)
	b.global_position = Vector2.ZERO
	player.global_position = Vector2(0, 110)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	if flag:  # 와키 필살은 군기가 서 있어야
		var f := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2(200, 0))
		f.set_physics_process(false)
		b.set_meta(BossFrame.PLANTS, [weakref(f)])
	_arm(b)
	return b


func _arm(b: Enemy) -> void:
	var bb := BossBigBeat.of(b)
	bb.state = BossBigBeat.State.WAIT
	bb.clock.pending = true
	bb.left = 0.0
	for i in 90:
		bb.tick(DT)
		now += DT
		if BossPilsalAnswer.answering(b) or PilsalCounterAnswer.on(b):
			return


func _waiting(b: Enemy) -> bool:
	return not b.has_meta(BossPilsalAnswer.SMALL) and (BossPilsalAnswer.answering(b) or PilsalCounterAnswer.on(b))


func _step(b: Enemy, n: int = 1) -> void:
	for i in n:
		b._physics_process(DT)
		BossStaging.of(b)._physics_process(DT)
		now += DT


func _hurt_to(b: Enemy, frac: float) -> void:
	b.health.current = maxi(floori(b.health.max * frac), 1)
	BossPhases.on_damaged(b)


func _solve(b: Enemy) -> void:
	for key: StringName in [&"pilsal_lob", &"pilsal_stamp", &"pilsal_lure"]:
		if b.has_meta(key):
			(b.get_meta(key) as RefCounted).set(&"won", true)
			return
	if PilsalCounterAnswer.on(b):
		PilsalCounterAnswer.blocked(b, BossPilsalAnswer.data_of(b))
		return
	b.remove_meta(BossPilsalAnswer.UNTIL)
	BossPilsalAnswer.break_now(b)


func _drop() -> void:
	sp.free()
	EnemyAttack.active_windups = 0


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
			for i in 300:
				_step(b)
				if (to < 0.5 and BossFrenzyRoar.roaring(b)) or (to >= 0.5 and b.phase_invuln > 0.0):
					went = true
					break
			if not went and (to < 0.5 or not d.phases.is_empty()):
				bad.append("%s 그로기 뒤에도 안 넘어감" % d.id)
			_drop()
		print("[window-groggy] %.2f까지: %d 대장" % [to, seen])
		assert_int(seen).is_greater_equal(10)
		assert_array(bad).override_failure_message("%.2f: %s" % [to, ", ".join(bad)]).is_empty()


## 와키 (군기 창 20초, 싸우며 기다림): 광폭이 기다리지 않고 창을 접으며, 답 없는 필살로 돌아오지 않는다. 게임 길로.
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
	assert_bool(bb.clock.pending).is_false()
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
		if bb.clock.climax_done or bb.clock.pending:
			bad.append("%s 외침 뒤 바로 절정" % d.id)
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
