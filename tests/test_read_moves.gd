extends GdUnitTestSuite
## 물결 3 정예 수 (ReadMoves, 2026-12-04 메인 A안): 뒤잡기·장치 피하기 순수 움직임, 방패 벽 옆 자리, 내리꽂기(끝 자리 돌진),
## 단계(뒤잡기·내리꽂기 = 어려움, 장치 피하기·방패 벽 = 지옥 전용), 전장 성질이 그 전장 졸병에만 붙는지.

const BACKSTAB := preload("res://data/enemies/traits/v05_backstab.tres")
const AVOID := preload("res://data/enemies/traits/v05_hazard_avoid.tres")
const WALL := preload("res://data/enemies/traits/v05_shield_wall.tres")
const DIVE := preload("res://data/enemies/traits/v05_dash_dive.tres")
## 전장 → (전장 성질 id, 붙는 적 id)
const STAGES := {
	"four_garrisons_1443": ["v05_backstab", "fg_soldier"],  # 12-07 겨울 털옷 여진
	"tsushima_1419": ["v05_hazard_avoid", "tsushima_wako_a"],  # 12-07 왜구 졸병 셋 (성질은 셋 다)
	"silla_relief_400": ["v05_shield_wall", "silla_wae_soldier"],  # 12-07 신라 전용 왜 졸병 (공용 chaser 사본, 방패벽 for_ids에 있음)
	"chochungdo2_garden": ["v05_dash_dive", "cc2_bamboo_mantis"],  # 물결 4·6 대장 (12-08 승급: 1장 사마귀 대장 → 대숲 사마귀 검객)
}

func after_test() -> void:
	BossSim.reset_globals()
	EnemyAttack.active_windups = 0


func test_turned_away_reads_hero_facing() -> void:
	var hero := Vector2.ZERO
	assert_bool(ReadMoves.turned_away(Vector2.RIGHT, hero, Vector2(-200, 0), 100.0)).is_true()  # 바로 등 뒤
	assert_bool(ReadMoves.turned_away(Vector2.RIGHT, hero, Vector2(200, 0), 100.0)).is_false()  # 앞
	assert_bool(ReadMoves.turned_away(Vector2.RIGHT, hero, Vector2(0, 200), 100.0)).is_false()  # 옆 (90°)
	assert_bool(ReadMoves.turned_away(Vector2.ZERO, hero, Vector2(-200, 0), 100.0)).is_false()


func test_backstab_heads_for_the_back_spot_at_same_speed() -> void:
	var dir := Vector2(100, 0)  # 영웅(0,0) 쪽으로 곧장
	var me := Vector2(-250, 120)  # 오른쪽을 보는 영웅의 왼쪽 뒤
	var out := ReadMoves.backstab_dir(dir, me, Vector2.ZERO, Vector2.RIGHT, BACKSTAB)
	assert_float(out.length()).is_equal_approx(dir.length(), 0.01)  # 빠르기 그대로
	var spot := ReadMoves.back_spot(Vector2.ZERO, Vector2.RIGHT, BACKSTAB.backstab_gap)
	assert_vector(spot).is_equal(Vector2(-BACKSTAB.backstab_gap, 0))
	assert_float(out.normalized().dot((spot - me).normalized())).is_greater(0.99)


func test_backstab_leaves_front_far_and_arrived_alone() -> void:
	var dir := Vector2(-100, 0)
	assert_vector(ReadMoves.backstab_dir(dir, Vector2(200, 0), Vector2.ZERO, Vector2.RIGHT, BACKSTAB)).is_equal(dir)  # 영웅이 이쪽을 봄
	assert_vector(ReadMoves.backstab_dir(dir, Vector2(-900, 0), Vector2.ZERO, Vector2.RIGHT, BACKSTAB)).is_equal(dir)  # 멂
	var at := Vector2(-BACKSTAB.backstab_gap, 10)
	assert_vector(ReadMoves.backstab_dir(dir, at, Vector2.ZERO, Vector2.RIGHT, BACKSTAB)).is_equal(dir)  # 이미 등 뒤 자리


