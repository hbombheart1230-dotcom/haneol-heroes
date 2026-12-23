extends PilsalWindowRig
## 소다 화약통 '일부러 가서 치면 확실히 터진다' (사용자 12-23 "겁나 안터져"): 곁이면 통을 먼저 겨눔 · 세는 거리·시간 · 세종 몫 · 졸병 밀기 · 금 단계.

const SODA := preload("res://data/enemies/tsushima_pirate_chief.tres")
const KEG := preload("res://data/combat/pilsal_answer/soda_keg.tres")


func test_numbers() -> void:
	assert_float(KEG.near_px).is_equal(150.0)
	assert_float(KEG.break_seconds).is_equal(0.6)
	assert_float(KEG.aim_first_px).is_equal(KEG.near_px)  # 세는 거리 안에서만 먼저 겨눈다
	assert_float(KEG.clear_px).is_equal(120.0)
	assert_float(KEG.min_boss_px).is_greater_equal(360.0)  # 패는 손에 안 걸리게 (12-22)는 그대로
	assert_float(KEG.aim_first_px).is_less(KEG.min_boss_px - 100.0)  # 대장 곁에서는 통을 먼저 겨누지 않는다


func test_first_is_pure() -> void:
	assert_bool(RangedAim.first(150.0, 180.0, INF)).is_true()
	assert_bool(RangedAim.first(200.0, 180.0, INF)).is_false()
	assert_bool(RangedAim.first(150.0, 0.0, INF)).is_false()  # 표시 없는 적
	assert_bool(RangedAim.first(150.0, 180.0, 90.0)).is_false()  # 칼이 안 닿으면 고르지 않는다
	assert_bool(RangedAim.first(80.0, 180.0, 90.0)).is_true()


## 통이 180 안이면 더 가까운 졸병보다 먼저 겨눈다. 밖이면 예전대로 가까운 적.
func test_aim_picks_the_keg_over_a_nearer_troop() -> void:
	var keg := auto_free(Node2D.new()) as Node2D
	var mob := auto_free(Node2D.new()) as Node2D
	add_child(keg)
	add_child(mob)
	keg.set_meta(RangedAim.AIM_FIRST, 180.0)
	keg.global_position = Vector2(150, 0)
	mob.global_position = Vector2(40, 0)
	assert_object(RangedAim.pick([mob, keg], Vector2.ZERO, 400.0, Vector2.RIGHT, 0.0)).is_same(keg)
	keg.global_position = Vector2(260, 0)
	assert_object(RangedAim.pick([mob, keg], Vector2.ZERO, 400.0, Vector2.RIGHT, 0.0)).is_same(mob)
	keg.global_position = Vector2(150, 0)
	assert_object(RangedAim.pick([mob, keg], Vector2.ZERO, 400.0, Vector2.RIGHT, 0.0, false, Rect2(), RangedAim.CHAIN_NEAR, 90.0)).is_same(mob)  # 칼이 안 닿음


func test_far_share() -> void:
	assert_float(PilsalChainGauge.share_of(KEG, true, &"sejong")).is_equal(1.0)
	assert_float(PilsalChainGauge.share_of(KEG, false, &"sejong")).is_equal(0.5)
	assert_float(PilsalChainGauge.share_of(KEG, false, &"yi_sun_sin")).is_equal(0.0)  # 다른 영웅은 팅
	assert_float(PilsalChainGauge.share_of(KEG, true, &"yi_sun_sin")).is_equal(1.0)


func test_cracks_grow_with_hits() -> void:
	assert_int(PilsalKegArt.cracks(1.0)).is_equal(0)
	assert_int(PilsalKegArt.cracks(0.75)).is_equal(1)
	assert_int(PilsalKegArt.cracks(0.5)).is_equal(2)
	assert_int(PilsalKegArt.cracks(0.1)).is_equal(3)
	assert_int(PilsalKegArt.CRACKS.size()).is_equal(24)


