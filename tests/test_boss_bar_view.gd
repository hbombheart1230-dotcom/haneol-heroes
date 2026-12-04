extends GdUnitTestSuite
## 우두머리 체력 띠는 따로 그리는 층 (BossBarView): 우두머리를 칠 때 Hud 전체를 다시 그리지 않게. 그림·자국 움직임은 전과 같다.


func _boss_at(pct: float) -> Enemy:
	var e: Enemy = auto_free(Enemy.new())
	e.health = auto_free(Health.new())
	e.health.max = 1000
	e.health.current = roundi(1000 * pct)
	return e


func test_hud_carries_the_bar_layer_behind_its_own_drawing() -> void:
	var hud: Hud = auto_free(Hud.new())
	hud._ready()
	assert_object(hud.boss_bar.get_parent()).is_same(hud)
	assert_object(hud.boss_bar.hud).is_same(hud)
	hud.boss_bar._ready()
	assert_bool(hud.boss_bar.show_behind_parent).is_true()  # 물결 줄·알림 띠·결과 화면은 전처럼 띠 위
	assert_int(hud.boss_bar.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


## Hud가 바로 다시 그리는 값에 우두머리 체력이 없다 (그건 띠 층 몫).
func test_hud_key_has_no_boss_health() -> void:
	var hud: Hud = auto_free(Hud.new())
	assert_int(hud._redraw_key().size()).is_equal(6)


## 깎인 자국: 0.45초 머문 뒤 초당 0.6씩 따라 내려간다 (Hud에 있던 것과 같은 수).
func test_chip_waits_then_follows_like_before() -> void:
	var v: BossBarView = auto_free(BossBarView.new())
	var b := _boss_at(1.0)
	v._tick_chip(b, 1.0 / 60.0)
	assert_float(v.chip).is_equal(1.0)
	b.health.current = 500
	v._tick_chip(b, 0.2)
	assert_float(v.chip).is_equal(1.0)  # 머무는 중
	v._tick_chip(b, 0.3)
	assert_float(v.chip).is_equal(1.0)  # 0.5초: 머묾 끝
	v._tick_chip(b, 0.5)
	assert_float(v.chip).is_equal_approx(0.7, 0.001)
	v._tick_chip(b, 2.0)
	assert_float(v.chip).is_equal(0.5)
	b.health.current = 800  # 회복하면 자국이 바로 올라온다
	v._tick_chip(b, 1.0 / 60.0)
	assert_float(v.chip).is_equal(0.8)
