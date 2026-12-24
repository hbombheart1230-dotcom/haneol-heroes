extends GdUnitTestSuite
## 필살 답 (12-17 사용자: 대장마다 제 답 + "필살기가 발동되면 무조건 맞는다"): 자료·자리·반드시 맞는 표시.


func test_ring_spreads_from_the_top() -> void:
	var pts := BossPilsalAnswer.ring(Vector2.ZERO, 100.0, 3)
	assert_int(pts.size()).is_equal(3)
	assert_vector(pts[0]).is_equal_approx(Vector2(0, -100), Vector2(0.01, 0.01))
	for i in 3:
		assert_float(pts[i].length()).is_equal_approx(100.0, 0.01)


func test_clamp_into_view() -> void:
	var r := Rect2(Vector2(-100, -200), Vector2(200, 400))
	assert_vector(BossPilsalAnswer.clamp_into(Vector2(300, 0), r)).is_equal(Vector2(100, 0))
	assert_vector(BossPilsalAnswer.clamp_into(Vector2(300, 0), Rect2())).is_equal(Vector2(300, 0))


func test_answer_frames_turn_off_the_gauge_and_must_hit() -> void:
	for p: String in ["res://data/combat/boss_frame_murongxi.tres", "res://data/combat/boss_frame_soda.tres"]:  # 12-20 모용희 도장·소다 화약통이 기본 (12-22 시마즈 북수 지움)
		var f := load(p) as BossFrameData
		assert_float(f.check_time).override_failure_message(p).is_equal(0.0)  # 연타로 안 접힘
		assert_bool(f.pilsal_must_hit).is_true()
		assert_object(f.pilsal_answer).is_not_null()
		assert_object(f.pilsal_answer.target).is_not_null()
		assert_str(f.pilsal_answer.hint).is_not_empty()
		assert_float(f.pilsal_answer.target.move_speed).is_equal(0.0)  # 서 있기만


func test_default_frames_are_unchanged() -> void:
	for p: String in ["res://data/combat/boss_frame_shimazu.tres"]:  # 시마즈 원본 틀 (12-22 반격 설정이 덮음); 와키는 군기 답, 모용희·소다·오시와케·구루시마는 12-20 고른 답이 기본
		var f := load(p) as BossFrameData
		assert_object(f.pilsal_answer).override_failure_message(p).is_null()
		assert_bool(f.pilsal_must_hit).is_false()


func test_forced_strike_only_when_marked() -> void:
	var a := EnemyAttack.new(EnemyAttackData.new())
	assert_object(BossPilsalAnswer.forced(a, null)).is_null()  # 표시 없으면 평소 판정
	a.set_meta(BossPilsalAnswer.ATTACK_MUST, true)
	assert_int(int(BossPilsalAnswer.forced(a, null))).is_equal(EnemyAttack.Result.MISSED)  # 영웅 없음
	assert_bool(a.has_meta(BossPilsalAnswer.ATTACK_MUST)).is_false()  # 한 번 쓰면 지움


## 12-20 사용자 고름: 모용희 도장·소다 화약통·오시와케 되받기·구루시마 갈고리가 원본 자료 (스위치·설정 묶음 없음); 시마즈 반격만 설정으로 (12-22 굳힘).
func test_answer_modes_pick_the_answer_frames() -> void:
	var want := {"yodong_murongxi": PilsalAnswerData.Kind.SEALS, "tsushima_pirate_chief": PilsalAnswerData.Kind.FAR, "silla_relief_chief": PilsalAnswerData.Kind.REFLECT, "myeongnyang_kurushima": PilsalAnswerData.Kind.HOOK}
	for id: String in want:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_object(BossModePick.set_for(StringName(id))).override_failure_message(id).is_null()
		assert_object(BossModePick.apply(e)).is_same(e)
		assert_int(e.boss_feel.frame.pilsal_answer.kind).override_failure_message(id).is_equal(want[id])
	var c := BossModePick.apply(load("res://data/enemies/noryang_shimazu.tres") as EnemyData)
	assert_int(c.boss_feel.frame.pilsal_answer.kind).is_equal(PilsalAnswerData.Kind.COUNTER)


