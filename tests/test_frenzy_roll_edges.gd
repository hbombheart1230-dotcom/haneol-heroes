extends GdUnitTestSuite
## '광폭 시점' 무작위 (FrenzyRoll)의 가장자리 (Codex 12-22): ① 공격 중 문턱을 넘어 갈아 끼우기를 미룬 동안엔 아직 죽지 않는다 —
## 외침·채움이 실제로 시작될 때 풀린다. 어떤 길로든 풀려서 영영 못 죽는 대장은 없다. ② 문턱에서 되돌린 만큼 맞은 피해(applied)도 준다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	var d := (load(FrenzyRoll.PATH) as FrenzyRollData).duplicate() as FrenzyRollData
	d.on = true
	FrenzyRoll.override = d
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 120)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	FrenzyRoll.override = null
	EnemyAttack.active_windups = 0
	BossSim.reset_globals()


func _boss() -> Enemy:
	var e: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	e.set_physics_process(false)
	e.target = player
	e.phase_invuln = 0.0
	assert_bool(FrenzyRoll.applies(e)).is_true()
	assert_bool(e.health.killable).is_false()
	return e


func _cross(e: Enemy) -> void:
	e.health.current = FrenzyRoll.floor_hp(FrenzyRoll.line(e), e.health.max)
	assert_bool(BossFrenzy.check(e, e.health.percent())).is_true()


func test_waiting_swap_keeps_boss_alive_until_roar() -> void:
	var e := _boss()
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	_cross(e)
	assert_bool(e.has_meta(BossFrenzy.PENDING)).is_true()
	assert_bool(e.health.killable).is_false()  # 전환 대기 중: 아직 못 죽는다 (외침·채움 전)
	e.attack.state = EnemyAttack.State.READY
	BossFrenzy.tick(e)
	assert_bool(e.has_meta(BossFrenzy.PENDING)).is_false()
	assert_bool(e.health.killable).is_true()  # 갈아 끼움 = 외침 시작: 이제 죽을 수 있다


func test_ready_boss_is_killable_at_once() -> void:
	var e := _boss()
	_cross(e)
	assert_bool(e.has_meta(BossFrenzy.PENDING)).is_false()
	assert_bool(e.health.killable).is_true()


func test_phase_swap_path_releases() -> void:
	var e := _boss()
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	_cross(e)
	BossFrenzy.phase_swapped(e)  # 단계 넘김이 광폭 사본을 대신 걸었다
	assert_bool(e.health.killable).is_true()


## 미룸이 외침 없이 사라져도 (그로기·필살·소환·연출이 끼어든 길) 다음 틱에 풀린다 — 영영 못 죽는 대장 없음.
func test_lost_pending_still_releases_next_tick() -> void:
	var e := _boss()
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	_cross(e)
	e.remove_meta(BossFrenzy.PENDING)
	BossFrenzy.tick(e)
	assert_bool(e.health.killable).is_true()


func test_stunned_or_groggy_boss_still_releases() -> void:
	var e := _boss()
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	_cross(e)
	BossBreak.open(e)  # 예고 중 깨짐은 친 뒤에 열린다 (SwingThrough): 예고는 끝까지 간다
	BossFrenzy.tick(e)
	assert_bool(e.health.killable).is_false()  # 아직 휘두르는 중: 그대로 기다림
	e.attack.cancel()  # 휘두름이 끝나 무력화가 열리며 공격이 끊긴 것과 같은 상태 (READY)
	e._stun_left = 3.0  # 기절해 있어도
	BossFrenzy.tick(e)
	assert_bool(e.has_meta(BossFrenzy.PENDING)).is_false()
	assert_bool(e.health.killable).is_true()  # 다음 틱에 갈아 끼우고 외침 → 풀림


func test_overkill_at_the_line_is_not_counted() -> void:
	var e := _boss()
	e.set_meta(FrenzyRoll.LINE, 0.3)  # 뽑힌 문턱이 낮으면 (10%) 문턱 체력이 180보다 작아 셈이 달라진다: 시험은 30%로 고정
	var fl := FrenzyRoll.floor_hp(FrenzyRoll.line(e), e.health.max)
	assert_int(fl).is_greater(180)
	e.health.current = fl - 180  # 문턱 위 +200에서 380짜리 한 방 → 180은 되돌려진다
	EnemyDamage.on_damaged(e, 380)
	assert_int(e.health.current).is_equal(fl)
	assert_int(e._last_damage).is_equal(200)  # 게이지·피해 글자에 넘친 몫이 안 들어간다
	assert_int(FrenzyRoll.hold(e, 50)).is_equal(50)  # 광폭 뒤·문턱 위: 그대로
