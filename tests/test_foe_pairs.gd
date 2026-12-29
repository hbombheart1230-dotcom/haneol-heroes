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
	_run(1.0)
	assert_bool(pairs.paired(a)).override_failure_message("첫 전장의 보통에는 짝이 없다").is_false()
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
	assert_object(pairs.moves.sized(d.herd, a)).is_not_same(d.herd)
	assert_int(pairs.moves.sized(d.herd, a).damage).is_equal(d.herd.damage)
	a.attack.patterns[0].set_meta(StatBands.BAND, 1.5)
	assert_int(pairs.moves.sized(d.herd, a).damage).is_equal(roundi(d.herd.damage * 1.5))
	assert_object(pairs.moves.sized(d.herd, a)).is_same(pairs.moves.sized(d.herd, a))
	a.attack.patterns[0].remove_meta(StatBands.BAND)
	var boss: EnemyData = load("res://data/enemies/waegun_commander.tres")
	assert_bool(FoePairs.fits(boss)).is_false()
	assert_bool(FoePairs.fits(boss, true)).is_true()
	assert_bool(pairs._bosses()).is_false()
	FoeHunt._active = true
	assert_bool(pairs._bosses()).is_true()


## 협공 사이 쉼만 난이도를 따른다 (보통 9 · 어려움 7 · 지옥 5초, 메인 12-27). 쉬는 동안엔 다른 적을 안 막고, 협공 중엔 어느 난이도든 막는다.
func test_harder_modes_only_shorten_the_rest_between_pincers() -> void:
	var third := _foe(Vector2(-300, 200))
	for row: Array in [[0, 9.0], [1, 7.0], [2, 5.0]]:
		sp.difficulty_mode = row[0]
		pairs.pair(a, b)
		var done := pairs.done
		assert_float(pairs.left).is_equal(pairs.data.first_wait)
		var held := true
		_run(20.0, func() -> bool:
			if pairs.live():
				held = held and third.attack.hold_left > 0.0
			return pairs.done > done)
		assert_int(pairs.done).override_failure_message("난이도 %d" % row[0]).is_equal(done + 1)
		assert_bool(held).override_failure_message("난이도 %d: 협공 중 다른 적이 풀렸다" % row[0]).is_true()
		assert_float(pairs.left).override_failure_message("난이도 %d" % row[0]).is_equal(row[1])
		third.attack.hold_left = 0.0
		_run(1.0)
		assert_float(third.attack.hold_left).is_equal(0.0)
		for e: Enemy in [a, b]:
			e.attack.state = EnemyAttack.State.READY
			e.attack.hold_left = 0.0


## 묶어 놓고 협공으로 때리지 않는다 (본편·사냥 모두, 메인 12-27): 묶인 동안과 풀린 뒤 0.8초는 시작하지 않고, 도는 중에 묶이면 거둔다.
func test_no_pincer_while_the_hero_is_bound_or_just_freed() -> void:
	pairs.pair(a, b)
	pairs.left = 0.0
	player.cc_guard.root(a, 1.0, 0.0)
	_run(0.5)
	assert_bool(pairs.live()).override_failure_message("묶인 영웅에게 협공을 시작했다").is_false()
	player.cc_guard.free_root()
	_run(pairs.data.after_bound - 0.1)
	assert_bool(pairs.live()).override_failure_message("풀리자마자 협공을 시작했다").is_false()
	_run(0.2)
	assert_bool(pairs.live()).is_true()
	_run(3.0, func() -> bool: return pairs.step == FoePairs.Step.HERD)
	assert_int(a.attack.state).is_equal(EnemyAttack.State.WINDUP)
	player.cc_guard = CcGuard.new()  # 영웅 틱이 멈춰 있어 앞 묶기의 버팀이 안 흐른다
	assert_bool(player.cc_guard.root(b, 1.0, 0.0)).is_true()
	var hp := player.health.current
	_run(0.3)
	assert_bool(pairs.live()).override_failure_message("도는 중에 묶였는데 협공이 이어졌다").is_false()
	assert_int(a.attack.state).is_equal(EnemyAttack.State.READY)
	assert_int(player.health.current).is_equal(hp)


## 협공이 맞아 영웅이 날아가면 끝난 협공이다: 쉼을 다 쉰다 (미룸 2초로 치면 맞을수록 자주 온다, 독립 검토 12-27).
func test_a_landed_pincer_still_takes_its_full_rest() -> void:
	for mode in 3:
		sp.difficulty_mode = mode
		for late: bool in [false, true]:
			pairs.pair(a, b)
			pairs.left = 0.0
			pairs.free_for = 99.0
			var done := pairs.done
			_run(6.0, func() -> bool: return pairs.step == (FoePairs.Step.AMBUSH if late else FoePairs.Step.HERD))
			var who := b if late else a
			who.attack.strikes += 1  # 맞았다 → 날아감
			player.knock.start(HeroKnockData.Knock.FLY, Vector2.DOWN, HeroKnockData.new())
			pairs.tick(DT)
			assert_bool(pairs.live()).is_false()
			assert_float(pairs.left).override_failure_message("난이도 %d 짝 차례 %s" % [mode, late]).is_equal(pairs.data.every(mode))
			assert_int(pairs.done).is_equal(done + int(late))
			player.knock = HeroKnock.new()
			for e: Enemy in [a, b]:
				e.attack.cancel()
				e.attack.state = EnemyAttack.State.READY
				e.attack.hold_left = 0.0


## 외치는 그림이 없는 중장이 몰이여도 없는 동작을 틀라고 하지 않는다 (12-28: 0.6초 내내 오류가 기록을 채웠다). 있는 적은 외친다.
func test_shout_pose_only_when_the_sheet_has_it() -> void:
	var seen := {}
	for f in ["waegun_captain", "jurchen_archer", "jurchen_elite"]:
		var path := "res://data/enemies/%s.tres" % f
		var e := sp.spawn_at(load(path) as EnemyData, Vector2(-500, 500))
		e.set_physics_process(false)
		var has: bool = e.data.sprite_sheet != null and e.data.sprite_sheet.has_anim("shout")
		pairs.herder = e
		pairs.waiter = a
		FoePairLook.called(pairs, player)
		assert_str(EnemySprite.pose_anim(e)).override_failure_message(f).is_equal("shout" if has else "")
		seen[has] = true
		e.free()
	assert_bool(seen.has(true)).is_true()
	assert_bool(seen.has(false)).override_failure_message("외치는 그림이 없는 적이 하나는 있어야 이 시험이 뜻이 있다").is_true()