## 12-17 범위 밖으로 내닫기 (사용자 "뛰쳐나가면 살려는 드릴게"): 원·돌진 띠·쓸기 띠, (가장 가까운 끝은 대장 틀 값, 네 영웅이 나가는지는 test_boss_dodge_room).
func test_pilsal_range_shapes() -> void:
	var c := Vector2(100, 100)
	var dn := Vector2.DOWN
	assert_bool(PilsalRange.inside(PilsalRange.Kind.CIRCLE, c, dn, 280.0, c + Vector2(270, 0))).is_true()
	assert_bool(PilsalRange.inside(PilsalRange.Kind.CIRCLE, c, dn, 280.0, c + Vector2(0, 290))).is_false()
	assert_bool(PilsalRange.inside(PilsalRange.Kind.CHARGE, c, dn, 280.0, c + Vector2(0, 900))).is_true()  # 돌진 줄 따라 멀리 가도 안
	assert_bool(PilsalRange.inside(PilsalRange.Kind.CHARGE, c, dn, 280.0, c + Vector2(300, 0))).is_false()  # 옆으로 나가면 밖
	assert_bool(PilsalRange.inside(PilsalRange.Kind.SWEEP, c, dn, 280.0, c + Vector2(900, 0))).is_true()
	assert_bool(PilsalRange.inside(PilsalRange.Kind.SWEEP, c, dn, 280.0, c + Vector2(0, -300))).is_false()


## 12-17 오시와케 되받기: 셈 끔 + 반드시 맞음 + 불화살 답, 쏘는 탄은 느리고 크게.
func test_oshiwake_reflect_frame() -> void:
	var f := load("res://data/combat/frame_silla.tres") as BossFrameData
	assert_float(f.check_time).is_equal(0.0)
	assert_bool(f.pilsal_must_hit).is_true()
	var d := f.pilsal_answer
	assert_int(d.kind).is_equal(PilsalAnswerData.Kind.REFLECT)
	assert_int(d.shot.kind).is_equal(EnemyAttackData.Kind.SHOOT)
	assert_float(d.shot.projectile_speed).is_less(400.0)
	assert_float(d.shot_first + d.shot_every * (d.count - 1)).is_less(d.time)  # 마지막 발도 창 안에


## 12-22 오이당 침 되먹이기: 셈 끔 + 반드시 맞음. 떨어질 자리는 영웅 곁이 아니고, 자리·때·방향이 다 맞아야 받는다.
func test_oidang_lob_frame() -> void:
	var f := (load("res://data/enemies/cc_frog.tres") as EnemyData).boss_feel.frame
	assert_float(f.check_time).is_equal(0.0)
	assert_bool(f.pilsal_must_hit).is_true()
	assert_int(f.pilsal_range_kind).is_equal(PilsalRange.Kind.POCKET)  # 12-23: 개구리 곁만 산다
	var d := f.pilsal_answer
	assert_int(d.kind).is_equal(PilsalAnswerData.Kind.LOB)
	assert_object(d.lob_art).is_not_null()
	assert_object(d.blast_art).is_not_null()
	assert_float(d.shot_first + d.shot_every * (d.count - 1) + d.lob_flight).is_less(d.time)  # 마지막 침도 창 안에 떨어짐
	for h: String in ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]:  # 걸어서 갈 수 있다 (보고 0.6초 뒤 출발)
		var hd := load("res://data/heroes/%s.tres" % h) as HeroData
		assert_float(d.lob_flight - 0.6 - (d.lob_px - d.lob_radius) / hd.move_speed).override_failure_message(h).is_greater(1.2)


func test_lob_spot_and_catch() -> void:
	var d := PilsalAnswerData.new()
	var boss := Vector2(0, -200)
	var view := Rect2(-260, -500, 520, 760)
	for hero: Vector2 in [Vector2(0, -50), Vector2(-150, 0), Vector2(160, -120), Vector2(0, 150)]:  # 대장에 붙어 치는 자리들
		for n in 3:
			var at := PilsalLobAnswer.spot(boss, hero, n, view, d)
			assert_float(at.distance_to(hero)).override_failure_message("%s %d %s" % [hero, n, at]).is_greater(d.lob_radius + 40.0)  # 서 있던 자리에서는 안 받아짐
			assert_bool(view.grow(0.5).has_point(at)).is_true()
			assert_float(at.y - boss.y).is_greater(120.0)  # 몸 앞 빈 땅
	var at := Vector2(200, 100)
	var to_boss := boss - at
	assert_bool(PilsalLobAnswer.catches(at, to_boss, at, to_boss, 0.3, d)).is_true()
	assert_bool(PilsalLobAnswer.catches(at, -to_boss, at, to_boss, 0.3, d)).is_false()  # 반대로 내달음
	assert_bool(PilsalLobAnswer.catches(at, to_boss, at, to_boss, 1.2, d)).is_false()  # 너무 이름
	assert_bool(PilsalLobAnswer.catches(Vector2.ZERO, to_boss, at, to_boss, 0.3, d)).is_false()  # 다른 자리
	# 너무 일러: 자리·방향이 맞을 때만 (12-23)
	assert_bool(PilsalLobAnswer.too_soon(at, to_boss, at, to_boss, 1.0, d)).is_true()
	assert_bool(PilsalLobAnswer.too_soon(at, to_boss, at, to_boss, d.lob_early - 0.1, d)).is_false()
	assert_bool(PilsalLobAnswer.too_soon(at, -to_boss, at, to_boss, 1.0, d)).is_false()
	assert_bool(PilsalLobAnswer.too_soon(Vector2.ZERO, to_boss, at, to_boss, 1.0, d)).is_false()


