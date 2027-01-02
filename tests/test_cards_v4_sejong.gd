extends GdUnitTestSuite
## 패 v4 세종 (12-24): 기술마다 넓게 3 + 많이 3 + 큰 변형 둘. 패마다 "켜면 정말 달라짐"을 실제로 쳐서 확인하고, 숨은 피해 %가 없음을 자료로 확인한다.

const HERO := "res://data/heroes/sejong.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0
const WIDE := {&"tap": &"jeong_wide", &"dash": &"meteor_wide", &"charge": &"star_dmg", &"counter": &"sundial_long"}
const MANY := {&"tap": &"jeong_dmg", &"dash": &"meteor_dmg", &"charge": &"star_more", &"counter": &"sundial_again"}
const FORMS := {&"tap": [&"glyph_burst", &"jeong_echo"], &"dash": [&"orbit_stars", &"major_shower"],
	&"charge": [&"major_big_dipper", &"star_redraw"], &"counter": [&"major_stopped", &"sundial_shade"]}
const GONE: Array[StringName] = [&"jeong_long", &"jeong_quick", &"major_double", &"sundial_dmg"]

var _now := 100.0


func before_test() -> void:
	BossSim.reset_globals()
	_now = 100.0
	EnemyAttack.clock = func() -> float: return _now


func after_test() -> void:
	BossSim.reset_globals()
	EnemyAttack.clock = Callable()


func _pool(major: bool) -> UpgradePool:
	return load("res://data/upgrades/sejong%s.tres" % ("_major" if major else "")) as UpgradePool


func _card(id: StringName) -> UpgradeDef:
	for p in [_pool(false), _pool(true)]:
		for u: UpgradeDef in p.upgrades:
			if u.id == id:
				return u
	return null


## 패를 입힌 기술 사본 (RunBuild.apply와 같은 셈: 값 바꾸고 짝 피해까지).
func _skill(slot: StringName, cards: Array = []) -> SkillDef:
	var sk := (load(HERO) as HeroData).kit.get(slot).duplicate() as SkillDef
	for id in cards:
		for m: StatMod in _card(id).mods:
			assert_str(String(m.target)).is_equal(String(slot))
			var old: Variant = sk.get(m.property)
			assert_that(old).override_failure_message("%s: 없는 속성 %s" % [id, m.property]).is_not_null()
			sk.set(m.property, m.apply_to(old))
			if m.scale_with != &"":
				sk.set(m.scale_with, StatMod.scaled(sk.get(m.scale_with), float(old), float(sk.get(m.property))))
	return sk


## 그 기술을 한 번 내어 적마다 잃은 체력.
func _lost(slot: StringName, cards: Array, at: Array, seconds := 5.0) -> Array:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load(HERO)
	add_child(p)
	p.set_physics_process(false)
	p.facing = Vector2.RIGHT
	var d := (load(SOLDIER) as EnemyData).duplicate() as EnemyData
	d.max_hp = 100000
	var list: Array = []
	for pos in at:
		var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
		e.data = d
		e.target = p
		add_child(e)
		e.set_physics_process(false)
		e.global_position = pos
		list.append(e)
	var box: Node2D = auto_free(Node2D.new())
	add_child(box)
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.world = box
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return list
	ctx.projectile_scene = preload("res://scenes/projectile.tscn")
	var sk := _skill(slot, cards)
	ctx.skill = sk
	var run := sk.cast(ctx, 1.0)
	var t := 0.0
	while t < seconds:
		t += DT
		_now += DT
		if run and not run.finished:
			run.tick(DT)
		for n in box.find_children("*", "Node", true, false) + get_children():
			if is_instance_valid(n) and not n.is_queued_for_deletion() and (n is OrbitGlyphs or n is WaveRake or n is OrbitStars):
				n.set_physics_process(false)
				n._physics_process(DT)
		for n in get_tree().get_nodes_in_group(TickDelay.GROUP):
			(n as TickDelay).set_physics_process(false)
			(n as TickDelay).tick(DT)
	return list.map(func(e: Enemy) -> int: return e.health.max - e.health.current)


func _sum(a: Array) -> int:
	return a.reduce(func(s: int, v: int) -> int: return s + v, 0)


