extends GdUnitTestSuite
## 적장의 협공 '몰고 기다렸다 치기' (사용자 12-24, FoePairs): 차례 (외침 → 몰이의 쓸기 → 떨어진 뒤 짝의 찌르기), 큰 예고 둘이 겹치지 않음,
## 내닫기 한 칸으로 피함, 하나를 쓰러뜨리거나 휘청이게 하면 깨짐 + 남은 쪽 머뭇거림, 사냥 둘째 바퀴부터만.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CAPTAIN := preload("res://data/enemies/waegun_captain.tres")
const DT := 1.0 / 60.0

var player: Player
var sp: EnemySpawner
var pairs: FoePairs
var a: Enemy
var b: Enemy


func before_test() -> void:
	BossSim.reset_globals()
	FoeHunt.stop()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	pairs = FoePairs.attach(sp)
	pairs.set_physics_process(false)
	pairs.only = pairs.data.moves.size()  # 여기는 '몰고 기다렸다 치기'만 (다른 종류는 test_foe_pair_moves)
	a = _foe(Vector2(0, -320))
	b = _foe(Vector2(420, 60))


func after_test() -> void:
	FoeHunt.stop()
	BossSim.reset_globals()


func _foe(at: Vector2) -> Enemy:
	var e := sp.spawn_at(CAPTAIN, at)
	e.set_physics_process(false)
	return e


## secs 동안 돌린다. stop이 참을 돌려주면 거기서 멈춘다. 돌린 초를 돌려준다.
func _run(secs: float, stop: Callable = Callable()) -> float:
	var t := 0.0
	while t < secs:
		pairs.tick(DT)
		for e: Enemy in [a, b]:
			if is_instance_valid(e) and not e.health.is_dead():
				e.attack.tick(DT, e.global_position, player)
		t += DT
		if stop.is_valid() and stop.call():
			break
	return t


func _winding(e: Enemy, d: EnemyAttackData) -> bool:
	var now := e.attack.data  # 협공 공격은 그 적의 피해 배율을 입힌 사본 (FoePairs.MINE)
	return e.attack.state == EnemyAttack.State.WINDUP and (now == d or (now.has_meta(FoePairs.MINE) and now.kind == d.kind and is_equal_approx(now.length, d.length)))


func test_who_can_pair() -> void:
	assert_bool(FoePairs.fits(CAPTAIN)).is_true()
	assert_bool(FoePairs.fits(load("res://data/enemies/hs_drum_signal.tres"))).override_failure_message("북으로 돕는 정예는 짝이 아니다").is_false()
	assert_bool(FoePairs.fits(load("res://data/enemies/waegun_soldier.tres"))).is_false()
	assert_bool(FoePairs.fits(load("res://data/enemies/waegun_commander.tres"))).override_failure_message("대장은 짝이 아니다").is_false()
	assert_bool(FoePairs.fits(load("res://data/enemies/waegun_elite.tres"))).is_true()


func test_where_pairs_stand() -> void:
	pairs.data = FoePairs.table().duplicate()
	pairs.data.in_story = false
	_run(1.0)
	assert_bool(pairs.paired(a)).override_failure_message("본편을 끄면 짝이 없다").is_false()
	pairs.side = true
	pairs.data.in_story = true
	_run(1.0)
	assert_bool(pairs.paired(a)).override_failure_message("끝없는 싸움에는 짝이 없다").is_false()
	pairs.side = false
	pairs.calm = true
	pairs.done = pairs.data.calm_times
	_run(1.0)
	assert_bool(pairs.paired(a)).override_failure_message("첫 전장의 보통: 한 번 보였으면 더는 없다").is_false()
	pairs.done = 0
	pairs.calm = false
	var d := FoePairs.table()
	for id in ["hansan_1592", "manchuria_395", "four_garrisons_1443", "chochungdo"]:
		assert_bool(ResourceLoader.exists("res://data/stages/%s.tres" % id)).is_true()
		assert_bool(d.calm(id, 0) and not d.calm(id, 1)).override_failure_message(id).is_true()
	assert_bool(d.calm(&"myeongnyang_1597", 0)).is_false()
	_run(0.2)
	assert_bool(pairs.paired(a) and pairs.paired(b)).override_failure_message("본편: 함께 있는 적장 둘이 짝").is_true()
	assert_object(pairs.herder).override_failure_message("영웅에게 가까운 쪽이 몰이").is_same(a)
	pairs.herder = null
	pairs.waiter = null
	FoeHunt._active = true
	pairs.data.in_hunt = false
	_run(0.5)
	assert_bool(pairs.paired(a)).override_failure_message("사냥을 끄면 사냥에서 짝이 없다").is_false()
	pairs.data.in_hunt = true
	_run(0.2)
	assert_bool(pairs.paired(a) and pairs.paired(b)).is_true()