## 12-17 구루시마 사슬 끊기: 갈고리는 영웅 옆 260px (곁이면 자동 평타로 끊김), 사슬 칠 자리는 갈고리 쪽.
func test_kurushima_chain() -> void:
	assert_vector(PilsalHookAnswer.land_point(Vector2(0, -100), Vector2(0, 300), 260.0, 1.0)).is_equal_approx(Vector2(260, 300), Vector2(0.01, 0.01))
	# 세로 화면 (12-17 v3): 30도 = 옆 130·뒤 225 — 화면 안, 영웅에서 여전히 260
	var back := PilsalHookAnswer.land_point(Vector2(0, -100), Vector2(0, 300), 260.0, 1.0, 30.0)
	assert_float(back.distance_to(Vector2(0, 300))).is_equal_approx(260.0, 0.01)
	assert_float(absf(back.x)).is_less(140.0)
	assert_float(back.y).is_greater(300.0)
	assert_vector(PilsalHookAnswer.strike_point(Vector2(0, -100), Vector2(0, 300), 0.25)).is_equal(Vector2(0, 200))
	var f := load("res://data/combat/boss_frame_kurushima.tres") as BossFrameData
	assert_float(f.check_time).is_equal(0.0)
	assert_bool(f.pilsal_must_hit).is_true()
	var d := f.pilsal_answer
	assert_int(d.kind).is_equal(PilsalAnswerData.Kind.HOOK)
	assert_object(d.target).is_not_null()
	assert_float(d.hook_at + d.hook_flight).is_less(d.time - 2.0)  # 떨어진 뒤 끊을 시간 2초 넘게
	assert_int((load("res://data/combat/boss_frame_kurushima.tres") as BossFrameData).pilsal_range_kind).is_equal(PilsalRange.Kind.HALF)  # 12-23: 물결이 화면 반쪽을 덮는다


## 12-23 사용자 "필살 늘려": 처음 둘(광폭 전 줄 둘) + 광폭 첫 것이 큰 것 — 모든 난이도 같은 수. 그 뒤 되풀이는 작은 것.
func test_big_and_small_pilsal() -> void:
	var d := PilsalAnswerData.new()
	for lv in 3:
		assert_bool(BossPilsalAnswer.big_for(1, false, lv, d, false)).is_true()
		assert_bool(BossPilsalAnswer.big_for(2, false, lv, d, false)).is_true()
		assert_bool(BossPilsalAnswer.big_for(3, false, lv, d, false)).is_false()  # 광폭 전 되풀이 = 작은 것
		assert_bool(BossPilsalAnswer.big_for(3, true, lv, d, false)).is_true()  # 광폭 첫 것 = 큰 것
		assert_bool(BossPilsalAnswer.big_for(4, true, lv, d, true)).is_false()  # 광폭 큰 것은 한 번
		assert_bool(BossPilsalAnswer.big_for(2, true, lv, d, false)).is_true()  # 밀려 광폭 안에서 나온 둘째 줄 것도 큰 것


## 12-23 사용자 "화약통은 광폭되고 나오게": 소다는 광폭 전엔 몇 번째든 작은 필살, 광폭의 절정 하나만 화약통 (모든 난이도).
func test_soda_keg_only_in_frenzy() -> void:
	var d: PilsalAnswerData = load("res://data/combat/pilsal_answer/soda_keg.tres")
	for lv in 3:
		for nth in range(1, 5):
			assert_bool(BossPilsalAnswer.big_for(nth, false, lv, d, false)).is_false()
			assert_bool(BossPilsalAnswer.big_for(nth, true, lv, d, false)).is_true()
			assert_bool(BossPilsalAnswer.big_for(nth, true, lv, d, true)).is_true()  # 12-23: 광폭이 길어지면 되풀이도 화약통
		assert_float(d.time_for(lv)).is_greater(3.7)  # 처음 보는 답: 안내 글을 읽고 갈 시간
	assert_float(d.time_for(0)).is_equal(6.0)
	assert_str(d.hint).is_not_empty()


