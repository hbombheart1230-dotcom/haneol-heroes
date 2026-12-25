extends GdUnitTestSuite
## 중장 셋의 체력이 저마다 보인다 (사용자 12-24 "중장 셋은 뭉뚱그려서 각각이 안 보여서 타게팅이 어렵네"):
## 위쪽 띠 = 겨눈 중장 (대장이 있으면 늘 대장), 머리 위 막대는 다치기 전부터 저마다.

const SCENE := preload("res://scenes/enemy.tscn")
const MIDS := ["waegun_elite", "waegun_gunner_captain", "waegun_drummer"]

var p: Player
var aa: AutoAttack
var hud: Hud
var bars: EnemyBars


func before_test() -> void:
	GameSettings.enemy_hp_bars = true
	p = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres") as HeroData
	aa = AutoAttack.new()
	aa.name = "AutoAttack"
	aa.player = p
	aa.data = p.hero.attack
	p.add_child(aa)
	add_child(p)
	p.set_physics_process(false)
	aa.set_physics_process(false)
	hud = auto_free(Hud.new())
	hud.player = p
	add_child(hud)
	hud.set_process(false)
	bars = auto_free(EnemyBars.new())
	add_child(bars)
	bars.set_process(false)


func _foe(id: String, at: Vector2) -> Enemy:
	var e: Enemy = SCENE.instantiate()
	e.data = load("res://data/enemies/%s.tres" % id)
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	e.target = p
	return e


func _three() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i in 3:
		out.append(_foe(MIDS[i], Vector2(-150 + 150 * i, -200)))
	return out


func _bar_of(e: Enemy) -> Array:
	for b: Array in bars.bars():
		if (b[0] as Vector2).is_equal_approx(e.global_position + Vector2(0, EnemyNameTag.base_y(e))):
			return b
	return []


func test_band_follows_the_one_being_hit_and_its_health() -> void:
	var m := _three()
	aa.keep.commit(p, aa.stats(), m[0])
	assert_object(hud.boss()).is_same(m[0])
	aa.keep.commit(p, aa.stats(), m[1])
	m[1].health.current = m[1].health.max / 2
	assert_object(hud.boss()).is_same(m[1])
	assert_float(hud.boss().health.percent()).is_equal_approx(0.5, 0.05)
	var trash := _foe("waegun_soldier", Vector2(0, -60))
	aa.keep.commit(p, aa.stats(), trash)  # 졸병을 치는 동안은 앞의 중장 그대로
	assert_object(hud.boss()).is_same(m[1])
	m[1].health.current = 0  # 죽으면 남은 중에 가까운 것
	m[2].global_position = Vector2(20, -90)
	assert_object(hud.boss()).is_same(m[2])


## 바뀔 때 자국은 새 주인의 값에서 시작한다.
func test_chip_starts_from_the_new_owner() -> void:
	var m := _three()
	m[1].health.current = m[1].health.max / 4
	var v: BossBarView = auto_free(BossBarView.new())
	v._tick_chip(m[0], 1.0 / 60.0)
	assert_float(v.chip).is_equal(1.0)
	v._tick_chip(m[1], 1.0 / 60.0)
	assert_float(v.chip).is_equal_approx(m[1].health.percent(), 0.001)
	v._tick_chip(m[0], 1.0 / 60.0)
	assert_float(v.chip).is_equal(1.0)


func test_a_commander_always_owns_the_band() -> void:
	var m := _three()
	var boss := _foe("waegun_commander", Vector2(0, -400))
	m[1].health.current = m[1].health.max / 2
	aa.keep.commit(p, aa.stats(), m[1])
	assert_object(hud.boss()).is_same(boss)
	assert_array(_bar_of(boss)).is_empty()  # 대장은 위쪽 띠만
	assert_bool(_bar_of(m[1])[4]).is_true()  # 겨눈 중장은 머리 위에서 보인다


## 저마다 제 막대: 다치면 나타나고, 저마다 줄고, 겨눈 것 하나만 테.
func test_each_has_its_own_bar_before_and_after_damage() -> void:
	var m := _three()
	for e in m:
		assert_array(_bar_of(e)).is_empty()  # 졸병과 같은 규칙: 다치기 전엔 막대 없음 (이름만)
	for i in 3:
		m[i].health.current = roundi(m[i].health.max * (0.8 - 0.25 * i))
	aa.keep.commit(p, aa.stats(), m[2])
	var aimed := 0
	for i in 3:
		var b := _bar_of(m[i])
		assert_float(b[1]).is_equal_approx(0.8 - 0.25 * i, 0.02)
		aimed += int(b[4])
	assert_int(aimed).is_equal(1)
	assert_bool(_bar_of(m[2])[4]).is_true()


