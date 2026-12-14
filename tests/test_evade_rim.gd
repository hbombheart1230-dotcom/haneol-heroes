extends GdUnitTestSuite
## 영웅 몸 테두리 (EvadeRim): 회피 성공 무적 금테는 12-14에 뺐다 (회피 무적 0, 사용자 '추천') — 피해도 테두리 없음.
## 내닫기 끝 무적 테두리·늘 켜진 테두리는 그대로. 튜토리얼 반격 단계 글은 무적 이야기 없이 (12-14).

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const TUTORIAL := preload("res://data/tutorial/controls.tres")


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = YI
	add_child(p)
	p.set_physics_process(false)
	return p


func _rim(p: Player) -> EvadeRim:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = YI.sprite_sheet.build_sprite_frames()
	s.play(&"idle_2")
	p.add_child(s)
	var r := EvadeRim.new(p, s)
	p.add_child(r)
	return r


## 회피 금테는 없다: 무적을 쥐여 줘도 (예전 장치 값 1초) 피한 뒤 테두리가 켜지지 않는다.
func test_no_rim_after_evade() -> void:
	var p := _player()
	p.evade_invuln_time = 1.0
	var r := _rim(p)
	assert_float(r.strength()).is_equal(0.0)
	p.grant_invulnerability(1.0)  # 회피가 아닌 무적 (보스 연출 등): 테두리 없음
	assert_float(r.strength()).is_equal(0.0)
	p.register_evade()
	assert_float(r.strength()).is_equal(0.0)


## 내닫기 끝 무적 테두리는 남은 만큼 (먹빛).
func test_dash_after_rim_fades_with_time_left() -> void:
	var p := _player()
	var r := _rim(p)
	p.dash_after_total = 1.0
	p.dash_after_left = 0.5
	assert_float(r.strength()).is_equal_approx(0.5, 0.001)
	assert_that(r.rim_color(r.strength())).is_equal(DashAfterInvulnData.get_default().rim_color)


## 피격 무적(흰 깜빡임)에는 금빛 테두리가 없다.
func test_hurt_invuln_has_no_rim() -> void:
	var p := _player()
	var r := _rim(p)
	p._take_hit(5)
	assert_float(r.strength()).is_equal(0.0)


func test_rim_draws_in_tree() -> void:
	var p := _player()
	var r := _rim(p)
	p.register_evade()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(is_instance_valid(r)).is_true()


func test_tutorial_counter_has_no_invuln_claim() -> void:
	var found := false
	for s in TUTORIAL.steps:
		if s.event == &"skill_counter":
			for t: String in [s.hint, s.button_hint]:
				assert_str(t).contains("피한 뒤")
				assert_str(t).contains("곧바로")
				assert_str(t).not_contains("맞지 않습니다")
				assert_str(t).not_contains("금빛 테두리")
			found = true
		if s.event == &"skill_dash":
			assert_str(String(s.hero_hints.get("yi_sun_sin", ""))).contains("뒤로 빠지기")
	assert_bool(found).is_true()


## 세종만 늘 켜진 금빛 테두리 (붉은 곤룡포 ↔ 붉은 적 예고, 사용자 2026-12-05 '가', 굵기 3px): 회피 금테보다 굵지 않고 옅다, 다른 영웅은 없음.
func test_idle_rim_only_sejong_and_fainter_than_evade() -> void:
	var sejong := load("res://data/heroes/sejong.tres") as HeroData
	assert_float(sejong.idle_rim_color.a).is_greater(0.0)
	var evade := load(EvadeRimData.PATH) as EvadeRimData
	assert_float(sejong.idle_rim_px).is_less_equal(evade.width_px)  # 굵기는 넘지 않고 (사용자 3px), 진하기로 구별
	assert_float(sejong.idle_rim_color.a).is_less(evade.color.a)
	assert_bool(sejong.idle_rim_color.r > sejong.idle_rim_color.b + 0.3).is_true()  # 따뜻한 색 (빨강이 파랑보다 높다)
	assert_float(sejong.idle_rim_color.g).is_greater(0.7)  # 금빛 (붉은 인주 아님: 초록이 높다)
	for id in ["yi_sun_sin", "gwanggaeto", "shin_saimdang"]:
		assert_float((load("res://data/heroes/%s.tres" % id) as HeroData).idle_rim_color.a).override_failure_message(id).is_equal(0.0)
	var p := _player()
	assert_float(_rim(p).idle_color().a).is_equal(0.0)  # 순신: 없음


## 늘 테두리는 그림 칸이 그대로면 다시 그리지 않는다 (테두리가 켜진 동안은 매 틀).
func test_idle_rim_redraws_only_on_frame_change() -> void:
	var p := _player()
	var r := _rim(p)
	assert_bool(r.needs_redraw()).is_true()  # 처음
	assert_bool(r.needs_redraw()).is_false()  # 그대로
	r.sprite.position += Vector2(1, 0)
	assert_bool(r.needs_redraw()).is_true()  # 그림 자리가 바뀜
	r.sprite.frame = 1 - mini(r.sprite.frame, 1) if r.sprite.sprite_frames.get_frame_count(r.sprite.animation) > 1 else r.sprite.frame
	if r.sprite.sprite_frames.get_frame_count(r.sprite.animation) > 1:
		assert_bool(r.needs_redraw()).is_true()  # 칸이 바뀜
	assert_bool(r.needs_redraw()).is_false()
	p.dash_after_total = 1.0
	p.dash_after_left = 0.5
	assert_bool(r.needs_redraw()).is_true()  # 테두리 켜짐: 매 틀
	assert_bool(r.needs_redraw()).is_true()