## 12-23 사용자 "그림 밟는 시간이 너무 짧아": 묵포공 창. 두 번째부터 짧아지되 그 난이도의 처음 창보다 길지 않다.
func test_mukpo_window_by_mode() -> void:
	var d: PilsalAnswerData = load("res://data/combat/pilsal_answer/mukpo_vine.tres")
	assert_bool(d.time_by_mode).is_true()
	for row: Array in [[0, 10.0, 9.0], [1, 8.5, 8.5], [2, 7.0, 7.0]]:
		assert_float(d.time_for(row[0])).is_equal_approx(row[1], 0.001)
		assert_float(d.time_for(row[0], 2)).is_equal_approx(row[2], 0.001)


## 12-17 와키 가안: 군기 답 창 보통 20·어려움 16·지옥 13 (560px·체력 ×1 — 걸어서 셋 ~20초).
func test_waki_window_by_level() -> void:
	var d: PilsalAnswerData = load("res://data/combat/pilsal_answer/waki_banners.tres")
	assert_float(d.time_for(0)).is_equal(20.0)
	assert_float(d.time_for(1)).is_equal(16.0)
	assert_float(d.time_for(2)).is_equal(15.0)  # 12-24 '터치는 빡쎄' +15%
	assert_float(PilsalAnswerData.new().time_for(2)).is_equal(4.0)
	assert_bool(d.fight_while_open).is_true()  # 긴 창 동안 와키가 싸운다 (12-17 시뮬 20초 멈춤)
	assert_bool(PilsalAnswerData.new().fight_while_open).is_false()
	assert_float(d.fight_gap_mult).is_equal(1.6)  # 창 동안 덜 자주 (12-18 Codex '싸움이 답을 가림')
	assert_str(d.count_text % 2).is_equal("남은 깃발 2")
	assert_float(PilsalAnswerData.new().fight_gap_mult).is_equal(1.0)


## 20.12 레인: 꺾인 군기의 지연 recount 사이에 우두머리가 풀려도 오류 없이 건너뜀 (약한 참조).
func test_recount_ref_skips_freed_boss() -> void:
	var e := Enemy.new()
	var ref: WeakRef = weakref(e)
	e.free()
	BossPilsalAnswer.recount_ref(ref)
	BossPilsalAnswer.recount_ref(null)
	assert_object(ref.get_ref()).is_null()


## 12-18: 화면 안에 넣은 먼 답 물체가 영웅 곁이면 gap까지 밀어낸다 (서 있기만 해도 베이지 않게).
func test_away_from_hero_keeps_gap() -> void:
	var r := Rect2(-200, -300, 400, 600)
	var q := BossPilsalAnswer.away_from(Vector2(-110, 189), Vector2(-75, 214), 200.0, r)
	assert_float(q.distance_to(Vector2(-75, 214))).is_greater_equal(160.0)
	assert_bool(r.grow(1.0).has_point(q)).is_true()
	assert_vector(BossPilsalAnswer.away_from(Vector2(0, -250), Vector2(0, 200), 200.0, r)).is_equal(Vector2(0, -250))
	var dd := load("res://data/combat/pilsal_answer/soda_keg.tres") as PilsalAnswerData
	assert_bool(dd.mark_targets).is_true()


## 12-18 노량 영상: 무대 장치(아군 사건·불·통)가 필살 답 물체를 건드리지 않는다 (StageHazards.enemies에서 빠짐).
func test_stage_hazards_skip_answer_targets() -> void:
	var h := auto_free(StageHazards.new()) as StageHazards
	add_child(h)
	var a := auto_free(Node2D.new()) as Node2D
	var b := auto_free(Node2D.new()) as Node2D
	a.add_to_group(Enemy.GROUP)
	b.add_to_group(Enemy.GROUP)
	b.add_to_group(BossPilsalAnswer.GROUP)
	add_child(a)
	add_child(b)
	var got := h.enemies()
	assert_bool(got.has(a)).is_true()
	assert_bool(got.has(b)).is_false()