func test_every_skill_has_the_same_shelf() -> void:
	for slot in WIDE:
		for id in [WIDE[slot], MANY[slot]]:
			var u := _card(id)
			assert_int(u.max_stacks).override_failure_message(id).is_equal(3)
			assert_float(u.weight).override_failure_message(id).is_greater(0.0)
		for id in FORMS[slot]:
			var u := _card(id)
			assert_object(u).override_failure_message(id).is_not_null()
			assert_str(String(u.form_of)).override_failure_message(id).is_equal(String(slot))
			assert_int(u.max_stacks).is_equal(1)
			assert_int(u.vfx_level_gain).is_equal(1)
	for id in GONE:  # id는 남고 나오지 않는다
		assert_float(_card(id).weight).override_failure_message(id).is_equal(0.0)


func test_no_hidden_damage_percent() -> void:
	for p in [_pool(false), _pool(true)]:
		for u: UpgradeDef in p.upgrades:
			for m: StatMod in u.mods:
				var prop := String(m.property)
				assert_bool(prop.contains("damage") or prop.contains("expose") or prop.contains("bonus")).override_failure_message("%s %s" % [u.id, prop]).is_false()


func test_speed_cards_stop_at_the_user_limits() -> void:
	assert_float(pow(_card(&"letters").mods[0].value, 3)).is_equal_approx(1.0 / 1.4, 0.01)
	assert_float(pow(_card(&"star_fast").mods[0].value, 3)).is_equal_approx(0.6, 0.01)


func test_user_shrunk_things_stay() -> void:
	for cards in [[&"jeong_wide", &"jeong_wide", &"jeong_wide"], [&"jeong_dmg", &"jeong_dmg", &"jeong_dmg"], [&"jeong_echo"], [&"glyph_burst"]]:
		var s := _skill(&"tap", cards) as JeongeumSkill
		assert_float(s.glyph_scale).is_equal(0.525)
		assert_float(s.spin).is_equal(1.9)
		assert_float(s.duration).is_equal(2.5)


func test_wide_cards_reach_further_each_time() -> void:
	for slot in WIDE:
		var prop: StringName = _card(WIDE[slot]).mods[0].property
		var last := float(_skill(slot).get(prop))
		for n in range(1, 4):
			var ids := []
			ids.resize(n)
			ids.fill(WIDE[slot])
			var v := float(_skill(slot, ids).get(prop))
			assert_float(v).override_failure_message("%s %d장" % [WIDE[slot], n]).is_greater(last + 0.01)
			last = v


func test_many_cards_hit_more_each_time() -> void:
	var near := [Vector2(150, 0)]
	for slot: StringName in MANY:
		var last := _sum(_lost(slot, [], near))
		assert_int(last).override_failure_message(slot).is_greater(0)
		for n in range(1, 4):
			var ids := []
			ids.resize(n)
			ids.fill(MANY[slot])
			var v := _sum(_lost(slot, ids, near))
			assert_int(v).override_failure_message("%s %d장: %d → %d" % [MANY[slot], n, last, v]).is_greater(last)
			last = v


func test_forms_do_what_the_text_says() -> void:
	var near := [Vector2(150, 0), Vector2(190, 40)]
	for id: StringName in [&"jeong_echo", &"star_redraw", &"major_big_dipper"]:
		var slot := _card(id).form_of
		var plain := _sum(_lost(slot, [], near))
		var with := _sum(_lost(slot, [id], near))
		assert_int(with).override_failure_message("%s %d → %d" % [id, plain, with]).is_greater(plain)
	assert_int((_skill(&"dash", [&"orbit_stars"]) as MeteorSkill).orbit_stars).is_equal(3)
	assert_int((_skill(&"dash", [&"major_shower"]) as MeteorSkill).extra_stars).is_equal(4)
	assert_int((_skill(&"tap", [&"glyph_burst"]) as JeongeumSkill).burst_glyphs).is_equal(28)
	assert_float((_skill(&"counter", [&"major_stopped"]) as SundialSkill).freeze_time).is_equal_approx(0.8, 0.001)


