extends GdUnitTestSuite
## 바닥 예고 보이기 난이도별 (TellShowData, 2026-12-02 결정 2번 미리 깔기): 기본은 모두 '지금' (게임 그대로).
## 가 = 바닥 예고 없음, 나 = 예고 짧게, 다 = 맞기 마지막 0.4초만. 몸짓만으로 못 읽는 공격은 always_floor로 남긴다.

const HEAVY := preload("res://data/enemies/heavy.tres")


func after_test() -> void:
	TellShowData._cached = null
	EnemyAttack.active_windups = 0


func _rec() -> TellShowData:
	var d := TellShowData.get_default().duplicate() as TellShowData
	d.mode_by_level = PackedInt32Array([0, 3, 1])  # 추천: 보통 지금, 어려움 다, 지옥 가
	TellShowData._cached = d
	return d


func _windup(level: int) -> EnemyAttack:
	var p: Player = auto_free(Player.new())
	var a := EnemyAttack.new(HEAVY.attack, 0.0)
	a.tell_level = level
	assert_bool(a.begin_windup(Vector2.ZERO, p)).is_true()
	return a


## 들어간 값 (2026-12-02 사용자: 추천대로): 보통 지금 그대로, 어려움 다, 지옥 가(몸짓 손질 포함).
func test_chosen_levels_are_in() -> void:
	var d := TellShowData.get_default()
	assert_array(Array(d.mode_by_level)).is_equal([TellShowData.Mode.NOW, TellShowData.Mode.LATE, TellShowData.Mode.NONE])


## 모드를 비우면 (칸 기본값) 게임 그대로.
func test_empty_modes_keep_the_game_as_it_is() -> void:
	var d := TellShowData.new()
	assert_int(d.mode_by_level.size()).is_equal(0)
	for level in 3:
		var a := _windup(level)
		assert_bool(d.floor_visible(a, level)).is_true()
		assert_float(a.windup_left()).is_equal_approx(HEAVY.attack.windup, 0.0001)


func test_recommended_levels() -> void:
	var d := _rec()
	var normal := _windup(0)
	assert_bool(d.floor_visible(normal, 0)).is_true()
	var hard := _windup(1)  # 다: 마지막 0.4초만
	assert_bool(d.floor_visible(hard, 1)).is_false()
	hard.tick(HEAVY.attack.windup - 0.3, Vector2.ZERO, null)
	assert_bool(d.floor_visible(hard, 1)).is_true()
	var hell := _windup(2)  # 가: 바닥 예고 없음
	assert_bool(d.floor_visible(hell, 2)).is_false()
	d.always_floor = PackedStringArray([HEAVY.attack.resource_path])  # 몸짓만으로 못 읽는 공격은 남긴다
	assert_bool(d.floor_visible(hell, 2)).is_true()


func test_short_mode_shortens_the_windup_with_a_floor() -> void:
	var d := _rec()
	d.mode_by_level = PackedInt32Array([0, 2, 2])
	var a := _windup(1)
	assert_float(a.windup_left()).is_equal_approx(maxf(HEAVY.attack.windup * d.short_mult, minf(d.short_min, HEAVY.attack.windup)), 0.0001)
	var x := EnemyAttackData.new()
	x.windup = 0.5
	assert_float(d.windup_for(x, 1)).is_equal_approx(0.5, 0.0001)  # 0.3이 아니라 바닥 (0.6, 이미 더 짧으면 그대로)
	x.windup = 0.2
	assert_float(d.windup_for(x, 1)).is_equal_approx(0.2, 0.0001)  # 이미 짧으면 그대로
	assert_float(d.windup_for(x, 0)).is_equal_approx(0.2, 0.0001)


