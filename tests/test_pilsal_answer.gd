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
	for p: String in ["res://data/combat/boss_frame_murongxi_seal.tres", "res://data/combat/boss_frame_shimazu_drum.tres"]:
		var f := load(p) as BossFrameData
		assert_float(f.check_time).override_failure_message(p).is_equal(0.0)  # 연타로 안 접힘
		assert_bool(f.pilsal_must_hit).is_true()
		assert_object(f.pilsal_answer).is_not_null()
		assert_object(f.pilsal_answer.target).is_not_null()
		assert_str(f.pilsal_answer.hint).is_not_empty()
		assert_float(f.pilsal_answer.target.move_speed).is_equal(0.0)  # 서 있기만


func test_default_frames_are_unchanged() -> void:
	for p: String in ["res://data/combat/boss_frame_murongxi.tres", "res://data/combat/boss_frame_shimazu.tres", "res://data/combat/boss_frame_vfast.tres"]:
		var f := load(p) as BossFrameData
		assert_object(f.pilsal_answer).override_failure_message(p).is_null()
		assert_bool(f.pilsal_must_hit).is_false()


func test_forced_strike_only_when_marked() -> void:
	var a := EnemyAttack.new(EnemyAttackData.new())
	assert_object(BossPilsalAnswer.forced(a, null)).is_null()  # 표시 없으면 평소 판정
	a.set_meta(BossPilsalAnswer.ATTACK_MUST, true)
	assert_int(int(BossPilsalAnswer.forced(a, null))).is_equal(EnemyAttack.Result.MISSED)  # 영웅 없음
	assert_bool(a.has_meta(BossPilsalAnswer.ATTACK_MUST)).is_false()  # 한 번 쓰면 지움


func test_answer_modes_pick_the_answer_frames() -> void:
	OS.set_environment("HH_BOSS_MODE", "seal")
	var c := BossModePick.apply(load("res://data/enemies/yodong_murongxi.tres") as EnemyData)
	assert_object(c.boss_feel.frame.pilsal_answer).is_not_null()
	OS.set_environment("HH_BOSS_MODE", "drum")
	c = BossModePick.apply(load("res://data/enemies/noryang_shimazu.tres") as EnemyData)
	assert_int(c.boss_feel.frame.pilsal_answer.kind).is_equal(PilsalAnswerData.Kind.FAR)
	OS.set_environment("HH_BOSS_MODE", "")


## 12-17 사용자 '나': 우두머리에게 먹히는 답 = 기꺾+그로기, 영웅만 살리는 답 = '막아냈다'.
func test_reward_follows_the_story() -> void:
	assert_int(PilsalAnswerData.new().reward).is_equal(PilsalAnswerData.Reward.BREAK)
	for p in ["res://data/combat/pilsal_answer/murongxi_seals.tres", "res://data/combat/pilsal_answer/shimazu_drummers.tres"]:
		assert_int((load(p) as PilsalAnswerData).reward).override_failure_message(p).is_equal(PilsalAnswerData.Reward.BREAK)
	assert_int(BossPilsalDodge.groggy_after_dodge(3, 0.05, 0.12)).is_equal(-2)  # 와키 피하기 = 막아냄
	assert_bool((load("res://data/combat/boss_frame_vfast.tres") as BossFrameData).flag_all_break).is_false()  # 기본 지금


func test_waki_switch_turns_on_banners_and_block() -> void:
	for it in TestToggles.items():
		if String(it.get("id", "")) != "waki_flags":
			continue
		var got := {}
		for part: Dictionary in it["parts"]:
			got[String(part["prop"])] = part["values"]
		assert_array(got["flag_all_break"]).is_equal([false, true])
		assert_array(got["pilsal_groggy_need"]).is_equal([0, 3])
		return
	fail("waki_flags 스위치 없음")


## 12-17 오시와케 되받기: 셈 끔 + 반드시 맞음 + 불화살 답, 쏘는 탄은 느리고 크게.
func test_oshiwake_reflect_frame() -> void:
	var f := load("res://data/combat/frame_silla_reflect.tres") as BossFrameData
	assert_float(f.check_time).is_equal(0.0)
	assert_bool(f.pilsal_must_hit).is_true()
	var d := f.pilsal_answer
	assert_int(d.kind).is_equal(PilsalAnswerData.Kind.REFLECT)
	assert_int(d.shot.kind).is_equal(EnemyAttackData.Kind.SHOOT)
	assert_float(d.shot.projectile_speed).is_less(400.0)
	assert_float(d.shot_first + d.shot_every * (d.count - 1)).is_less(d.time)  # 마지막 발도 창 안에
	assert_float((load("res://data/combat/frame_silla.tres") as BossFrameData).check_time).is_equal(3.0)  # 기본 틀은 그대로


## 12-17 구루시마 갈고리: 소용돌이는 영웅 양옆, 갈고리 줄이 소용돌이를 지나야 걸림.
func test_kurushima_hook() -> void:
	var sp := PilsalHookAnswer.spots(Vector2(0, -300), Vector2.ZERO, 190.0, 2)
	assert_vector(sp[0]).is_equal(Vector2(190, 0))
	assert_vector(sp[1]).is_equal(Vector2(-190, 0))
	assert_bool(PilsalHookAnswer.crosses(Vector2(0, -300), Vector2.ZERO, Vector2(-190, 0), 95.0)).is_false()  # 곁에 서 있으면 안 걸림
	assert_bool(PilsalHookAnswer.crosses(Vector2(0, -300), Vector2(-260, 120), Vector2(-190, 0), 95.0)).is_true()  # 소용돌이 뒤로 가면 걸림
	var f := load("res://data/combat/boss_frame_kurushima_hook.tres") as BossFrameData
	assert_float(f.check_time).is_equal(0.0)
	assert_bool(f.pilsal_must_hit).is_true()
	assert_float(f.pilsal_answer.hook_at).is_less(f.pilsal_answer.time)