func test_herder_strikes_first_then_the_waiter() -> void:
	var d := pairs.data
	pairs.pair(a, b)
	_run(d.first_wait - 0.2)
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	_run(1.0, func() -> bool: return pairs.step == FoePairs.Step.CALL)
	assert_int(pairs.step).override_failure_message("쉼이 끝나면 외침").is_equal(FoePairs.Step.CALL)
	assert_bool(b.has_meta(BossPilsalAnswer.STAND)).override_failure_message("기다리는 쪽은 제자리에서 겨눈다").is_true()
	assert_int(a.attack.state).override_failure_message("외치는 동안은 예고가 없다 (짝을 읽을 틈)").is_equal(EnemyAttack.State.READY)
	_run(d.call_time + 0.2, func() -> bool: return pairs.step == FoePairs.Step.HERD)
	assert_bool(_winding(a, d.herd)).override_failure_message("몰이가 넓은 쓸기 예고").is_true()
	var both := false
	var t := _run(3.0, func() -> bool:
		both = both or (a.attack.state == EnemyAttack.State.WINDUP and b.attack.state == EnemyAttack.State.WINDUP)
		return pairs.step == FoePairs.Step.AMBUSH)
	assert_int(pairs.step).override_failure_message("몰이의 공격이 떨어지면 짝의 차례").is_equal(FoePairs.Step.AMBUSH)
	assert_bool(_winding(b, d.ambush)).is_true()
	assert_bool(both).override_failure_message("큰 예고 둘이 겹치면 안 된다 (차례로)").is_false()
	assert_float(t).override_failure_message("쓸기 예고는 읽을 만큼 길다 (%.2f초)" % t).is_greater(0.6)
	assert_bool(b.has_meta(BossPilsalAnswer.STAND)).is_false()
	_run(3.0, func() -> bool: return pairs.step == FoePairs.Step.REST)
	assert_int(pairs.done).override_failure_message("협공 한 번이 끝났다").is_equal(1)
	assert_object(a.attack.data).override_failure_message("몰이는 제 공격으로 돌아온다").is_not_same(d.herd)
	_run(1.0)
	assert_object(b.attack.data).override_failure_message("짝도 제 공격으로 돌아온다").is_not_same(d.ambush)


## 피하는 길: 쓸기 띠도 찌르기 띠도 옆으로 내닫기 한 칸 (가장 짧은 광개토 200)이면 밖이다. 둘이 차례로 와서 두 칸이면 넉넉하다.
func test_one_dash_sideways_clears_each_band() -> void:
	var d := pairs.data
	var dash := (load("res://data/heroes/gwanggaeto.tres") as HeroData).dash_distance
	pairs.pair(a, b)
	_run(8.0, func() -> bool: return pairs.step == FoePairs.Step.HERD)
	assert_bool(a.attack.contains(player.global_position)).override_failure_message("쓸기는 영웅을 겨눈다").is_true()
	for side: float in [-1.0, 1.0]:
		var out: Vector2 = player.global_position + a.attack.aim_dir.orthogonal() * side * dash
		assert_bool(a.attack.contains(out)).override_failure_message("쓸기 띠는 옆으로 한 칸 (%d)이면 밖" % int(dash)).is_false()
	_run(4.0, func() -> bool: return pairs.step == FoePairs.Step.AMBUSH)
	for side: float in [-1.0, 1.0]:
		var out: Vector2 = player.global_position + b.attack.aim_dir.orthogonal() * side * dash
		assert_bool(b.attack.contains(out)).override_failure_message("찌르기 띠도 옆으로 한 칸이면 밖").is_false()
	var show := TellShowData.get_default().windup_for(d.ambush, b.attack.tell_level)
	assert_float(show).override_failure_message("찌르기 예고가 내닫기 한 번 (0.14초)보다 훨씬 길다").is_greater(0.5)