func test_jungnim_lure_frame() -> void:
	var f := (load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData).boss_feel.frame
	assert_float(f.check_time).is_equal(0.0)
	assert_bool(f.pilsal_must_hit).is_true()
	var d := f.pilsal_answer
	assert_int(d.kind).is_equal(PilsalAnswerData.Kind.LURE)
	assert_object(d.lure_stand_art).is_not_null()
	assert_object(d.lure_snag).is_not_null()
	var view := Rect2(-306, -384, 612, 819)
	for boss_at: Vector2 in [Vector2.ZERO, Vector2(120, -100), Vector2(-150, 150)]:
		for deg in range(0, 360, 45):  # 영웅이 대장에 붙은 여덟 쪽
			var hero := boss_at + Vector2.from_angle(deg_to_rad(deg)) * 120.0
			var pts := PilsalLureAnswer.choose(boss_at, hero, d, view)
			assert_int(pts.size()).override_failure_message("%s %d" % [boss_at, deg]).is_equal(2)
			assert_float(pts[0].distance_to(pts[1])).override_failure_message("%s %d" % [boss_at, deg]).is_greater(d.lure_art_px * 0.95)  # 둘로 보이게
			for p in pts:
				assert_bool(PilsalLureAnswer.blocks(boss_at, hero, p, d)).is_false()  # 처음부터 막아 주지 않는다


func test_lure_needs_the_bamboo_between() -> void:
	var d := (load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData).boss_feel.frame.pilsal_answer
	var b := Vector2(235, 0)
	assert_bool(PilsalLureAnswer.blocks(Vector2.ZERO, Vector2(310, 0), b, d)).is_true()  # 바로 뒤
	assert_bool(PilsalLureAnswer.blocks(Vector2.ZERO, Vector2(120, 0), b, d)).is_false()  # 대장과 대숲 사이
	assert_bool(PilsalLureAnswer.blocks(Vector2.ZERO, Vector2(310, 160), b, d)).is_false()  # 줄 밖
	assert_bool(PilsalLureAnswer.blocks(Vector2.ZERO, Vector2(460, 0), b, d)).is_false()  # 너무 멀리 뒤
	assert_bool(PilsalLureAnswer.blocks(Vector2.ZERO, Vector2(-310, 0), b, d)).is_false()  # 반대쪽


func test_lure_shift_makes_the_hero_move() -> void:
	var d := (load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData).boss_feel.frame.pilsal_answer
	var b := Vector2(235, 0)
	var to := PilsalLureAnswer.shifted(Vector2.ZERO, b, d.lure_shift_deg, d.lure_gap, Rect2(-300, -400, 600, 800), Vector2(305, 0))
	for side: float in [-1.0, 1.0]:  # 안 숨은 영웅을 덮치지 않는다 (12-22 실패 영상)
		var hero := Vector2(60, 230 * side)
		assert_float(PilsalLureAnswer.shifted(Vector2.ZERO, b, d.lure_shift_deg, d.lure_gap, Rect2(-300, -400, 600, 800), hero).distance_to(hero)).is_greater(180.0)
	assert_float(to.distance_to(b)).is_equal_approx(d.lure_gap, 1.0)
	assert_bool(PilsalLureAnswer.blocks(to, Vector2(305, 0), b, d)).is_false()  # 처음 숨은 자리 그대로면 안 막힘
	assert_bool(PilsalLureAnswer.blocks(to, b + (b - to).normalized() * 70.0, b, d)).is_true()  # 따라 돌면 막힘


func test_lure_mirror_and_hides() -> void:
	var d := (load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData).boss_feel.frame.pilsal_answer
	var b := Vector2(235, 0)
	var view := Rect2(-300, -400, 600, 800)
	var one := PilsalLureAnswer.shifted(Vector2.ZERO, b, d.lure_shift_deg, d.lure_gap, view, Vector2(305, 0))
	var two := PilsalLureAnswer.mirror(one, b, Vector2.ZERO)
	assert_float(two.distance_to(b)).is_equal_approx(d.lure_gap, 1.0)
	assert_vector(two).is_equal_approx(Vector2(one.x, -one.y), Vector2.ONE)  # 반대쪽 같은 각
	var run := PilsalLureAnswer.new()
	run.data = d
	run.spots = PackedVector2Array([b, Vector2(-235, 0)])
	assert_bool(run.hides(Vector2.ZERO, Vector2(-310, 0))).is_true()  # 다른 대숲이 가려 주는 것도 봄
	assert_bool(run.hides(Vector2.ZERO, Vector2(0, 150))).is_false()
	assert_float(d.lure_stand).is_greater_equal(0.5)  # 뒤로 지나가는 것은 숨은 것이 아님