func test_avoid_turns_away_from_danger_ahead() -> void:
	var wall := func(p: Vector2) -> bool: return p.x > 50.0 and absf(p.y) < 30.0  # 바로 앞만 위험
	var dir := Vector2(100, 0)
	var out := ReadMoves.avoid_dir(dir, Vector2.ZERO, 70.0, 45.0, 1.0, wall)
	assert_float(out.length()).is_equal_approx(100.0, 0.01)
	assert_bool(wall.call(out.normalized() * 70.0)).is_false()
	assert_float(out.y).is_greater(0.0)  # side +1 쪽 먼저
	assert_float(ReadMoves.avoid_dir(dir, Vector2.ZERO, 70.0, 45.0, -1.0, wall).y).is_less(0.0)  # 반대 마리는 반대쪽
	var clear := func(_p: Vector2) -> bool: return false
	assert_vector(ReadMoves.avoid_dir(dir, Vector2.ZERO, 70.0, 45.0, 1.0, clear)).is_equal(dir)
	var all := func(_p: Vector2) -> bool: return true
	assert_vector(ReadMoves.avoid_dir(dir, Vector2.ZERO, 70.0, 45.0, 1.0, all)).is_equal(dir)  # 다 막히면 그대로 (멈추지 않음)


func test_shield_wall_spreads_sideways_only_when_asked() -> void:
	assert_vector(EnemyTraits.wall_offset(Vector2.ZERO, Vector2(500, 0), 0.0, 1)).is_equal(Vector2.ZERO)  # 한산 방패막이 그대로
	assert_vector(EnemyTraits.wall_offset(Vector2.ZERO, Vector2(500, 0), WALL.wall_spread, 0)).is_equal(Vector2.ZERO)
	var a := EnemyTraits.wall_offset(Vector2.ZERO, Vector2(500, 0), WALL.wall_spread, 1)
	var b := EnemyTraits.wall_offset(Vector2.ZERO, Vector2(500, 0), WALL.wall_spread, -1)
	assert_float(a.x).is_equal_approx(0.0, 0.01)  # 줄에 직각
	assert_float(a.length()).is_equal_approx(WALL.wall_spread, 0.01)
	assert_vector(a + b).is_equal(Vector2.ZERO)


func test_dive_takes_charge_and_slam_default_stays() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CHARGE
	var a := EnemyAttack.new(d)
	assert_bool(GrowthCounters.want_dash_end(a, true, Vector2.ZERO, Vector2(200, 0), 420.0, PackedInt32Array([0, 4]))).is_true()  # 꼴 목록에 돌진이 있으면
	assert_bool(GrowthCounters.want_dash_end(a, true, Vector2.ZERO, Vector2(200, 0), 420.0)).is_false()  # 기본 꼴(내려치기)만이면 돌진은 안 됨
	var cap := load("res://data/enemies/cc_mantis_captain.tres") as EnemyData  # 내리꽂기 = 사마귀 무사의 하나뿐인 공격(내려치기)이 꼴 목록에 듦
	assert_bool(DIVE.dash_end_kinds.has(int(cap.attack.kind))).is_true()


func test_wall_slots_fill_a_line() -> void:
	var slots := [0, 1, 2, 3, 4].map(func(r: int) -> int: return ReadMoves.slot_of_rank(r))
	assert_array(slots).is_equal([0, 1, -1, 2, -2])