## 이름: 겨눈 중장만 늘 또렷, 나머지는 처음 나올 때 잠깐 (12-25 "가리지 않게").
func test_only_the_aimed_name_stays() -> void:
	var m := _three()
	aa.keep.commit(p, aa.stats(), m[1])
	bars.bars()
	assert_float(EnemyBars.name_alpha(m[1], true)).is_equal(1.0)
	assert_float(EnemyBars.name_alpha(m[0], false)).is_equal(1.0)  # 막 나옴
	m[0].set_meta(EnemyBars.SEEN, GameTime.now_ms() - EnemyBars.NAME_SHOW_MS - EnemyBars.NAME_OUT_MS - 10)
	assert_float(EnemyBars.name_alpha(m[0], false)).is_equal(0.0)
	assert_float(EnemyBars.name_alpha(m[0], true)).is_equal(1.0)


## 막대는 졸병과 같은 크기, 쌓지 않고 머리 바로 위: 뭉쳐도 한 자리에서 안 올라간다.
func test_bars_are_trash_size_and_never_stack() -> void:
	var m := _three()
	var alone: Array[float] = []
	for e in m:
		bars.bars()
		alone.append(EnemyNameTag.base_y(e))
	for i in 3:
		m[i].global_position = Vector2(10.0 * i, -200)
	bars.bars()
	for i in 3:
		assert_float(EnemyNameTag.base_y(m[i])).is_equal_approx(alone[i], 1.0)


## 겨누지 않은 중장 막대가 서로 겹치면 더 옅게, 겨눈 것은 그대로.
func test_overlapping_unaimed_bars_are_fainter() -> void:
	var m := _three()
	for i in 3:
		m[i].global_position = Vector2(4.0 * i, -200)
		m[i].health.current = m[i].health.max / 2
	aa.keep.commit(p, aa.stats(), m[0])
	var list := bars.bars()
	var rects: Array[Rect2] = []
	for b: Array in list:
		rects.append(Rect2((b[0] as Vector2) - Vector2(bars.width * 0.5, 0), Vector2(bars.width, InkUiStyle.default().enemy_bar_height)))
	var a := bars._alphas(list, rects, true)
	var ai := list.find_custom(func(b: Array) -> bool: return b[4])
	for i in 3:
		if i == ai:
			assert_float(a[i]).is_equal(1.0)
		else:
			assert_float(a[i]).is_equal(EnemyBars.OVERLAP_FADED)


## 정예 이름도 중장과 같은 규칙: 처음 잠깐, 그 뒤엔 겨눴을 때만 (옆 적 얼굴을 덮지 않게). 막대를 끄면 적이 스스로 늘 그린다.
func test_elite_name_follows_the_same_rule() -> void:
	var el := _foe("waegun_captain", Vector2(0, -150))
	bars.bars()
	assert_bool(el.has_meta(EnemyBars.SEEN)).is_true()
	assert_bool(el.has_meta(EnemyNameTag.TAG_Y)).is_true()
	assert_float(EnemyBars.name_alpha(el, false)).is_equal(1.0)
	el.set_meta(EnemyBars.SEEN, GameTime.now_ms() - EnemyBars.NAME_SHOW_MS - EnemyBars.NAME_OUT_MS - 10)
	assert_float(EnemyBars.name_alpha(el, false)).is_equal(0.0)
	assert_float(EnemyBars.name_alpha(el, true)).is_equal(1.0)
	GameSettings.enemy_hp_bars = false
	bars.bars()
	assert_bool(el.has_meta(EnemyNameTag.TAG_Y)).is_false()


func _layout(list: Array) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for b: Array in list:
		rects.append(Rect2((b[0] as Vector2) - Vector2(bars.width * 0.5, 0), Vector2(bars.width, InkUiStyle.default().enemy_bar_height)))
	return rects