func test_both_draw_paths_and_the_enemy_level_are_wired() -> void:
	assert_bool(FileAccess.get_file_as_string("res://scripts/combat/enemy_art.gd").contains("floor_visible(a, a.tell_level)")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://scripts/combat/ranged_telegraph_layer.gd").contains("floor_visible(e.attack, e.attack.tell_level)")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://scripts/combat/enemy_melee_context.gd").contains("attack.tell_level = e.difficulty_mode")).is_true()


## 스포너가 난이도를 넣는 순간 공격에도 (첫 예고부터).
func test_difficulty_reaches_the_attack_at_once() -> void:
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = HEAVY
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.difficulty_level = 4  # 똑똑함 단계 (지도 걸음 + 난이도 덤)는 예고 보이기와 상관없음
	e.difficulty_mode = 1
	assert_int(e.attack.tell_level).is_equal(1)
	EnemyMeleeContext.apply(e)
	assert_int(e.attack.tell_level).is_equal(1)  # 매 틱 다시 넣을 때도 고른 난이도


## 스포너를 거쳐도: 보통에서 똑똑함 단계가 올라가도(원정·지도 걸음) 예고는 보통 그대로 (검토 3af79dbd).
func test_spawner_uses_the_chosen_difficulty_not_smarts() -> void:
	var sp := EnemySpawner.new()
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	var p: Player = auto_free(Player.new())
	add_child(p)
	sp.target = p
	add_child(auto_free(sp))
	sp.set_process(false)
	sp.set_physics_process(false)
	for c in [[0, 2], [1, 4], [2, 5]]:  # [고른 난이도, 똑똑함 단계]
		sp.difficulty_mode = c[0]
		sp.difficulty_level = c[1]
		var e := sp.spawn_at(HEAVY, Vector2(300, 0))
		assert_int(e.attack.tell_level).is_equal(c[0])


## 몸짓 손질 ①~④는 '가'에서만: 보통·지금·다에서는 그대로.
func test_body_cues_change_only_in_no_floor_mode() -> void:
	var d := _rec()  # [지금, 다, 가]
	var ai := Enemy.ai_data()
	for level in [0, 1]:
		assert_float(d.flash_time_for(level, ai.strike_flash_time)).is_equal(ai.strike_flash_time)
		assert_float(d.shake_px_for(level, ai.windup_shake_px)).is_equal(ai.windup_shake_px)
		assert_str(String(d.windup_sfx_for(HEAVY.attack, level))).is_empty()
	assert_float(d.flash_time_for(2, ai.strike_flash_time)).is_equal(d.flash_time)  # ③ 더 일찍
	assert_float(d.shake_px_for(2, ai.windup_shake_px)).is_equal(d.shake_px)  # ③ 더 세게
	assert_float(d.shake_px_for(2, 0.0)).is_equal(0.0)  # 떨림을 끈 데이터면 그대로 끔
	assert_str(String(d.windup_sfx_for(HEAVY.attack, 2))).is_empty()  # ② 종류별 예고 소리는 없앴다 (사용자 37)


## ② 지옥은 치기 전 소리가 없다 (사용자 37 "예고 소리 빼"). 공격에 따로 정한 소리(총 장전)는 나고, 보통·어려움은 예고음 하나 그대로.
func test_hell_tells_are_silent_unless_the_attack_has_its_own() -> void:
	assert_dict(TellShowData.get_default().kind_sfx).is_empty()
	for kind: int in EnemyAttackData.Kind.values():
		var d := EnemyAttackData.new()
		d.kind = kind
		for level in [0, 1]:
			assert_str(String(EnemyActions.windup_sound(d, level))).is_equal("e_windup")
		assert_str(String(EnemyActions.windup_sound(d, 2))).override_failure_message(str(kind)).is_empty()
		d.windup_sfx = &"e_gun_windup"
		for level in 3:
			assert_str(String(EnemyActions.windup_sound(d, level))).is_equal("e_gun_windup")


## ⑤ 가에서도 바닥 예고를 남기는 규칙: 일제 사격·짧은 예고·사격·큰 충격파·당기기·묶기·대장군 충격파.
func test_keep_floor_rules() -> void:
	var d := _rec()
	var x := EnemyAttackData.new()
	x.kind = EnemyAttackData.Kind.SLAM
	x.windup = 1.0
	assert_bool(d.keeps_floor(x)).is_false()
	var cases := []
	var v := x.duplicate() as EnemyAttackData
	v.volley = true
	cases.append(v)
	var s := x.duplicate() as EnemyAttackData
	s.windup = 0.45
	cases.append(s)
	var sh := x.duplicate() as EnemyAttackData
	sh.kind = EnemyAttackData.Kind.SHOOT
	cases.append(sh)
	var big := x.duplicate() as EnemyAttackData
	big.kind = EnemyAttackData.Kind.SHOCKWAVE
	big.radius = 320.0
	cases.append(big)
	var pull := x.duplicate() as EnemyAttackData
	pull.kind = EnemyAttackData.Kind.PULL
	cases.append(pull)
	var root := x.duplicate() as EnemyAttackData
	root.root_time = 1.0
	cases.append(root)
	for c: EnemyAttackData in cases:
		assert_bool(d.keeps_floor(c)).is_true()
	var follow := big.duplicate() as EnemyAttackData
	follow.radius = 250.0  # 한산 우두머리 이어치기 충격파 (이름 없이 크기로)
	assert_bool(d.keeps_floor(follow)).is_true()
	var small := big.duplicate() as EnemyAttackData
	small.radius = 220.0
	assert_bool(d.keeps_floor(small)).is_false()
	var boss := (load("res://data/enemies/waegun_commander.tres") as EnemyData)
	assert_bool(d.keeps_floor(boss.boss_feel.big_beat.attack)).is_true()  # ④ 칼바람 쓸기 고리 (기술 4개 12-13: 충격파는 필살로)
	var shock: EnemyAttackData = boss.boss_feel.draw_pool.skills[1].follow_up  # 뽑기 먼 돌진 뒤 충격파 (250)
	assert_int(shock.kind).is_equal(EnemyAttackData.Kind.SHOCKWAVE)
	assert_bool(d.keeps_floor(shock)).is_true()


## ① 가에서 가벼운 잡몹은 앞질러 겨누지 않는다 (어려움 다에서는 그대로).
func test_no_lead_aim_in_no_floor_mode() -> void:
	_rec()
	var chaser := load("res://data/enemies/chaser.tres") as EnemyData
	var ks := []
	for level in [1, 2]:
		var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
		e.data = chaser
		add_child(auto_free(e))
		e.set_physics_process(false)
		e.difficulty_level = level
		e.difficulty_mode = level  # 예고 보이기는 고른 난이도로
		EnemyMeleeContext.apply(e)
		ks.append(e.attack.lead_k)
	assert_float(ks[1]).is_equal(0.0)
	if EnemyAIData.on(Enemy.ai_data().lead_aim_level, 1):
		assert_float(ks[0]).is_equal(Enemy.ai_data().lead_aim_k)  # 어려움(다)에서는 그대로 앞질러 겨눈다


class Rim extends Node2D:
	var e: Enemy

	func _draw() -> void:
		EnemyArt.telegraph_part(e, self, EnemyArt.RIM)


## ④ 가에서 SLAM은 큰 원 대신 과녁 점을 그린다 (오류 없이).
func test_slam_mark_draws_in_no_floor_mode() -> void:
	_rec()
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = HEAVY
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.difficulty_level = 2
	var p: Player = auto_free(Player.new())
	assert_bool(e.attack.begin_windup(e.global_position, p)).is_true()
	var r: Rim = auto_free(Rim.new())
	r.e = e
	add_child(r)
	r.queue_redraw()
	await get_tree().process_frame
	assert_bool(FileAccess.get_file_as_string("res://scripts/combat/enemy_art.gd").contains("_slam_mark(c, e.to_local(LockCue.spot(a) if tracked else a.target_point)")).is_true()