func test_killing_one_breaks_the_pair() -> void:
	pairs.pair(a, b)
	_run(8.0, func() -> bool: return pairs.step == FoePairs.Step.HERD)
	b.health.kill()
	_run(0.1)
	assert_int(pairs.broken).override_failure_message("하나를 쓰러뜨리면 협공이 깨졌다").is_equal(1)
	assert_bool(pairs.paired(a)).is_false()
	assert_int(a.attack.state).override_failure_message("몰이의 예고도 거둔다").is_equal(EnemyAttack.State.READY)
	assert_object(a.attack.data).is_not_same(pairs.data.herd)
	assert_float(a.attack.hold_left).override_failure_message("남은 쪽이 머뭇거린다").is_greater(pairs.data.hesitate - 0.3)
	assert_bool(a.has_meta(BossPilsalAnswer.STAND)).is_true()
	_run(pairs.data.hesitate + 0.1)
	assert_bool(a.has_meta(BossPilsalAnswer.STAND)).override_failure_message("머뭇거림이 끝나면 다시 걷는다").is_false()
	assert_int(pairs.broken).override_failure_message("한 번만 알린다").is_equal(1)


func test_stun_delays_quietly_and_comes_back() -> void:
	pairs.data = pairs.data.duplicate()
	pairs.data.steady = false
	pairs.pair(a, b)
	_run(8.0, func() -> bool: return pairs.step == FoePairs.Step.HERD)
	a._stun_left = 0.5  # 갑옷 깨짐 (EnemyHits.on_poise): 멈칫 + 예고 끊김
	a.attack.cancel()
	_run(0.05)
	assert_int(pairs.broken).override_failure_message("묶인 것은 깨짐이 아니다 (글 없음)").is_equal(0)
	assert_int(pairs.delayed).is_equal(1)
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	assert_int(b.attack.state).override_failure_message("기다리던 짝은 치지 않는다").is_equal(EnemyAttack.State.READY)
	assert_bool(b.has_meta(BossPilsalAnswer.STAND)).override_failure_message("머뭇거림도 없다").is_false()
	assert_bool(pairs.paired(a)).is_true()
	a._stun_left = 0.0
	_run(pairs.data.retry + 1.0, func() -> bool: return pairs.step == FoePairs.Step.CALL)
	assert_int(pairs.step).override_failure_message("풀린 뒤 다시 온다").is_equal(FoePairs.Step.CALL)


func test_steady_pair_is_not_stunned_during_the_attack() -> void:
	pairs.data = pairs.data.duplicate()
	pairs.pair(a, b)
	_run(8.0, func() -> bool: return pairs.step == FoePairs.Step.HERD)
	assert_bool(FoePairs.steady(a) and FoePairs.steady(b)).is_true()
	a.stun(1.0)
	assert_bool(a.is_stunned()).override_failure_message("협공 중엔 묶이지 않는다").is_false()
	pairs.data.steady = false
	assert_bool(FoePairs.steady(a)).is_false()


## 몰이와 짝은 다른 공격이다: 몰이는 내달아 쓸고 (CHARGE), 짝은 제자리 찌르기 (THRUST). 쏘는 적은 늘 기다리는 쪽이고 제 쏘기를 쓴다.
func test_partner_uses_a_different_attack() -> void:
	var d := pairs.data
	assert_int(d.herd.kind).is_equal(EnemyAttackData.Kind.CHARGE)
	assert_int(d.ambush.kind).override_failure_message("짝의 공격은 몰이와 다른 종류").is_equal(EnemyAttackData.Kind.THRUST)
	assert_float(d.ambush.width).is_less(d.herd.width * 0.5)
	var gun := sp.spawn_at(load("res://data/enemies/waegun_gunner_captain.tres") as EnemyData, Vector2(60, -120))
	gun.set_physics_process(false)
	pairs.pair(gun, b)
	assert_object(pairs.waiter).override_failure_message("쏘는 적은 가까워도 기다리는 쪽").is_same(gun)
	assert_object(pairs.herder).is_same(b)
	assert_int(pairs.ambush_for(gun).kind).override_failure_message("쏘는 짝은 제 쏘기").is_equal(EnemyAttackData.Kind.SHOOT)
	assert_object(pairs.ambush_for(a)).is_same(d.ambush)
	gun.free()


