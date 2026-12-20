extends GdUnitTestSuite
## 먹 튀김·일렁임 (12-16 '라'): 들어 있는 영웅만, 일렁임은 짧고, 입자는 한 번 터진다, 색은 먹·쪽빛 (빨강·금빛 아님).
## 12-18: 터짐은 수명이 지나면 지워진다 (누수 없음).


func test_heroes_listed_and_others_skipped() -> void:
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	assert_bool(d.heroes.has("yi_sun_sin") and d.heroes.has("gwanggaeto")).is_true()
	var p: Player = auto_free(Player.new())
	p.hero = HeroData.new()
	p.hero.id = &"not_a_hero"
	assert_that(ImpactExtras.color_of(p)).is_null()
	p.hero.id = &"yi_sun_sin"
	assert_that(ImpactExtras.color_of(p)).is_not_null()
	var yi: Dictionary = d.heroes["yi_sun_sin"]
	assert_bool(bool(yi.get("shock", true))).is_false()  # 12-18 '완전한 원은 순신 안 씀': 둥근 일렁임 끔
	assert_bool(bool(yi.get("swing", true))).is_false()  # 칼질 우선: 앞쪽 물보라 끔


func test_shock_is_short_and_particles_one_shot() -> void:
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	assert_float(d.shock_time).is_less_equal(0.15)
	var p: InkBurstParticles = auto_free(InkBurstParticles.make(d, false, Vector2.RIGHT, Color.BLACK))
	assert_bool(p.one_shot).is_true()
	assert_int(p.amount).is_equal(d.hit_amount)


func test_colours_are_ink_not_red_or_gold() -> void:
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	for h: Dictionary in d.heroes.values():
		var c: Color = h["color"]
		assert_bool(c.r <= c.b + 0.02 and c.v < 0.35).is_true()  # 짙은 먹·쪽빛


func test_bursts_go_back_to_the_pool_after_their_life() -> void:
	FxPool.clear()
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var n := 6
	var life := 0.0
	var made: Array = []
	for i in n:
		var p := InkBurstParticles.make(d, false, Vector2.RIGHT, Color.BLACK)
		InkBurstParticles.attach(host, p, Vector2(i * 10, 0))
		made.append(p)
		life = maxf(life, p.lifetime)
		assert_bool(p.emitting).is_true()
		assert_bool(p.visible).is_true()
	assert_int(_live(host)).is_equal(n)
	await await_millis(int(InkBurstParticles.backstop_time(life) * 1000.0) + 300)
	assert_int(_live(host)).is_equal(0)  # 다 터지면 숨고 (예전엔 지워짐)
	assert_int(FxPool.size(InkBurstParticles.pool_key(made[0].amount))).is_equal(n)
	var again := InkBurstParticles.make(d, false, Vector2.LEFT, Color.WHITE)
	assert_bool(made.has(again)).is_true()  # 새로 만들지 않고 다시 쓴다
	InkBurstParticles.attach(host, again, Vector2(5, 5))
	assert_bool(again.visible and again.emitting).is_true()
	assert_vector(again.global_position).is_equal(host.global_position + Vector2(5, 5))
	assert_int(host.get_children().filter(func(c: Node) -> bool: return c is InkBurstParticles).size()).is_equal(n)
	FxPool.clear()


## 뒷받침만으로도 풀로 돌아간다: finished를 끊어도 수명이 지나면 숨는다.
func test_backstop_returns_without_finished() -> void:
	FxPool.clear()
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var p := InkBurstParticles.make(d, false, Vector2.RIGHT, Color.BLACK)
	p.finished.disconnect(p._done)
	InkBurstParticles.attach(host, p, Vector2.ZERO)
	await await_millis(int(InkBurstParticles.backstop_time(p.lifetime) * 1000.0) + 300)
	assert_int(_live(host)).is_equal(0)
	assert_int(FxPool.size(InkBurstParticles.pool_key(p.amount))).is_equal(1)
	FxPool.clear()


## 풀이 가득 차면 돌려준 것은 지운다. 장면과 함께 풀린 것은 꺼내지 않는다.
func test_pool_cap_and_freed_entries() -> void:
	FxPool.clear()
	var host := Node2D.new()
	add_child(host)
	for i in 3:
		var n := Node2D.new()
		host.add_child(n)
		FxPool.give(&"t", n, 2)
	assert_int(FxPool.size(&"t")).is_equal(2)
	host.free()
	assert_object(FxPool.take(&"t")).is_null()
	FxPool.clear()


func _live(host: Node) -> int:
	return host.get_children().filter(func(c: Node) -> bool: return c is InkBurstParticles and c.visible and not c.is_queued_for_deletion()).size()
