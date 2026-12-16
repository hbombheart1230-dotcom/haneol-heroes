extends GdUnitTestSuite
## 대장 기술 이름 붓글씨 (BossMoveName): 필살 크게, 간판 작게, 판마다 처음 몇 번만 크게. 한지빛 글씨 + 먹 테두리 (빨강·금색 없음).

const RANK := EnemyAttackData.MoveRank


func test_pilsal_big_signature_smaller_then_small() -> void:
	var st := BossMoveName.STYLE
	assert_int(BossMoveName.size_for(RANK.PILSAL, 0)).is_equal(st.pilsal_size)
	assert_int(BossMoveName.size_for(RANK.SIGNATURE, 0)).is_equal(st.signature_size)
	assert_int(st.pilsal_size).is_greater(st.signature_size)
	assert_int(st.signature_size).is_greater(st.small_size)
	assert_int(BossMoveName.size_for(RANK.PILSAL, st.big_count)).is_equal(st.small_size)
	assert_int(BossMoveName.size_for(RANK.SIGNATURE, st.big_count + 3)).is_equal(st.small_size)
	assert_int(BossMoveName.size_for(RANK.NONE, 0)).is_equal(0)


## 빈칸·한글 이름도 셈이 쌓인다 (12-14: 'move_name_n_군기 꽂기'를 Godot가 meta 이름으로 거부해 늘 크게 뜨던 것): 처음 두 번 크게, 셋째부터 작게.
func test_spaced_name_big_twice_then_small() -> void:
	var st := BossMoveName.STYLE
	assert_bool(String(BossMoveName.count_key("군기 꽂기")).is_valid_identifier()).is_true()
	assert_bool(BossMoveName.count_key("군기 꽂기") != BossMoveName.count_key("불판자 길")).is_true()
	var o := Node.new()
	var d := EnemyAttackData.new()
	d.move_name = "군기 꽂기"
	d.move_rank = RANK.SIGNATURE
	var got: Array[int] = []
	for i in st.big_count + 2:
		got.append(BossMoveName.take_size(o, d))
	var want: Array[int] = []
	for i in st.big_count:
		want.append(st.signature_size)
	want.append_array([st.small_size, st.small_size])
	assert_array(got).is_equal(want)
	var other := EnemyAttackData.new()
	other.move_name = "불판자 길"
	other.move_rank = RANK.SIGNATURE
	assert_int(BossMoveName.take_size(o, other)).is_equal(st.signature_size)  # 이름마다 따로 센다
	o.free()


func test_style_time_and_ink_colour() -> void:
	var st := BossMoveName.STYLE
	assert_float(st.time).is_equal_approx(0.8, 0.001)
	var c := st.color
	assert_bool(c.is_equal_approx(UiStyle.PAPER)).override_failure_message("한지빛 글씨 (12-14)").is_true()
	var ol := Feedback.feel_data().impact_data().number_outline_color
	assert_float(ol.get_luminance()).is_less(0.2)  # 먹 테두리
	assert_bool(c.r > c.g + 0.3 and c.g < 0.5).override_failure_message("빨강 아님").is_false()


## 판 시작 예열: 한산 우두머리(와키자카)의 간판 '군기 꽂기'를 큰 크기·작은 크기 둘 다 미리 그린다.
func test_warm_texts_cover_stage_boss_names() -> void:
	var stage := load("res://data/stages/hansan_1592.tres") as StageTheme
	var got := BossMoveName.warm_texts(TextWarm.bosses(stage))
	var sizes := {}
	for t in got:
		if String(t[1]) == Loc.t("군기 꽂기"):
			sizes[int(t[2])] = true
	assert_bool(sizes.has(BossMoveName.STYLE.signature_size)).is_true()
	assert_bool(sizes.has(BossMoveName.STYLE.small_size)).is_true()


## 등급 없는 이름(와키자카 '갈고리 당기기' 등)은 화면에 안 뜨니 예열에도 없다 — 크기 0 글 예열이 엔진 오류 줄을 냈다 (12-17).
func test_warm_texts_have_no_zero_size() -> void:
	for id in ["hansan_1592", "chochungdo", "gyeongbokgung_1433", "manchuria_395", "myeongnyang_1597", "yodong_402"]:
		var stage := load("res://data/stages/%s.tres" % id) as StageTheme
		for t in BossMoveName.warm_texts(TextWarm.bosses(stage)):
			assert_int(int(t[2])).override_failure_message("%s %s" % [id, t[1]]).is_greater(0)


## 큰 박자 필살은 옆 이름을 띄우지 않는다 (BossBreakCheck 외침 글자 몫, boss-big-beat 12-13 (가)): beat_* 이름이거나 BigBeat.attack.
func test_big_beat_skipped() -> void:
	var d := EnemyAttackData.new()
	assert_bool(BossMoveName.is_big_beat(d)).is_false()
	d.resource_name = "beat_wind_sweep"
	assert_bool(BossMoveName.is_big_beat(d)).is_true()
	var k := load("res://data/enemies/myeongnyang_kurushima.tres") as EnemyData
	assert_bool(BossMoveName.is_big_beat(k.boss_feel.big_beat.attack, k)).is_true()


## 간판 이름은 대장 머리 위 (군기 꽂기: 위쪽 큰 '깃발을 꺾어라' 알림과 겹치지 않게), 필살은 옆.
func test_signature_above_head() -> void:
	var st := BossMoveName.STYLE
	assert_float(st.signature_offset_k.x).is_equal(0.0)
	assert_float(st.signature_offset_k.y).is_less(-2.0)
	assert_float(st.offset_k.x).is_greater(1.0)


## 대장이 화면 위쪽이면 이름을 윗줄 HUD 아래로 내린다 (12-14: 와키·시마즈 간판 이름이 체력 막대 밑에 숨던 것). 아래면 그대로.
func test_name_kept_below_hud() -> void:
	var st := BossMoveName.STYLE
	assert_float(st.top_frac).is_between(0.15, 0.3)
	var h := 587.0
	var lift := 100.0
	assert_float(BossMoveName.below_hud(-40.0, h, lift)).is_equal_approx(h * st.top_frac + lift, 0.01)
	assert_float(BossMoveName.below_hud(400.0, h, lift)).is_equal(400.0)
	assert_float(BossMoveName.below_hud(-40.0, h, lift) - lift).is_greater_equal(h * st.top_frac)