func test_pairs_prefer_different_kinds() -> void:
	var gun := sp.spawn_at(load("res://data/enemies/waegun_gunner_captain.tres") as EnemyData, Vector2(-300, 300))
	gun.set_physics_process(false)
	_run(0.1)
	assert_bool(pairs.paired(gun)).override_failure_message("검객 둘 + 조총이면 검객과 조총이 짝").is_true()
	assert_object(pairs.waiter).is_same(gun)
	gun.free()


## 협공 동안 다른 적은 새 공격을 시작하지 않는다 (큰 예고는 차례로). 쉬는 동안은 그대로.
func test_others_hold_while_the_pair_attacks() -> void:
	var other := _foe(Vector2(-400, 200))
	pairs.pair(a, b)
	_run(1.0)
	assert_float(other.attack.hold_left).override_failure_message("쉬는 동안은 다른 적을 막지 않는다").is_equal(0.0)
	_run(8.0, func() -> bool: return pairs.step == FoePairs.Step.CALL)
	_run(0.05)
	assert_float(other.attack.hold_left).override_failure_message("외치는 동안에도 다른 적은 새 예고를 안 낸다").is_greater(0.0)
	_run(8.0, func() -> bool: return pairs.step == FoePairs.Step.HERD)
	_run(0.05)
	assert_float(other.attack.hold_left).override_failure_message("협공 동안 다른 적은 공격을 미룬다").is_greater(0.0)
	other.free()


## 한 번도 외치지 않은 짝이 쓰러진 것은 깨진 협공이 아니다 (글 없음, 머뭇거림만).
func test_no_break_text_before_the_first_shout() -> void:
	pairs.pair(a, b)
	_run(0.5)
	b.health.kill()
	_run(0.1)
	assert_int(pairs.broken).is_equal(0)
	assert_bool(pairs.paired(a)).is_false()


## "협공이 깨졌다"는 한 칸에 한 번만 (글은 귀하게).
func test_break_text_once_per_step() -> void:
	pairs.pair(a, b)
	_run(8.0, func() -> bool: return pairs.step == FoePairs.Step.CALL)
	b.health.kill()
	_run(0.1)
	assert_int(pairs.broken).is_equal(1)
	var c := _foe(Vector2(300, -200))
	pairs.pair(a, c)
	_run(12.0, func() -> bool: return pairs.step == FoePairs.Step.CALL)
	assert_int(pairs.step).is_equal(FoePairs.Step.CALL)
	c.health.kill()
	_run(0.1)
	assert_int(pairs.broken).override_failure_message("같은 칸에서 두 번째는 글 없음").is_equal(1)


## 협공 피해는 그 적의 배율을 따른다 (난이도·사냥 칸: StatBands가 적어 둔 배율). 대장은 사냥에서만 짝이 된다.
func test_pair_damage_follows_the_foes_band_and_bosses_pair_only_in_the_hunt() -> void:
	var d := pairs.data
	assert_object(pairs.sized(d.herd, a)).is_not_same(d.herd)
	assert_int(pairs.sized(d.herd, a).damage).is_equal(d.herd.damage)
	a.attack.patterns[0].set_meta(StatBands.BAND, 1.5)
	assert_int(pairs.sized(d.herd, a).damage).is_equal(roundi(d.herd.damage * 1.5))
	assert_object(pairs.sized(d.herd, a)).is_same(pairs.sized(d.herd, a))
	a.attack.patterns[0].remove_meta(StatBands.BAND)
	var boss: EnemyData = load("res://data/enemies/waegun_commander.tres")
	assert_bool(FoePairs.fits(boss)).is_false()
	assert_bool(FoePairs.fits(boss, true)).is_true()
	assert_bool(pairs._bosses()).is_false()
	FoeHunt._active = true
	assert_bool(pairs._bosses()).is_true()


