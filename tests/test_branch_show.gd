extends GdUnitTestSuite
## 패 화면 갈래 표시 (사용자 12-14 '추천' 가·나): 갈래 테두리 색, 갈래 칸, 잠기는 순간 띠, 형 패 도장·닫힘 줄, 시험 스위치.

const HERO := preload("res://data/heroes/yi_sun_sin.tres")

var show: BranchShowData
var show0 := true
var forms: UpgradeFormsData
var forms_keep := {}


func before_test() -> void:
	show = BranchShowData.get_default()
	show0 = show.on
	show.on = true
	forms = UpgradeFormsData.get_default()
	forms_keep = {"forms_on": forms.forms_on, "lock_on": forms.lock_on}
	forms.forms_on = true
	forms.lock_on = true
	BranchLockBanner.pending.clear()


func after_test() -> void:
	show.on = show0
	for k in forms_keep:
		forms.set(k, forms_keep[k])
	BranchLockBanner.pending.clear()


func _card(pool: UpgradePool, id: StringName) -> UpgradeDef:
	for u in pool.upgrades:
		if u.id == id:
			return u
	return null


func _branch(id: StringName) -> BranchDef:
	for br in HERO.upgrade_pool.branches:
		if br.id == id:
			return br
	return null


func test_branches_have_their_own_frame_colours_never_red_or_gold() -> void:
	var wave := _branch(&"wave")
	var blade := _branch(&"blade")
	assert_bool(wave.frame.a > 0.0 and blade.frame.a > 0.0).is_true()
	assert_bool(wave.frame.is_equal_approx(blade.frame)).is_false()
	assert_float(wave.frame.b).is_greater(wave.frame.r)  # 물결: 푸른 먹
	assert_float(absf(blade.frame.r - blade.frame.b)).is_less(0.1)  # 칼: 은빛 (빛깔 없이 밝은 회색)
	var all: Array[Color] = [show.form_frame]
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:  # 공용: 갈래 있는 영웅은 모두 데이터에 테두리 색
		for br in (load("res://data/heroes/%s.tres" % id) as HeroData).upgrade_pool.branches:
			assert_float(br.frame.a).override_failure_message("%s %s" % [id, br.id]).is_greater(0.0)
			all.append(br.frame)
	for c: Color in all:
		assert_bool(c.r > 0.6 and c.g < 0.3 and c.b < 0.3).override_failure_message("빨강 (적 예고 전용) %s" % c).is_false()
		var gold := UiStyle.GOLD
		var near := Vector3(c.r - gold.r, c.g - gold.g, c.b - gold.b).length()
		assert_float(near).override_failure_message("금 (무력화 전용) %s" % c).is_greater(0.15)


func test_edge_follows_branch_then_form_and_old_tier_when_off() -> void:
	var pool: UpgradePool = HERO.upgrade_pool
	var tier := Color(0.5, 0.5, 0.5)
	assert_bool(BranchShow.edge(pool, _card(pool, &"pado_more"), false, tier).is_equal_approx(_branch(&"wave").frame)).is_true()
	assert_bool(BranchShow.edge(pool, _card(pool, &"haeryong_wide"), false, tier).is_equal_approx(_branch(&"blade").frame)).is_true()
	assert_bool(BranchShow.edge(pool, _card(pool, &"vitality"), false, tier).is_equal_approx(tier)).is_true()  # 공용 패
	var whirl: UpgradeDef = HERO.major_pool.upgrades[0]
	assert_bool(BranchShow.edge(pool, whirl, true, tier).is_equal_approx(show.form_frame)).is_true()
	show.on = false
	assert_bool(BranchShow.edge(pool, _card(pool, &"pado_more"), false, tier).is_equal_approx(tier)).is_true()
	assert_bool(BranchShow.edge(pool, whirl, true, tier).is_equal_approx(tier)).is_true()


func test_track_counts_six_slots_and_marks_lock() -> void:
	var pool: UpgradePool = HERO.upgrade_pool
	var parts := BranchShow.track_parts(pool, {&"pado_more": 2, &"haeryong_wide": 1})
	assert_int(parts.size()).is_equal(2)
	assert_str(parts[0]["title"]).is_equal("물결")
	assert_int(parts[0]["slots"]).is_equal(6)  # 6칸째 = 간판 (reward_at)
	assert_int(parts[0]["filled"]).is_equal(2)
	assert_int(parts[1]["filled"]).is_equal(1)
	assert_bool(parts[0]["locked"] or parts[1]["locked"]).is_false()
	parts = BranchShow.track_parts(pool, {&"pado_more": 3, &"pado_long": 1, &"haeryong_wide": 1})
	assert_bool(parts[0]["locked"]).is_true()
	assert_bool(parts[1]["shut"]).is_true()
	parts = BranchShow.track_parts(pool, {&"pado_more": 3, &"pado_long": 3, &"haeil_big": 3})
	assert_int(parts[0]["filled"]).is_equal(6)  # 칸 수를 넘으면 꽉 찬 채로
	show.on = false
	assert_int(BranchShow.track_parts(pool, {&"pado_more": 2}).size()).is_equal(0)


