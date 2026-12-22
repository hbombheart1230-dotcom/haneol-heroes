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
func _open(d: EnemyData) -> Enemy:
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
	for d in _bosses():
		var b := _open(d)
		if not _waiting(b):
			_drop()
			continue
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
	assert_array(bad).override_failure_message(", ".join(bad)).is_empty()


## 미루는 동안 깊이 깎여도 (메인 12-23): 광폭 전엔 죽지 않고, 외침·채우기는 한 번, 마지막 절정은 채운 뒤 끝 무렵에 한 번만.
func test_deep_damage_while_frenzy_waits() -> void:
	var bad := PackedStringArray()
	var seen := 0
	for d in _bosses():
		var b := _open(d)
		var bb := BossBigBeat.of(b)
		if not _waiting(b) or not FrenzyRoll.applies(b) or bb.clock.frenzy_line <= 0.0:
			_drop()
			continue
		seen += 1
		b.set_meta(FrenzyRoll.LINE, 0.5)
		_step(b, 12)
		_hurt_to(b, 0.4)
		_step(b, 6)
		_hurt_to(b, bb.clock.frenzy_line - 0.05)
		_step(b, 6)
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
		var filled := float(b.health.current) / b.health.max
		if roars != 1 or filled < FrenzyRoll.data().refill_to - 0.03:
			bad.append("%s 외침 %d번 채움 %.2f" % [d.id, roars, filled])
		if bb.clock.climax_done or bb.clock.pending:
			bad.append("%s 채운 뒤인데 절정이 이미 걸림" % d.id)
		_hurt_to(b, bb.clock.frenzy_line - 0.02)
		bb.clock.tick(bb.clock.frenzy_line - 0.02, DT)
		if not bb.clock.climax_done:
			bad.append("%s 끝 무렵 절정이 없음" % d.id)
		bb.clock.pending = false
		bb.clock.tick(bb.clock.frenzy_line - 0.05, DT)
		if bb.clock.pending:
			bad.append("%s 절정이 두 번" % d.id)
		_drop()
	print("[window-deep] %d 대장" % seen)
	assert_int(seen).is_greater_equal(5)
	assert_array(bad).override_failure_message(", ".join(bad)).is_empty()


## 광폭 뒤엔 죽을 피해면 바로 죽는다: 답 창 중이어도, 미룬 단계 넘김이 있어도.
func test_dying_in_the_window_is_immediate() -> void:
	var bad := PackedStringArray()
	for d in _bosses():
		var b := _open(d)
		if not _waiting(b):
			_drop()
			continue
		b.health.killable = true  # 광폭을 지난 대장
		b.set_meta(BossFrenzy.META, true)
		_step(b, 6)
		if not d.phases.is_empty():
			_hurt_to(b, (d.phases[0] as BossPhaseData).hp_frac - 0.02)
		b.health.damage(9999999)
		if not b.health.is_dead():
			bad.append("%s 안 죽음" % d.id)
		for i in 6:
			BossStaging.of(b)._physics_process(DT)
			now += DT
		if b.has_meta(BossPhases.PENDING) or BossPilsalAnswer.answering(b) or b.has_meta(PilsalLateBlow.LATE):
			bad.append("%s 죽은 뒤 단계 %s 창 %s 늦은 타 %s" % [d.id, b.has_meta(BossPhases.PENDING), BossPilsalAnswer.answering(b), b.has_meta(PilsalLateBlow.LATE)])
		_drop()
	assert_array(bad).override_failure_message(", ".join(bad)).is_empty()
