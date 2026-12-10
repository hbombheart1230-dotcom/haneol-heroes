extends GdUnitTestSuite
## 위 체력 띠·머리 위 이름표는 칭호를 떼고 이름만 (사용자 12-10 안 가). 칭호는 소개 카드에만.
## 긴 "칭호 · 이름"은 띠에서 46 → 26px(광폭 17)로 줄고 이름표끼리 겹쳤다 (노트 name_fit_12-10.md).


func test_name_only_drops_title() -> void:
	assert_str(BossIntroDraw.name_only("왜 수군 기함 대장 · 다치바나 무네시게")).is_equal("다치바나 무네시게")
	assert_str(BossIntroDraw.name_only("객귀 왜 수군 부장")).is_equal("객귀 왜 수군 부장")  # 칭호 없는 이름은 통째
	assert_str(BossIntroDraw.name_only("왜 수군 부장 · ")).is_equal("왜 수군 부장 · ")  # 이름 쪽이 비면 통째 (빈 이름표 안 됨)


## 모든 적장 이름이 이름만으로는 줄지 않는다: 체력 띠 "이름 외 2" 46px 그대로, 머리 위 이름표 기준 크기 그대로.
func test_every_commander_name_fits_full_size() -> void:
	var bar_w := 720.0 - BossBarDrawer.TOP_FREE.x - 118.0  # 기준 폭 720 (S20·폴드 겉화면), Hud.boss_bar_right 118
	var fmt := WaveBannerData.default().more_format
	var n := 0
	for f in DirAccess.get_files_at("res://data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var d := load("res://data/enemies/" + f) as EnemyData
		if d == null or not (d.is_elite or d.is_boss) or d.display_name == "":
			continue
		n += 1
		var nm := BossIntroDraw.name_only(d.display_name)
		var tag_px := EnemyNameTag.BOSS_PX if d.is_boss else EnemyNameTag.NAME_PX
		assert_int(BossBanner.fit_px(nm, tag_px, 360.0)).override_failure_message("이름표 " + nm).is_equal(tag_px)
		if d.is_boss or d.boss_feel:
			assert_int(BossBanner.fit_px(fmt % [nm, 2], 46, bar_w)).override_failure_message("체력 띠 " + nm).is_equal(46)
	assert_int(n).is_greater(60)