## 거듭 쓸기: 더 있는 바늘마다 첫 바늘의 40%, 3장 = 2.2배 (메인 12-24).
func test_more_sweeps_hit_smaller() -> void:
	var s := _skill(&"counter") as SundialSkill
	for n in [0, 1, 3]:
		s.more_sweeps = n
		var want := 0
		for hit in s.hit_list():
			want += roundi(hit * s.crowd_by_wide[0])
		assert_int(_sum(s.hit_list())).is_equal(roundi(s.damage * (1.0 + 0.4 * n)))
		var cards := []
		cards.resize(n)
		cards.fill(&"sundial_again")
		assert_int(_sum(_lost(&"counter", cards, [Vector2(80, 0)]))).is_equal(want)


func _ctx(list: Array) -> SkillContext:
	var p: Player = auto_free(Player.new())
	p.hero = load(HERO)
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	p.facing = Vector2.RIGHT
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.world = auto_free(Node2D.new())
	add_child(ctx.world)
	ctx.enemy_source = func() -> Array: return list
	return ctx


func _foe(at: Vector2) -> Enemy:
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	e.data = load(SOLDIER)
	add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	return e


## 완성 '깨지는 판'은 바늘의 몫을 마지막 한 방으로 옮길 뿐, 한 적이 받는 합은 그대로다.
func test_the_finale_moves_damage_not_adds() -> void:
	for n in 5:
		var s := _skill(&"counter") as SundialSkill
		s.more_sweeps = n
		var plain := Array(s.hit_list())
		s.finale_share = 0.45
		var full := Array(s.hit_list())
		assert_int(_sum(full)).is_equal(_sum(plain))
		assert_int(full.size()).is_equal(n + 2)
		assert_int(plain[-1]).is_equal(0)
		assert_float(float(full[-1]) / _sum(full)).is_equal_approx(0.45, 0.05)


## 바늘 여럿은 고르게 벌어져 한 바퀴 안에 모두 지나간다.
func test_all_hands_pass_in_one_turn() -> void:
	for n in [1, 3, 5]:
		for at: float in [0.0, 0.2, 0.85]:
			var times := range(n).map(func(k: int) -> float: return SundialSkill.hand_time(at, k, n, 0.9))
			times.sort()
			assert_float(times[0]).is_between(0.0, 0.9 / n + 0.001)
			for k in range(1, n):
				assert_float(times[k] - times[k - 1]).is_equal_approx(0.9 / n, 0.001)
			assert_float(times[-1]).is_less(0.9)


## 졸병 보충은 넓게가 모일수록 줄고, 대장·중장은 받지 않는다.
func test_soldiers_get_the_small_plate_back() -> void:
	var s := _skill(&"counter") as SundialSkill
	var foe := _foe(Vector2.ZERO)
	var boss := _foe(Vector2.ZERO)
	boss.data = load("res://data/enemies/boss_general.tres")
	var last := INF
	for wide in 5:
		s.vfx_level = SkillRows.pack(1, wide, 0) if wide > 0 else 0
		assert_float(s.crowd_share(foe)).is_less(last)
		assert_float(s.crowd_share(boss)).is_equal(1.0)
		last = s.crowd_share(foe)
	assert_float(last).is_equal(1.0)


## 멈춘 시간: 멈춘 적의 바늘은 서 있고, 풀리면 다시 돈다.
func test_hand_stops_with_the_frozen_enemy() -> void:
	var e := _foe(Vector2(100, 0))
	var ctx := _ctx([e])
	var s := _skill(&"counter", [&"major_stopped"]) as SundialSkill
	ctx.skill = s
	e.stun(s.freeze_time)
	var list: Array[Enemy] = [e]
	var fx := SundialFx.start(ctx, s, Vector2.ZERO, list, null)
	fx.set_process(false)
	fx._process(0.2)
	assert_float(fx._turn[0]).is_equal(0.0)
	e._stun_left = 0.0
	fx._process(0.2)
	assert_float(fx._turn[0]).is_greater(0.0)


