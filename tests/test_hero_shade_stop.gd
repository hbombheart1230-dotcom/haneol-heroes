extends CardsV4Rig
## 파도격 분신 (32 검토 12-26): 시전이 멈췄거나 영웅이 없으면 베지 않는다.

func test_stopped_or_missing_player_cannot_cut() -> void:
	var c := SkillContext.new()
	assert_bool(HeroShade.can_cut(c, null)).is_false()
	assert_bool(HeroShade.can_cut(null, null)).is_false()
	c.stopped = true
	assert_bool(HeroShade.can_cut(c, null)).is_false()


## 사임당식 (38): 획은 맞기 0.12초 앞부터 그어져 맞는 순간 다 그어지고 가장 진하다. 앞서 시작해도 분신이 나타난 뒤다.
func test_the_stroke_is_drawn_before_the_hit() -> void:
	var s := HeroShade.SWING
	assert_float(s.peak_t()).is_greater_equal(0.12)
	assert_float(s.shown(s.peak_t())).is_equal_approx(1.0, 0.001)
	assert_float(s.ink(s.peak_t())).is_greater(s.ink(0.0))
	assert_float(HeroShade.RUN + HeroShade.BREATH - s.peak_t()).is_greater(HeroShade.RUN * 0.8)


## 실제로 돌려서: 획이 먼저 그어지기 시작하고 0.12초 뒤에 친다. 그 사이 끊기면 치지 않는다.
func test_the_shade_draws_then_hits() -> void:
	for stopped: bool in [false, true]:
		enemies.clear()
		_build(load("res://data/heroes/yi_sun_sin.tres"))
		var en := _foe(Vector2(300, 0), BOSS)
		var s := HeroShade.spawn(ctx, Vector2.ZERO, Vector2.RIGHT, 260.0, 90.0, 10, MirrorCopyData.new(), player.hero.kit.dash as PadoSkill)
		s.set_physics_process(false)
		var drew := -1
		var hit := -1
		for i in 40:
			s._physics_process(1.0 / 60.0)
			if s._drew and drew < 0:
				drew = i
				ctx.stopped = stopped
			if s._cut and hit < 0:
				hit = i
		assert_int(hit - drew).is_between(7, 8)
		assert_float(player.art_over_left).is_equal(0.0)  # 그림(Feedback)이 없으면 몸 층도 안 건드린다
		assert_int(int(en.get_meta(&"n"))).is_equal(0 if stopped else 1)
		s.queue_free()
