extends GdUnitTestSuite
## 광폭 중 부르기 (FrenzySummons, 시험판 9 "몹 막 불러, 대형도 막 불러, 정하지 말고"): 켜지는 순간과 summon_every초마다
## 무대 물결에서 잡몹 무리·원거리 대형을 무작위로. 동시 수 상한(max_extra)·먹 번짐 예고(warn_spawn)는 지킨다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSSES := ["res://data/enemies/waegun_commander.tres", "res://data/enemies/boss_general.tres",
	"res://data/enemies/jurchen_chieftain.tres", "res://data/enemies/cc_frog.tres"]

var sp: EnemySpawner
var player: Player


func before_test() -> void:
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
	sp.rng.seed = 5
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()


func _boss(path: String) -> Enemy:
	var d := load(path) as EnemyData
	sp.boss_data = d
	var st := SimBuild.stage_of(d)
	sp.set_meta(FrenzySummons.POOL, st.waves)
	var e := sp.spawn_boss()
	e.set_physics_process(false)
	return e


func test_every_boss_calls_from_its_stage() -> void:
	for path: String in BOSSES:
		var d := load(path) as EnemyData
		var f := d.boss_feel.frenzy
		assert_float(f.summon_every).override_failure_message(path).is_greater(0.0)
		var st := SimBuild.stage_of(d)
		assert_object(st).override_failure_message(path).is_not_null()
		assert_int(st.waves.waves.size()).is_greater(0)


func test_nothing_before_frenzy_then_at_once_and_every_n_seconds() -> void:
	var e := _boss(BOSSES[0])
	var f := BossFrenzy.data_of(e)
	FrenzySummons.tick(e, sp, 0.1)
	assert_int(FrenzySummons.extra_alive(e, sp)).is_equal(0)  # 광폭 전엔 없음
	BossFrenzy.check(e, 0.2)
	FrenzySummons.tick(e, sp, 0.016)
	var first := FrenzySummons.extra_alive(e, sp)
	assert_int(first).is_greater(0)  # 켜지는 순간 바로
	assert_float(float(e.get_meta(FrenzySummons.TIMER))).is_equal_approx(f.summon_every, 0.02)
	FrenzySummons.tick(e, sp, f.summon_every * 0.5)
	assert_int(FrenzySummons.extra_alive(e, sp)).is_equal(first)  # 아직
	FrenzySummons.tick(e, sp, f.summon_every * 0.6)
	assert_int(FrenzySummons.extra_alive(e, sp)).is_greater_equal(first)  # 다음 부르기 (상한까지)


func test_cap_is_kept() -> void:
	var e := _boss(BOSSES[0])
	var f := BossFrenzy.data_of(e)
	BossFrenzy.check(e, 0.2)
	for i in 10:
		FrenzySummons.call_once(e, sp, f)
	assert_int(FrenzySummons.extra_alive(e, sp)).is_less_equal(f.max_extra)
	assert_int(FrenzySummons.call_once(e, sp, f)).is_equal(0)  # 꽉 차면 안 부른다


func test_picks_vary_with_the_seed() -> void:
	var seen := {}
	for s in 8:
		before_test()
		sp.rng.seed = 100 + s
		var e := _boss(BOSSES[0])
		var f := BossFrenzy.data_of(e)
		BossFrenzy.check(e, 0.2)
		var n := FrenzySummons.call_once(e, sp, f)
		var first := Vector2.INF
		for c in sp.get_children():
			if c is SpawnWarning:
				first = (c as SpawnWarning).position.snapped(Vector2(40, 40))
				break
		seen["%d:%d:%s" % [n, sp.formations.size(), str(first)]] = true  # 몇 마리·대형 여부·자리
	assert_int(seen.size()).override_failure_message(str(seen.keys())).is_greater(1)  # 고정된 무리가 아니다


func test_formation_only_when_none_alive() -> void:
	var e := _boss(BOSSES[0])
	var f := BossFrenzy.data_of(e).duplicate() as BossFrenzyData
	f.formation_chance = 1.0
	f.max_extra = 99
	BossFrenzy.check(e, 0.2)
	FrenzySummons.call_once(e, sp, f)
	assert_int(sp.formations.size()).is_equal(1)
	FrenzySummons.call_once(e, sp, f)  # 살아 있는 대형이 있으면 무리로
	assert_int(sp.formations.size()).is_equal(1)