## 세워진 통은 먼저 겨눌 표시를 달고, 창이 열릴 때 둘레 졸병이 밀려난다 (죽지 않음, 먼 졸병은 그대로).
func test_the_keg_is_dressed_and_troops_step_back() -> void:
	var b := _open(SODA)
	var keg: Enemy = (b.get_meta(BossPilsalAnswer.TARGETS) as Array)[0]
	assert_float(KEG.aim_first_dwell).is_equal(0.0)  # 메인 12-24 '가': 바로 먼저 겨눈다 (머문 뒤부터는 느려지기만 했다)
	assert_float(float(keg.get_meta(RangedAim.AIM_FIRST, 0.0))).is_equal(KEG.aim_first_px)
	# 머문 뒤부터 거는 길 (aim_first_dwell > 0, 지금 쓰는 답 없음)은 사본으로 본다
	var slow := KEG.duplicate() as PilsalAnswerData
	slow.aim_first_dwell = 0.25
	keg.remove_meta(RangedAim.AIM_FIRST)
	var targets: Array = [keg]
	var by := keg.global_position + Vector2(slow.aim_first_px - 10.0, 0)
	PilsalChainGauge.dwell(targets, by, slow, 10.0)
	PilsalChainGauge.dwell(targets, by, slow, 10.2)
	assert_bool(keg.has_meta(RangedAim.AIM_FIRST)).is_false()  # 지나가는 손은 안 걸림
	PilsalChainGauge.dwell(targets, by, slow, 10.25)
	assert_float(float(keg.get_meta(RangedAim.AIM_FIRST, 0.0))).is_equal(slow.aim_first_px)
	PilsalChainGauge.dwell(targets, by + Vector2(40, 0), slow, 11.0)
	assert_bool(keg.has_meta(RangedAim.AIM_FIRST)).is_false()  # 벗어나면 처음부터
	var mob := sp.spawn_at(load("res://data/enemies/tsushima_wako.tres"), keg.global_position + Vector2(60, 0))
	mob.set_physics_process(false)
	var far := sp.spawn_at(load("res://data/enemies/tsushima_wako.tres"), keg.global_position + Vector2(300, 0))
	far.set_physics_process(false)
	var list: Array[Enemy] = [keg]
	assert_int(PilsalAnswerStart.clear_around(b, list, KEG.clear_px)).is_equal(1)
	assert_float(mob.knockback.x).is_greater(0.0)
	assert_vector(far.knockback).is_equal(Vector2.ZERO)
	assert_bool(mob.health.is_dead()).is_false()
	_drop()


## 한 번 잡은 적을 계속 치는 겨눔(AimKeep, 26)과 만나는 곳: 답 물체는 붙잡지 않고, 예전 규칙이 고르면 붙잡은 적보다 먼저 친다.
func test_keg_is_a_thing_the_keep_rule_lets_through() -> void:
	var b := _open(SODA)
	var keg: Enemy = (b.get_meta(BossPilsalAnswer.TARGETS) as Array)[0]
	assert_bool(AimKeep.is_thing(keg)).is_true()
	_drop()


## 통 곁에 줄 선 대형(궁수 줄)은 대형 가운데가 옮겨져 밀려난 자리에서 다시 선다 (대형마다 한 번, 메인 12-23).
func test_a_formation_by_the_keg_moves_its_centre() -> void:
	var b := _open(SODA)
	var keg: Enemy = (b.get_meta(BossPilsalAnswer.TARGETS) as Array)[0]
	var f := FormationBrain.new(FormationData.new(), null, keg.global_position + Vector2(0, 50), Vector2.UP)
	var m: Array[Enemy] = []
	for x: float in [-40.0, 40.0]:
		var e := sp.spawn_at(load("res://data/enemies/tsushima_archer.tres"), keg.global_position + Vector2(x, 50))
		e.set_physics_process(false)
		e.formation = f
		m.append(e)
	var was := f.anchor
	var list: Array[Enemy] = [keg]
	assert_int(PilsalAnswerStart.clear_around(b, list, KEG.clear_px)).is_equal(2)
	var d0 := m[0].global_position.distance_to(keg.global_position)
	assert_float(f.anchor.distance_to(was)).is_equal_approx(KEG.clear_px - d0 + 60.0, 1.0)  # 한 번만 옮김
	assert_float((f.anchor - was).dot(m[0].global_position - keg.global_position)).is_greater(0.0)  # 통에서 멀어지는 쪽
	for e in m:
		e.formation = null
	_drop()
