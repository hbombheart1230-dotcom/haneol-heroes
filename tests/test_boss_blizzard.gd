extends GdUnitTestSuite
## 모용희 눈보라 (12-21 원소표): 사임당식 새 그림(회오리·장막·갈고리 띠)으로 갈아 끼우고, 칼 휘두르기 초승달은 그대로 결만.
## keep_art: 원소 획은 그림 위에 더함. 요동 후연 중장·정예도 같은 눈보라 (무대 원소로 빌려 씀). 스위치 지금이면 아무것도 바뀌지 않는다.


func _fx() -> EnemyFxSet:
	return load("res://data/vfx/enemy/murongxi_fx.tres") as EnemyFxSet


func _tex(p: String) -> Texture2D:
	return load("res://assets/vfx/enemy/%s.png" % p) as Texture2D


func _vfx(tex: Texture2D) -> SkillVfxData:
	var v := SkillVfxData.new()
	v.decal = tex
	v.decal_size = 333.0
	v.decal_time = 0.77
	return v


func test_set_is_blizzard() -> void:
	var e := _fx().element
	assert_str(String(e.element)).is_equal("blizzard")
	assert_bool(e.keep_art).is_true()
	for k in [EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.PULL, EnemyAttackData.Kind.SLAM]:
		assert_object(e.strike_for(k)).is_not_null()
	assert_object(e.gather).is_not_null()
	assert_object(e.slam_art.decal).is_same(_tex("murongxi_hero/blizzard/chop_blizzard"))  # 내려 베기 (지금 그림 없음)


## 새 그림으로 갈아 끼움 — 크기·시간은 원래 그대로 (판정 끝 = 그림 끝), 결이 있음. 장막은 시간만 배율 (art_life_mul).
func test_new_art_swapped_same_size() -> void:
	var fx := _fx()
	var el := fx.element_set()
	for pair in [["murongxi_hero/storm", "murongxi_hero/blizzard/storm_blizzard", 1.0, 1.0], ["murongxi_hero/wall", "murongxi_hero/blizzard/wall_blizzard", 1.0, 2.6],
			["murongxi_hero/spin", "murongxi_hero/spin", 1.0, 1.0]]:
		var v := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, _vfx(_tex(pair[0])))
		assert_object(v.decal).override_failure_message(pair[0]).is_same(_tex(pair[1]))
		assert_float(v.decal_size).override_failure_message(pair[0]).is_equal_approx(333.0 * float(pair[2]), 0.01)
		assert_float(v.decal_time).override_failure_message(pair[0]).is_equal_approx(0.77 * float(pair[3]), 0.001)
		assert_float(v.paint_sweep).override_failure_message(pair[0]).is_greater(0.0)
	assert_bool(el.art_size_mul.is_empty() and el.art_life_mul.size() == 1).is_true()  # 크기 배율 없음 (판정에 맞춤 12-22), 시간만 장막 하나
	# 갈고리 당기기 띠 = 아틀라스 조각 열쇠
	var band := (fx.strike[EnemyAttackData.Kind.PULL] as SkillVfxData)
	var b := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, band)
	assert_object(b.strip).is_same(_tex("murongxi_hero/blizzard/hook_blizzard_band"))
	assert_float(b.strip_width).is_equal(band.strip_width)


## 요동 후연 중장·정예: 무대 원소로 빌려 씀 (12-21 메인: 사본 벌 대신 StageTheme.element, north 벌 빌리기는 misc 가지). 부채꼴·둘레는 비움.
func test_troops_share_blizzard() -> void:
	var th := load("res://data/stages/yodong_402.tres") as StageTheme
	assert_object(th.element).is_not_null()
	assert_str(th.element.resource_path).contains("murongxi_blizzard_troop")
	assert_str(String(th.element.element)).is_equal("blizzard")
	assert_object(th.element.cone).is_null()
	assert_object(th.element.ring).is_null()
	assert_object(th.element.gather).is_not_null()


## 색 (12-23 사용자 '다 너무 시커멓지 않니'): 하늘빛 눈보라 — 색 있는 칸은 모두 하늘색 띠(180~220°) 안, 보라·빨강 없음.
func test_palette() -> void:
	for p in ["storm_blizzard", "wall_blizzard", "hook_blizzard", "chop_blizzard"]:
		var img := _tex("murongxi_hero/blizzard/" + p).get_image()
		img.decompress()
		var bad := 0
		var seen := 0
		for y in range(0, img.get_height(), 2):
			for x in range(0, img.get_width(), 2):
				var c := img.get_pixel(x, y)
				if c.a < 0.3:
					continue
				seen += 1
				if c.s > 0.35 and c.v > 0.25 and (c.h * 360.0 < 180.0 or c.h * 360.0 > 220.0):
					bad += 1
		assert_float(float(bad) / maxf(seen, 1.0)).override_failure_message(p).is_less(0.03)


