extends GdUnitTestSuite
## 지옥 '함께 싸우기' 정예·중간 합 (MidTeam, 메인 12-05 '가'): 둘째 예고는 반 박자 늦게 피할 쪽에, 늘 빠질 길 하나는 남김.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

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
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	MidTeam._next_call = 0.0
	BossSim.reset_globals()
	EnemyAttack.active_windups = 0


func _spawn(id: String, at: Vector2, mode: int) -> Enemy:
	sp.difficulty_mode = mode
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.set_physics_process(false)
	return e


func test_regions() -> void:
	var circle := [0, Vector2.ZERO, Vector2.RIGHT, 100.0, 0.0]
	assert_bool(MidTeam.inside(circle, Vector2(110, 0), 22.0)).is_true()
	assert_bool(MidTeam.inside(circle, Vector2(130, 0), 22.0)).is_false()
	var cone := [1, Vector2.ZERO, Vector2.RIGHT, 200.0, deg_to_rad(30.0)]
	assert_bool(MidTeam.inside(cone, Vector2(150, 20), 0.0)).is_true()
	assert_bool(MidTeam.inside(cone, Vector2(-150, 0), 0.0)).is_false()
	var lane := [2, Vector2.ZERO, Vector2.RIGHT, 600.0, 14.0]
	assert_bool(MidTeam.inside(lane, Vector2(300, 30), 22.0)).is_true()
	assert_bool(MidTeam.inside(lane, Vector2(300, 40), 22.0)).is_false()


func test_escape_always_left_or_refused() -> void:
	var d := MidTeamData.get_default()
	var hero := Vector2.ZERO
	var huge := [0, hero, Vector2.RIGHT, 400.0, 0.0]
	assert_bool(MidTeam.escape_left(hero, [huge], d)).is_false()  # 다 막힘 → 옮기지 않는다
	var left := [0, Vector2(-120, 0), Vector2.RIGHT, 100.0, 0.0]
	var mid := [0, hero, Vector2.RIGHT, 60.0, 0.0]
	assert_bool(MidTeam.escape_left(hero, [left, mid], d)).is_true()  # 오른쪽이 빈다
	var walls := PackedVector2Array([Vector2(-200, -40), Vector2(10, -40), Vector2(10, 40), Vector2(-200, 40)])
	assert_bool(MidTeam.escape_left(hero, [left, mid], d, walls)).is_false()  # 오른쪽은 벽 밖 → 빠질 곳 아님


func test_hell_partner_lands_on_dodge_side_with_escape() -> void:
	player.global_position = Vector2.ZERO
	var first := _spawn("waegun_elite", Vector2(0, -150), 2)
	var second := _spawn("waegun_gunner_captain", Vector2(200, -300), 2)
	second.attack.set("_cooldown", 3.0)
	first.attack.set("_cooldown", 0.0)
	assert_bool(first.attack.begin_windup(first.global_position, player)).is_true()
	EnemyActions.on_windup(first)
	assert_bool(second.has_meta(MidTeam.CUE)).is_true()
	assert_float(second.attack.cooldown_left()).is_less_equal(MidTeamData.get_default().delay + 0.001)  # 반 박자 뒤 겨눔
	second.attack.set("_cooldown", 0.0)
	assert_bool(second.attack.begin_windup(second.global_position, player)).is_true()
	EnemyActions.on_windup(second)
	var aim_hit := MidTeam.region_of(second)
	assert_bool(MidTeam.inside(aim_hit, player.global_position, 0.0)).is_false()  # 영웅 자리가 아니라 옆
	assert_bool(MidTeam.escape_left(player.global_position, [MidTeam.region_of(first), aim_hit], MidTeamData.get_default())).is_true()
	first.attack.cancel()
	second.attack.cancel()


func test_normal_and_hard_do_nothing() -> void:
	player.global_position = Vector2.ZERO
	for mode in [0, 1]:
		var first := _spawn("waegun_elite", Vector2(0, -150), mode)
		var second := _spawn("waegun_gunner_captain", Vector2(200, -300), mode)
		first.attack.set("_cooldown", 0.0)
		first.attack.begin_windup(first.global_position, player)
		EnemyActions.on_windup(first)
		assert_bool(second.has_meta(MidTeam.CUE)).is_false()
		first.attack.cancel()


func test_trios_have_team_play() -> void:
	for id in ["waegun_elite", "waegun_gunner_captain", "waegun_drummer", "elite_warrior", "khitan_bow_captain", "khitan_shaman",
			"jurchen_elite", "jurchen_bow_captain", "jurchen_horn", "cc_mantis", "cc_hopper_captain", "cc_beetle_drummer"]:
		assert_bool((load("res://data/enemies/%s.tres" % id) as EnemyData).team_play).override_failure_message(id).is_true()
	assert_bool((load("res://data/enemies/waegun_soldier.tres") as EnemyData).team_play).is_false()


func test_one_pair_at_a_time_and_no_chain_calls() -> void:
	player.global_position = Vector2.ZERO
	var a := _spawn("waegun_elite", Vector2(0, -150), 2)
	var b := _spawn("waegun_gunner_captain", Vector2(200, -300), 2)
	var c := _spawn("jurchen_bow_captain", Vector2(-200, -300), 2)
	a.attack.set("_cooldown", 0.0)
	a.attack.begin_windup(a.global_position, player)
	EnemyActions.on_windup(a)
	var called := int(b.has_meta(MidTeam.CUE)) + int(c.has_meta(MidTeam.CUE))
	assert_int(called).is_equal(1)
	b.remove_meta(MidTeam.CUE)
	c.remove_meta(MidTeam.CUE)
	c.attack.set("_cooldown", 0.0)
	c.attack.begin_windup(c.global_position, player)
	EnemyActions.on_windup(c)  # 4초 안 = 다른 짝 못 부름
	assert_bool(b.has_meta(MidTeam.CUE) or a.has_meta(MidTeam.CUE)).is_false()
	a.attack.cancel()
	c.attack.cancel()


func test_unmodeled_attacks_only_keep_timing() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	d.leap = true
	assert_bool(MidTeam.movable(EnemyAttack.new(d))).is_false()  # 뛰기: 그림자가 영웅을 따라가 옮겨도 소용없음
	var d2 := EnemyAttackData.new()
	d2.kind = EnemyAttackData.Kind.THRUST
	d2.length = 280.0
	d2.width = 70.0
	var t := EnemyAttack.new(d2)
	t.aim_origin = Vector2.ZERO
	t.aim_dir = Vector2.RIGHT
	var reg := MidTeam._region(t, Vector2.ZERO, Vector2(100, 0), Vector2.RIGHT)
	assert_bool(MidTeam.inside(reg, Vector2(250, 0), 0.0)).is_true()  # 찌르기는 띠
	assert_bool(MidTeam.inside(reg, Vector2(250, 60), 0.0)).is_false()


func test_unmodeled_first_keeps_aim_without_error() -> void:  # 첫 예고를 다 못 그리면 (빈 영역) 둘째는 박자만, 겨눔 그대로 (통합 12-06)
	player.global_position = Vector2.ZERO
	var second := _spawn("waegun_gunner_captain", Vector2(200, -300), 2)
	second.set_meta(MidTeam.CUE, [EnemyAttack.now_sec(), []])
	second.attack.set("_cooldown", 0.0)
	assert_bool(second.attack.begin_windup(second.global_position, player)).is_true()
	var before: Vector2 = second.attack.target_point
	EnemyActions.on_windup(second)
	assert_bool(second.has_meta(MidTeam.CUE)).is_false()
	assert_vector(second.attack.target_point).is_equal(before)
	second.attack.cancel()
