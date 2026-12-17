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


## 12-18 누수: 터짐 N개를 장면에 넣고 수명이 지나면 0개 (예전엔 넣기 전에 emitting을 켜서 finished가 안 와 그대로 남았다).
func test_bursts_free_after_their_life() -> void:
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var n := 6
	var life := 0.0
	for i in n:
		var p := InkBurstParticles.make(d, i % 2 == 0, Vector2.RIGHT, Color.BLACK)
		host.add_child(p)
		life = maxf(life, p.lifetime)
		assert_bool(p.emitting).is_true()
	assert_int(_bursts(host)).is_equal(n)
	await await_millis(int(InkBurstParticles.backstop_time(life) * 1000.0) + 300)
	assert_int(_bursts(host)).is_equal(0)


## 뒷받침만으로도 지워진다: finished를 끊어도 수명이 지나면 사라진다.
func test_backstop_frees_without_finished() -> void:
	var d := load(ImpactExtras.PATH) as ImpactExtrasData
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var p := InkBurstParticles.make(d, false, Vector2.RIGHT, Color.BLACK)
	p.finished.disconnect(p.queue_free)
	host.add_child(p)
	await await_millis(int(InkBurstParticles.backstop_time(p.lifetime) * 1000.0) + 300)
	assert_int(_bursts(host)).is_equal(0)


func _bursts(host: Node) -> int:
	return host.get_children().filter(func(c: Node) -> bool: return c is InkBurstParticles and not c.is_queued_for_deletion()).size()