## 12-23 사슬이 긴 필살: 마지막 타까지 남은 시간은 앞 타들의 예고와 쉼을 모두 더한 것. '삼·이·일'과 범위 예고가 이것을 본다.
func test_time_left_counts_the_whole_chain() -> void:
	var last := EnemyAttackData.new()
	last.windup = 1.0
	var mid := EnemyAttackData.new()
	mid.windup = 1.2
	mid.recovery = 0.3
	mid.follow_gap = 0.5
	mid.follow_up = last
	var head := mid.duplicate() as EnemyAttackData
	head.follow_up = mid
	var s := EnemyAttack.State
	assert_float(PilsalTime.chain_left(head, s.READY, 0.0, 1.6, 1.8)).is_equal_approx(1.6 + 1.2 + 0.5 + 1.2 + 0.5 + 1.8, 0.001)
	assert_float(PilsalTime.chain_left(head, s.WINDUP, 0.4, 0.0, 1.8)).is_equal_approx(0.4 + 0.5 + 1.2 + 0.5 + 1.8, 0.001)
	assert_float(PilsalTime.chain_left(mid, s.RECOVER, 0.3, 0.5, 1.8)).is_equal_approx(0.5 + 1.8, 0.001)
	assert_float(PilsalTime.chain_left(last, s.WINDUP, 0.7, 0.0, 1.8)).is_equal_approx(0.7, 0.001)
	assert_float(PilsalTime.chain_left(last, s.READY, 0.0, 0.0, 0.0)).is_equal_approx(1.0, 0.001)


## 답 물체 여백은 한 곳 (AnswerView, 12-24): 화면 아래 22%(기술 단추·내닫기 칸)와 위 20%를 비운다. 전장 끝에 다가서도.
func test_answer_objects_keep_off_the_buttons() -> void:
	var r := AnswerView.inset(Rect2(0, 0, 720, 1280))
	assert_float(r.end.y).is_equal_approx(1280.0 * 0.78, 0.1)
	assert_float(r.position.y).is_equal_approx(256.0, 0.1)
	var w := AnswerView.reach_in(Rect2(-1000, -1500, 2000, 3000), Vector2(360, 640))
	assert_float(w.end.y).is_equal_approx(1500.0 - 1280.0 * 0.22, 0.1)
	assert_bool(AnswerView.reach_in(Rect2(-1e7, -1e7, 2e7, 2e7), Vector2(360, 640)).has_area()).is_false()  # 한계 없음
	var s := PilsalPushPlan.Space.new()
	s.boss = Vector2(0, 800)
	var at := PilsalFarSpot.pick(s.boss, Vector2.DOWN, 400.0, 380.0, Rect2(), s, Vector2.INF, w)
	assert_bool(w.has_point(at)).is_true()
	# 화면 안에 자리가 없으면 단추에 걸리는 띠를 피해 옆으로
	var screen := Rect2(-360, -640, 720, 1280)
	var strip := AnswerView.strip_of(screen)
	assert_bool(strip.has_point(Vector2(0, 400))).is_true()
	s.boss = Vector2.ZERO
	var side := PilsalFarSpot.pick(s.boss, Vector2.DOWN, 400.0, 380.0, Rect2(-10, -10, 20, 20), s, Vector2.INF, Rect2(-2000, -2000, 4000, 4000), strip)
	assert_bool(side.is_finite()).is_true()
	assert_bool(strip.has_point(side)).is_false()


## 글은 '이렇게 움직여라' (12-24). 구루시마 안내는 칠 사슬이 박힌 뒤에.
func test_words_say_what_to_do() -> void:
	var want := {"kurushima_hook": "사슬 곁에 가서 쳐라", "waki_banners": "화살표를 따라가 깃발을 쳐라", "murongxi_seals": "도장 곁에 가서 쳐라",
		"galdahap_still": "손을 떼고 가만히 있어라", "oshiwake_fire_arrow": "물러나 불화살로 내달아라", "shimazu_counter": "길이 다 차오르면 쳐라"}
	for id: String in want:
		assert_str((load("res://data/combat/pilsal_answer/%s.tres" % id) as PilsalAnswerData).hint).is_equal(want[id])
	assert_str((load("res://data/combat/pilsal_answer/waki_banners.tres") as PilsalAnswerData).missed_text).is_not_empty()
	assert_str((load("res://data/combat/pilsal_answer/mukpo_vine.tres") as PilsalAnswerData).missed_text).is_not_empty()