## 셋째 적장의 예고가 떠 있으면 외치지 않고 (거짓 외침 없음), 끝나면 곧 외친다 (메인 12-25).
func test_the_shout_waits_for_another_commanders_warning() -> void:
	var other := _foe(Vector2(-400, 200))
	pairs.pair(a, b)
	_run(pairs.data.first_wait - 0.3)
	other.attack.state = EnemyAttack.State.WINDUP
	_run(1.5)
	assert_int(pairs.step).override_failure_message("다른 예고가 떠 있는 동안은 외치지 않는다").is_equal(FoePairs.Step.REST)
	assert_float(other.attack.hold_left).override_failure_message("짧게 기다리는 동안은 아무도 막지 않는다").is_equal(0.0)
	other.attack.state = EnemyAttack.State.READY
	_run(0.1, func() -> bool: return pairs.step == FoePairs.Step.CALL)
	assert_int(pairs.step).override_failure_message("끝나면 곧 외친다").is_equal(FoePairs.Step.CALL)
	assert_int(pairs.delayed).is_equal(0)
	_run(8.0, func() -> bool: return pairs.step == FoePairs.Step.REST)
	assert_int(pairs.done).is_equal(1)
	assert_int(int(pairs.calls.get(pairs.last, 0))).is_equal(1)
	other.free()


## 다른 적장들이 쉬지 않고 번갈아 예고해도 quiet_wait 뒤에는 새 공격을 막아 외칠 차례가 온다.
func test_nonstop_warnings_cannot_starve_the_pair() -> void:
	var others: Array[Enemy] = [_foe(Vector2(-400, 200)), _foe(Vector2(-420, -200))]
	pairs.pair(a, b)
	pairs.left = 0.0
	others[0].attack.state = EnemyAttack.State.WINDUP
	var clock := [0.0, 0.0]
	var t := _run(8.0, func() -> bool:
		for i in 2:
			var o := others[i]
			o.attack.hold_left = maxf(0.0, o.attack.hold_left - DT)
			clock[i] += DT
			if o.attack.state == EnemyAttack.State.WINDUP and clock[i] > 1.0:
				o.attack.state = EnemyAttack.State.READY
				clock[i] = 0.0
			elif o.attack.state == EnemyAttack.State.READY and o.attack.hold_left <= 0.0 and (i == 0 or clock[0] > 0.5):
				o.attack.state = EnemyAttack.State.WINDUP
				clock[i] = 0.0
		return pairs.step == FoePairs.Step.CALL)
	assert_int(pairs.step).override_failure_message("외칠 차례가 온다").is_equal(FoePairs.Step.CALL)
	assert_float(t).override_failure_message("기다린 뒤 막아서 온 것 (%.1f초)" % t).is_between(pairs.data.quiet_wait, pairs.data.quiet_wait + pairs.data.give_up)
	for o in others:
		o.free()


## 외친 뒤 막지 않는 대장이 예고를 내면 몰이는 그것이 끝난 뒤 시작한다. 끝내 안 비면 버리지 않고 retry초 뒤 다시.
func test_the_herd_waits_after_the_shout_and_tries_again() -> void:
	var other := _foe(Vector2(-400, 200))
	pairs.pair(a, b)
	_run(8.0, func() -> bool: return pairs.step == FoePairs.Step.CALL)
	other.attack.state = EnemyAttack.State.WINDUP
	_run(pairs.data.call_time + 0.5)
	assert_int(pairs.step).override_failure_message("예고 둘이 겹치지 않는다").is_equal(FoePairs.Step.CALL)
	_run(pairs.data.give_up + 0.2, func() -> bool: return pairs.step == FoePairs.Step.REST)
	assert_int(pairs.delayed).is_equal(1)
	other.attack.state = EnemyAttack.State.READY
	_run(pairs.data.retry + 0.3, func() -> bool: return pairs.step == FoePairs.Step.CALL)
	assert_int(pairs.step).override_failure_message("짧게 쉬고 다시 외친다").is_equal(FoePairs.Step.CALL)
	other.free()
