extends GdUnitTestSuite
## 떨어지는 것 보여 주기 (SlamWeightData.falls, 사용자 2026-12-04 개구리 '빨간 낙인' 가안): 초충도 개구리·한산 수군 장수의
## 원 내려찍기는 낙관(빨간 도장) 대신 무엇이 떨어지는지 — 그림자(몸이 덮침)·침 방울·깃대·단지. 원이 있는 내려찍기는 모두 낙관이 꺼진다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const FROG := "res://data/enemies/cc_frog.tres"
const COMMANDER := "res://data/enemies/waegun_commander.tres"

var player: Player
var sp: EnemySpawner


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
	EnemyAttack.active_windups = 0


func _all(d: EnemyData) -> Array:
	var out: Array = []
	var lists: Array = [d.patterns, [d.attack] if d.attack else []]
	for ph in d.phases:
		lists.append((ph as BossPhaseData).patterns)
	if d.boss_feel and d.boss_feel.draw_pool:
		lists.append(d.boss_feel.draw_pool.skills)
	for l in lists:
		for a in l:
			var x: EnemyAttackData = a
			while x and not out.has(x):
				out.append(x)
				x = x.follow_up
	return out


func test_seals_are_off_and_body_slams_show_what_falls() -> void:
	assert_float(TelegraphStyleData.default().stamp_flash_alpha).is_equal(0.0)  # 낙관 모두 끔 (부채꼴·띠까지)
	var want := {"Fr_slam": SlamWeightData.Falls.SHADOW, "Fr_slam_combo": SlamWeightData.Falls.SHADOW,
		"Fr_spit": SlamWeightData.Falls.DROP, "Fr_spit_combo": SlamWeightData.Falls.DROP, "Boss_flag": SlamWeightData.Falls.POLE}
	var seen := {}
	for path in [FROG, COMMANDER]:
		for a: EnemyAttackData in _all(load(path) as EnemyData):
			var id := a.resource_path.get_slice("::", 1)
			if want.has(id):
				assert_object(a.drop_weight).override_failure_message(id).is_not_null()
				assert_int(a.drop_weight.falls).override_failure_message(id).is_equal(want[id])
				seen[id] = true
	assert_int(seen.size()).is_equal(want.size())
	var spit: SlamWeightData = load("res://data/combat/slam_spit.tres")
	assert_bool(spit.drop_color.r > 0.55 and spit.drop_color.g < 0.3).is_false()  # 붉은색은 예고 전용


func _weight() -> SlamWeight:
	for c in sp.get_children():
		if c is SlamWeight:
			return c
	return null


func test_spit_drop_flies_from_the_mouth_and_lands_on_the_mark() -> void:
	var e: Enemy = sp.spawn_at(load(FROG), Vector2.ZERO)
	e.set_physics_process(false)
	for a: EnemyAttackData in _all(e.data):
		if a.drop_weight and a.drop_weight.falls == SlamWeightData.Falls.DROP:
			e.attack.data = a
			break
	player.global_position = Vector2(0, 250)
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	SlamWeight.spawn(e)
	var w := _weight()
	assert_object(w).is_not_null()
	w._process(0.0)
	w.set_process(false)  # 손으로 정한 진행이 덮이지 않게 (독립 검토)
	w._k = 0.65
	assert_float(w.fall_height()).is_greater(0.0)  # 날아오는 중
	w._top.queue_redraw()
	w.queue_redraw()
	await get_tree().process_frame  # 방울·그림자 그리다 오류 없이
	SlamWeight.land(e)
	assert_float(w.landed).is_equal(0.0)
	w.queue_redraw()
	await get_tree().process_frame  # 초록 튐


func test_pole_and_shadow_draw_without_errors() -> void:
	for pair in [[COMMANDER, SlamWeightData.Falls.POLE], [FROG, SlamWeightData.Falls.SHADOW]]:
		var e: Enemy = sp.spawn_at(load(pair[0]), Vector2(0, -100))
		e.set_physics_process(false)
		for a: EnemyAttackData in _all(e.data):
			if a.drop_weight and a.drop_weight.falls == pair[1] and a.drop_weight.shadow_alpha.y > 0.0:
				e.attack.data = a
				break
		assert_bool(e.attack.begin_windup(e.global_position, player)).override_failure_message(str(pair)).is_true()
		SlamWeight.spawn(e)
		var w := _weight()
		assert_object(w).is_not_null()
		w._process(0.0)
		w.set_process(false)
		w._k = 0.8
		w._top.queue_redraw()
		await get_tree().process_frame
		w.queue_free()
		e.queue_free()
		await get_tree().process_frame


func test_mark_that_follows_the_hero_moves_the_shadow() -> void:
	var e: Enemy = sp.spawn_at(load(FROG), Vector2.ZERO)
	e.set_physics_process(false)
	for a: EnemyAttackData in _all(e.data):
		if a.drop_weight and a.drop_weight.falls == SlamWeightData.Falls.SHADOW:
			e.attack.data = a
			break
	player.global_position = Vector2(0, 250)
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	SlamWeight.spawn(e)
	var w := _weight()
	e.attack.target_point += Vector2(40, 0)  # 예고가 영웅을 따라감 (땅 파고 덮치기)
	w._process(0.0)
	assert_vector(w.global_position).is_equal(e.attack.target_point)