func test_levels_hard_reads_hell_together() -> void:
	for t: EnemyTraitData in [BACKSTAB, DIVE]:
		assert_int(t.min_level).override_failure_message(String(t.id)).is_equal(2)  # 어려움 1칸부터
		assert_bool(t.min_mode >= DifficultyGate.HELL).override_failure_message(String(t.id)).is_false()
		assert_int(t.normal_from_wave).is_equal(0)  # 보통은 그대로
	for t: EnemyTraitData in [AVOID, WALL]:
		assert_bool(t.min_mode >= DifficultyGate.HELL).override_failure_message(String(t.id)).is_true()
		assert_int(t.normal_from_wave).is_equal(0)
	var ninja := load("res://data/enemies/myeong_dark_ninja.tres") as EnemyData
	assert_bool(_has(ninja.active_traits(1), &"v05_backstab")).is_false()
	assert_bool(_has(ninja.active_traits(2, 1, 1), &"v05_backstab")).is_true()
	var assassin := load("res://data/enemies/noryang_assassin.tres") as EnemyData
	assert_bool(_has(assassin.active_traits(3, 1, 1), &"v05_hazard_avoid")).is_false()  # 어려움이면 똑똑함이 높아도 꺼짐
	assert_bool(_has(assassin.active_traits(3, 1, 2), &"v05_hazard_avoid")).is_true()


func test_stage_traits_point_at_their_own_grunts() -> void:
	for sid: String in STAGES:
		var st := load("res://data/stages/%s.tres" % sid) as StageTheme
		var ids := st.grunt_traits.map(func(t: EnemyTraitData) -> String: return String(t.id)).filter(func(i: String) -> bool: return not i.begins_with("sejong_far"))  # 세종 먼 데 답은 test_far_answers
		assert_array(ids).override_failure_message(sid).is_equal([STAGES[sid][0]])
		var text := FileAccess.get_file_as_string("res://data/stages/%s.tres" % sid)
		assert_bool(text.contains("res://data/enemies/%s.tres" % STAGES[sid][1])).override_failure_message(sid).is_true()  # 그 전장에 나오는 적
		assert_int(ReadMoves.for_id(st.grunt_traits, StringName(STAGES[sid][1])).filter(func(t: EnemyTraitData) -> bool: return not String(t.id).begins_with("sejong_far")).size()).is_equal(1)
		assert_int(ReadMoves.for_id(st.grunt_traits, &"waegun_heavy").size()).is_equal(0)
	for sid in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:  # 1장은 그대로
		var own := (load("res://data/stages/%s.tres" % sid) as StageTheme).grunt_traits.filter(func(t: EnemyTraitData) -> bool: return not String(t.id).begins_with("sejong_far"))
		assert_array(own).override_failure_message(sid).is_empty()


func test_spawner_hands_stage_traits_to_its_grunts_only() -> void:
	# 전장 장면 전체(main + StageApply.stage)는 3D 적 모델 미리 읽기 스레드가 남아 끝에 멈춰서, 스포너만 세워 StageApply와 같은 값을 넣는다
	var player: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	sp.stage_traits = (load("res://data/stages/silla_relief_400.tres") as StageTheme).grunt_traits  # StageApply.stage와 같은 줄
	var soldier := sp.spawn_at(load("res://data/enemies/silla_wae_soldier.tres"), Vector2.ZERO)  # 신라 구원 졸병 (12-07 신라 전용 왜 졸병)
	assert_int(soldier.stage_traits.size()).is_equal(1)
	assert_str(String(soldier.stage_traits[0].id)).is_equal("v05_shield_wall")
	assert_array(EnemyData.pick_traits(soldier.stage_traits, 0, 1, 0)).is_empty()  # 보통은 꺼짐
	var heavy := sp.spawn_at(load("res://data/enemies/waegun_heavy.tres"), Vector2(80, 0))
	assert_array(heavy.stage_traits).is_empty()
	sp.stage_traits = (load("res://data/stages/hansan_1592.tres") as StageTheme).grunt_traits
	assert_array(sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2(-80, 0)).stage_traits).is_empty()  # 한산은 그대로
	assert_bool(FileAccess.get_file_as_string("res://scripts/game/stage_apply.gd").contains("m.spawner.stage_traits = st.grunt_traits")).is_true()


func _has(list: Array[EnemyTraitData], id: StringName) -> bool:
	return list.any(func(t: EnemyTraitData) -> bool: return t.id == id)
