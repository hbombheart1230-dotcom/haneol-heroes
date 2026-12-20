extends GdUnitTestSuite
## 세종 사임당식 (12-20 사용자 승인): 그림만 — 0.24초 칠함 곡선, 먹 → 색 → 빛, 다 그은 순간 정점, 꼬리부터 마름.

const SJ := "res://data/heroes/sejong.tres"


## 세종 그림 조각은 사임당 칠함 값으로 칠해진다 (0.24초, 칠 차례).
func test_sejong_paint_values() -> void:
	var p: Dictionary = StrokeReveal.data().paint.get("sejong", {})
	assert_float(float(p.get("draw_on", 0.0))).is_equal_approx(0.24, 0.001)
	assert_float(float(p.get("pieces_on", 0.0))).is_equal_approx(0.24, 0.001)
	assert_float(float(p.get("rank", 0.0))).is_greater(0.0)


## 터짐 그림(별 터짐·유성 불꽃·번쩍)은 결 따라 안 → 밖으로 그어진다 (한 장이 뿅 뜨지 않음).
func test_burst_arts_sweep() -> void:
	var h := load(SJ) as HeroData
	var c := h.kit.charge as ConstellationSkill
	for v: SkillVfxData in [h.kit.dash.vfx_impact, h.attack.ranged_splash_vfx, c.star_burst_vfx, c.link_light.flash]:
		assert_float(v.paint_sweep).override_failure_message(v.resource_path).is_greater(0.0)
		assert_bool(v.paint_out).is_true()
	assert_float((h.kit.counter.vfx_impact as SkillVfxData).decal_grow).is_greater_equal(1.0)


## 붓 선: 0.24초에 그어지고 다 그은 순간이 정점, 머문 뒤 마름.
func test_swing_line_peaks_when_drawn() -> void:
	var sw := SejongBrush.SWING
	assert_float(sw.draw).is_equal_approx(0.24, 0.001)
	assert_float(sw.peak_t()).is_equal_approx(0.24, 0.001)
	assert_float(sw.shown(0.12)).is_equal_approx(StrokeReveal.ease_out(0.5), 0.001)
	assert_float(sw.ink(sw.peak_t())).is_greater(sw.ink(0.0))


## 미리 그은 별 선은 별이 박힐 때 다시 긋지 않는다; 별 사이가 draw보다 짧으면 미리 긋지 않는다.
func test_link_ahead_skips_relink() -> void:
	var c := (load(SJ) as HeroData).kit.charge as ConstellationSkill
	var host: Node = auto_free(Node.new())
	add_child(host)
	SejongBrush._ahead.clear()
	assert_bool(SejongBrush.link_ahead(c, host, Vector2.ZERO, Vector2(100, 0), 0.1)).is_false()
	assert_bool(SejongBrush.link_ahead(c, host, Vector2.ZERO, Vector2(100, 0), 0.28)).is_true()
	assert_bool(SejongBrush.link(c, Vector2.ZERO, Vector2(100, 0))).is_false()  # 미리 그은 선
	assert_bool(SejongBrush._ahead.is_empty()).is_true()
	SejongBrush._ahead.clear()


## 성좌진 빛살: 먹 밑칠이 색보다 앞서 그어지고, 빛살은 0.24초 칠함 곡선, 머문 뒤 마름.
func test_star_rays_ink_leads() -> void:
	var d := StarRayFx.DATA
	assert_bool(d.brush).is_true()
	assert_float(d.grow).is_equal_approx(0.24, 0.001)
	assert_float(d.ink_lead).is_less(1.0)
	assert_float(d.hold).is_greater(0.0)


func test_fall_in_paints_star_from_ink() -> void:
	var fx := Node2D.new()
	add_child(fx)
	var rec := {"color": Color(1, 0.86, 0.45, 1), "size": 100.0, "dur": 1.0}
	SejongBrush.fall_in(fx, rec)
	assert_float((rec["color"] as Color).a).is_equal_approx(0.0, 0.001)  # 처음은 먹빛, 보이지 않게
	assert_float(float(rec["size"])).is_equal_approx(60.0, 0.01)
	await get_tree().create_timer(0.3).timeout
	assert_float((rec["color"] as Color).a).is_equal_approx(1.0, 0.001)  # 0.24초 뒤 제 색
	assert_float(float(rec["size"])).is_equal_approx(100.0, 0.01)
	fx.queue_free()
