extends GdUnitTestSuite
## 중장 성질의 고리는 양념 (TraitLink, 12-25): 어려움부터 중장 셋이 모두 같은 끌기·돌진만 되풀이하던 것. 제 기술이 주인공으로 남고,
## 적장의 큰 공격 · 작은 공격 · '피한 자리 다시 치기'(CommanderKit)가 성질 때문에 사라지지 않는다.

const MIDS := ["myeong_shadow", "myeong_inferno", "my_vice_admiral", "waegun_elite", "waegun_captain"]
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var _now := 0.0


func before_test() -> void:
	BossSim.reset_globals()
	FightRng.seed_run(5)
	_now = 0.0
	EnemyAttack.clock = func() -> float: return _now


func after_test() -> void:
	EnemyAttack.clock = Callable()
	BossSim.reset_globals()


func _traits() -> Array[MidBossTraitData]:
	var out: Array[MidBossTraitData] = []
	for n: String in ["trip", "one_more_step"]:
		out.append(load("res://data/enemies/traits/%s.tres" % n))
	return out


func _enemy(id: String, traits: bool) -> Enemy:
	var d := load("res://data/enemies/%s.tres" % id) as EnemyData
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = MidBossTraits.apply(d, _traits()) if traits else d
	e.difficulty_mode = 1
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func _list(e: Enemy) -> Array:
	return e.attack.patterns if not e.attack.patterns.is_empty() else [e.attack.data]


func _shape(e: Enemy) -> Array:
	var out: Array = []
	for a: EnemyAttackData in _list(e):
		out.append([int(a.kind), snappedf(a.windup, 0.01), a.has_meta(CommanderKit.BIG), a.has_meta(CommanderKit.SMALL),
			a.follow_up != null and a.follow_up.has_meta(CommanderKit.READ)])
	return out


## 성질이 붙어도 큰 공격·작은 공격·다시 치기의 짜임이 성질 없을 때와 같다.
func test_traits_do_not_take_the_commander_moves_away() -> void:
	for id: String in MIDS:
		assert_array(_shape(_enemy(id, true))).override_failure_message(id).is_equal(_shape(_enemy(id, false)))
	assert_bool(_shape(_enemy("myeong_inferno", true)).any(func(x: Array) -> bool: return x[4])).is_true()


func _links_of(e: Enemy) -> int:
	return _list(e).filter(func(a: EnemyAttackData) -> bool: return TraitLink.is_link(MidBossTraits._links(a).back())).size()


func test_the_trait_still_hangs_on_some_moves() -> void:
	var n := 0
	for id: String in MIDS:
		n += _links_of(_enemy(id, true))
	assert_int(n).is_greater_equal(3)


## 게임이 쥐여 준 그대로의 목록에서 고리가 정말 나온다 (독립 검토: 들고 있던 표시가 남아 홑공격의 고리가 한 번도 안 나가던 것). 공격이 하나뿐인 정예도.
func test_the_link_really_comes_out_of_a_real_enemy() -> void:
	for id: String in MIDS:
		var e := _enemy(id, true)
		var came := 0
		var own := 0
		for a: EnemyAttackData in _list(e):
			assert_bool(TraitLink.is_link(a)).override_failure_message(id).is_false()
			assert_bool(a.has_meta(TraitLink.KEPT)).is_false()
		for i in 60:
			for a: EnemyAttackData in _list(e):
				_now += 5.0
				var x := a
				own += 1
				while x:
					e.attack.data = x
					if TraitLink.rests(e.attack):
						break
					came += int(TraitLink.is_link(x))
					x = x.follow_up
		assert_float(float(came) / own).override_failure_message("%s %d/%d" % [id, came, own]).is_between(0.04, 0.35)


## 사슬 공격도 잇달아 두 바퀴 내지 않는다.
func test_a_chain_does_not_link_twice_in_a_row() -> void:
	var tail := _finisher().data
	var head := EnemyAttackData.new()
	head.damage = 5
	head.follow_up = tail
	var a := EnemyAttack.new(head)
	var was := false
	for i in 300:
		_now += 5.0
		a.data = head
		TraitLink.rests(a)
		a.data = tail
		var on := not TraitLink.rests(a)
		assert_bool(on and was).is_false()
		was = on


func _finisher() -> EnemyAttack:
	var d := EnemyAttackData.new()
	d.damage = 5
	d.follow_gap = 0.3
	d.follow_up = EnemyAttackData.new()
	d.follow_up.set_meta(TraitLink.META, true)
	return EnemyAttack.new(d)


## 세 번에 한 번쯤, 잇달아 두 번은 없음.
func test_one_in_three_and_never_twice_in_a_row() -> void:
	var a := _finisher()
	var used := 0
	var was := false
	for i in 600:
		_now += 5.0
		var on := not TraitLink.rests(a)
		assert_bool(on and was).is_false()
		was = on
		used += int(on)
	assert_float(used / 600.0).is_between(0.18, 0.34)


## 함께 있는 셋 가운데 한 번에 하나만.
func test_only_one_enemy_at_a_time() -> void:
	var list := [_finisher(), _finisher(), _finisher()]
	var most := 0
	for i in 300:
		_now += 5.0
		most = maxi(most, list.filter(func(a: EnemyAttack) -> bool: return not TraitLink.rests(a)).size())
	assert_int(most).is_equal(1)


## 다른 이어치기 (제 사슬·다시 치기)는 건드리지 않는다. 앞 판의 시계가 남아도 막히지 않는다.
func test_other_follow_ups_are_never_rested() -> void:
	var a := _finisher()
	a.data.follow_up.remove_meta(TraitLink.META)
	for i in 50:
		assert_bool(TraitLink.rests(a)).is_false()
	TraitLink._busy_until = 900.0
	var b := _finisher()
	var used := 0
	for i in 60:
		_now += 5.0
		used += int(not TraitLink.rests(b))
	assert_int(used).is_greater(5)
