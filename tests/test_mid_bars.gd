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
	aa.keep.commit(p, aa.stats(), m[1])
	assert_object(hud.boss()).is_same(boss)
	assert_array(_bar_of(boss)).is_empty()  # 대장은 위쪽 띠만
	assert_bool(_bar_of(m[1])[4]).is_true()  # 겨눈 중장은 머리 위에서 보인다


## 저마다 제 막대: 다치기 전에도 있고, 저마다 줄고, 겨눈 것 하나만 테.
func test_each_has_its_own_bar_before_and_after_damage() -> void:
	var m := _three()
	for e in m:
		assert_float(_bar_of(e)[1]).is_equal(1.0)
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


## 이름이 겹치면 겨눈 것만 또렷, 떨어지면 모두 또렷.
func test_overlapping_names_dim_except_the_aimed_one() -> void:
	var m := _three()
	for e in m:
		e.global_position = Vector2(m.find(e) * 2.0, -200)
	aa.keep.commit(p, aa.stats(), m[1])
	bars.bars()
	assert_float(float(m[1].get_meta(EnemyBars.DIM, 1.0))).is_equal(1.0)
	assert_float(float(m[0].get_meta(EnemyBars.DIM, 1.0))).is_equal(EnemyBars.NAME_FADED)
	for i in 3:
		m[i].global_position = Vector2(900.0 * i, -200)
	bars.bars()
	for e in m:
		assert_float(float(e.get_meta(EnemyBars.DIM, 1.0))).is_equal(1.0)


## 뭉쳐도 막대 셋은 서로 안 겹치고, 겨눈 것이 맨 위.
func test_stacked_bars_do_not_overlap() -> void:
	var m := _three()
	for i in 3:
		m[i].global_position = Vector2(10.0 * i, -200 - 12.0 * i)
	aa.keep.commit(p, aa.stats(), m[0])
	bars.bars()
	var ys: Array = m.map(func(e: Enemy) -> float: return e.global_position.y + EnemyNameTag.base_y(e))
	for i in 3:
		for j in i:
			assert_float(absf(ys[i] - ys[j])).is_greater_equal(26.0)
	assert_float(ys[0]).is_equal(ys.min())