## 그림 끝 = 판정 끝 (12-22 메인): 방패 성벽 70, 눈보라 고리 박자마다 — 세로 화면(너비 660)에서도 상한에 깎여 안전한 안쪽으로 들어가지 않는다.
func test_wall_and_snow_ring_fit_the_hit() -> void:
	var fx := _fx()
	var st := SkillStageFeel.new()
	for c: Array in [["murongxi_wall", 70.0, 0.0], ["murongxi_snow_ring", 440.0, 260.0], ["murongxi_snow_ring", 300.0, 120.0]]:
		var v := BossElementFx.swap(fx, EnemyFxSet.Slot.IMPACT, load("res://data/vfx/enemy/%s.tres" % c[0]) as SkillVfxData)
		assert_object(v.decal).is_same(_tex("murongxi_hero/blizzard/wall_blizzard"))
		var pl := FxCoverage.plan(v, 0, float(c[1]) * fx.boost(), st, 660.0)  # EnemyAttackFx.play와 같은 반지름
		var r := float(pl["size"]) * 0.5
		assert_float(r * 0.92).override_failure_message(str(c)).is_equal_approx(float(c[1]), 2.0)  # 고리 바깥 끝
		assert_float(r * 0.66).override_failure_message(str(c)).is_greater_equal(float(c[2]))  # 고리 안쪽 끝은 안전한 곳 밖
		assert_float(float(pl["grow"])).is_equal(1.0)


func test_donut_center_kept_clear() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SHOCKWAVE
	d.ring_inner = 260.0
	assert_bool(BossElementFx.clears_donut(_fx(), d)).is_true()
	assert_bool(BossElementFx.clears_donut(load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet, d)).is_false()  # 다른 대장은 그대로
	d.ring_inner = 0.0
	assert_bool(BossElementFx.clears_donut(_fx(), d)).is_false()


## 제 그림이 있는 내려찍기(방패 성벽)에는 기본 내려 베기 그림을 겹치지 않는다. 없으면(내려 베기) 그대로 넣는다.
func test_slam_art_only_when_no_own_art() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	assert_bool(BossElementFx.fills_slam(_fx(), d)).is_true()
	d.impact_vfx = load("res://data/vfx/enemy/murongxi_wall.tres") as SkillVfxData
	assert_bool(BossElementFx.fills_slam(_fx(), d)).is_false()


## 판정 끝에 못박은 그림은 붓 커지기를 안 하고, 딸린 심·잔향도 상한에 안 깎인다 (깎이면 안전한 안쪽에 작은 고리가 하나 더 생겼다, 12-22).
func test_pinned_ring_layers_stay_at_the_edge() -> void:
	var fx := _fx()
	for n in ["murongxi_wall", "murongxi_snow_ring"]:
		var v := BossElementFx.swap(fx, EnemyFxSet.Slot.IMPACT, load("res://data/vfx/enemy/%s.tres" % n) as SkillVfxData)
		var b := BossBrush.adopt(EnemyAttackFx.framed(v, fx, 3), fx)
		assert_float(BossBrush.grow_of(b, 1.0)).override_failure_message(n).is_equal(1.0)
		assert_object(b.stack).is_not_null()
		for l in b.stack.layers:
			if l.has_decal():
				assert_bool(l.fit_exact and l.fit_uncapped).override_failure_message(n).is_true()
				var pl := FxCoverage.plan(l, 0, 440.0 * fx.boost(), SkillStageFeel.new(), 660.0)
				assert_float(float(pl["size"]) * 0.5 * 0.92).override_failure_message(n).is_equal_approx(440.0, 2.0)


## 칼 휘두르기·밀어내기 손질 (12-23): 초승달 한 장이 겨눈 쪽으로, 옆 칸 초승달·갈고리 획·뒤에 남는 서리 없음. 밀어내기는 온 둘레가 맞으니 회오리 하나가 판정 원에.
func test_cone_moves_are_trimmed() -> void:
	var fx := _fx()
	var s := fx.element_set()
	var spin := fx.hero.strike[EnemyAttackData.Kind.CONE] as SkillVfxData
	assert_int(spin.piece_count).is_equal(0)
	assert_float(spin.decal_angle_deg).is_equal(-135.0)  # 불룩한 쪽이 겨눈 쪽으로
	assert_int(spin.stack.layers.size()).is_equal(0)
	assert_int(s.fan_fill.size() + s.fan_fill_hard.size()).is_equal(0)
	assert_bool(s.mark_cone).is_false()
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CONE
	d.radius = 210.0
	d.angle_degrees = 160.0
	d.move_name = "칼 휘두르기"
	assert_object(ArtTrim.trims(fx, d)).is_not_null()
	assert_bool(s.no_stroke.has(BossElementFx.move_id(d))).is_true()
	assert_that(BossElementFx.late_pos(s, d, Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT)).is_null()
	d.move_name = ""
	d.resource_name = "read_push"
	d.angle_degrees = 360.0
	assert_object(ArtTrim.trims(fx, d)).is_not_null()
	assert_bool(s.no_stroke.has(BossElementFx.move_id(d))).is_true()
	assert_that(BossElementFx.late_pos(s, d, Vector2(5, 6), Vector2.ZERO, Vector2.RIGHT)).is_equal(Vector2(5, 6))  # 몸 가운데
	var st := BossElementFx.late_stack(s, d)
	assert_int(st.layers.size()).is_equal(1)
	assert_float(st.layers[0].fitted_size(d.radius * s.late_cone_k) * 0.5 * st.layers[0].art_fill).is_equal_approx(210.0, 0.5)  # 그림 끝 = 판정 끝
	assert_float(st.layers[0].decal_time).is_less(1.0)
	d.kind = EnemyAttackData.Kind.SLAM
	d.resource_name = ""
	assert_object(BossElementFx.late_stack(s, d)).is_same(s.late)