## 바늘은 느려짐과 함께 끝난다: 넓게 0~4장 어느 단계에서도 느려진 동안 내내 돌고, 풀리면 꼬리부터 마른다 (12-28).
func test_hand_stays_until_the_slow_ends() -> void:
	for n in 5:
		var e := _foe(Vector2(100, 0))
		var ctx := _ctx([e])
		var s := ((load("res://data/heroes/sejong.tres") as HeroData).kit.counter as SundialSkill).duplicate() as SundialSkill
		s.slow_time += 0.5 * n  # 다른 길로 더 길어져도
		ctx.skill = s
		e.set_physics_process(false)
		e.slow(s.slow_factor, s.slow_time)
		var whole := e._slow_left
		assert_float(whole).is_greater(0.0)
		var fx := SundialFx.start(ctx, s, Vector2.ZERO, [e] as Array[Enemy], null)
		fx.set_process(false)
		while e._slow_left > 0.05:
			fx._process(0.05)
			assert_float(fx._dry[0]).override_failure_message("%d장: 느려짐 %.2f초 남았는데 바늘이 마름" % [n, e._slow_left]).is_equal(-1.0)
			e._slow_left -= 0.05
		e._slow_left = 0.0
		fx._process(0.05)
		assert_float(fx._dry[0]).is_equal(0.0)
		assert_bool(fx.is_queued_for_deletion()).is_false()
		for i in 10:
			fx._process(0.05)
		assert_bool(fx.is_queued_for_deletion()).is_true()


## 먼저 풀린 적이 있어도 '째깍'은 마지막 적이 풀릴 때 한 번.
func test_the_tick_waits_for_the_last_hand() -> void:
	var a := _foe(Vector2(100, 0))
	var b := _foe(Vector2(-100, 0))
	var ctx := _ctx([a, b])
	var s := (load("res://data/heroes/sejong.tres") as HeroData).kit.counter as SundialSkill
	ctx.skill = s
	for e: Enemy in [a, b]:
		e.set_physics_process(false)
		e.slow(s.slow_factor, s.slow_time)
	var fx := SundialFx.start(ctx, s, Vector2.ZERO, [a, b] as Array[Enemy], null)
	fx.set_process(false)
	a._slow_left = 0.0
	for i in 60:
		fx._process(0.05)
	assert_bool(fx._ticked).is_false()
	assert_float(fx._dry[1]).is_equal(-1.0)
	b._slow_left = 0.0
	fx._process(0.05)
	assert_bool(fx._ticked).is_true()


## 다시 걸면 새 바늘이 이어받는다 (한 적 위에 바늘 둘이 겹치지 않는다).
func test_a_new_sundial_takes_over_the_hand() -> void:
	var e := _foe(Vector2(100, 0))
	var ctx := _ctx([e])
	var s := (load("res://data/heroes/sejong.tres") as HeroData).kit.counter as SundialSkill
	ctx.skill = s
	e.slow(s.slow_factor, s.slow_time)
	var a := SundialFx.start(ctx, s, Vector2.ZERO, [e] as Array[Enemy], null)
	var b := SundialFx.start(ctx, s, Vector2.ZERO, [e] as Array[Enemy], null)
	assert_object(a._hand_of(0)).is_null()
	assert_object(b._hand_of(0)).is_same(e)


## 떠도는 별은 그림만 커지고 맞는 넓이는 그대로.
func test_orbit_stars_look_bigger_but_hit_the_same() -> void:
	var s := _skill(&"dash", [&"orbit_stars"]) as MeteorSkill
	var o := s.orbit(_ctx([]))
	assert_float(o.star_px).is_equal_approx(s.fall_size * 0.5, 1.0)
	assert_float(o.glyph_radius).is_equal(28.0)
	assert_float(o.tail).is_greater(0.0)


## 되울림은 정음진과 같은 글자 획으로 (새 그림 없음), 고리가 끝나고 남은 것까지 울린 뒤 스스로 지워진다.
func test_echo_writes_the_same_letters_and_cleans_up() -> void:
	var s := _skill(&"tap", [&"jeong_echo"]) as JeongeumSkill
	assert_object(s.letters).is_not_null()
	var ctx := SkillContext.new()
	var p: Player = auto_free(Player.new())
	add_child(p)
	ctx.player = p
	ctx.world = self
	ctx.enemy_source = func() -> Array: return []
	var g := GlyphEcho.make(ctx, s)
	g._strike(Vector2(50, 0), "ㅅ")
	assert_object(g._band).is_not_null()
	assert_int(g._band.multimesh.instance_count).is_equal(GlyphEcho.SLOTS)
	assert_str(g._band._letters).is_equal(SjLetterMesh.letters_of(s.glyphs))
	g._left = 0
	g.close()
	for i in 40:
		g._physics_process(DT)
	assert_bool(g.is_queued_for_deletion()).is_true()