## 겨눈 중장은 겹치고 영웅이 그 자리에 서도 또렷하고, 맨 위에 그려진다 (사용자 12-25 "중장 피통 잘 안보여").
func test_the_aimed_bar_stays_clear_and_on_top() -> void:
	var m := _three()
	for i in 3:
		m[i].global_position = Vector2(4.0 * i, -200)
		m[i].health.current = m[i].health.max / 2
	aa.keep.commit(p, aa.stats(), m[0])
	var list := bars.bars()
	var ai := list.find_custom(func(b: Array) -> bool: return b[4])
	p.global_position = list[ai][0] + Vector2(0, 8)
	var a := bars._alphas(list, _layout(list), true)
	for i in 3:
		assert_float(a[i]).is_greater_equal(EnemyBars.AIMED_MIN if i == ai else 0.5)
	assert_int(bars._aimed_on_top(list, _layout(list))).is_equal(ai)
	for i in 3:
		m[i].global_position = Vector2(-300 + 300 * i, -200)
	list = bars.bars()
	assert_int(bars._aimed_on_top(list, _layout(list))).is_equal(-1)  # 안 겹치면 함께 그린다


## 방금 깎인 자국: 잠깐 남았다가 따라 내려가고, 졸병에게는 없다.
func test_a_hit_leaves_a_short_mark_on_heavy_bars() -> void:
	var m := _three()
	var trash := _foe("waegun_soldier", Vector2(0, -60))
	m[0].health.current = m[0].health.max / 2
	trash.health.current = 1
	var chips := BarChips.new()
	chips.step(bars.bars(), 0.01)
	assert_float(chips.of(m[0])).is_equal(1.0)
	assert_float(chips.of(trash)).is_equal(0.0)
	for i in 120:
		chips.step(bars.bars(), 1.0 / 60.0)
	assert_float(chips.of(m[0])).is_equal_approx(m[0].health.percent(), 0.001)
	m[0].health.current = 0
	chips.step(bars.bars(), 0.01)
	assert_float(chips.of(m[0])).is_equal(0.0)  # 죽으면 잊는다


## 뛰느라 숨은 중장은 자국을 들고 있다가 그대로 다시 나타난다 (가득에서 방금 깎인 척하지 않는다). 숨은 채 죽거나 사라지면 잊는다.
func test_a_leap_keeps_the_mark_and_death_or_removal_drops_it() -> void:
	var m := _three()
	var leap := EnemyAttackData.new()
	leap.leap = true
	var chips := BarChips.new()
	for e in m:
		e.health.current = e.health.max / 2
	for i in 120:
		chips.step(bars.bars(), 1.0 / 60.0)
	var half := m[0].health.percent()
	for i in 2:
		m[i].attack.data = leap
		EnemyLeap.start(m[i])
		assert_bool(EnemyLeap.is_hidden(m[i])).is_true()
	assert_int(bars.bars().size()).is_equal(1)  # 남은 하나 때문에 목록은 비지 않는다
	for i in 30:
		chips.step(bars.bars(), 1.0 / 60.0)
	assert_float(chips.of(m[0])).is_equal_approx(half, 0.001)
	EnemyLeap.of(m[0])._restore()
	chips.step(bars.bars(), 1.0 / 60.0)
	assert_float(chips.of(m[0])).is_equal_approx(half, 0.001)
	m[1].health.current = 0  # 숨은 채 죽음
	chips.step(bars.bars(), 1.0 / 60.0)
	assert_float(chips.of(m[1])).is_equal(0.0)
	EnemyLeap.start(m[0])  # 숨은 채 사라짐
	assert_bool(EnemyLeap.is_hidden(m[0])).is_true()
	chips.step(bars.bars(), 1.0 / 60.0)
	var id := m[0].get_instance_id()
	assert_bool(chips._at.has(id)).is_true()
	m[0].free()
	chips.step(bars.bars(), 1.0 / 60.0)
	assert_bool(chips._at.has(id)).is_false()
	EnemyLeap.live = 0


## 짙은 막대가 투구·얼굴을 덮지 않게 머리에서 띄운다. 이름과 머리 위 표식은 그 위로, 화면 위가 모자라면 그 끝까지만.
func test_heavy_bars_sit_above_the_head_with_name_and_mark_on_top() -> void:
	var g := GuardIconData.get_default()
	var st := InkUiStyle.default()
	for id: String in MIDS + ["waegun_captain"]:
		var e := _foe(id, Vector2(200, 2000))
		bars.bars()
		var head := GuardIcon.head_top(e, g) * EnemyBars.HEAD_K
		var y := EnemyNameTag.base_y(e)
		assert_float(head - (y + st.enemy_bar_height)).is_equal_approx(EnemyBars.HEAD_GAP + st.heavy_bar_lift, 2.1)
		var name_top := y - 10.0 - EnemyNameTag.name_px(e)
		assert_float(GuardIcon.head_y(e, g) + g.size_px * 0.5).is_less(name_top)
		e.global_position.y = -3000.0
		bars.bars()
		assert_float(e.global_position.y + EnemyNameTag.base_y(e)).is_greater(0.0)