func test_lock_banner_fires_the_moment_lock_is_met() -> void:
	var pool: UpgradePool = HERO.upgrade_pool
	var before := {&"pado_more": 2}
	var after := {&"pado_more": 3}
	assert_str(String(BranchLock.locked(pool, before))).is_empty()
	assert_bool(BranchLockBanner.note(pool, BranchLock.locked(pool, before), BranchLock.locked(pool, after))).is_true()
	assert_bool(BranchLockBanner.note(pool, &"wave", &"wave")).is_false()  # 이미 잠긴 채: 다시 안 띄움
	assert_int(BranchLockBanner.pending.size()).is_equal(1)
	var b: BranchLockBanner = auto_free(BranchLockBanner.new())
	b.step(0.0)
	assert_object(b.current).is_same(_branch(&"wave"))
	assert_str(b.text_of(b.current)).is_equal("물결 갈래로 잠김!")
	assert_str(b.sub_of(b.current)).is_equal("칼 갈래 패는 닫힘")  # 무엇이 닫히는지 (BranchLock.blocks, 12-15)
	assert_str(BranchLockBanner.rule_of(b.current)).starts_with("물살 · ")  # 갈래 규칙 줄 (12-14 '다', 규칙이 켜진 판)
	assert_float(b.alpha()).is_greater(0.0)
	b.step(show.show_time + show.rule_show_add + 0.01)  # 규칙 줄이 있으면 rule_show_add초 더
	assert_float(b.alpha()).is_equal(0.0)
	show.on = false
	assert_bool(BranchLockBanner.note(pool, &"", &"blade")).is_false()  # '지금': 예전처럼 안 띄움


func test_form_close_line_moves_under_the_card_when_on() -> void:
	var p := Player.new()
	p.hero = HERO
	add_child(auto_free(p))
	var b := RunBuild.new()
	b.begin(p, null, null, false)
	var whirl: UpgradeDef = b.hero.major_pool.upgrades[0]
	var joined := " ".join(UpgradeCardHints.lines(whirl, b, {}, 1, true))
	assert_str(joined).not_contains("닫힘")  # 새로: 미리 보기 줄에서 빠지고 패 아래 큰 글
	assert_int(show.close_px).is_greater(22)  # 예전 미리 보기 줄(value_label_px 22)보다 크게
	show.on = false
	assert_str(" ".join(UpgradeCardHints.lines(whirl, b, {}, 1, true))).contains("닫힘")


func test_warm_texts_cover_track_stamp_and_close_lines() -> void:
	var all := ""
	for t: Array in BranchShow.warm_texts(HERO, 212.0):
		all += String(t[1])
	for ch in ["물", "결", "칼", "/", "잠", "김", "형", "닫", "힘"]:
		assert_str(all).contains(ch)


func test_storm_sign_has_its_own_icon() -> void:
	var storm := _branch(&"blade").reward  # 간판은 갈래 보상 (더미 밖)
	assert_str(String(storm.id)).is_equal("sign_storm")
	assert_str(storm.icon.resource_path).ends_with("sign_storm.png")
	for u in HERO.upgrade_pool.upgrades + HERO.major_pool.upgrades:
		if u != storm:
			assert_object(u.icon).override_failure_message(String(u.id)).is_not_same(storm.icon)


func test_switch_is_in_test_toggles_default_new() -> void:
	var it: Dictionary = {}
	for x in (load("res://data/feel/test_toggles.tres") as TestTogglesData).items:
		if x["id"] == &"branch_show":
			it = x
	assert_str(String(it.get("res", ""))).is_equal(BranchShowData.PATH)
	assert_str(String(it.get("prop", ""))).is_equal("on")
	assert_array(it["values"]).is_equal([true, false])
	assert_int(int(it["default"])).is_equal(0)
	assert_array(it["names"]).is_equal(["새로", "지금"])
	assert_bool((load(BranchShowData.PATH) as BranchShowData).on).is_true()  # 출시 빌드 = 파일 값 = 새로
