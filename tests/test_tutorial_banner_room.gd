extends GdUnitTestSuite
## 조작 연습의 아래 띠는 오른쪽 아래 기술 표시 줄을 비켜선다.


## 16:9 · S20 · Fold 7 겉·안 · 폴드 펼침: 어느 단계에서도 아래 띠가 기술 표시 줄을 덮지 않는다.
func test_banner_never_covers_the_skill_area_on_any_step_or_screen() -> void:
	for vp: Vector2 in [Vector2(720, 1280), Vector2(720, 1600), Vector2(720, 1680), Vector2(1153, 1280), Vector2(1365, 1280)]:
		var ov: TutorialOverlay = auto_free(TutorialOverlay.new())
		add_child(ov)
		ov.size = vp
		ov.run = TutorialProgress.new(load("res://data/tutorial/controls.tres") as TutorialData)
		var area := SkillButtonDrawer.status_rect(vp)
		var steps := 0
		while not ov.run.is_done() and steps < 20:
			var b := ov.banner_rect()
			assert_bool(b.intersects(area)).override_failure_message("%s %s: 띠 %s가 기술 자리 %s를 덮음" % [vp, ov.run.current().event, b, area]).is_false()
			assert_bool(b.intersects(ov.skip_rect())).is_false()
			ov.run.pass_step()
			steps += 1
		assert_int(steps).is_greater(3)
